/**
 * Botanika – Firebase Cloud Functions (Genkit + Gemini)
 *
 * Functions:
 *   1. identifyPlantProxy  — Gemini 1.5 Flash image → species name
 *   2. generate3dProxy     — Trigger async 3D model generation (HuggingFace TripoSR)
 *                           → uploads GLB to Firebase Storage
 *                           → updates Firestore plant.modelUrl + modelStatus
 */

const { onRequest } = require("firebase-functions/v2/https");
const { genkit } = require("genkit");
const { googleAI, gemini15Flash } = require("@genkit-ai/googleai");
const { getStorage } = require("firebase-admin/storage");
const { getFirestore, FieldValue } = require("firebase-admin/firestore");
const admin = require("firebase-admin");
const cors = require("cors")({ origin: true });
const fetch = require("node-fetch");
const logger = require("firebase-functions/logger");

if (!admin.apps.length) admin.initializeApp();

// ── Genkit init ───────────────────────────────────────────────
const ai = genkit({
  plugins: [googleAI()],        // GOOGLE_GENAI_API_KEY in Secret Manager
});

// ── Shared auth verifier ──────────────────────────────────────
async function verifyToken(req, res) {
  const authHeader = req.headers.authorization || "";
  if (!authHeader.startsWith("Bearer ")) {
    res.status(401).json({ error: "Missing Firebase auth token" });
    return null;
  }
  try {
    const decoded = await admin.auth().verifyIdToken(
      authHeader.substring("Bearer ".length)
    );
    return decoded;
  } catch (e) {
    res.status(401).json({ error: "Invalid token" });
    return null;
  }
}

// ─────────────────────────────────────────────────────────────
// 1. analyzeAndGeneratePlantProxy
//    POST { imageBase64: string }
//    Returns { species: string, confidence: number, careNote: string, imageBase64: string }
// ─────────────────────────────────────────────────────────────
exports.analyzeAndGeneratePlantProxy = onRequest(
  { region: "us-central1", timeoutSeconds: 120, memory: "512MiB" },
  async (req, res) => {
    return cors(req, res, async () => {
      if (req.method === "OPTIONS") { res.status(204).send(""); return; }
      if (req.method !== "POST") { res.status(405).json({ error: "Method not allowed" }); return; }

      // We allow anonymous/guest users so they also pass the token if needed
      // (The flutter side sends token if available)
      const authHeader = req.headers.authorization || "";
      let uid = "guest";
      if (authHeader.startsWith("Bearer ")) {
        try {
          const decoded = await admin.auth().verifyIdToken(
            authHeader.substring("Bearer ".length)
          );
          uid = decoded.uid;
        } catch (e) {
          logger.warn("Optional auth validation failed, continuing as guest");
        }
      }

      const { imageBase64 } = req.body ?? {};
      if (!imageBase64 || typeof imageBase64 !== "string") {
        res.status(400).json({ error: "imageBase64 is required" });
        return;
      }

      try {
        // Step 1: Identify the plant using Genkit (Google AI / Gemini 1.5 Flash)
        const { text } = await ai.generate({
          model: gemini15Flash,
          prompt: [
            {
              text: `You are an expert botanist and plant scientist.
Analyze this plant image and respond ONLY with a JSON object (no markdown, no explanation):
{
  "species": "<common name of the plant, e.g. 'cactus', 'orchid', 'snake plant'>",
  "scientificName": "<Latin name>",
  "confidence": <0.0 to 1.0>,
  "careNote": "<one-line care tip, max 12 words>"
}
If the image does not show a plant, return { "species": "unknown", "scientificName": null, "confidence": 0, "careNote": null }`,
            },
            {
              media: {
                url: `data:image/jpeg;base64,${imageBase64}`,
                contentType: "image/jpeg",
              },
            },
          ],
        });

        let parsed;
        try {
          const clean = text.replace(/```json|```/g, "").trim();
          parsed = JSON.parse(clean);
        } catch {
          logger.warn("Gemini returned non-JSON plant response", { text });
          parsed = { species: "unknown", confidence: 0, careNote: "Mystery plant!" };
        }

        const species = parsed.species || "unknown";

        // Step 2: Generate the Pixar-style character image using "nano banana" style phrase
        // (Using a free generation API that returns an image, e.g., Pollinations AI)
        const imagePrompt = `A Pixar-style 3D character of a ${species} plant in an anamorphic pot. Nano banana style, vibrant colors, 4k resolution, high quality.`;
        const imageUrl = `https://image.pollinations.ai/prompt/${encodeURIComponent(imagePrompt)}?width=512&height=512&nologo=true`;

        let generatedImageBase64 = null;
        try {
          const imgRes = await fetch(imageUrl);
          if (imgRes.ok) {
            const buffer = await imgRes.arrayBuffer();
            generatedImageBase64 = Buffer.from(buffer).toString('base64');
          } else {
            logger.warn("Image generation failed", imgRes.status);
          }
        } catch (imgErr) {
          logger.error("Error fetching generated image", imgErr);
        }

        res.status(200).json({
          species: species,
          scientificName: parsed.scientificName ?? null,
          confidence: parsed.confidence ?? null,
          careNote: parsed.careNote ?? null,
          imageBase64: generatedImageBase64,
        });
      } catch (err) {
        logger.error("analyzeAndGeneratePlantProxy error", err);
        res.status(500).json({ error: "Internal server error" });
      }
    });
  }
);

// ─────────────────────────────────────────────────────────────
// 2. generate3dProxy
//    POST { plantId, uid, speciesType, customName }
//    Async: returns 202 immediately, generates in background,
//           updates Firestore when done.
// ─────────────────────────────────────────────────────────────
exports.generate3dProxy = onRequest(
  {
    region: "us-central1",
    timeoutSeconds: 540,   // max 9 min — TripoSR can be slow
    memory: "1GiB",
  },
  async (req, res) => {
    return cors(req, res, async () => {
      if (req.method === "OPTIONS") { res.status(204).send(""); return; }
      if (req.method !== "POST") { res.status(405).json({ error: "Method not allowed" }); return; }

      const decoded = await verifyToken(req, res);
      if (!decoded) return;

      const { plantId, uid, speciesType } = req.body ?? {};
      if (!plantId || !uid) {
        res.status(400).json({ error: "plantId and uid are required" });
        return;
      }

      // Respond immediately — client doesn't wait for model generation
      res.status(202).json({ status: "generation_started", plantId });

      // ── Background: call HuggingFace TripoSR API ──────────
      try {
        const hfToken = process.env.HUGGINGFACE_TOKEN ?? "";

        // Step 1 — Use a representative image prompt for this species
        // (In production you'd pass the original scan image URL from Storage)
        // For now: generate a placeholder GLB URL based on species archetype
        // TODO: Replace with actual TripoSR HuggingFace Inference API call
        // when you have a stored scan image URL available.
        logger.info(`Starting 3D generation for plant ${plantId} (${speciesType})`);

        let glbUrl = null;

        if (hfToken) {
          // Example HuggingFace Inference call (TripoSR is image-to-3D)
          // Requires the scan image bytes — stored in Storage at:
          // gs://{bucket}/scans/{uid}/{plantId}.jpg
          const bucket = getStorage().bucket();
          const scanRef = bucket.file(`scans/${uid}/${plantId}.jpg`);
          const [scanExists] = await scanRef.exists();

          if (scanExists) {
            const [scanData] = await scanRef.download();
            const base64Image = scanData.toString("base64");

            const hfRes = await fetch(
              "https://api-inference.huggingface.co/models/stabilityai/TripoSR",
              {
                method: "POST",
                headers: {
                  Authorization: `Bearer ${hfToken}`,
                  "Content-Type": "application/json",
                },
                body: JSON.stringify({ inputs: base64Image }),
              }
            );

            if (hfRes.ok) {
              const glbBuffer = Buffer.from(await hfRes.arrayBuffer());
              const destPath = `models/${uid}/${plantId}.glb`;
              const destFile = bucket.file(destPath);
              await destFile.save(glbBuffer, { contentType: "model/gltf-binary" });
              await destFile.makePublic();
              glbUrl = `https://storage.googleapis.com/${bucket.name}/${destPath}`;
              logger.info(`GLB uploaded to ${glbUrl}`);
            } else {
              logger.warn(`TripoSR API failed: ${hfRes.status} ${await hfRes.text()}`);
            }
          }
        }

        // Step 2 — Update Firestore regardless (even if GLB failed → mark pending again)
        const db = getFirestore();
        const plantRef = db.collection("users").doc(uid)
          .collection("plants").doc(plantId);

        if (glbUrl) {
          await plantRef.update({
            modelUrl: glbUrl,
            modelStatus: "3d_ready",
            updatedAt: FieldValue.serverTimestamp(),
          });
          logger.info(`Plant ${plantId} marked as 3d_ready`);
        } else {
          // GLB not generated — reset to pending so UI shows Tier-1 image
          await plantRef.update({
            modelStatus: "pending",
            updatedAt: FieldValue.serverTimestamp(),
          });
          logger.warn(`Plant ${plantId} reset to pending (GLB generation failed)`);
        }
      } catch (bgErr) {
        logger.error("Background 3D generation error", bgErr);
      }
    });
  }
);

# botanika

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Secure Plant.id integration (Firebase Cloud Functions)

Botanika now calls Plant.id through a backend proxy function so the API key is never shipped in the mobile app.

### 1) Configure local app env

Add this variable to `.env`:

```
PLANT_ID_PROXY_URL=https://us-central1-<firebase-project-id>.cloudfunctions.net/identifyPlantProxy
```

You can start from `.env.example`.

### 2) Deploy function dependencies

From project root:

```
cd functions
npm install
cd ..
```

### 3) Set Plant.id key as server-side secret

```
firebase functions:secrets:set PLANT_ID_API_KEY --project botanika-2427e
```

Paste your Plant.id API key when prompted.

### 4) Deploy the proxy function

```
firebase deploy --only functions:identifyPlantProxy --project botanika-2427e
```

### 5) Verify from app

- Sign in (Google or Anonymous)
- Scan a plant from onboarding
- Function verifies Firebase ID token, calls Plant.id, and returns top species

### Security notes

- API key stays only in Firebase Secret Manager
- Flutter app sends only image payload + Firebase auth token to your function
- Function source is in `functions/index.js`

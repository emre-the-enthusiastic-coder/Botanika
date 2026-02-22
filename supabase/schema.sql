-- ============================================================
-- BOTANIKA — Supabase DDL + Row Level Security (v2 — Guest-First)
-- Run this in the Supabase SQL Editor (Dashboard → SQL Editor)
-- IMPORTANT: If re-running, drop tables first or use IF NOT EXISTS.
-- ============================================================

-- ── 0. Enable UUID extension ────────────────────────────────
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";


-- ── 1. USERS ────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.users (
  id           UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  device_id    TEXT NOT NULL UNIQUE,
  auth_id      TEXT,                          -- nullable for guest / Phase 1
  wallet_coins INTEGER NOT NULL DEFAULT 0,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

COMMENT ON TABLE public.users IS 'App users — guest-first via device_id, optional auth later.';


-- ── 2. PLANTS ───────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.plants (
  id           UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id      UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  species_type TEXT NOT NULL,
  custom_name  TEXT NOT NULL DEFAULT 'Unnamed Sprout',
  water_level  INTEGER NOT NULL DEFAULT 50 CHECK (water_level BETWEEN 0 AND 100),
  trait_score  INTEGER NOT NULL DEFAULT 0,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_plants_user_id ON public.plants(user_id);
COMMENT ON TABLE public.plants IS 'Digital plant pets — 1 user : N plants.';


-- ── 3. SCENARIOS ────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.scenarios (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  plant_type TEXT NOT NULL,
  story_text TEXT NOT NULL,
  option_a   TEXT NOT NULL,
  option_b   TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_scenarios_plant_type ON public.scenarios(plant_type);
COMMENT ON TABLE public.scenarios IS 'RPG story scenarios keyed by plant species.';


-- ── 4. USER_SCENARIO_LOGS ───────────────────────────────────
CREATE TABLE IF NOT EXISTS public.user_scenario_logs (
  id            UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id       UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  scenario_id   UUID NOT NULL REFERENCES public.scenarios(id) ON DELETE CASCADE,
  chosen_option TEXT NOT NULL CHECK (chosen_option IN ('a', 'b')),
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE(user_id, scenario_id)
);

CREATE INDEX IF NOT EXISTS idx_logs_user_id     ON public.user_scenario_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_logs_scenario_id ON public.user_scenario_logs(scenario_id);
COMMENT ON TABLE public.user_scenario_logs IS 'Records which option each user chose per scenario.';


-- ============================================================
-- ROW LEVEL SECURITY (RLS)
-- Guest-First: anon role gets full access (no auth.uid() required).
-- Phase 2 will add proper auth.uid() checks when login is added.
-- ============================================================

-- Enable RLS on all tables
ALTER TABLE public.users              ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plants             ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.scenarios          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_scenario_logs ENABLE ROW LEVEL SECURITY;

-- Drop old policies if they exist
DROP POLICY IF EXISTS "users_select_own"     ON public.users;
DROP POLICY IF EXISTS "users_update_own"     ON public.users;
DROP POLICY IF EXISTS "users_insert"         ON public.users;
DROP POLICY IF EXISTS "plants_select_own"    ON public.plants;
DROP POLICY IF EXISTS "plants_insert_own"    ON public.plants;
DROP POLICY IF EXISTS "plants_update_own"    ON public.plants;
DROP POLICY IF EXISTS "plants_delete_own"    ON public.plants;
DROP POLICY IF EXISTS "scenarios_select_all" ON public.scenarios;
DROP POLICY IF EXISTS "logs_select_own"      ON public.user_scenario_logs;
DROP POLICY IF EXISTS "logs_insert_own"      ON public.user_scenario_logs;

-- ── USERS: anon can SELECT, INSERT, UPDATE (guest-first) ────
CREATE POLICY "users_anon_select"
  ON public.users FOR SELECT
  TO anon
  USING (true);

CREATE POLICY "users_anon_insert"
  ON public.users FOR INSERT
  TO anon
  WITH CHECK (true);

CREATE POLICY "users_anon_update"
  ON public.users FOR UPDATE
  TO anon
  USING (true);

-- ── PLANTS: anon can full CRUD (guest-first) ────────────────
CREATE POLICY "plants_anon_select"
  ON public.plants FOR SELECT
  TO anon
  USING (true);

CREATE POLICY "plants_anon_insert"
  ON public.plants FOR INSERT
  TO anon
  WITH CHECK (true);

CREATE POLICY "plants_anon_update"
  ON public.plants FOR UPDATE
  TO anon
  USING (true);

CREATE POLICY "plants_anon_delete"
  ON public.plants FOR DELETE
  TO anon
  USING (true);

-- ── SCENARIOS: public read-only for everyone ─────────────────
CREATE POLICY "scenarios_public_select"
  ON public.scenarios FOR SELECT
  USING (true);

-- ── USER_SCENARIO_LOGS: anon can SELECT and INSERT ───────────
CREATE POLICY "logs_anon_select"
  ON public.user_scenario_logs FOR SELECT
  TO anon
  USING (true);

CREATE POLICY "logs_anon_insert"
  ON public.user_scenario_logs FOR INSERT
  TO anon
  WITH CHECK (true);

CREATE POLICY "logs_anon_update"
  ON public.user_scenario_logs FOR UPDATE
  TO anon
  USING (true);


-- ============================================================
-- SEED DATA (idempotent — skips if plant_type rows exist)
-- ============================================================
INSERT INTO public.scenarios (plant_type, story_text, option_a, option_b)
SELECT * FROM (VALUES
  ('cactus',
   'A rival succulent moved in next door and is hogging all the sunlight. What do you do?',
   'Throw shade (literally) — grow taller and block them out.',
   'Befriend them — two prickly plants are better than one.'),

  ('orchid',
   'The humidity dropped by 2% and your petals feel... matte. The horror!',
   'Demand a personal humidifier immediately!',
   'Meditate and accept imperfection... just kidding, PANIC.'),

  ('sansevieria',
   'You haven''t been watered in 3 weeks. A lesser plant would have wilted.',
   'Stand even taller. Pain is temporary, glory is forever.',
   'Politely ask for a sip. Even warriors need water.')
) AS v(plant_type, story_text, option_a, option_b)
WHERE NOT EXISTS (
  SELECT 1 FROM public.scenarios WHERE plant_type = v.plant_type
);

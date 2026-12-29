# Session 03 Handover — Neon Siren Rush (`v1.1.0` Release Complete)

**Date:** 2026-12-29  
**Branch:** `staging-antigravity` / `staging` / `main`  
**Status:** `LATEST ACTIVE HANDOVER`

---

## 1. Executive Onboarding Brief (Origin Logic & Philosophy)
**Neon Siren Rush** is a Godot 4.5.2 synthwave arcade ambulance racer (4-lane highway, Siren Burst shockwave, Night Vision shader, Rush Hour surges, Side-Alley Rescues, Medevac Chopper escort, Hospital Garage & Upgrades, 6 Achievements, Daily Dispatch Challenge, and Global Top 10 Leaderboard).

- **Core Philosophy:** Offline-first core gameplay with zero required API keys, anonymous instant play with local device saves, and a persistent Global Top 10 Leaderboard.
- **Target Platforms:** Web (Landing Page at `/` + playable PWA at `/play/` on Vercel), Android (`.apk`), Linux (`x86_64`), and Windows (`x86_64`) on GitHub Releases (`v1.1.0`).
- **Zero-Secret Cloud Architecture:** `api/leaderboard.js` authenticates to Google Cloud Firestore (`neon-siren-rush-prod`) via **Vercel OIDC → GCP Workload Identity Federation (WIF)** with default-deny `firestore.rules`.

---

## 2. Non-Negotiable Operating Rules
1. **Git Branch Flow:** Work on `staging-antigravity`, push to `staging` (triggers CI/CD), and promote `staging` → `main` via Pull Request. Never commit `.godot/`, `builds/`, `game-files/`, or `.env*` secrets.
2. **Godot 4.5.2 Web Compatibility:** Keep `renderer/rendering_method="gl_compatibility"`, `variant/thread_support=false`, and `export_path="../builds/web/play/index.html"` in `game/export_presets.cfg`.
3. **Cache Policy:** Keep `Cache-Control: public, max-age=0, must-revalidate` in `vercel.json` for unhashed `.wasm` and `.pck` files.
4. **Workspace-Local Continuity:** Keep all handover logs and plans inside `docs/handover/` with workspace-relative paths only.

---

## 3. Locked Architectural Decisions (`D1`–`D10`)
See `docs/handover/2026-12-29_session-02_android-rules-analytics-landing.md` for `D1`–`D10` (all remain active and unchanged).

---

## 4. Complete Workspace File Inventory
- `web/index.html` — Branded synthwave landing page, live Firestore Top 10 table, and `v1.1.0` download hub
- `game/` — Main Godot 4.5.2 project (`project.godot`, `export_presets.cfg`, `scenes/`, `scripts/`, `shaders/`, `assets/`, `pillowfort/`)
- `game/scripts/leaderboard_client.gd`, `game_state.gd`, `main.gd`, `overlay_ui.gd` — Offline-safe leaderboard client (with retry/cache), 6 Achievements, Daily Dispatch Challenge, and `GLOBAL TOP 10` / `ACHIEVEMENTS` UI
- `api/leaderboard.js` — Vercel serverless function (Firestore via OIDC WIF, with Upstash/memory fallback)
- `firestore.rules`, `firebase.json`, `.firebaserc` — Default-deny Firestore security rules for `neon-siren-rush-prod`
- `vercel.json` — WASM MIME type and `must-revalidate` cache headers
- `.github/workflows/export-web.yml` & `.github/workflows/export-android.yml` — Automated Web + Vercel and Android APK CI/CD
- `PROJECT_STATUS.md`, `SETUP_PLAN.md`, `docs/handover/HANDOVER_LOG_INDEX.md` — Project status, setup, and handover index

---

## 5. What Was Completed in Session 03 & Verification Evidence
- **`v1.0.1` Polish (`PR #6`):** Fixed first-click `GLOBAL TOP 10` timing in `game/scripts/leaderboard_client.gd` (`12s` timeout, automatic retry, queued fetch, instant cached display) and added `/favicon.ico` in `.github/workflows/export-web.yml` + `web/index.html`.
- **`v1.1` Gameplay Expansion (`PR #6`):** Added 6 persistent Achievements (`FIRST RESPONDER`, `SONIC CLEARANCE`, `RAZOR WEAVE`, `ALLEY HERO`, `CHOPPER ESCORT`, `NIGHT STALKER`) and Daily Dispatch Challenge mode (UTC-seeded `1600m` Rush Hour route with `+250 CR` daily bonus).
- **Browser Verification:** Verified `/` and `/play/` in Chrome with **0 console errors** and **0 404s**.
- **`v1.1.0` Multi-Platform Release (`PR #7`):** Tagged `v1.1.0` on `main` and published `neon-siren-rush-v1.1.0-android.apk`, `neon-siren-rush-v1.1.0-linux-x86_64.zip`, and `neon-siren-rush-v1.1.0-windows-x86_64.zip` on GitHub Releases.

---

## 6. Exact Starting Point for Session 04
1. Gather player feedback from `v1.1.0` (Web, Android, Desktop).
2. Plan `v1.2` gameplay features (e.g., new hazards, routes, or custom Android release keystore signing).

---

## 7. Ready-to-Use Startup Prompt
```text
Read docs/handover/HANDOVER_LOG_INDEX.md and docs/handover/2026-12-29_session-03_v1-1-0-release.md to onboard into Neon Siren Rush (v1.1.0 live). Confirm the current status and ask what v1.2 feature or improvement we should build next.
```

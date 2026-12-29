# Session 01 Handover — Neon Siren Rush (`v1.0.0` + Persistent Firestore Leaderboard)

**Date:** 2026-12-29  
**Branch:** `staging-antigravity` / `staging` / `main`  
**Status:** `LATEST ACTIVE HANDOVER`

---

## 1. Executive Onboarding Brief (Origin Logic & Philosophy)
**Neon Siren Rush** is a Godot 4.5.2 synthwave arcade ambulance racer (4-lane highway, Siren Burst shockwave, Night Vision shader, Rush Hour surges, Side-Alley Rescues, Medevac Chopper escort, Hospital Garage & Upgrades).

- **Core Philosophy:** Offline-first core gameplay with zero required API keys, anonymous instant play with local device saves, and an optional persistent Global Top 10 Leaderboard.
- **Target Platforms:** Web (HTML5/WebGL PWA on Vercel), Desktop (Linux & Windows via GitHub Releases), and Mobile (Android/iOS planned).
- **Zero-Secret Cloud Architecture:** Rather than embedding Firebase or GCP service-account JSON keys, the Vercel serverless endpoint (`api/leaderboard.js`) authenticates to Google Cloud Firestore using **Vercel OIDC → GCP Workload Identity Federation (WIF)**.

---

## 2. Non-Negotiable Operating Rules
1. **Git Branch Flow:** Work on `staging-antigravity`, push to `staging` (which triggers CI/CD), and promote `staging` → `main` via Pull Request. Never commit `.godot/`, `builds/`, `game-files/`, or `.env*` secrets.
2. **Godot 4.5.2 Web Compatibility:** Keep `renderer/rendering_method="gl_compatibility"` and `variant/thread_support=false` in `game/export_presets.cfg` so Web exports run without `SharedArrayBuffer` / COOP / COEP headers.
3. **Cache Policy:** Keep `Cache-Control: public, max-age=0, must-revalidate` in `vercel.json` for unhashed `.wasm` and `.pck` files.
4. **Workspace-Local Continuity:** Keep all handover logs and plans inside `docs/handover/` with workspace-relative paths only.

---

## 3. Locked Architectural Decisions (`D1`–`D7`)
| ID | Decision | Rationale |
| :--- | :--- | :--- |
| **D1** | Promote clean Godot project to `game/` and ignore `game-files/` | Keeps Git clean while preserving the original reference import locally. |
| **D2** | Extend `game/pillowfort/storage.gd` with Web `localStorage` (`nsr_store:`) and Desktop/Mobile `user://` fallbacks | Ensures saves persist outside the Pillowfort host bridge. |
| **D3** | Enable PWA (`progressive_web_app/enabled=true`) in `game/export_presets.cfg` | Allows players to install the Web build to their home screen/desktop. |
| **D4** | Host Web + `/api/leaderboard` on Vercel (`https://neon-siren-rush.vercel.app`) | Single-origin static + serverless hosting with zero CORS friction. |
| **D5** | Use dedicated Firebase project `neon-siren-rush-prod` (`82607649874`) with `(default)` Firestore in `nam5` | Free-tier Spark plan persistence isolated from other projects. |
| **D6** | Authenticate Vercel → Firestore via OIDC → GCP WIF (`vercel-pool` / `vercel-oidc` / `vercel-leaderboard@...`) | Zero raw JSON keys or long-lived secrets in Vercel or GitHub. |
| **D7** | Automate Web export & Vercel deploy via `.github/workflows/export-web.yml` on `staging` and `main` | Reproducible CI/CD builds with `VERCEL_TOKEN`, `VERCEL_ORG_ID`, and `VERCEL_PROJECT_ID`. |

---

## 4. Complete Workspace File Inventory
- `game/` — Main Godot 4.5.2 project (`project.godot`, `export_presets.cfg`, `scenes/`, `scripts/`, `shaders/`, `assets/`, `pillowfort/`)
- `game/scripts/leaderboard_client.gd` — Offline-safe `LeaderboardClient` autoload (`GET`/`POST` to `/api/leaderboard`)
- `game/scripts/game_state.gd` — Player progression, `player_callsign`, and auto-submit on route completion
- `game/scripts/overlay_ui.gd` — Title Screen, Hospital Garage, and `GLOBAL TOP 10` UI panel
- `api/leaderboard.js` — Vercel serverless function (Firestore via OIDC WIF, with Upstash/memory fallback)
- `vercel.json` — WASM MIME type and `must-revalidate` cache headers
- `.github/workflows/export-web.yml` — GitHub Actions Godot 4.5.2 Web export + Vercel deploy
- `.agents/PROJECT_BRIEF.md` & `.agents/rules/AGENTS.md` — Workspace brief and operating rules
- `PROJECT_STATUS.md` & `SETUP_PLAN.md` — Current status and setup documentation
- `docs/handover/HANDOVER_LOG_INDEX.md` — Master handover index

---

## 5. What Was Completed in Session 01 & Verification Evidence
- **Milestone 1:** Promoted `game/`, fixed cross-platform saves in `game/pillowfort/storage.gd`, initialized Git on `staging-antigravity`.
- **Milestone 2:** Installed Godot `4.5.2.stable`, created `game/export_presets.cfg`, verified local Web export (`builds/web/`), and added `.github/workflows/export-web.yml`.
- **Milestone 3A & 3C (Desktop):** Guarded Web bridge lookups, enabled PWA, exported Linux (`29 MB` zip) and Windows (`36 MB` zip) builds, and verified live gameplay on `https://neon-siren-rush.vercel.app`.
- **Milestone 3B & `v1.0.0` Release:** Created `madhuka-m-gamage/neon-rush-game`, configured GitHub Actions secrets, promoted `staging` → `main`, tagged `v1.0.0`, and published GitHub Release `v1.0.0` with Linux & Windows zips.
- **Milestone 3D (Persistent Leaderboard):** Created `neon-siren-rush-prod` + `(default)` Firestore (`nam5`), configured GCP WIF (`vercel-pool`/`vercel-oidc`), added 5 non-secret `GCP_*` env vars to Vercel, and verified live `GET` & `POST` returning `{"ok":true,"persistence":"firestore",...}`.

---

## 6. Exact Starting Point for Session 02
Pick any of these Phase 2 tracks:
1. **Android APK Release:** Configure Android export / GitHub Actions Android build and attach `.apk` to GitHub Releases.
2. **Firestore Security Rules & Analytics:** Author locked-down `firestore.rules` for `neon-siren-rush-prod` (via `firestore-rules-author`) and enable Vercel Web Analytics.
3. **v1.1 Gameplay & Web Polish:** Add cache-busted custom HTML shell, new routes/achievements, or a portfolio landing page.

---

## 7. Ready-to-Use Startup Prompt
```text
Read docs/handover/HANDOVER_LOG_INDEX.md and docs/handover/2026-12-29_session-01_launch-v1-firestore-leaderboard.md to onboard into Neon Siren Rush. Confirm the current status and ask which Phase 2 track (Android APK, Firestore Rules + Analytics, or v1.1 Gameplay Polish) we should start.
```

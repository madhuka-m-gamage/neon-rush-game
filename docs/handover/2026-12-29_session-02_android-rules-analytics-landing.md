# Session 02 Handover — Neon Siren Rush (Android APK, Firestore Rules, Analytics & Landing Page)

**Date:** 2026-12-29  
**Branch:** `staging-antigravity` / `staging` / `main`  
**Status:** `LATEST ACTIVE HANDOVER`

---

## 1. Executive Onboarding Brief (Origin Logic & Philosophy)
**Neon Siren Rush** is a Godot 4.5.2 synthwave arcade ambulance racer (4-lane highway, Siren Burst shockwave, Night Vision shader, Rush Hour surges, Side-Alley Rescues, Medevac Chopper escort, Hospital Garage & Upgrades).

- **Core Philosophy:** Offline-first core gameplay with zero required API keys, anonymous instant play with local device saves, and an optional persistent Global Top 10 Leaderboard.
- **Target Platforms:** Web (Landing Page at `/` + playable PWA at `/play/` on Vercel), Android (`.apk`), Linux (`x86_64`), and Windows (`x86_64`) on GitHub Releases.
- **Zero-Secret Cloud Architecture:** `api/leaderboard.js` authenticates to Google Cloud Firestore (`neon-siren-rush-prod`) via **Vercel OIDC → GCP Workload Identity Federation (WIF)** with default-deny `firestore.rules`.

---

## 2. Non-Negotiable Operating Rules
1. **Git Branch Flow:** Work on `staging-antigravity`, push to `staging` (triggers CI/CD), and promote `staging` → `main` via Pull Request. Never commit `.godot/`, `builds/`, `game-files/`, or `.env*` secrets.
2. **Godot 4.5.2 Web Compatibility:** Keep `renderer/rendering_method="gl_compatibility"`, `variant/thread_support=false`, and `export_path="../builds/web/play/index.html"` in `game/export_presets.cfg`.
3. **Cache Policy:** Keep `Cache-Control: public, max-age=0, must-revalidate` in `vercel.json` for unhashed `.wasm` and `.pck` files.
4. **Workspace-Local Continuity:** Keep all handover logs and plans inside `docs/handover/` with workspace-relative paths only.

---

## 3. Locked Architectural Decisions (`D1`–`D10`)
| ID | Decision | Rationale |
| :--- | :--- | :--- |
| **D1** | Promote clean Godot project to `game/` and ignore `game-files/` | Keeps Git clean while preserving the original reference import locally. |
| **D2** | Extend `game/pillowfort/storage.gd` with Web `localStorage` (`nsr_store:`) and Desktop/Mobile `user://` fallbacks | Ensures saves persist outside the Pillowfort host bridge. |
| **D3** | Enable PWA (`progressive_web_app/enabled=true`) in `game/export_presets.cfg` | Allows players to install the Web build to their home screen/desktop. |
| **D4** | Host Web + `/api/leaderboard` on Vercel (`https://neon-siren-rush.vercel.app`) | Single-origin static + serverless hosting with zero CORS friction. |
| **D5** | Use dedicated Firebase project `neon-siren-rush-prod` (`82607649874`) with `(default)` Firestore in `nam5` | Free-tier Spark plan persistence isolated from other projects. |
| **D6** | Authenticate Vercel → Firestore via OIDC → GCP WIF (`vercel-pool` / `vercel-oidc` / `vercel-leaderboard@...`) | Zero raw JSON keys or long-lived secrets in Vercel or GitHub. |
| **D7** | Automate Web export & Vercel deploy via `.github/workflows/export-web.yml` on `staging` and `main` | Reproducible CI/CD builds with `VERCEL_TOKEN`, `VERCEL_ORG_ID`, and `VERCEL_PROJECT_ID`. |
| **D8** | Automate signed Android APK export via `.github/workflows/export-android.yml` (`export/android/java_sdk_path` + `import_etc2_astc=true`) | Reproducible `arm64-v8a` / `armeabi-v7a` APK builds attached to GitHub Releases. |
| **D9** | Deploy default-deny `firestore.rules` (`allow read, write: if false;`) and enable Vercel Web Analytics (`/_vercel/insights/script.js`) | Blocks all direct client-side Firestore access while tracking web traffic cleanly. |
| **D10** | Serve branded synthwave landing page (`web/index.html`) at `/` and Godot Web PWA at `/play/` | Provides a portfolio/download hub with live Firestore Top 10 and clean `/play/` routing. |

---

## 4. Complete Workspace File Inventory
- `web/index.html` — Branded synthwave landing page, live Firestore Top 10 table, and `v1.0.0` download hub
- `game/` — Main Godot 4.5.2 project (`project.godot`, `export_presets.cfg`, `scenes/`, `scripts/`, `shaders/`, `assets/`, `pillowfort/`)
- `game/scripts/leaderboard_client.gd`, `game_state.gd`, `overlay_ui.gd` — Offline-safe leaderboard client, `player_callsign`, and `GLOBAL TOP 10` UI
- `api/leaderboard.js` — Vercel serverless function (Firestore via OIDC WIF, with Upstash/memory fallback)
- `firestore.rules`, `firebase.json`, `.firebaserc` — Default-deny Firestore security rules for `neon-siren-rush-prod`
- `vercel.json` — WASM MIME type and `must-revalidate` cache headers
- `.github/workflows/export-web.yml` & `.github/workflows/export-android.yml` — Automated Web + Vercel and Android APK CI/CD
- `docs/handover/HANDOVER_LOG_INDEX.md` — Master handover index

---

## 5. What Was Completed in Session 02 & Verification Evidence
- **Android APK Release (`PR #2`):** Added `.github/workflows/export-android.yml`, enabled `import_etc2_astc=true`, and attached `neon-siren-rush-v1.0.0-android.apk` (`59.5 MB`) to `v1.0.0` alongside Linux (`29.6 MB`) and Windows (`36.7 MB`).
- **Firestore Security Rules & Vercel Analytics (`PR #3`):** Deployed default-deny `firestore.rules` to `neon-siren-rush-prod`, enabled Vercel Web Analytics, and verified `/_vercel/insights/script.js` + `persistence: "firestore"` live.
- **Landing Page & `/play/` Route (`PR #4`):** Built `web/index.html` at `/`, routed Godot Web export to `/play/`, fixed `UITheme.COL_TEXT_DIM` in `overlay_ui.gd`, and verified both `/` and `/play/` (`GLOBAL TOP 10` modal) in the browser.

---

## 6. Exact Starting Point for Session 03
1. **Optional `v1.0.1` Polish:** Fix the minor first-click `GLOBAL TOP 10` timing quirk in `overlay_ui.gd` (auto-refresh while modal is open) and add `/favicon.ico` to `web/`.
2. **Optional `v1.1` Gameplay Expansion:** Add achievements, daily challenge mode, or new hazards/routes.

---

## 7. Ready-to-Use Startup Prompt
```text
Read docs/handover/HANDOVER_LOG_INDEX.md and docs/handover/2026-12-29_session-02_android-rules-analytics-landing.md to onboard into Neon Siren Rush. Confirm the current status and ask whether we should do v1.0.1 polish or v1.1 gameplay expansion next.
```

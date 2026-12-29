# Session 04 Handover — Neon Siren Rush (Android Portrait & Mobile UX Complete)

**Date:** 2026-12-29  
**Branch:** `staging-antigravity` / `staging` / `main`  
**Status:** `LATEST ACTIVE HANDOVER`

---

## 1. Executive Onboarding Brief (Origin Logic & Philosophy)
**Neon Siren Rush** is a Godot 4.5.2 synthwave arcade ambulance racer (4-lane highway, Siren Burst shockwave, Night Vision shader, Rush Hour surges, Side-Alley Rescues, Medevac Chopper escort, Hospital Garage & Upgrades, 6 Achievements, Daily Dispatch Challenge, and Global Top 10 Leaderboard).

- **Core Philosophy:** Offline-first core gameplay with zero required API keys, anonymous instant play with local device saves, and a persistent Global Top 10 Leaderboard.
- **Target Platforms:** Web (Landing Page at `/` + playable PWA at `/play/` on Vercel), Android (`.apk`), Linux (`x86_64`), and Windows (`x86_64`) on GitHub Releases (`v1.1.0`).
- **Zero-Secret Cloud Architecture:** `api/leaderboard.js` authenticates to Google Cloud Firestore (`neon-siren-rush-prod`) via **Vercel OIDC to GCP Workload Identity Federation (WIF)** with default-deny `firestore.rules`.

---

## 2. Non-Negotiable Operating Rules
1. **Git Branch Flow:** Work on `staging-antigravity`, push to `staging` (triggers CI/CD), and promote `staging` to `main` via Pull Request. Never commit `.godot/`, `builds/`, `game-files/`, or `.env*` secrets.
2. **Godot 4.5.2 Web Compatibility:** Keep `renderer/rendering_method="gl_compatibility"`, `variant/thread_support=false`, and `export_path="../builds/web/play/index.html"` in `game/export_presets.cfg`.
3. **Cache Policy:** Keep `Cache-Control: public, max-age=0, must-revalidate` in `vercel.json` for unhashed `.wasm` and `.pck` files.
4. **Workspace-Local Continuity:** Keep all handover logs and plans inside `docs/handover/` with workspace-relative paths only.

---

## 3. Locked Architectural Decisions (`D1`–`D12`)
See `docs/handover/2026-12-29_session-02_android-rules-analytics-landing.md` for `D1`–`D10` (all remain active and unchanged).

- **D11 (Android Portrait + Sensor Lock):** Android builds are locked to Portrait (`window/handheld/orientation=1`) with `sensors/enable_gravity=true`, `sensors/enable_accelerometer=true`, `permissions/vibrate=true`, and `720x1280` dynamic portrait scaling (`game/project.godot`, `game/export_presets.cfg`, `game/scripts/main.gd`).
- **D12 (Zero-Scroll 4-Tab Portrait Mobile Garage):** Portrait mobile splits the Hospital Garage into 4 zero-scroll tabs (`PARTS`, `PAINT`, `CREW`, `WARDS`) with `ScrollContainer.SCROLL_MODE_DISABLED` so no scrolling is needed on touch screens, while preserving the 3-tab side-by-side layout on Desktop and Web landscape (`game/scripts/overlay_ui.gd`).

---

## 4. Complete Workspace File Inventory
- `web/index.html` — Branded synthwave landing page, live Firestore Top 10 table, and `v1.1.0` download hub
- `game/` — Main Godot 4.5.2 project (`project.godot`, `export_presets.cfg`, `scenes/`, `scripts/`, `shaders/`, `assets/`, `pillowfort/`)
- `game/scripts/ui_theme.gd`, `hud.gd`, `ambulance_dashboard.gd`, `overlay_ui.gd` — Responsive portrait/landscape UI, safe-area insets, decoupled HUD toast banner, compact portrait dashboard, and 4-tab zero-scroll portrait Garage
- `game/scripts/leaderboard_client.gd`, `game_state.gd`, `main.gd` — Offline-safe leaderboard client (with retry/cache), 6 Achievements, Daily Dispatch Challenge, portrait camera framing, tilt steering, and haptics
- `api/leaderboard.js` — Vercel serverless function (Firestore via OIDC WIF, with Upstash/memory fallback)
- `firestore.rules`, `firebase.json`, `.firebaserc` — Default-deny Firestore security rules for `neon-siren-rush-prod`
- `vercel.json` — WASM MIME type and `must-revalidate` cache headers
- `.github/workflows/export-web.yml` & `.github/workflows/export-android.yml` — Automated Web + Vercel and Android APK CI/CD
- `PROJECT_STATUS.md`, `SETUP_PLAN.md`, `docs/handover/HANDOVER_LOG_INDEX.md` — Project status, setup, and handover index

---

## 5. What Was Completed in Session 04 & Verification Evidence
- **Android Portrait, Tilt & Haptics (`PR #9`, `PR #10`, `PR #11`):**
  - Locked Android to Portrait (`window/handheld/orientation=1`), enabled gravity & accelerometer sensors for tilt steering, added vibration permission & haptics, and configured app icon (`res://assets/sprites/ambulance.png`).
  - Added `UITheme.get_safe_insets(vp_size)` in `game/scripts/ui_theme.gd`, dynamic `720x1280` portrait scaling and camera framing in `game/scripts/main.gd`, and compact portrait dashboard in `game/scripts/ambulance_dashboard.gd`.
- **HUD Banner & Portrait Garage Fixes (`PR #12`, `PR #13`, `PR #14`):**
  - Decoupled `_banner_label` from HUD side columns and enabled `clip_contents = true` in `game/scripts/hud.gd` so toast banners never shift HUD elements.
  - Replaced Hospital Garage horizontal overflow and impractical mobile scrolling with a zero-scroll 4-tab portrait layout (`PARTS`, `PAINT`, `CREW`, `WARDS`) in `game/scripts/overlay_ui.gd`.
- **Device Verification:** Exported local debug APKs (`v1.1.1` through `v1.1.6`) with Godot `4.5.2.stable` and verified on connected Samsung Galaxy M21 (`R58N814C66N`, `com.neonsirenrush.game`).

---

## 6. Exact Starting Point for Session 05
1. Tag a `v1.1.1` or `v1.2.0` GitHub Release so `.github/workflows/export-android.yml` publishes the updated Android portrait APK.
2. Gather additional playtest feedback and plan `v1.2` gameplay features or custom Android release keystore signing.

---

## 7. Ready-to-Use Startup Prompt
```text
Read docs/handover/HANDOVER_LOG_INDEX.md and docs/handover/2026-12-29_session-04_android-portrait-mobile-ux.md to onboard into Neon Siren Rush. Confirm the current status and ask whether to tag a new GitHub release for the Android portrait fixes or start v1.2 features.
```

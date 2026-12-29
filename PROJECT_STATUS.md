# Neon Siren Rush (`neon-rush-game`)

## Purpose
**Neon Siren Rush** is a Godot 4.5.2 synthwave arcade ambulance game targeting Web (HTML5/WebGL PWA), Android (APK), Linux, and Windows builds for public players with anonymous instant play, local device saves, and a persistent Global Top 10 Leaderboard.

## Built (`v1.1.0` Live)
- **Playable Web App & Landing Page:** `https://neon-siren-rush.vercel.app/`
  - Branded synthwave landing page, live Firestore Top 10 table, and `v1.1.0` download hub at `/`.
  - Playable Godot 4.5.2 Web PWA at `/play/` (zero console errors, `/favicon.ico` included, Vercel Web Analytics enabled).
- **Gameplay & Persistence:**
  - Cross-platform save persistence in `game/pillowfort/storage.gd` (Pillowfort bridge + Web `localStorage` + Desktop/Mobile `user://`).
  - 6 persistent Achievements with credit rewards (`game/scripts/game_state.gd`, `overlay_ui.gd`).
  - Daily Dispatch Challenge mode (deterministic UTC-seeded 1600m Rush Hour route with `+250 CR` daily bonus).
- **Persistent Global Leaderboard & Security:**
  - `api/leaderboard.js` backed by Firebase Firestore (`neon-siren-rush-prod`, `nam5`) via zero-secret Vercel OIDC → GCP Workload Identity Federation (`roles/datastore.user`).
  - Default-deny `firestore.rules` deployed to `neon-siren-rush-prod`.
- **Multi-Platform Releases (`v1.1.0`):**
  - `https://github.com/madhuka-m-gamage/neon-rush-game/releases/tag/v1.1.0`
  - Attached binaries: `neon-siren-rush-v1.1.0-android.apk`, `neon-siren-rush-v1.1.0-linux-x86_64.zip`, `neon-siren-rush-v1.1.0-windows-x86_64.zip`.
- **CI/CD:** Automated Web + Vercel deploy (`.github/workflows/export-web.yml`) and Android APK export (`.github/workflows/export-android.yml`).

## Next
- Playtest on browser & Android, gather player feedback, and plan `v1.2` features as needed.

## How to Run
- Open `game/project.godot` in Godot 4.5.2 (GL Compatibility renderer) and press **F5**, or run:
  ```bash
  godot --path game
  ```

## Environment Variables
- None required for offline core gameplay (see `.env.example` for optional `GCP_*` WIF variables).

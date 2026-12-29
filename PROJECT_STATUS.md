# Neon Siren Rush (`neon-rush-game`)

## Purpose
**Neon Siren Rush** is a Godot 4.5.2 synthwave arcade ambulance game targeting Web (HTML5/WebGL PWA), Android (APK), Linux, and Windows builds for public players with anonymous instant play, local device saves, and a persistent Global Top 10 Leaderboard.

## Built (`v1.2.0` "Simple Rush" staged on `staging`; `v1.1.0` live on `main`)
- **Playable Web App & Landing Page:** `https://neon-siren-rush.vercel.app/`
  - Updated `web/index.html` for `v1.2.0` with unified cyan/magenta/amber palette, rewritten features/controls, and reduced-motion-safe scroll-driven CSS entrance animation.
  - Playable Godot 4.5.2 Web PWA at `/play/`.
- **Simplified Core Gameplay (`PR #16`–`PR #19`):**
  - Core loop focused on 4-lane highway dodging, roadwork barriers, automatic Rush Hour surges, and Siren Burst shockwaves.
  - Removed Night Vision, Medevac Chopper, health crates, Side-Alley Rescues, oil slicks, construction cones, Hospital Wards, and Rush Hour mode toggle.
  - Save migration v1→v2 (`saveVersion: 2`) with one-time Ward credit refund and tilt reset to `false`; 6 persistent Achievements and deterministic Daily Dispatch (`+250 CR`).
  - Lane-snap tap steering (left/right half) and non-echo keyboard controls, dedicated Siren button (`≥128×128px`), tilt steering opt-in.
  - Minimal portrait HUD, one-big-PLAY Title menu with Settings, trimmed Pause/Results, 3-tab zero-scroll instant-buy Garage (`UPGRADES`, `STYLE`, `CREW`), and 3 one-time first-run hints.
  - Clean 3-colour synthwave palette (`COL_CYAN`, `COL_MAGENTA`, `COL_AMBER`), particle cap 60, WCAG 2.3.1-safe strobe timing, and calibrated screen shake.
- **Persistent Global Leaderboard & Security:**
  - `api/leaderboard.js` backed by Firebase Firestore (`neon-siren-rush-prod`, `nam5`) via zero-secret Vercel OIDC → GCP Workload Identity Federation (`roles/datastore.user`).
  - Default-deny `firestore.rules` deployed to `neon-siren-rush-prod`.

## Next
- Owner approval to open/merge `staging` → `main` PR and tag `v1.2.0` release.
- Optional device screenshot verification on Samsung Galaxy M21 (`R58N814C66N`) and browser check on `web/index.html`.

## How to Run
- Open `game/project.godot` in Godot 4.5.2 (GL Compatibility renderer) and press **F5**, or run:
  ```bash
  godot --path game
  ```
- Run headless self-check tests:
  ```bash
  godot --headless --path game -s res://tests/self_check.gd
  ```

## Environment Variables
- None required for offline core gameplay (see `.env.example` for optional `GCP_*` WIF variables).

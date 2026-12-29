# Neon Siren Rush (`neon-rush-game`)

## Purpose
**Neon Siren Rush** is a Godot 4.5.2 synthwave arcade ambulance game targeting Web (HTML5/WebGL), Mobile (Android/iOS), and Desktop builds for public players with anonymous instant play and local device saves.

## Built
- Clean Godot 4.5.2 project promoted to `game/` (with `.godot/` cache excluded).
- Cross-platform save persistence in `game/pillowfort/storage.gd`:
  - Pillowfort host bridge (`window.pillowfortGodotBridge`) when embedded.
  - Standalone Web `localStorage` (`nsr_store:` prefix) when running in browsers.
  - Desktop & Mobile `user://neon_siren_rush_storage.json` via `FileAccess`.
- Godot 4.5.2-stable binary and export templates installed in user space.
- Cross-platform `game/export_presets.cfg` (Web without threads for Vercel/GitHub Pages/itch.io compatibility, Linux, Windows Desktop, Android).
- Verified headless Web (HTML5/WebGL) release export to `builds/web/`.
- GitHub Actions Web export workflow in `.github/workflows/export-web.yml`.
- Vercel static Web hosting (`vercel.json`) deployed to `https://neon-siren-rush.vercel.app` (landing page & download hub at `/`, playable Godot Web PWA at `/play/`).
- Verified Linux (`builds/linux/neon-siren-rush.x86_64`) and Windows (`builds/windows/neon-siren-rush.exe`) desktop release exports.
- Global Online Leaderboard (`api/leaderboard.js`, `LeaderboardClient`, `GLOBAL TOP 10` UI panel) backed by Firebase Firestore (`neon-siren-rush-prod`) via zero-secret Vercel OIDC → GCP WIF.
- CI/CD auto-deploy workflow (`.github/workflows/export-web.yml`) and `SETUP_PLAN.md` ready for GitHub repo linking.
- Workspace `.agents/` configuration (`PROJECT_BRIEF.md`, `AGENTS.md`, `skills.json`, `plugins.json`).
- Git repository initialized on `staging-antigravity` with Godot-aware `.gitignore`.

## Next
- Playtest the Web build (`builds/web/index.html`) locally in Chrome.
- Set up Vercel / itch.io deployment for the Web build.
- Polish gameplay, audio, or mobile touch/tilt controls as needed.

## How to Run
- Open `game/project.godot` in Godot 4.5.2 (GL Compatibility renderer) and press **F5**, or run:
  ```bash
  godot --path game
  ```

## Environment Variables
- None required for offline core gameplay (see `.env.example`).

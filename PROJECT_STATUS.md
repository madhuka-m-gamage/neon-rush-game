# Neon Siren Rush (`neon-rush-game`)

## Purpose
**Neon Siren Rush** is a Godot 4.5.2 synthwave arcade ambulance game targeting Web (HTML5/WebGL), Mobile (Android/iOS), and Desktop builds for public players with anonymous instant play and local device saves.

## Built
- Clean Godot 4.5.2 project promoted to `game/` (with `.godot/` cache excluded).
- Cross-platform save persistence in `game/pillowfort/storage.gd`:
  - Pillowfort host bridge (`window.pillowfortGodotBridge`) when embedded.
  - Standalone Web `localStorage` (`nsr_store:` prefix) when running in browsers.
  - Desktop & Mobile `user://neon_siren_rush_storage.json` via `FileAccess`.
- Workspace `.agents/` configuration (`PROJECT_BRIEF.md`, `AGENTS.md`, `skills.json`, `plugins.json`).
- Git repository initialized on `staging-antigravity` with Godot-aware `.gitignore`.

## Next
- Install Godot 4.5.2 locally (or configure GitHub Actions export).
- Add `game/export_presets.cfg` for Web (HTML5/WebGL), Desktop, and Mobile.
- Playtest Web build locally and set up Vercel / itch.io deployment.

## How to Run
- Open `game/project.godot` in Godot 4.5.2 (GL Compatibility renderer) and press **F5**, or run:
  ```bash
  godot --path game
  ```

## Environment Variables
- None required for offline core gameplay (see `.env.example`).

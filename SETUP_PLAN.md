# Neon Siren Rush — Setup & CI/CD Plan

## What Is Already Complete
- **Milestone 1:** Clean Godot 4.5.2 project in `game/`, cross-platform save persistence (`PillowfortStorage` + Web `localStorage` + Desktop/Mobile `user://`), Git initialized on `staging-antigravity`.
- **Milestone 2:** Godot 4.5.2-stable + export templates installed locally, cross-platform `game/export_presets.cfg`, GitHub Actions workflow in `.github/workflows/export-web.yml`.
- **Milestone 3A:** Web bridge guards, PWA (`index.manifest.json` + `index.service.worker.js`), live at `https://neon-siren-rush.vercel.app`.
- **Milestone 3C (Desktop):** Linux (`builds/linux/neon-siren-rush.x86_64`) and Windows (`builds/windows/neon-siren-rush.exe`) release exports verified.
- **Milestone 3D:** Global Online Leaderboard serverless API (`api/leaderboard.js`), offline-safe `LeaderboardClient` autoload, and `GLOBAL TOP 10` UI panel.

## Owner Next Steps (GitHub Repo & Optional Secrets)
1. **Create & Link GitHub Repo** (`madhuka-m-gamage/neon-rush-game`, public):
   ```bash
   git remote add origin https://github.com/madhuka-m-gamage/neon-rush-game.git
   git push -u origin staging-antigravity
   ```
2. **Optional GitHub Actions Auto-Deploy Secret:**
   - Add `VERCEL_TOKEN` in GitHub Repo Settings → Secrets and variables → Actions so `.github/workflows/export-web.yml` automatically deploys `builds/web/` on push to `staging` / `main`.
3. **Optional Persistent Leaderboard Storage (Upstash / Vercel KV):**
   - Connect an Upstash Redis / Vercel KV store in Vercel Project Settings (`KV_REST_API_URL`, `KV_REST_API_TOKEN`) so leaderboard scores persist across serverless cold starts.

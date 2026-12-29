# Neon Siren Rush — Setup & CI/CD Plan (Complete)

## Completed Setup
- **GitHub Repository & Branch Flow:** `https://github.com/madhuka-m-gamage/neon-rush-game` (`staging-antigravity` → `staging` → `main` via PR).
- **GitHub Actions CI/CD:**
  - `.github/workflows/export-web.yml` — Exports Godot 4.5.2 Web PWA to `/play/`, packages `web/index.html`, `favicon.ico`, `vercel.json`, `api/`, and deploys to Vercel (`VERCEL_TOKEN`, `VERCEL_ORG_ID`, `VERCEL_PROJECT_ID`).
  - `.github/workflows/export-android.yml` — Exports signed `v1.1.0` Android APK and attaches it to GitHub Releases.
- **Persistent Leaderboard Storage (Firebase Firestore via Vercel OIDC → GCP WIF):**
  - Firebase project `neon-siren-rush-prod` (`82607649874`) with `(default)` Firestore in `nam5`.
  - GCP WIF (`vercel-pool` / `vercel-oidc`) + `vercel-leaderboard@neon-siren-rush-prod.iam.gserviceaccount.com` (`roles/datastore.user`, zero raw JSON keys).
  - Default-deny `firestore.rules` deployed via `firebase.json` / `.firebaserc`.
- **Release `v1.1.0`:** Published on GitHub Releases with Android APK, Linux, and Windows bundles.

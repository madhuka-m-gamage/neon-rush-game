# Project Brief (Init Workspace v4 Beta)

- **Captured At (UTC)**: `2026-12-29T09:17:31.841160+00:00`
- **Archetype**: `internal-business-ops` (Internal Business Ops, Role-Based Agents & Local Maintenance)
- **Selected Stacks**: `local-coding-maintenance`

## Stage 1: Brain-Dump Summary

Cross-platform Godot 4.5 arcade game release (Neon Siren Rush) targeting Web, Mobile, and Desktop for public players with anonymous local saves and automated CI/CD web deployment.

## Stage 2: Atomic Discovery Brief

- **Core Goal**: Polish, expand, and ship the existing Godot 4.5 game (Neon Siren Rush) into a complete playable release
- **Desired Output**: Cross-platform release: Web (HTML5/WebGL) + Mobile (Android/iOS) + Desktop builds
- **Users**: Public players (open release on web, itch.io, app stores, or portfolio)
- **User Usage Scope**: Anonymous instant play with local device saves (no login/accounts needed; optional online leaderboard later)
- **Constraints & Integrations**: Stay on Godot 4.5 (GDScript + GL Compatibility renderer); host Web build on Vercel or GitHub Pages / itch.io with automated GitHub CI/CD export pipeline; offline-first core gameplay with zero external API keys required; optional analytics, crash reporting, or lightweight backend (Firebase/Vercel) later

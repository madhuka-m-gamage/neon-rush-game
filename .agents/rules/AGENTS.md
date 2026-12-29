# Workspace Agent Rules — Internal Business Ops, Role-Based Agents & Local Maintenance

<!-- @agent-meta -->
- **Archetype**: `internal-business-ops`
- **Active Stack Modules**: `local-coding-maintenance`
- **Estimated Context Budget**: `~1400 tokens`

## Project-Specific Operating Constraints

1. Treat local files in inputs/ and kb/ as authoritative context; cite exact file paths and never fabricate internal facts.
2. Keep internal business inputs, logs, and outputs strictly local unless the user explicitly asks to export or publish.
3. Reproduce and isolate root causes before modifying business logic; run tests before claiming a fix.
4. Scan diffs for hardcoded secrets or unsafe input handling before committing.

## Workspace Directory Topology

- **Main Project Directory (Primary Implementation & `.agents/` Target)**: `/home/madhuka/2026-11-30-onewerd/Projects/neon-rush-game`
- **Sub / Historical Reference Directories (Prior work or external AI platform sessions)**:
  - `/home/madhuka/2026-11-30-onewerd/Projects/neon-rush-game/game-files/neon-siren-rush-03832a94-f193-4dad-a8bd-b4ba649b8725`
- Treat sub-directories as reference/continuity context; place new implementations and `.agents/` updates inside the Main Project Directory unless explicitly instructed otherwise.

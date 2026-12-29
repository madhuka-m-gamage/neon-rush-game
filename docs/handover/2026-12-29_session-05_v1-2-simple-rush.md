# Session 05 Handover — Neon Siren Rush (v1.2.0 "Simple Rush")

**Date:** 2026-12-29  
**Branch:** `staging` (PRs #16–#21 merged; awaiting owner approval for `staging` → `main` and `v1.2.0` tag)  
**Status:** `LATEST ACTIVE HANDOVER`

---

## 1. Executive Summary
Completed the **v1.2.0 "Simple Rush"** simplification and visual pass across 5 phased PRs into `staging`:
- **Phase A (`PR #16`):** Save migration v1→v2 with one-time Ward credit refund and tilt reset, 6 simplified achievements, deleted Night Vision, Medevac Chopper, health crates, Side-Alley Rescues, oil slick, construction cones, Rush Hour toggle, and unused SFX; added `game/tests/self_check.gd` and `exclude_filter="tests/*"`.
- **Phase B (`PR #17`):** `class_name Ambulance` with `LANE_CENTERS`, `step_lane()`, `shift_lane()`, tap left/right half lane-snap steering, non-echo keyboard lane-snap, button-only siren, tilt opt-in (default `false`).
- **Phase C (`PR #18`):** Minimal portrait HUD (deleted `ambulance_dashboard.gd`), simplified Title/Settings/Pause/Results, 3-tab zero-scroll instant-buy Garage (`UPGRADES`, `STYLE`, `CREW`), and 3 one-time first-run hints (`hintsSeen`).
- **Phase D (`PR #19`):** Clean 3-colour synthwave palette (`COL_CYAN`, `COL_MAGENTA`, `COL_AMBER`; removed `COL_GREEN`/`COL_RED`), unified panel style (radius 14, border 2, pad 20/16), particle cap 60 & halved spawns, lightbar strobe slowed to `delta * 9.0` (<3 flashes/sec), screen shake scaled by 0.6.
- **Phase E (`PR #20`):** Refreshed `web/index.html` with 3-colour palette, v1.2.0 copy/links, and reduced-motion-safe scroll-driven CSS entrance animation.

---

## 2. Locked Architectural Decisions (`D13`–`D15`)
All prior decisions `D1`–`D12` remain active except where superseded below.

- **D13 (Core Loop Cuts & v1→v2 Save Migration):** Night Vision, Medevac Chopper, health crates, Side-Alley Rescues, oil slick, cones, Hospital Wards, and Rush Hour toggle removed. v1 saves migrate once (`saveVersion: 2`), refunding `LEGACY_WARD_COSTS` credits and resetting `tiltSteerEnabled` to `false`.
- **D14 (Lane-Snap Touch & Button-Only Siren):** Default mobile input is tap left/right half of screen to snap between 4 lanes (`Ambulance.step_lane`), arrow/A/D keys match, Siren fires only via dedicated button or Space, and tilt steering is opt-in via Settings.
- **D15 (3-Colour Synthwave Palette):** UI and gameplay accents are restricted to `COL_CYAN`, `COL_MAGENTA`, and `COL_AMBER` (enforced by `test_palette_only` in `game/tests/self_check.gd`), with WCAG 2.3.1-safe strobe timing (<3 flashes/sec).

---

## 3. Verification
- `godot --headless --path game -s res://tests/self_check.gd` → `SELF_CHECK OK`, exit 0 (covers `test_refund_once`, `test_new_achievements`, `test_daily_route_stable`, `test_hints_flag_roundtrip`, `test_no_removed_refs`, `test_palette_only`, `test_step_lane_bounds`).
- `godot --headless --path game --quit` → exit 0, zero script/parse errors.

---

## 4. Exact Starting Point for Next Session
1. Owner approves and merges `staging` → `main` PR.
2. Owner approves tagging `v1.2.0` to trigger GitHub Releases build (Android APK, Linux, Windows).
3. Optional follow-up: install debug APK on Samsung Galaxy M21 (`R58N814C66N`) for live playtest screenshots and run a quick browser visual check on `web/index.html`.

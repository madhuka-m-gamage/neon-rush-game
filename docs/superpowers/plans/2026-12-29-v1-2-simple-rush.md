# Neon Siren Rush v1.2.0 "Simple Rush": Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the game simpler to play on Android portrait: one core loop (change lane, dodge, siren, reach the hospital), fewer systems, a minimal HUD, short menus and a cleaner synthwave look.

**Architecture:** This is mostly deletion. Five systems come out and the HUD dashboard goes. Steering for touch and keyboard changes from free sideways movement to snapping between the 4 existing lanes. The Garage buys on one tap. The colour palette drops to cyan, magenta and amber. Everything stays in the existing GDScript files and the code-built UI (`overlay_ui.gd`, `hud.gd`). No new dependencies.

**Tech Stack:** Godot 4.5.2 (GDScript, GL Compatibility), plain HTML/CSS landing page, Vercel, GitHub Actions.

**Spec:** the decisions below, agreed in the planning interview (2026-12-29). On execution this plan is copied to `docs/superpowers/plans/2026-12-29-v1-2-simple-rush.md`.

**Background read:** [session-04 handover](file:///home/madhuka/2026-11-30-onewerd/Projects/neon-rush-game/docs/handover/2026-12-29_session-04_android-portrait-mobile-ux.md), [PROJECT_STATUS.md](file:///home/madhuka/2026-11-30-onewerd/Projects/neon-rush-game/PROJECT_STATUS.md). The live game is v1.1.0, and Android portrait fixes are merged but not released.

---

## Agreed decisions (the spec)

| # | Area | Decision |
|---|------|----------|
| S1 | Target | Android portrait first. Web and desktop must keep working. |
| S2 | Cut | **Night Vision** removed completely: shader, overlay, `N` key, buttons, NIGHT STALKER achievement. |
| S3 | Cut | **Rush Hour** setting removed. Rush Hour still runs automatically. |
| S4 | Cut | **Medevac Chopper** and health crates removed. |
| S5 | Cut | **Side-Alley Rescues** removed. |
| S6 | Cut | Oil slick and cones removed. Traffic cars and the roadwork barrier stay. |
| S7 | Garage | One tap buys. CLEAR/CONFIRM cart removed. **Hospital Wards removed.** Lightbars merged into Paint as one **STYLE** tab. Upgrades (Engine, Steering, Siren) and Crew stay. |
| S8 | Title | One big **PLAY** button. **GARAGE** and **DAILY** below it. Small icon buttons for Top 10, Achievements and Settings (audio, tilt, sensitivity). |
| S9 | HUD | Big countdown timer and a thin distance bar at the top, one big siren thumb button with its charge shown, and a pause icon. Cockpit dashboard and status badges removed. |
| S10 | Controls | Tap the left or right half of the screen to move one lane; the ambulance glides there. Arrow keys and A/D do the same. The siren fires only from its button or Space; tapping elsewhere no longer fires it. Tilt is an opt-in setting (keeps analog steering). |
| S11 | Look | Clean synthwave: cyan, magenta and amber only, fewer glows and particles, bigger text, one rounded panel style. |
| S12 | Onboarding | 3 short hints during the first run (lanes, siren, beat the timer), shown once and saved. |
| S13 | Saves | Same save key. Credits spent on Wards are refunded. Achievements already earned for removed features are kept but hidden. 3 new simple achievements keep the count at 6. |
| S14 | Landing | Light touch: same palette, feature list rewritten for v1.2, CSS entrance animation that respects reduced motion. No libraries. |
| S15 | Delivery | v1.2.0 shipped as phased PRs to `staging`, each checked on the Galaxy M21, tag at the end. |

## User Review Required

> [!IMPORTANT]
> **Main is live.** Under your git rules, merging `staging` into `main` and tagging `v1.2.0` both need your approval. I will stop and ask before each one.

> [!WARNING]
> **Existing players lose content.** Players who bought Wards get their credits back, but the ward perks are gone: score multiplier, extra timer and bonus siren charges. Prestige paints they already own stay; players who don't own one can no longer get it. Existing saves also switch to tap steering (tilt off) once, because tilt being on was the old default rather than their choice. They can turn it back on in Settings.

## Open Questions

> [!NOTE]
> Choices I made for you. Say if you want any changed:
> 1. **New achievements:** `REGULAR RESPONDER` (5 deliveries in total, 120 CR), `CLEAN RUN` (deliver without any impact, shielded hits count as impacts, 150 CR), `DAILY DUTY` (finish a Daily Dispatch, 100 CR).
> 2. **Route timing stays the same** (`34s + 5s per level`), even though crates and alleys no longer add time. If level 1 is too hard on the M21, I will lower the time drain in Task 2 and report the numbers.
> 3. **Lightbar strobe is capped at 3 flashes a second**, the WCAG 2.3.1 seizure limit. The classic strobe may flash faster today.
> 4. **Screen shake is reduced by about 40%.** No new setting.
> 5. **The pause menu drops the GARAGE button:** RESUME, RETRY, then audio and tilt settings, then QUIT TO TITLE.

## New player loop

```mermaid
flowchart LR
  T["Title: PLAY / GARAGE / DAILY"] --> R["Run: change lane, dodge, siren"]
  R --> E{"Reached hospital?"}
  E -->|yes| W["Results: credits + NEXT ROUTE"]
  E -->|"timer ran out"| L["Results: RETRY"]
  W --> G["Garage (optional): tap to buy"]
  L --> R
  W --> R
  G --> R
```

## Global Constraints

- Godot `4.5.2`, `renderer/rendering_method="gl_compatibility"`, `variant/thread_support=false`. Keep `export_path="../builds/web/play/index.html"`.
- Keep `SAVE_KEY := "neon_siren_rush_save_v1"`. Add `"saveVersion": 2` to the save.
- Palette: `COL_CYAN`, `COL_MAGENTA`, `COL_AMBER`, plus the text and background colours. `COL_GREEN` and `COL_RED` must not appear in `game/scripts/`.
- Minimum UI font size on portrait touch screens: **18 px**. Siren button at least **120×120 px** at the 720×1280 base size.
- Nothing may flash more than 3 times per second (WCAG 2.3.1).
- No new dependencies. Don't touch `api/`, `firestore.rules` or the leaderboard protocol.
- Git: each PR gets a worktree cut from `origin/staging` on branch `antigravity/v1-2-<phase>`, and the PR goes into `staging`. Never push to `main` or `staging`, and never force-push. Use Conventional Commits.
- Exclude `tests/*` from every export preset (`exclude_filter="tests/*"`).

## Review Focus

1. **Old save with wards, crew and removed achievements** → loads, refund applied once, never twice after reload. *(Task 1 test `test_refund_once`.)*
2. **Tapping the siren, pause or HUD buttons** → must not also change lane. *(Task 3 manual check plus `test_gui_tap_not_steer` in the checklist. GUI controls must use `mouse_filter = STOP` so the tap never reaches `_unhandled_input`.)*
3. **Tapping repeatedly at the edge lane** → stays in lane 0 or 3, no jitter, no error. *(Task 3 `test_step_lane_bounds`.)*
4. **Tilt on but no sensor (web on desktop, or sensor denied)** → falls back to tap-lane steering. *(Task 3 manual check on desktop web.)*
5. **Daily Dispatch after the cuts** → still deterministic and still pays the +250 CR bonus. *(Task 2 `test_daily_route_stable`.)*

---

## File map

| File | Change |
|------|--------|
| `game/scripts/game_state.gd` | Remove wards, NVG and rush toggle. Split out `_apply_save()` for the migration. New achievements. Add `hints_seen`. Default tilt off. |
| `game/scripts/main.gd` | Remove medevac, rescue, NVG, oil and cones code. Add lane input and first-run hints. Track impacts. |
| `game/scenes/main.tscn` | Remove the `NightVisionOverlay` node. |
| `game/scripts/ambulance.gd` | Lane target and `step_lane()`. Remove oil-slip and cone code. Cap strobe frequency. |
| `game/scripts/hud.gd` | Rebuilt as the minimal HUD. |
| `game/scripts/overlay_ui.gd` | New title layout, Settings panel, 3-tab instant-buy Garage, trimmed pause menu. |
| `game/scripts/ui_theme.gd` | 3-colour palette and one panel style. |
| `game/scripts/neon_effects.gd`, `road_renderer.gd` | Fewer particles and glow passes. |
| `game/scripts/audio_manager.gd`, `traffic_car.gd`, `roadwork_hazard.gd` | Remove references to the removed systems. |
| `game/tests/self_check.gd` | **NEW.** Headless assert-based checks. |
| **DELETE** | `scripts/` and `scenes/` for `medevac_chopper`, `health_crate`, `rescue_alley`, `oil_slick`, `construction_cones`. `scripts/night_vision_overlay.gd`, `shaders/night_vision.gdshader`, `scripts/ambulance_dashboard.gd`, and any SFX only they used (`sfx_nvg_*`, `sfx_chopper_pulse`, `sfx_oil_slip`). |
| `web/index.html` | Palette, feature and controls text, v1.2.0 links, entrance CSS. |
| `game/export_presets.cfg` | Version 1.2.0, test exclude filter. |
| `PROJECT_STATUS.md`, `docs/handover/` | Session-05 handover and status. |

**Test command used throughout:**

```bash
godot --headless --path game -s res://tests/self_check.gd   # prints "SELF_CHECK OK", exit 0
godot --headless --path game --quit 2>&1 | grep -E "ERROR|SCRIPT ERROR" && exit 1 || echo PARSE_OK
```

---

## Phase A: Cuts (PR 1 `antigravity/v1-2-cuts`)

### Task 1: Save migration, ward removal, new achievements

**Files:** Modify `game/scripts/game_state.gd`. Create `game/tests/self_check.gd`. Modify `game/export_presets.cfg` (`exclude_filter="tests/*"` in all 4 presets).

**Interfaces (Produces):**
- `func _apply_save(raw: Dictionary) -> bool`: fills the state from `raw` and returns `true` when a migration changed something and the save must be written. `_load_save()` fetches the save, calls this, then calls `save_now()` if it returned `true`.
- `const LEGACY_WARD_COSTS := {"triage_express":350,"cyber_cardiology":650,"neuro_trauma":1000,"cryo_stasis":1450,"apex_trauma":2000}`
- `const HIDDEN_ACHIEVEMENTS := ["alley_hero","medevac_ace","night_stalker"]`
- `func evaluate_run_achievements(victory: bool, siren_clears: int, near_misses: int, impacts: int, is_daily: bool) -> Array[String]`
- `func get_visible_achievement_count() -> int`: unlocked achievements that are in `ACHIEVEMENTS`, out of 6.
- `var hints_seen: bool = false` (saved as `"hintsSeen"`).
- `func get_total_payout_multiplier() -> float` keeps its name and now returns `get_credit_multiplier()`.
- Removed: everything named `*ward*`, `HOSPITAL_WARDS`, `commit_garage_purchases`, `toggle_night_vision`, `set_night_vision`, `night_vision_changed`, `toggle_rush_hour_mode`, `rush_hour_mode_enabled`, `get_prestige_timer_buffer`, `get_starting_bonus_siren_charges`, `_sync_prestige_paints`. Prestige paints stay in `PAINT_JOBS` without the `prestige_ward` key. `func is_paint_purchasable(pid) -> bool` returns false for prestige paints the player doesn't own.

- [ ] **Step 1: Write the failing tests** in `game/tests/self_check.gd` (`extends SceneTree`, run in `_initialize()` after `await process_frame`, use `GameState` from `root`, `assert()` plus a fail counter, then `quit(fails)`):

```gdscript
func test_refund_once(gs) -> void:
	var raw := {"credits": 100, "unlockedWards": ["triage_express","cyber_cardiology"],
		"unlockedAchievements": ["alley_hero","first_delivery"], "tiltSteerEnabled": true}
	assert(gs._apply_save(raw) == true)
	assert(gs.credits == 1100)                       # 100 + 350 + 650
	assert(gs.tilt_steer_enabled == false)           # S13: one-time reset
	assert(gs.get_visible_achievement_count() == 1)  # alley_hero hidden
	var resaved: Dictionary = gs._serialize()
	assert(resaved["saveVersion"] == 2 and not resaved.has("unlockedWards"))
	assert(gs._apply_save(resaved) == false)
	assert(gs.credits == 1100)                       # no double refund

func test_new_achievements(gs) -> void:
	gs.total_deliveries = 4
	var got: Array[String] = gs.evaluate_run_achievements(true, 0, 0, 0, true)
	assert(got.has("clean_run") and got.has("daily_duty"))
```

Each test resets state with `gs._apply_save({})` first. Tests must **never** call `save_now()`, because that would overwrite the real local save on this machine.

- [ ] **Step 2: Run the tests and confirm they fail.** `godot --headless --path game -s res://tests/self_check.gd` → fails because `_apply_save` doesn't exist.
- [ ] **Step 3: Implement** the interfaces above. Refund rule: if `int(raw.get("saveVersion", 1)) < 2`, add `LEGACY_WARD_COSTS[id]` for each known id in `raw.unlockedWards` and set `tilt_steer_enabled = false`. New `ACHIEVEMENTS` order: `first_delivery`, `siren_master`, `close_shave`, `regular_responder` (`total_deliveries >= 5` counted after this delivery), `clean_run`, `daily_duty`.
- [ ] **Step 4: Run the tests and confirm they pass.** Expect `SELF_CHECK OK`, exit 0. Callers in other files will still break here; Task 2 fixes them.
- [ ] **Step 5: Commit.** `git commit -m "refactor(state): remove wards and NVG state, add save migration and new achievements"`

### Task 2: Remove NVG, Medevac, Rescues, Oil, Cones and the Rush toggle at runtime

**Files:** Modify `main.gd`, `main.tscn`, `hud.gd` (just enough to compile; Task 4 rebuilds it), `overlay_ui.gd` (remove NVG, Rush and Wards UI), `audio_manager.gd`, `ambulance.gd`, `traffic_car.gd`, `roadwork_hazard.gd`, `project.godot` (remove the `toggle_nvg` input action). Delete the files listed in the file map.

**Interfaces (Consumes):** Task 1's `evaluate_run_achievements(victory, _siren_clears, _near_misses, _impacts, is_daily)`. **Produces:** `var _impacts: int` in `main.gd`, which goes up in `_on_ambulance_hit` including hits a shield absorbs.

- [ ] **Step 1: Add the failing test** `test_daily_route_stable`: calling `GameState.get_daily_route_config()` twice returns equal dictionaries, and `mark_daily_completed()` is not called (it writes the save). Also `test_no_removed_refs`: use `DirAccess` to read every `res://scripts/*.gd` and assert none contain `medevac`, `rescue_alley`, `oil_slick`, `construction_cones`, `night_vision` or `ward`.
- [ ] **Step 2: Run the tests and confirm `test_no_removed_refs` fails.**
- [ ] **Step 3: Remove the code.** In `_update_spawning`, hazard spawns become roadwork only, at the same `hazard_chance`. Rush Hour always runs on its existing automatic timer (`_update_rush_hour` without the mode flag).
- [ ] **Step 4: Run the tests and the parse check.** Expect `SELF_CHECK OK` and `PARSE_OK`.
- [ ] **Step 5: Device check.** Export a debug APK, install on the M21 (`adb -s R58N814C66N install -r`), play level 1 twice, and record time left at the finish. If both attempts end with less than 2 s, multiply the base drain by 0.92 in `get_route_config` and re-check.
- [ ] **Step 6: Commit, push the branch and open PR 1 into `staging`.** `refactor(gameplay): cut night vision, medevac, rescues, oil and cones`

---

## Phase B: Controls (PR 2 `antigravity/v1-2-controls`)

### Task 3: Lane-snap steering, button-only siren, tilt opt-in

**Files:** `ambulance.gd`, `main.gd` (`_unhandled_input`), `game_state.gd` (`tilt_steer_enabled` default `false`), `project.godot` (add the `ui_left`/`ui_right`-style keys `A`/`D` to `steer_left`/`steer_right` if missing).

**Interfaces (Produces):**
- `const LANE_CENTERS: Array[float] = [-165.0, -55.0, 55.0, 165.0]` lives in `ambulance.gd`. `main.gd` refers to `Ambulance.LANE_CENTERS` and drops its own copy. `ambulance.gd` gets `class_name Ambulance` if it doesn't already have one.
- `static func step_lane(idx: int, dir: int) -> int` returns `clampi(idx + dir, 0, 3)`.
- `func shift_lane(dir: int) -> void` and `var target_lane: int = 1`. When not using tilt, x moves toward `LANE_CENTERS[target_lane]` with `move_toward` at `GameState.get_handling_speed_px()`.
- Tilt path unchanged: analog, used only when `GameState.tilt_steer_enabled` and `TiltController.is_sensor_active()`.

- [ ] **Step 1: Add the failing test** `test_step_lane_bounds`:

```gdscript
assert(Ambulance.step_lane(0, -1) == 0)
assert(Ambulance.step_lane(3, 1) == 3)
assert(Ambulance.step_lane(1, 1) == 2)
```

- [ ] **Step 2: Run it and confirm it fails.**
- [ ] **Step 3: Implement.** A touch press with `position.x < viewport_width / 2` calls `shift_lane(-1)`; otherwise `shift_lane(1)`. `steer_left`/`steer_right` `is_action_pressed` (not echo) call `shift_lane`. Delete the drag, tap-to-siren and multi-touch siren branches and their `_touch_*` vars. Keep the `request_web_permission()` call on the first touch.
- [ ] **Step 4: Run the tests.** Expect `SELF_CHECK OK`.
- [ ] **Step 5: Manual check.** On the M21: tapping the siren button fires the siren without moving the ambulance, tap left and right moves one lane each time, and 10 fast taps at the edge cause no jitter. On desktop web (`godot` editor run): arrow keys move one lane, and with tilt on but no sensor, tap and keys still work.
- [ ] **Step 6: Commit and open PR 2.** `feat(controls): lane-snap tap steering, button-only siren, tilt opt-in`

---

## Phase C: HUD and menus (PR 3 `antigravity/v1-2-ui`)

### Task 4: Minimal HUD

**Files:** Rewrite the `_build_ui` and update functions in `hud.gd`. Delete `ambulance_dashboard.gd`. Update callers in `main.gd`.

**Interfaces (Produces):**
- `func update_hud(time_left: float, dist_rem_m: float, total_dist_m: float, siren_ratio: float, bonus_charges: int) -> void`
- `signal siren_pressed`, `signal pause_pressed` (keep the existing signal names if they exist; `main.gd` already connects `_on_siren_button_pressed` and `_on_pause_pressed`).
- `func show_banner(text: String, color: Color = UITheme.COL_CYAN, duration: float = 1.15) -> void`, unchanged and used for Rush Hour, shield absorb and hints.
- Removed: `update_dashboard_cockpit`, `update_rush_hour` label, `update_crew_status`, `update_rescue_event`, `update_medevac_event`, `update_nvg_state`, the status badges.

Layout at the 720×1280 base size, inside `UITheme.get_safe_insets()`:
- Top centre: timer label, bold 56 px. It turns `COL_AMBER` and pulses its scale (Tween, 0.12 s) once a second under 8 s.
- Below the timer: a `ProgressBar` 8 px tall, `COL_CYAN` fill, showing distance progress.
- Top right: pause button, at least 64×64 px.
- Bottom centre: a siren `Button` of at least 120×120 px with a `TextureProgressBar` or `ProgressBar` ring/bar for charge and a small "×N" label for bonus charges. It is disabled-looking until charged.
- During Rush Hour the timer label outline turns `COL_MAGENTA`.

- [ ] **Step 1: Implement the HUD** and update the callers.
- [ ] **Step 2: Run the parse check and the self-check.**
- [ ] **Step 3: Device check.** Nothing overlaps the notch or the gesture bar, the siren is reachable with the right thumb, and the timer is readable at arm's length.
- [ ] **Step 4: Commit.** `feat(hud): minimal portrait HUD with timer, distance bar and siren thumb button`

### Task 5: Title menu, Settings panel, pause menu and results

**Files:** `overlay_ui.gd` (`_build_title_panel`, new `_build_settings_panel`, `_build_pause_panel`, `_build_result_panel`).

**Interfaces (Produces):** `func show_settings() -> void`. The Settings panel holds AUDIO, TILT STEER and SENSITIVITY (the last only shows while tilt is on) plus BACK, reusing the toggle handlers from the current pause panel. Title buttons emit the existing signals for start, garage, daily, leaderboard and achievements. Achievements label: `"%d/6" % GameState.get_visible_achievement_count()`.

- Title: game logo, **PLAY** (`COL_CYAN`, full width, 96 px tall), **GARAGE** and **DAILY** side by side (`COL_MAGENTA`), then an icon row of 3 at 64 px each: 🏆 Top 10, ★ Achievements, ⚙ Settings, with text tooltips and labels underneath on touch. Show a `DAILY ✓` state when today's daily is done (the existing `is_daily_completed_today()`).
- Pause: RESUME, RETRY, AUDIO toggle, TILT toggle, QUIT TO TITLE.
- Results: big result line, credits earned, a list of any new achievements. Primary button: **NEXT ROUTE** after a win, **RETRY** after a loss. Secondary: GARAGE.

- [ ] **Step 1: Implement** the panels.
- [ ] **Step 2: Run the parse check and the self-check.**
- [ ] **Step 3: Manual check on the M21 and a desktop window.** Every button works, no screen scrolls, and there is no clipped text in either orientation.
- [ ] **Step 4: Commit.** `feat(ui): simplified title, settings, pause and results screens`

### Task 6: 3-tab instant-buy Garage

**Files:** `overlay_ui.gd` (`_build_garage_panel`, the `_on_*_clicked` handlers, `_refresh_dynamic_labels`; delete the staged-cart code `_clear_staged_selections`, `_get_staged_summary`, `_on_clear_staged_pressed`, `_on_confirm_staged_pressed` and the hover-preview code it relies on).

**Interfaces (Consumes):** `GameState.buy_upgrade(key) -> bool`, `select_or_buy_paint(pid) -> bool`, `set_lightbar_style(id) -> bool`, `select_or_buy_crew(cid) -> bool`, `is_paint_purchasable(pid)`.

- The same 3 tabs on every orientation: **UPGRADES**, **STYLE**, **CREW**. Keep `SCROLL_MODE_DISABLED` (D12).
- UPGRADES: 3 rows showing the name, `Lv n/5` with 5 pips, and a buy button with the cost (`MAX` when full, greyed out if you can't afford it).
- STYLE: paint swatches in a grid, then a row of 3 lightbars, and the live ambulance preview at the top. Tapping an owned item selects it; tapping an unowned one you can afford buys and selects it.
- CREW: 3 cards. Tap to buy or select, tap the selected one again to unequip (existing behaviour of `select_or_buy_crew`).
- Every purchase plays `sfx_upgrade`, briefly pulses the bought item's scale (Tween 1.0→1.08→1.0, 0.18 s), and updates credits straight away.
- Bottom: credits on the left, **PLAY** on the right (renamed from "LAUNCH ROUTE"), back arrow at the top left.

- [ ] **Step 1: Implement** the Garage.
- [ ] **Step 2: Run the parse check and the self-check** (the removed-refs test also covers `ward`).
- [ ] **Step 3: Device check.** Buy one of each kind with a test save holding 2000 CR, restart the app, and confirm everything is still owned.
- [ ] **Step 4: Commit.** `feat(garage): 3-tab one-tap garage with merged style tab`

### Task 7: First-run hints

**Files:** `main.gd`, `game_state.gd` (Task 1 already added `hints_seen`).

- [ ] **Step 1: Add the failing test** `test_hints_flag_roundtrip`: after `_apply_save({"hintsSeen": true})`, `hints_seen` is true, and `_serialize()["hintsSeen"] == true`.
- [ ] **Step 2: Run it and confirm it fails** if Task 1 didn't already wire the flag; otherwise it passes. Move on either way.
- [ ] **Step 3: Implement.** If `not GameState.hints_seen` in `_start_new_run`, show these through `hud.show_banner(..., 2.2)`:
  - at 0.6 s: touch shows `"TAP LEFT / RIGHT TO CHANGE LANE"`, desktop shows `"← → TO CHANGE LANE"`
  - when the siren first becomes ready: `"TAP SIREN TO CLEAR TRAFFIC"`, desktop shows `"SPACE = SIREN"`
  - at 9 s: `"REACH THE HOSPITAL BEFORE TIME RUNS OUT"`

  Set `hints_seen = true` in `_complete_run` (win or lose) and save.
- [ ] **Step 4: Run the tests, then do a device check** on a fresh install (`adb uninstall` first).
- [ ] **Step 5: Commit and open PR 3.** `feat(onboarding): one-time first-run hints`

---

## Phase D: Visual style (PR 4 `antigravity/v1-2-visuals`)

### Task 8: Clean synthwave pass

**Files:** `ui_theme.gd`, `neon_effects.gd`, `road_renderer.gd`, `ambulance.gd`, `traffic_car.gd`, `main.gd` (shake), plus any script using `COL_GREEN` or `COL_RED`.

- `ui_theme.gd`: delete `COL_GREEN` and `COL_RED`. Swap uses by meaning: success and positive values → `COL_CYAN`, danger and warnings → `COL_AMBER`, highlights → `COL_MAGENTA`. `make_panel_style` defaults become radius **14**, border **2**, padding **20/16**; every panel uses it.
- Font sizes: on portrait touch screens, no label below 18 px. Body text 20 px, buttons 24 px.
- `neon_effects.gd`: halve particle spawn counts and cap live particles at 60.
- `road_renderer.gd`: one glow pass instead of stacked passes; draw grid lines with alpha ≤ 0.35.
- Traffic car glow: one outline in the car's own colour, no stacked halos.
- `ambulance.gd` lightbar: no style may change on/off more than 3 times a second. Strobe period ≥ 0.34 s.
- `main.gd`: multiply `trigger_screen_shake` amplitude and rotation by 0.6.

- [ ] **Step 1: Add the failing test** `test_palette_only`: no `res://scripts/*.gd` file contains `COL_GREEN` or `COL_RED`.
- [ ] **Step 2: Run it and confirm it fails.**
- [ ] **Step 3: Implement** the pass.
- [ ] **Step 4: Run the tests and the parse check.**
- [ ] **Step 5: Before/after screenshots** on the M21 (`adb exec-out screencap -p`) of the title, a run, the Garage and the results, saved to the walkthrough.
- [ ] **Step 6: Commit and open PR 4.** `style: clean 3-colour synthwave palette, larger type, calmer effects`

---

## Phase E: Landing page (PR 5 `antigravity/v1-2-landing`)

### Task 9: Landing page refresh

**Files:** `web/index.html` only.

- CSS custom properties `--cyan`, `--magenta`, `--amber` matching `ui_theme.gd` (as `#00F0FF`, `#FF2BD6`, `#FFB829`). Remove other accent colours.
- Rewrite the FEATURES & CONTROLS section for v1.2: tap lanes, siren, Daily Dispatch, Garage, Top 10, and the controls table (tap or ←/→, Siren button or Space, Esc to pause). Remove every NVG, Medevac, Rescue and Wards mention.
- Download links and heading: `v1.2.0`.
- Entrance animation, following Modern Web Guidance (`motion`, `scroll-entry-exit-effects`). It is decorative, so there is no JS fallback:

```css
@media (prefers-reduced-motion: no-preference) {
  @supports ((animation-timeline: view()) and (animation-range: entry)) {
    @keyframes rise { from { opacity: 0; translate: 0 24px; } }
    section { animation: rise auto ease-out backwards; animation-timeline: view(); animation-range: entry 0% entry 60%; }
  }
}
```

- [ ] **Step 1: Implement** the changes.
- [ ] **Step 2: Verify.** `npx -y vercel@latest dev` is not needed. Open `web/index.html` in the browser subagent at desktop and 390 px width, check there are no console errors, the Top 10 table still loads from `/api/leaderboard` on the deployed preview, and sections are visible with reduced motion emulated.
- [ ] **Step 3: Commit and open PR 5.** `feat(web): v1.2 landing copy, unified palette, reduced-motion-safe entrance`

---

## Phase F: Release (needs your approval)

### Task 10: Version, docs, release

- [ ] Set `version/name="1.2.0"` and bump the Android `version/code` by 1 in `game/export_presets.cfg`. Update the version label in the title if one exists.
- [ ] Update `PROJECT_STATUS.md`, and add `docs/handover/2026-12-29_session-05_v1-2-simple-rush.md` plus its index row (decisions D13 = S2–S7 cuts, D14 = lane-snap controls, D15 = 3-colour palette).
- [ ] PR into `staging`, CI green, then **ask the owner** to approve the `staging` → `main` PR.
- [ ] After merge, **ask the owner** before tagging `v1.2.0` (this triggers the Android release workflow). Check the release assets and that the live site serves v1.2 at `/play/`.

---

## Verification Plan

### Automated Tests
```bash
cd game
godot --headless --path . -s res://tests/self_check.gd          # SELF_CHECK OK, exit 0
godot --headless --path . --quit 2>&1 | grep -E "SCRIPT ERROR|ERROR" ; test $? -eq 1 && echo PARSE_OK
grep -rnE "medevac|rescue_alley|oil_slick|construction_cones|night_vision|COL_GREEN|COL_RED" scripts scenes ; test $? -eq 1 && echo REFS_CLEAN
```
GitHub Actions `export-web.yml` and `export-android.yml` must pass on each PR to `staging`.

### Manual Verification (Galaxy M21, R58N814C66N, plus desktop web)
1. Fresh install: the 3 hints show once and not on the second run.
2. Install over v1.1.x with a save that has wards: credits are refunded once, and tilt is off.
3. Tap steering, the siren button and pause never interfere with each other.
4. Garage: buy one of each type, restart, and everything is still owned.
5. No screen scrolls or clips in portrait. Desktop landscape still lays out.
6. Before and after screenshots go in `walkthrough.md`.

extends SceneTree

var _fails: int = 0


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fails += 1
		push_error("FAIL: " + msg)


func _initialize() -> void:
	await process_frame
	var gs = root.get_node_or_null("GameState")
	_check(gs != null, "GameState autoload missing")
	if gs != null:
		test_refund_once(gs)
		test_new_achievements(gs)
		test_daily_route_stable(gs)
		test_hints_flag_roundtrip(gs)
	test_no_removed_refs()
	test_palette_only()
	test_step_lane_bounds()
	if _fails == 0:
		print("SELF_CHECK OK")
	else:
		print("SELF_CHECK FAILED: ", _fails)
	quit(_fails)


func test_refund_once(gs) -> void:
	gs._apply_save({})
	var raw := {
		"credits": 100,
		"unlockedWards": ["triage_express", "cyber_cardiology"],
		"unlockedAchievements": ["alley_hero", "first_delivery"],
		"tiltSteerEnabled": true,
	}
	_check(gs._apply_save(raw) == true, "migration should return true for v1 save")
	_check(gs.credits == 1100, "expected 1100 credits after refund, got %d" % gs.credits)
	_check(gs.tilt_steer_enabled == false, "expected tilt reset to false on v1->v2 migration")
	_check(gs.get_visible_achievement_count() == 1, "expected 1 visible achievement (alley_hero hidden), got %d" % gs.get_visible_achievement_count())
	var resaved: Dictionary = gs._serialize()
	_check(int(resaved.get("saveVersion", 0)) == 2, "expected saveVersion == 2")
	_check(not resaved.has("unlockedWards"), "resaved dict should not contain unlockedWards")
	_check(gs._apply_save(resaved) == false, "v2 save should not trigger migration again")
	_check(gs.credits == 1100, "expected no double refund, got %d" % gs.credits)


func test_new_achievements(gs) -> void:
	gs._apply_save({})
	gs.total_deliveries = 4
	var got: Array[String] = gs.evaluate_run_achievements(true, 0, 0, 0, true)
	_check(got.has("clean_run"), "expected clean_run unlocked")
	_check(got.has("daily_duty"), "expected daily_duty unlocked")


func test_daily_route_stable(gs) -> void:
	var a: Dictionary = gs.get_daily_route_config()
	var b: Dictionary = gs.get_daily_route_config()
	_check(a == b, "daily route config should be deterministic")
	_check(int(a.get("base_reward", 0)) == 250, "daily base reward should be 250")


func test_no_removed_refs() -> void:
	var banned: Array[String] = ["medevac", "rescue_alley", "oil_slick", "construction_cones", "night_vision"]
	var word_re := RegEx.new()
	word_re.compile("\\bward(s)?\\b")
	var dir := DirAccess.open("res://scripts")
	_check(dir != null, "could not open res://scripts")
	if dir == null:
		return
	dir.list_dir_begin()
	var fname: String = dir.get_next()
	while fname != "":
		if not dir.current_is_dir() and fname.ends_with(".gd") and fname != "game_state.gd":
			var f := FileAccess.open("res://scripts/" + fname, FileAccess.READ)
			if f != null:
				var text: String = f.get_as_text().to_lower()
				f.close()
				for word in banned:
					if text.contains(word):
						_check(false, "%s contains banned ref '%s'" % [fname, word])
				if word_re.search(text) != null:
					_check(false, "%s contains banned word 'ward'" % fname)
		fname = dir.get_next()
	dir.list_dir_end()


func test_step_lane_bounds() -> void:
	var amb = load("res://scripts/ambulance.gd")
	_check(amb.step_lane(0, -1) == 0, "lane 0 left should clamp to 0")
	_check(amb.step_lane(3, 1) == 3, "lane 3 right should clamp to 3")
	_check(amb.step_lane(1, 1) == 2, "lane 1 right should be 2")


func test_hints_flag_roundtrip(gs) -> void:
	gs._apply_save({})
	_check(gs.hints_seen == false, "default hints_seen should be false")
	gs._apply_save({"saveVersion": 2, "hintsSeen": true})
	_check(gs.hints_seen == true, "hints_seen should load as true")
	_check(bool(gs._serialize().get("hintsSeen", false)) == true, "hintsSeen should serialize as true")


func test_palette_only() -> void:
	var dir := DirAccess.open("res://scripts")
	_check(dir != null, "could not open res://scripts")
	if dir == null:
		return
	dir.list_dir_begin()
	var fname: String = dir.get_next()
	while fname != "":
		if not dir.current_is_dir() and fname.ends_with(".gd"):
			var f := FileAccess.open("res://scripts/" + fname, FileAccess.READ)
			if f != null:
				var text: String = f.get_as_text()
				f.close()
				if text.contains("COL_GREEN") or text.contains("COL_RED"):
					_check(false, "%s still uses COL_GREEN or COL_RED" % fname)
		fname = dir.get_next()
	dir.list_dir_end()



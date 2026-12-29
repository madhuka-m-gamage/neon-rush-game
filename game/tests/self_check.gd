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
	if _fails == 0:
		print("SELF_CHECK OK")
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

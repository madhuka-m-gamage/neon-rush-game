extends Node2D

var _sparks: Array[Dictionary] = []
var _popups: Array[Dictionary] = []
var _blur_streaks: Array[Dictionary] = []
var _siren_flash_alpha: float = 0.0
var _siren_flash_color: Color = Color(1.0, 0.17, 0.84, 1.0)
var _speed_fx_intensity: float = 0.0
var _font: Font


func _ready() -> void:
	_font = UITheme.get_bold_font()
	_init_blur_streaks()


func _init_blur_streaks() -> void:
	_blur_streaks.clear()
	for i in range(28):
		var side: float = -1.0 if i % 2 == 0 else 1.0
		_blur_streaks.append({
			"x": side * randf_range(240.0, 860.0),
			"y": randf_range(-1100.0, 1100.0),
			"len": randf_range(90.0, 260.0),
			"speed": randf_range(1400.0, 2400.0),
			"width": randf_range(1.6, 3.8),
			"alt": (i % 3 == 0),
		})


func spawn_sparks(pos: Vector2, color: Color, count: int = 16, speed_min: float = 120.0, speed_max: float = 340.0) -> void:
	var n: int = maxi(1, count / 2)
	for i in range(n):
		if _sparks.size() >= 60:
			return
		var ang: float = randf_range(0.0, TAU)
		var spd: float = randf_range(speed_min, speed_max)
		_sparks.append({
			"pos": pos,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"life": randf_range(0.28, 0.58),
			"max_life": 0.58,
			"color": color,
			"size": randf_range(3.0, 6.5),
		})


func spawn_speed_spark(pos: Vector2, vel: Vector2, color: Color, size: float = 4.2, life: float = 0.34) -> void:
	if _sparks.size() >= 60:
		return
	_sparks.append({
		"pos": pos,
		"vel": vel,
		"life": life,
		"max_life": life,
		"color": color,
		"size": size,
	})


func spawn_siren_burst_particles(origin: Vector2, primary_col: Color, secondary_col: Color) -> void:
	_siren_flash_alpha = 0.22
	_siren_flash_color = secondary_col
	for i in range(14):
		if _sparks.size() >= 60:
			return
		var ang: float = (TAU * float(i)) / 14.0 + randf_range(-0.08, 0.08)
		var spd: float = randf_range(260.0, 560.0)
		var col: Color = primary_col if i % 2 == 0 else secondary_col
		_sparks.append({
			"pos": origin + Vector2(cos(ang), sin(ang)) * 18.0,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"life": randf_range(0.32, 0.62),
			"max_life": 0.62,
			"color": col,
			"size": randf_range(4.0, 7.2),
		})


func spawn_popup(pos: Vector2, text: String, color: Color) -> void:
	_popups.append({
		"pos": pos,
		"text": text,
		"color": color,
		"life": 1.05,
		"max_life": 1.05,
	})


func clear_all() -> void:
	_sparks.clear()
	_popups.clear()
	_siren_flash_alpha = 0.0
	_speed_fx_intensity = 0.0
	queue_redraw()


func update_effects(delta: float, speed_ratio: float = 0.0, siren_ratio: float = 0.0, primary_col: Color = Color(0.0, 0.94, 1.0, 1.0)) -> void:
	_speed_fx_intensity = maxf(clampf(speed_ratio, 0.0, 1.0) * 0.75, clampf(siren_ratio, 0.0, 1.0))
	_siren_flash_color = primary_col.lerp(Color(1.0, 0.17, 0.84, 1.0), clampf(siren_ratio, 0.0, 1.0))
	if _siren_flash_alpha > 0.0:
		_siren_flash_alpha = maxf(0.0, _siren_flash_alpha - delta * 1.15)

	if _speed_fx_intensity > 0.05:
		var spd_mult: float = 0.85 + _speed_fx_intensity * 1.15
		for st in _blur_streaks:
			var sy: float = float(st["y"]) + float(st["speed"]) * spd_mult * delta
			if sy > 1150.0:
				sy -= 2300.0
			st["y"] = sy

	for i in range(_sparks.size() - 1, -1, -1):
		var s: Dictionary = _sparks[i]
		s["life"] = float(s["life"]) - delta
		if float(s["life"]) <= 0.0:
			_sparks.remove_at(i)
		else:
			var vel: Vector2 = s["vel"]
			s["pos"] = (s["pos"] as Vector2) + vel * delta
			s["vel"] = vel * (1.0 - clampf(delta * 3.8, 0.0, 0.9))

	for i in range(_popups.size() - 1, -1, -1):
		var p: Dictionary = _popups[i]
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) <= 0.0:
			_popups.remove_at(i)
		else:
			var pos: Vector2 = p["pos"]
			pos.y -= 64.0 * delta
			p["pos"] = pos

	queue_redraw()


func _draw() -> void:
	# Peripheral motion-blur neon streaks outside the 4-lane highway (never obscures oncoming traffic)
	if _speed_fx_intensity > 0.08:
		for st in _blur_streaks:
			var sx: float = float(st["x"])
			var sy: float = float(st["y"])
			var slen: float = float(st["len"]) * (0.65 + _speed_fx_intensity * 1.05)
			var w: float = float(st["width"]) * (0.75 + _speed_fx_intensity * 0.5)
			var col: Color = Color(1.0, 0.17, 0.84, 1.0) if bool(st["alt"]) else _siren_flash_color
			var a: float = _speed_fx_intensity * (0.34 if absf(sx) > 340.0 else 0.18)
			draw_line(Vector2(sx, sy), Vector2(sx, sy + slen), Color(col.r, col.g, col.b, a * 0.45), w * 2.4)
			draw_line(Vector2(sx, sy), Vector2(sx, sy + slen), Color(col.r, col.g, col.b, a), w)

	# Subtle peripheral siren burst sheen along highway edges
	if _siren_flash_alpha > 0.01:
		var edge_col := Color(_siren_flash_color.r, _siren_flash_color.g, _siren_flash_color.b, _siren_flash_alpha * 0.35)
		draw_rect(Rect2(-1200.0, -1200.0, 960.0, 2400.0), edge_col, true)
		draw_rect(Rect2(240.0, -1200.0, 960.0, 2400.0), edge_col, true)

	for s in _sparks:
		var pos: Vector2 = s["pos"]
		var vel: Vector2 = s["vel"]
		var col: Color = s["color"]
		var alpha: float = clampf(float(s["life"]) / float(s["max_life"]), 0.0, 1.0)
		var sz: float = float(s["size"])
		var dir: Vector2 = vel.normalized() if vel.length_squared() > 0.01 else Vector2.DOWN
		var tail: Vector2 = pos - dir * (sz * 3.0)
		draw_line(pos, tail, Color(col.r, col.g, col.b, alpha * 0.45), sz * 1.35)
		draw_line(pos, tail, Color(col.r, col.g, col.b, alpha), sz * 0.65)
		draw_circle(pos, sz * 0.45, Color(1.0, 1.0, 1.0, alpha))

	if _font != null:
		for p in _popups:
			var pos: Vector2 = p["pos"]
			var text: String = str(p["text"])
			var col: Color = p["color"]
			var alpha: float = clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
			var fsize: int = 28
			var text_size: Vector2 = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
			var draw_pos := Vector2(pos.x - text_size.x * 0.5, pos.y)
			draw_string_outline(_font, draw_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, 6, Color(0.02, 0.03, 0.08, alpha * 0.95))
			draw_string(_font, draw_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(col.r, col.g, col.b, alpha))

extends Node2D

const ROAD_HALF_WIDTH := 220.0
const LANE_WIDTH := 110.0
const LANE_CENTERS: Array[float] = [-165.0, -55.0, 55.0, 165.0]

var scroll_offset: float = 0.0
var current_speed: float = 760.0
var distance_remaining_px: float = 99999.0
var ambulance_y: float = 190.0
var accent_color: Color = Color(0.0, 0.94, 1.0, 1.0)
var siren_boost: float = 0.0
var _time: float = 0.0

var _buildings: Array[Dictionary] = []
var _speed_lines: Array[Dictionary] = []


func _ready() -> void:
	_init_scenery()


func _init_scenery() -> void:
	_buildings.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2077
	for side in [-1, 1]:
		# Inner roadside skyline
		var y_pos: float = -2100.0
		while y_pos < 2100.0:
			var w: float = rng.randf_range(75.0, 175.0)
			var h: float = rng.randf_range(120.0, 260.0)
			var x_offset: float = rng.randf_range(265.0, 560.0)
			var col: Color = Color(1.0, 0.17, 0.84, 0.65) if rng.randf() < 0.48 else Color(0.0, 0.88, 1.0, 0.65)
			if rng.randf() < 0.18:
				col = Color(0.55, 0.35, 1.0, 0.65)
			_buildings.append({
				"side": side,
				"x": float(side) * x_offset,
				"y": y_pos,
				"w": w,
				"h": h,
				"color": col,
				"rows": rng.randi_range(3, 6),
				"cols": rng.randi_range(2, 4),
				"depth": rng.randf_range(0.85, 1.0),
			})
			y_pos += h + rng.randf_range(35.0, 110.0)

		# Outer skyline band for zoomed-out widescreen viewports
		var y_outer: float = -2100.0
		while y_outer < 2100.0:
			var ow: float = rng.randf_range(95.0, 210.0)
			var oh: float = rng.randf_range(140.0, 290.0)
			var ox_offset: float = rng.randf_range(660.0, 1140.0)
			var ocol: Color = Color(0.55, 0.30, 1.0, 0.48) if rng.randf() < 0.45 else Color(0.0, 0.78, 1.0, 0.45)
			if rng.randf() < 0.28:
				ocol = Color(1.0, 0.17, 0.84, 0.45)
			_buildings.append({
				"side": side,
				"x": float(side) * ox_offset,
				"y": y_outer,
				"w": ow,
				"h": oh,
				"color": ocol,
				"rows": rng.randi_range(3, 6),
				"cols": rng.randi_range(2, 4),
				"depth": rng.randf_range(0.68, 0.84),
			})
			y_outer += oh + rng.randf_range(50.0, 130.0)

	_speed_lines.clear()
	for i in range(42):
		var side: float = -1.0 if i % 2 == 0 else 1.0
		_speed_lines.append({
			"x": side * rng.randf_range(ROAD_HALF_WIDTH + 14.0, ROAD_HALF_WIDTH + 860.0),
			"y": rng.randf_range(-1400.0, 1400.0),
			"len": rng.randf_range(55.0, 150.0),
			"speed_mult": rng.randf_range(1.15, 1.75),
			"alpha": rng.randf_range(0.18, 0.45),
		})


func update_road(delta: float, speed_px: float, dist_rem_px: float, amb_y: float) -> void:
	_time += delta
	current_speed = speed_px
	distance_remaining_px = dist_rem_px
	ambulance_y = amb_y
	scroll_offset = fmod(scroll_offset + speed_px * delta, 120.0)

	for b in _buildings:
		var by: float = float(b["y"]) + speed_px * float(b["depth"]) * delta
		if by > 2100.0:
			by -= 4200.0
		b["y"] = by

	for sl in _speed_lines:
		var sy: float = float(sl["y"]) + speed_px * float(sl["speed_mult"]) * delta
		if sy > 1400.0:
			sy -= 2800.0
		sl["y"] = sy

	queue_redraw()


func _draw() -> void:
	# Deep midnight synthwave void
	draw_rect(Rect2(-2400.0, -2400.0, 4800.0, 4800.0), Color(0.018, 0.022, 0.068, 1.0), true)

	# Roadside synthwave wireframe ground grid
	var grid_col := Color(0.32, 0.10, 0.56, 0.28)
	var grid_step := 120.0
	var y_start: float = -2160.0 + fmod(scroll_offset, grid_step)
	var y_line: float = y_start
	while y_line < 2160.0:
		draw_line(Vector2(-2200.0, y_line), Vector2(-ROAD_HALF_WIDTH - 18.0, y_line), grid_col, 1.5)
		draw_line(Vector2(ROAD_HALF_WIDTH + 18.0, y_line), Vector2(2200.0, y_line), grid_col, 1.5)
		y_line += grid_step

	var gx_val: float = 280.0
	while gx_val <= 1820.0:
		draw_line(Vector2(-gx_val, -2160.0), Vector2(-gx_val, 2160.0), Color(0.24, 0.14, 0.52, 0.22), 1.5)
		draw_line(Vector2(gx_val, -2160.0), Vector2(gx_val, 2160.0), Color(0.24, 0.14, 0.52, 0.22), 1.5)
		gx_val += 140.0

	# Rushing neon wireframe buildings along shoulders
	for b in _buildings:
		var bx: float = float(b["x"])
		var by: float = float(b["y"])
		var bw: float = float(b["w"])
		var bh: float = float(b["h"])
		var col: Color = b["color"]
		var rect := Rect2(bx - bw * 0.5, by - bh * 0.5, bw, bh)
		draw_rect(rect, Color(0.03, 0.035, 0.10, 0.82), true)
		# Outer neon wireframe glow + crisp core
		draw_rect(rect, Color(col.r, col.g, col.b, 0.22), false, 6.0)
		draw_rect(rect, col, false, 2.0)
		# Inner rooftop wireframe inset (pseudo-3D top-down depth)
		var inset_x: float = -10.0 if float(b["side"]) < 0.0 else 10.0
		var roof_rect := Rect2(rect.position.x + 12.0 + inset_x * 0.4, rect.position.y + 12.0, maxf(16.0, bw - 24.0), maxf(16.0, bh - 24.0))
		draw_rect(roof_rect, Color(col.r, col.g, col.b, 0.45), false, 1.5)
		# Corner struts connecting roof to footprint
		draw_line(rect.position, roof_rect.position, Color(col.r, col.g, col.b, 0.35), 1.2)
		draw_line(Vector2(rect.end.x, rect.position.y), Vector2(roof_rect.end.x, roof_rect.position.y), Color(col.r, col.g, col.b, 0.35), 1.2)
		draw_line(Vector2(rect.position.x, rect.end.y), Vector2(roof_rect.position.x, roof_rect.end.y), Color(col.r, col.g, col.b, 0.35), 1.2)
		draw_line(rect.end, roof_rect.end, Color(col.r, col.g, col.b, 0.35), 1.2)
		# Rooftop cross grid
		var mid_y: float = roof_rect.position.y + roof_rect.size.y * 0.5
		draw_line(Vector2(roof_rect.position.x, mid_y), Vector2(roof_rect.end.x, mid_y), Color(col.r, col.g, col.b, 0.25), 1.0)

	# Highway asphalt surface
	draw_rect(Rect2(-ROAD_HALF_WIDTH - 16.0, -2200.0, (ROAD_HALF_WIDTH + 16.0) * 2.0, 4400.0), Color(0.032, 0.038, 0.095, 1.0), true)
	# Subtle center lane glow tint
	draw_rect(Rect2(-ROAD_HALF_WIDTH, -2200.0, ROAD_HALF_WIDTH * 2.0, 4400.0), Color(0.042, 0.052, 0.125, 1.0), true)

	# Subtle transverse road wireframe scanlines
	var scan_y: float = -2160.0 + fmod(scroll_offset, 120.0)
	while scan_y < 2160.0:
		draw_line(Vector2(-ROAD_HALF_WIDTH, scan_y), Vector2(ROAD_HALF_WIDTH, scan_y), Color(0.0, 0.85, 1.0, 0.07), 1.0)
		scan_y += 120.0

	# Glowing neon highway edge rails (left & right)
	for edge_x in [-ROAD_HALF_WIDTH, ROAD_HALF_WIDTH]:
		draw_line(Vector2(edge_x, -2200.0), Vector2(edge_x, 2200.0), Color(1.0, 0.16, 0.82, 0.24), 14.0)
		draw_line(Vector2(edge_x, -2200.0), Vector2(edge_x, 2200.0), Color(1.0, 0.22, 0.86, 0.92), 3.5)
		var outer_x: float = edge_x + (-14.0 if edge_x < 0.0 else 14.0)
		draw_line(Vector2(outer_x, -2200.0), Vector2(outer_x, 2200.0), Color(0.0, 0.92, 1.0, 0.45), 1.8)

	# Dashed glowing neon lane dividers (3 inner dividers between 4 lanes)
	var dash_len := 52.0
	var dash_period := 120.0
	for div_x in [-LANE_WIDTH, 0.0, LANE_WIDTH]:
		var is_center: bool = is_zero_approx(div_x)
		var line_col := Color(0.0, 0.96, 1.0, 0.78) if is_center else Color(0.0, 0.88, 1.0, 0.48)
		var glow_col := Color(0.0, 0.94, 1.0, 0.22) if is_center else Color(0.0, 0.85, 1.0, 0.12)
		var dy: float = -2160.0 + fmod(scroll_offset, dash_period)
		while dy < 2160.0:
			draw_line(Vector2(div_x, dy), Vector2(div_x, dy + dash_len), glow_col, 9.0 if is_center else 6.0)
			draw_line(Vector2(div_x, dy), Vector2(div_x, dy + dash_len), line_col, 2.8 if is_center else 2.0)
			dy += dash_period

	# Hospital Arrival Gate when approaching destination
	var finish_y: float = ambulance_y - distance_remaining_px
	if finish_y > -2200.0 and finish_y < 2200.0:
		_draw_hospital_zone(finish_y)

	# High-speed neon wind streaks along highway edges
	var speed_factor: float = clampf((current_speed - 520.0) / 620.0 + siren_boost * 0.65, 0.15, 1.45)
	for sl in _speed_lines:
		var sx: float = float(sl["x"])
		var sy: float = float(sl["y"])
		var slen: float = float(sl["len"]) * (0.65 + speed_factor * 0.95)
		var alpha: float = clampf(float(sl["alpha"]) * speed_factor, 0.0, 0.72)
		var line_w: float = 1.8 + siren_boost * 1.4
		draw_line(Vector2(sx, sy), Vector2(sx, sy + slen), Color(accent_color.r, accent_color.g, accent_color.b, alpha), line_w)


func _draw_hospital_zone(finish_y: float) -> void:
	var pulse: float = 0.72 + 0.28 * sin(_time * 8.0)
	var green_glow := Color(0.18, 1.0, 0.58, 0.28 * pulse)
	var green_core := Color(0.28, 1.0, 0.65, 0.95)
	var cyan_core := Color(0.0, 0.95, 1.0, 0.95)

	# Landing bay glow pad above the finish line
	var bay_rect := Rect2(-ROAD_HALF_WIDTH, finish_y - 260.0, ROAD_HALF_WIDTH * 2.0, 260.0)
	draw_rect(bay_rect, Color(0.04, 0.16, 0.14, 0.72), true)
	draw_rect(bay_rect, green_glow, false, 12.0)
	draw_rect(bay_rect, green_core, false, 3.0)

	# Glowing finish line chevron stripe across all 4 lanes
	draw_line(Vector2(-ROAD_HALF_WIDTH - 24.0, finish_y), Vector2(ROAD_HALF_WIDTH + 24.0, finish_y), green_glow, 18.0)
	draw_line(Vector2(-ROAD_HALF_WIDTH - 24.0, finish_y), Vector2(ROAD_HALF_WIDTH + 24.0, finish_y), green_core, 4.5)

	# Overhead neon hospital gantry arch pillars
	for px in [-ROAD_HALF_WIDTH - 22.0, ROAD_HALF_WIDTH + 22.0]:
		var pillar := Rect2(px - 14.0, finish_y - 28.0, 28.0, 56.0)
		draw_rect(pillar, Color(0.05, 0.10, 0.22, 0.95), true)
		draw_rect(pillar, cyan_core, false, 2.5)

	# Large glowing medical cross inside arrival bay
	var cx := 0.0
	var cy := finish_y - 130.0
	var arm_l := 48.0
	var arm_w := 16.0
	draw_rect(Rect2(cx - arm_w, cy - arm_l, arm_w * 2.0, arm_l * 2.0), Color(0.22, 1.0, 0.58, 0.28 * pulse), true)
	draw_rect(Rect2(cx - arm_l, cy - arm_w, arm_l * 2.0, arm_w * 2.0), Color(0.22, 1.0, 0.58, 0.28 * pulse), true)
	draw_rect(Rect2(cx - arm_w, cy - arm_l, arm_w * 2.0, arm_l * 2.0), green_core, false, 3.0)
	draw_rect(Rect2(cx - arm_l, cy - arm_w, arm_l * 2.0, arm_w * 2.0), green_core, false, 3.0)
	# Outer pulsing circle around cross
	draw_arc(Vector2(cx, cy), 72.0, 0.0, TAU, 40, Color(0.0, 0.95, 1.0, 0.65 * pulse), 2.5)

extends Area2D

const ROAD_HALF_WIDTH := 220.0
const BAY_DEPTH := 148.0
const BAY_HALF_HEIGHT := 124.0

@export var side: int = 1 # -1 = left shoulder, 1 = right shoulder
@export var countdown_duration: float = 5.5

@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var countdown_left: float = 5.5
var rescued: bool = false
var expired: bool = false
var _pulse_time: float = 0.0
var _rescue_flash: float = 0.0
var _font: Font


func _ready() -> void:
	_font = UITheme.get_bold_font()
	_sync_collider()


func setup(alley_side: int, duration_sec: float = 5.5) -> void:
	side = -1 if alley_side < 0 else 1
	countdown_duration = maxf(2.0, duration_sec)
	countdown_left = countdown_duration
	rescued = false
	expired = false
	_pulse_time = 0.0
	_rescue_flash = 0.0
	_sync_collider()
	queue_redraw()


func _sync_collider() -> void:
	if collision_shape != null:
		# Cover outer lane + shoulder edge so steering cleanly into the bay triggers rescue
		collision_shape.position = Vector2(float(side) * 186.0, 0.0)


func is_pickup_available() -> bool:
	return not rescued and not expired and countdown_left > 0.0


func mark_rescued() -> void:
	if rescued:
		return
	rescued = true
	_rescue_flash = 1.0
	if collision_shape != null:
		collision_shape.set_deferred("disabled", true)
	queue_redraw()


func update_alley(delta: float, forward_speed: float) -> void:
	_pulse_time += delta
	position.y += forward_speed * delta
	if _rescue_flash > 0.0:
		_rescue_flash = maxf(0.0, _rescue_flash - delta * 2.2)
	if not rescued and not expired:
		countdown_left = maxf(0.0, countdown_left - delta)
		if countdown_left <= 0.0:
			expired = true
	queue_redraw()


func _draw() -> void:
	var s: float = float(side)
	var edge_x: float = s * ROAD_HALF_WIDTH
	var outer_x: float = s * (ROAD_HALF_WIDTH + BAY_DEPTH)
	var apron_inner_x: float = s * (ROAD_HALF_WIDTH - 96.0)

	var pulse: float = 0.5 + 0.5 * sin(_pulse_time * 9.5)
	var fast_pulse: float = 0.5 + 0.5 * sin(_pulse_time * 16.0)

	var main_col: Color
	var accent_col: Color
	var fill_col: Color
	if rescued:
		main_col = Color(0.25, 1.0, 0.62, 0.95)
		accent_col = Color(0.0, 0.96, 1.0, 0.95)
		fill_col = Color(0.06, 0.24, 0.18, 0.85)
	elif expired:
		main_col = Color(0.45, 0.48, 0.58, 0.55)
		accent_col = Color(0.55, 0.35, 0.42, 0.45)
		fill_col = Color(0.04, 0.04, 0.08, 0.62)
	else:
		var urgent: float = clampf(1.0 - (countdown_left / maxf(countdown_duration, 0.01)), 0.0, 1.0)
		main_col = UITheme.COL_GREEN.lerp(UITheme.COL_AMBER, urgent * 0.65)
		accent_col = UITheme.COL_CYAN.lerp(UITheme.COL_MAGENTA, urgent * 0.45)
		fill_col = Color(0.03, 0.14, 0.13, 0.84)

	# 1. Cutaway side-alley recessed bay on road shoulder
	var bay_x0: float = minf(edge_x, outer_x)
	var bay_rect := Rect2(bay_x0, -BAY_HALF_HEIGHT, BAY_DEPTH, BAY_HALF_HEIGHT * 2.0)
	draw_rect(bay_rect, fill_col, true)

	# Subtle alley wireframe grid inside the cutout
	var gx: float = bay_x0 + 28.0
	while gx < bay_x0 + BAY_DEPTH - 6.0:
		draw_line(Vector2(gx, -BAY_HALF_HEIGHT), Vector2(gx, BAY_HALF_HEIGHT), Color(main_col.r, main_col.g, main_col.b, 0.18), 1.0)
		gx += 28.0
	var gy: float = -BAY_HALF_HEIGHT + 34.0
	while gy < BAY_HALF_HEIGHT - 6.0:
		draw_line(Vector2(bay_x0, gy), Vector2(bay_x0 + BAY_DEPTH, gy), Color(main_col.r, main_col.g, main_col.b, 0.18), 1.0)
		gy += 34.0

	# Glowing bay perimeter (open on the highway side)
	var top_inner := Vector2(edge_x, -BAY_HALF_HEIGHT)
	var top_outer := Vector2(outer_x, -BAY_HALF_HEIGHT)
	var bot_outer := Vector2(outer_x, BAY_HALF_HEIGHT)
	var bot_inner := Vector2(edge_x, BAY_HALF_HEIGHT)
	var wall_pts := PackedVector2Array([top_inner, top_outer, bot_outer, bot_inner])
	draw_polyline(wall_pts, Color(main_col.r, main_col.g, main_col.b, 0.28 + 0.22 * pulse), 12.0)
	draw_polyline(wall_pts, main_col, 3.2)

	# 2. Outer-lane pickup apron zone so player clearly sees the target lane box
	var apron_x0: float = minf(apron_inner_x, edge_x)
	var apron_w: float = absf(edge_x - apron_inner_x)
	var apron_rect := Rect2(apron_x0, -BAY_HALF_HEIGHT + 12.0, apron_w, (BAY_HALF_HEIGHT - 12.0) * 2.0)
	draw_rect(apron_rect, Color(main_col.r, main_col.g, main_col.b, 0.12 + 0.08 * pulse), true)
	draw_rect(apron_rect, Color(main_col.r, main_col.g, main_col.b, 0.72), false, 2.2)

	# Animated directional lead-in chevrons ahead of & inside the outer lane
	if not expired:
		for i in range(4):
			var cy: float = BAY_HALF_HEIGHT + 40.0 + float(i) * 52.0
			var phase_i: float = fmod(_pulse_time * 4.0 + float(i) * 0.25, 1.0)
			var chev_alpha: float = (0.3 + 0.65 * (1.0 - phase_i)) * (0.45 if rescued else 1.0)
			var cx: float = s * (ROAD_HALF_WIDTH - 52.0)
			var tip_x: float = cx + s * 22.0
			var tail_x: float = cx - s * 16.0
			var pts := PackedVector2Array([
				Vector2(tail_x, cy - 16.0),
				Vector2(tip_x, cy),
				Vector2(tail_x, cy + 16.0),
			])
			draw_polyline(pts, Color(accent_col.r, accent_col.g, accent_col.b, chev_alpha), 3.4)

	# 3. Pulsing patient / paramedic beacon icon inside the shoulder bay
	var icon_center := Vector2(s * (ROAD_HALF_WIDTH + BAY_DEPTH * 0.50), -8.0)
	if not expired:
		var ring_t: float = fmod(_pulse_time * 1.45, 1.0)
		var ring_r: float = 18.0 + ring_t * 48.0
		var ring_a: float = (1.0 - ring_t) * 0.75
		draw_arc(icon_center, ring_r, 0.0, TAU, 32, Color(main_col.r, main_col.g, main_col.b, ring_a), 2.8)

	# Outer beacon circle
	draw_circle(icon_center, 30.0, Color(main_col.r, main_col.g, main_col.b, 0.16 + 0.12 * fast_pulse))
	draw_arc(icon_center, 30.0, 0.0, TAU, 32, main_col, 2.6)

	# Glowing medical cross + stylized patient halo
	var arm_l: float = 17.0
	var arm_w: float = 6.0
	draw_rect(Rect2(icon_center.x - arm_w, icon_center.y - arm_l, arm_w * 2.0, arm_l * 2.0), Color(main_col.r, main_col.g, main_col.b, 0.42), true)
	draw_rect(Rect2(icon_center.x - arm_l, icon_center.y - arm_w, arm_l * 2.0, arm_w * 2.0), Color(main_col.r, main_col.g, main_col.b, 0.42), true)
	draw_rect(Rect2(icon_center.x - arm_w, icon_center.y - arm_l, arm_w * 2.0, arm_l * 2.0), Color.WHITE if rescued else main_col, false, 2.2)
	draw_rect(Rect2(icon_center.x - arm_l, icon_center.y - arm_w, arm_l * 2.0, arm_w * 2.0), Color.WHITE if rescued else main_col, false, 2.2)

	# Rescue pickup bright flash ring
	if _rescue_flash > 0.01:
		var fr: float = 34.0 + (1.0 - _rescue_flash) * 110.0
		draw_arc(icon_center, fr, 0.0, TAU, 36, Color(0.35, 1.0, 0.72, _rescue_flash * 0.9), 6.0)

	# 4. Crisp world-space status label inside the bay
	if _font != null:
		var label_txt: String
		if rescued:
			label_txt = "RESCUED!"
		elif expired:
			label_txt = "MISSED"
		else:
			label_txt = "RESCUE %.1fs" % maxf(0.0, countdown_left)
		var fsize: int = 18
		var tsize: Vector2 = _font.get_string_size(label_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
		var lpos := Vector2(icon_center.x - tsize.x * 0.5, BAY_HALF_HEIGHT - 28.0)
		draw_string_outline(_font, lpos, label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, 4, Color(0.01, 0.02, 0.06, 0.95))
		draw_string(_font, lpos, label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, main_col)

	# 5. Tactical Night-Vision enhanced rescue bay lock-on brackets
	if GameState.night_vision_enabled and is_pickup_available():
		var nvg_col := Color(0.78, 1.0, 0.85, 0.85 + 0.15 * fast_pulse)
		var b_pad: float = 10.0
		var rx0: float = minf(apron_inner_x, outer_x) - b_pad
		var rx1: float = maxf(apron_inner_x, outer_x) + b_pad
		var ry0: float = -BAY_HALF_HEIGHT - b_pad
		var ry1: float = BAY_HALF_HEIGHT + b_pad
		var blen: float = 26.0
		# High-contrast corner lock brackets around entire rescue bay + pickup apron
		draw_line(Vector2(rx0, ry0), Vector2(rx0 + blen, ry0), nvg_col, 3.6)
		draw_line(Vector2(rx0, ry0), Vector2(rx0, ry0 + blen), nvg_col, 3.6)
		draw_line(Vector2(rx1, ry0), Vector2(rx1 - blen, ry0), nvg_col, 3.6)
		draw_line(Vector2(rx1, ry0), Vector2(rx1, ry0 + blen), nvg_col, 3.6)
		draw_line(Vector2(rx0, ry1), Vector2(rx0 + blen, ry1), nvg_col, 3.6)
		draw_line(Vector2(rx0, ry1), Vector2(rx0, ry1 - blen), nvg_col, 3.6)
		draw_line(Vector2(rx1, ry1), Vector2(rx1 - blen, ry1), nvg_col, 3.6)
		draw_line(Vector2(rx1, ry1), Vector2(rx1, ry1 - blen), nvg_col, 3.6)
		# Long-range pulsing radar wave
		var sonar_t: float = fmod(_pulse_time * 1.15, 1.0)
		draw_arc(icon_center, 44.0 + sonar_t * 96.0, 0.0, TAU, 36, Color(0.75, 1.0, 0.85, (1.0 - sonar_t) * 0.72), 3.0)

extends Area2D

@onready var sprite: Sprite2D = $Sprite2D

var lane_index: int = 0
var collided: bool = false
var near_miss_awarded: bool = false
var _phase: float = 0.0
var _scatter_vx: float = 0.0
var _scatter_rot: float = 0.0


func scatter(impact_x: float) -> void:
	var dir: float = 1.0 if position.x >= impact_x else -1.0
	if absf(position.x - impact_x) < 12.0:
		dir = -1.0 if randf() < 0.5 else 1.0
	_scatter_vx = dir * randf_range(260.0, 420.0)
	_scatter_rot = dir * randf_range(5.5, 9.0)


func update_hazard(delta: float, ambulance_speed: float) -> void:
	_phase += delta * 9.0
	if collided:
		position.x += _scatter_vx * delta
		position.y += ambulance_speed * 0.82 * delta
		rotation += _scatter_rot * delta
		_scatter_vx = lerpf(_scatter_vx, 0.0, clampf(delta * 2.5, 0.0, 1.0))
		modulate.a = maxf(0.18, modulate.a - delta * 1.1)
	else:
		position.y += ambulance_speed * delta
	queue_redraw()


func _draw() -> void:
	if collided:
		return
	var pulse: float = 0.5 + 0.5 * sin(_phase)
	# Pulsing neon amber/orange hazard aura so cones pop against dark synthwave asphalt
	draw_arc(Vector2.ZERO, 36.0 + pulse * 4.0, 0.0, TAU, 28, Color(1.0, 0.52, 0.08, 0.28 + 0.22 * pulse), 2.5)
	draw_circle(Vector2(-16.0, -14.0), 6.0 + pulse * 3.0, Color(1.0, 0.65, 0.12, 0.26 * pulse))
	draw_circle(Vector2(18.0, 2.0), 6.0 + pulse * 3.0, Color(1.0, 0.65, 0.12, 0.26 * pulse))
	draw_circle(Vector2(-8.0, 18.0), 6.0 + pulse * 3.0, Color(1.0, 0.65, 0.12, 0.26 * pulse))

	if GameState.night_vision_enabled:
		var hot_col := Color(1.0, 0.96, 0.72, 0.80 + 0.20 * pulse)
		var glow_col := Color(1.0, 0.55, 0.15, 0.34 + 0.22 * pulse)
		var hw: float = 44.0
		var hh: float = 40.0
		var blen: float = 14.0
		draw_arc(Vector2.ZERO, 44.0 + pulse * 5.0, 0.0, TAU, 28, glow_col, 4.5)
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				var cx: float = sx * hw
				var cy: float = sy * hh
				draw_line(Vector2(cx, cy), Vector2(cx - sx * blen, cy), hot_col, 2.8)
				draw_line(Vector2(cx, cy), Vector2(cx, cy - sy * blen), hot_col, 2.8)
		var nvg_font: Font = UITheme.get_bold_font()
		if nvg_font != null:
			var tag := "CONES"
			var fsz: int = 13
			var tsz: Vector2 = nvg_font.get_string_size(tag, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz)
			var tpos := Vector2(-tsz.x * 0.5, -hh - 8.0)
			draw_string_outline(nvg_font, tpos, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 3, Color(0.0, 0.05, 0.01, 0.95))
			draw_string(nvg_font, tpos, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, hot_col)

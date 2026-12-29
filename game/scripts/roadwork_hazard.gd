extends Area2D

@onready var sprite: Sprite2D = $Sprite2D

var lane_index: int = 0
var collided: bool = false
var near_miss_awarded: bool = false
var _phase: float = 0.0


func update_hazard(delta: float, ambulance_speed: float) -> void:
	_phase += delta * 10.0
	position.y += ambulance_speed * delta
	queue_redraw()


func _draw() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_phase)
	# Flashing neon orange caution beacons on left and right posts
	draw_circle(Vector2(-38.0, -6.0), 12.0 + pulse * 6.0, Color(1.0, 0.48, 0.05, 0.35 * pulse))
	draw_circle(Vector2(38.0, -6.0), 12.0 + pulse * 6.0, Color(1.0, 0.48, 0.05, 0.35 * pulse))
	draw_circle(Vector2(-38.0, -6.0), 4.5, Color(1.0, 0.85, 0.25, 0.9 * pulse))
	draw_circle(Vector2(38.0, -6.0), 4.5, Color(1.0, 0.85, 0.25, 0.9 * pulse))

	if GameState.night_vision_enabled and not collided:
		var hot_col := Color(1.0, 0.96, 0.72, 0.82 + 0.18 * pulse)
		var glow_col := Color(1.0, 0.55, 0.15, 0.35 + 0.25 * pulse)
		var hw: float = 54.0
		var hh: float = 34.0
		var blen: float = 16.0
		draw_rect(Rect2(-hw, -hh, hw * 2.0, hh * 2.0), glow_col, false, 6.0)
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				var cx: float = sx * hw
				var cy: float = sy * hh
				draw_line(Vector2(cx, cy), Vector2(cx - sx * blen, cy), hot_col, 3.0)
				draw_line(Vector2(cx, cy), Vector2(cx, cy - sy * blen), hot_col, 3.0)
		# Pulsing diamond reticle at center
		var dr: float = 16.0 + pulse * 5.0
		var dpts := PackedVector2Array([
			Vector2(0.0, -dr), Vector2(dr, 0.0), Vector2(0.0, dr), Vector2(-dr, 0.0), Vector2(0.0, -dr)
		])
		draw_polyline(dpts, hot_col, 2.2)
		var nvg_font: Font = UITheme.get_bold_font()
		if nvg_font != null:
			var tag := "ROADWORK"
			var fsz: int = 14
			var tsz: Vector2 = nvg_font.get_string_size(tag, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz)
			var tpos := Vector2(-tsz.x * 0.5, -hh - 8.0)
			draw_string_outline(nvg_font, tpos, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 3, Color(0.0, 0.05, 0.01, 0.95))
			draw_string(nvg_font, tpos, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, hot_col)

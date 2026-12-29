extends Area2D

@onready var sprite: Sprite2D = $Sprite2D

var lane_index: int = 0
var triggered: bool = false
var _phase: float = 0.0


func _ready() -> void:
	_phase = randf_range(0.0, TAU)
	if sprite != null:
		sprite.rotation = randf_range(0.0, TAU)


func update_oil_slick(delta: float, ambulance_speed: float) -> void:
	_phase += delta * 5.5
	position.y += ambulance_speed * delta
	queue_redraw()


func _draw() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_phase)
	# Subtle shimmering iridescent neon rim rings on asphalt
	draw_arc(Vector2.ZERO, 44.0 + pulse * 3.0, 0.0, TAU, 32, Color(0.88, 0.18, 1.0, 0.24 + 0.18 * pulse), 2.2)
	draw_arc(Vector2.ZERO, 32.0 - pulse * 2.0, 0.0, TAU, 28, Color(0.0, 0.92, 1.0, 0.22 + 0.16 * (1.0 - pulse)), 1.8)
	if triggered:
		draw_arc(Vector2.ZERO, 50.0, 0.0, TAU, 32, Color(0.0, 0.96, 1.0, 0.45), 3.0)

	if GameState.night_vision_enabled and not triggered:
		var hot_col := Color(0.95, 1.0, 0.72, 0.80 + 0.20 * pulse)
		var glow_col := Color(0.85, 1.0, 0.35, 0.32 + 0.22 * pulse)
		var r_outer: float = 48.0 + pulse * 5.0
		draw_arc(Vector2.ZERO, r_outer, 0.0, TAU, 32, glow_col, 5.0)
		draw_arc(Vector2.ZERO, r_outer, 0.0, TAU, 32, hot_col, 2.4)
		# Crosshair ticks around oil perimeter
		for ang in [0.0, PI * 0.5, PI, PI * 1.5]:
			var dir := Vector2(cos(ang), sin(ang))
			draw_line(dir * (r_outer - 8.0), dir * (r_outer + 8.0), hot_col, 2.6)
		var nvg_font: Font = UITheme.get_bold_font()
		if nvg_font != null:
			var tag := "OIL SLICK"
			var fsz: int = 13
			var tsz: Vector2 = nvg_font.get_string_size(tag, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz)
			var tpos := Vector2(-tsz.x * 0.5, -r_outer - 10.0)
			draw_string_outline(nvg_font, tpos, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 3, Color(0.0, 0.05, 0.01, 0.95))
			draw_string(nvg_font, tpos, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, hot_col)

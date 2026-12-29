extends Area2D

@export var time_heal_seconds: float = 5.0
@export var bonus_credits: int = 85
@export var score_bonus: float = 250.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var lane_index: int = 0
var collected: bool = false
var _drop_progress: float = 0.0
var _pulse_time: float = 0.0
var _collect_flash: float = 0.0
var _base_sprite_scale: float = 0.24
var _font: Font


func _ready() -> void:
	_font = UITheme.get_bold_font()
	_pulse_time = randf_range(0.0, TAU)
	if sprite != null:
		sprite.scale = Vector2(_base_sprite_scale * 1.65, _base_sprite_scale * 1.65)
		sprite.modulate = Color(1.0, 1.0, 1.0, 0.72)


func setup(p_lane_index: int) -> void:
	lane_index = p_lane_index
	collected = false
	_drop_progress = 0.0
	_collect_flash = 0.0
	queue_redraw()


func is_collectible() -> bool:
	return not collected and _drop_progress >= 0.25


func mark_collected() -> void:
	if collected:
		return
	collected = true
	_collect_flash = 1.0
	if collision_shape != null:
		collision_shape.set_deferred("disabled", true)
	if sprite != null:
		sprite.visible = false
	queue_redraw()


func update_crate(delta: float, ambulance_speed: float) -> void:
	_pulse_time += delta
	if collected:
		position.y += ambulance_speed * 0.45 * delta
		_collect_flash = maxf(0.0, _collect_flash - delta * 3.4)
		if _collect_flash <= 0.01:
			queue_free()
			return
		queue_redraw()
		return

	if _drop_progress < 1.0:
		_drop_progress = minf(1.0, _drop_progress + delta * 2.15)
		var ease_t: float = 1.0 - pow(1.0 - _drop_progress, 3.0)
		var sc: float = lerpf(_base_sprite_scale * 1.7, _base_sprite_scale, ease_t)
		if sprite != null:
			sprite.scale = Vector2(sc, sc)
			sprite.modulate = Color(1.0, 1.0, 1.0, lerpf(0.62, 1.0, ease_t))
		# Slight forward drift while parachuting down, then locks onto the highway asphalt
		position.y += ambulance_speed * lerpf(0.32, 1.0, ease_t) * delta
	else:
		position.y += ambulance_speed * delta
		if sprite != null:
			var bob: float = 1.0 + 0.05 * sin(_pulse_time * 7.5)
			sprite.scale = Vector2(_base_sprite_scale * bob, _base_sprite_scale * bob)

	queue_redraw()


func _draw() -> void:
	if collected:
		if _collect_flash > 0.01:
			var r: float = 28.0 + (1.0 - _collect_flash) * 92.0
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(0.25, 1.0, 0.56, _collect_flash * 0.95), 5.0)
			draw_arc(Vector2.ZERO, r * 0.68, 0.0, TAU, 28, Color(0.0, 0.94, 1.0, _collect_flash * 0.85), 3.0)
		return

	var pulse: float = 0.5 + 0.5 * sin(_pulse_time * 9.0)
	var green_col: Color = UITheme.COL_GREEN
	var cyan_col: Color = UITheme.COL_CYAN

	if _drop_progress < 1.0:
		# Shrinking neon drop-zone landing ring while crate descends from chopper
		var drop_r: float = lerpf(62.0, 34.0, _drop_progress)
		draw_arc(Vector2.ZERO, drop_r, 0.0, TAU, 32, Color(cyan_col.r, cyan_col.g, cyan_col.b, 0.72), 2.5)
		draw_circle(Vector2.ZERO, 34.0, Color(green_col.r, green_col.g, green_col.b, 0.16))
	else:
		# Expanding beacon pulse ring on the highway lane
		var ring_t: float = fmod(_pulse_time * 1.6, 1.0)
		var ring_r: float = 28.0 + ring_t * 36.0
		var ring_a: float = (1.0 - ring_t) * 0.72
		draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 32, Color(green_col.r, green_col.g, green_col.b, ring_a), 2.6)

	# Glowing soft pad beneath crate
	draw_circle(Vector2.ZERO, 38.0 + pulse * 4.0, Color(green_col.r, green_col.g, green_col.b, 0.16 + 0.10 * pulse))
	draw_arc(Vector2.ZERO, 36.0 + pulse * 3.0, 0.0, TAU, 28, Color(cyan_col.r, cyan_col.g, cyan_col.b, 0.48 + 0.25 * pulse), 2.0)

	# Crisp world-space pickup callout label
	if _font != null:
		var lbl: String = "+%.0fs HEALTH" % time_heal_seconds
		var fsize: int = 16
		var tsize: Vector2 = _font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
		var draw_pos := Vector2(-tsize.x * 0.5, 50.0)
		draw_string_outline(_font, draw_pos, lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, 4, Color(0.01, 0.02, 0.06, 0.95))
		draw_string(_font, draw_pos, lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, green_col)

	if GameState.night_vision_enabled:
		var nvg_col := Color(0.82, 1.0, 0.88, 0.85 + 0.15 * pulse)
		var r_box: float = 46.0 + pulse * 4.0
		var blen: float = 15.0
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				var cx: float = sx * r_box
				var cy: float = sy * r_box
				draw_line(Vector2(cx, cy), Vector2(cx - sx * blen, cy), nvg_col, 3.0)
				draw_line(Vector2(cx, cy), Vector2(cx, cy - sy * blen), nvg_col, 3.0)
		# Rotating diamond reticle
		var d_r: float = 52.0 + pulse * 6.0
		var dpts := PackedVector2Array([
			Vector2(0.0, -d_r), Vector2(d_r, 0.0), Vector2(0.0, d_r), Vector2(-d_r, 0.0), Vector2(0.0, -d_r)
		])
		draw_polyline(dpts, Color(0.75, 1.0, 0.82, 0.52 + 0.30 * pulse), 2.2)

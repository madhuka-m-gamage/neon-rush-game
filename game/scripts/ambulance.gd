extends Area2D

signal siren_burst_triggered(origin: Vector2, radius: float)
signal hit_obstacle(is_roadwork: bool)
signal hit_cones
signal oil_slick_entered

@export var min_x: float = -182.0
@export var max_x: float = 182.0
@export var siren_radius: float = 340.0
@export var hit_invuln_duration: float = 1.15
@export var hit_slowdown_factor: float = 0.42

@onready var sprite: Sprite2D = $Sprite2D

var lateral_velocity: float = 0.0
var invuln_timer: float = 0.0
var slip_timer: float = 0.0
var _slip_drift_vx: float = 0.0
var _slip_wobble_phase: float = 0.0
var siren_cooldown_timer: float = 0.0
var siren_cooldown_max: float = 7.2
var bonus_siren_charges: int = 0
var active_shields: int = 0
var _shield_flash_timer: float = 0.0
var _light_phase: float = 0.0
var _beacon_angle: float = 0.0
var _lightbar_style: String = "classic_strobe"
var _siren_fx_timer: float = 0.0
var _current_forward_speed: float = 760.0
var _shockwaves: Array[Dictionary] = []
var _trail_points: Array[Dictionary] = []
var _afterimages: Array[Dictionary] = []
var _afterimage_spawn_accum: float = 0.0
var _trail_color: Color = Color(0.0, 0.85, 1.0, 0.7)
var _glow_color: Color = Color(0.0, 0.94, 1.0, 1.0)
var _base_tint: Color = Color(1.0, 1.0, 1.0, 1.0)
var _touch_target_x: float = 0.0
var _touch_active: bool = false
var _tilt_steer_axis: float = 0.0
var _steer_input: float = 0.0
var _autopilot: bool = true
var _auto_target_x: float = 0.0
var _auto_timer: float = 0.0
var _lightbar_overlay: Node2D


func _ready() -> void:
	_lightbar_overlay = Node2D.new()
	_lightbar_overlay.name = "LightbarOverlay"
	_lightbar_overlay.z_index = 2
	_lightbar_overlay.draw.connect(_draw_lightbar_overlay)
	add_child(_lightbar_overlay)
	apply_paint_from_state()
	refresh_upgrades()


func apply_paint_from_state() -> void:
	var p: Dictionary = GameState.get_selected_paint_data()
	_base_tint = p.get("tint", Color.WHITE)
	_glow_color = p.get("glow", Color(0.0, 0.94, 1.0, 1.0))
	_trail_color = p.get("trail", Color(0.0, 0.85, 1.0, 0.7))
	_lightbar_style = GameState.selected_lightbar
	if sprite != null:
		sprite.modulate = _base_tint


func refresh_upgrades() -> void:
	siren_cooldown_max = GameState.get_siren_cooldown()
	siren_cooldown_timer = minf(siren_cooldown_timer, siren_cooldown_max)
	_lightbar_style = GameState.selected_lightbar


func reset_for_run(start_y: float) -> void:
	position = Vector2(55.0, start_y)
	lateral_velocity = 0.0
	rotation = 0.0
	invuln_timer = 0.0
	slip_timer = 0.0
	_slip_drift_vx = 0.0
	_slip_wobble_phase = 0.0
	_siren_fx_timer = 0.0
	_shield_flash_timer = 0.0
	active_shields = GameState.get_starting_crash_shields()
	bonus_siren_charges = GameState.get_starting_bonus_siren_charges()
	refresh_upgrades()
	siren_cooldown_timer = 0.0
	_shockwaves.clear()
	_trail_points.clear()
	_afterimages.clear()
	_afterimage_spawn_accum = 0.0
	_touch_active = false
	_tilt_steer_axis = 0.0
	_steer_input = 0.0
	_autopilot = false
	apply_paint_from_state()


func set_autopilot(enabled: bool) -> void:
	_autopilot = enabled
	_touch_active = false
	_tilt_steer_axis = 0.0
	_steer_input = 0.0
	if enabled:
		active_shields = GameState.get_starting_crash_shields()


func set_touch_steer_x(world_x: float) -> void:
	_touch_active = true
	_touch_target_x = clampf(world_x, min_x, max_x)


func clear_touch_steer() -> void:
	_touch_active = false


func set_tilt_steer_axis(axis: float) -> void:
	_tilt_steer_axis = clampf(axis, -1.0, 1.0)


func get_steer_input() -> float:
	return _steer_input


func is_slipping() -> bool:
	return slip_timer > 0.0 and not _autopilot


func get_siren_charge_ratio() -> float:
	if siren_cooldown_max <= 0.01:
		return 1.0
	return clampf(1.0 - (siren_cooldown_timer / siren_cooldown_max), 0.0, 1.0)


func get_bonus_siren_charges() -> int:
	return bonus_siren_charges


func is_siren_ready() -> bool:
	return siren_cooldown_timer <= 0.0 or bonus_siren_charges > 0


func get_siren_fx_ratio() -> float:
	return clampf(_siren_fx_timer / 1.15, 0.0, 1.0)


func try_trigger_siren() -> bool:
	if _autopilot or not is_siren_ready():
		return false
	if siren_cooldown_timer <= 0.0:
		siren_cooldown_timer = siren_cooldown_max
	elif bonus_siren_charges > 0:
		bonus_siren_charges -= 1
	_siren_fx_timer = 1.15
	_shockwaves.append({
		"radius": 28.0,
		"max_radius": siren_radius,
		"alpha": 1.0,
	})
	_shockwaves.append({
		"radius": 10.0,
		"max_radius": siren_radius * 0.78,
		"alpha": 0.85,
	})
	AudioManager.play_sfx("siren_burst", -1.5, randf_range(0.97, 1.04))
	siren_burst_triggered.emit(global_position, siren_radius)
	return true


func trigger_shield_absorb(remaining_shields: int) -> void:
	active_shields = maxi(0, remaining_shields)
	invuln_timer = 0.85
	_shield_flash_timer = 0.45
	_shockwaves.append({
		"radius": 22.0,
		"max_radius": 150.0,
		"alpha": 0.9,
	})
	AudioManager.play_sfx("near_miss", -2.0, 1.28)


func apply_collision_impact(is_roadwork: bool) -> bool:
	if invuln_timer > 0.0:
		return false
	invuln_timer = hit_invuln_duration
	AudioManager.play_sfx("crash", -1.0, randf_range(0.92, 1.08))
	hit_obstacle.emit(is_roadwork)
	return true


func apply_cone_impact() -> bool:
	if invuln_timer > 0.0:
		return false
	invuln_timer = 0.72
	AudioManager.play_sfx("cone_hit", -2.5, randf_range(0.92, 1.12))
	hit_cones.emit()
	return true


func apply_oil_slip(duration: float = 1.45) -> void:
	var was_slipping: bool = slip_timer > 0.15
	slip_timer = maxf(slip_timer, duration)
	var dir: float = 1.0 if lateral_velocity > 20.0 else (-1.0 if lateral_velocity < -20.0 else (-1.0 if randf() < 0.5 else 1.0))
	_slip_drift_vx = dir * randf_range(185.0, 245.0)
	_slip_wobble_phase = 0.0
	if not was_slipping:
		AudioManager.play_sfx("oil_slip", -4.5, randf_range(0.94, 1.08))
		oil_slick_entered.emit()


func update_ambulance(delta: float, forward_speed: float) -> void:
	_current_forward_speed = forward_speed
	_light_phase += delta * 14.0
	_beacon_angle = fmod(_beacon_angle + delta * 6.8, TAU)
	if invuln_timer > 0.0:
		invuln_timer = maxf(0.0, invuln_timer - delta)
	if _shield_flash_timer > 0.0:
		_shield_flash_timer = maxf(0.0, _shield_flash_timer - delta)
	if _siren_fx_timer > 0.0:
		_siren_fx_timer = maxf(0.0, _siren_fx_timer - delta)
	if slip_timer > 0.0:
		slip_timer = maxf(0.0, slip_timer - delta)
		_slip_wobble_phase += delta * 18.0
	if siren_cooldown_timer > 0.0:
		siren_cooldown_timer = maxf(0.0, siren_cooldown_timer - delta)

	var max_lat_speed: float = GameState.get_handling_speed_px()
	var target_vx: float = 0.0

	if _autopilot:
		_auto_timer -= delta
		if _auto_timer <= 0.0:
			_auto_timer = randf_range(1.2, 2.4)
			var lanes: Array[float] = [-165.0, -55.0, 55.0, 165.0]
			_auto_target_x = lanes[randi() % lanes.size()]
		var diff: float = _auto_target_x - position.x
		if absf(diff) > 6.0:
			target_vx = clampf(diff * 4.5, -260.0, 260.0)
		_steer_input = clampf(target_vx / 260.0, -1.0, 1.0)
	else:
		var axis: float = Input.get_axis("steer_left", "steer_right")
		if absf(axis) > 0.05:
			_touch_active = false
			target_vx = axis * max_lat_speed
			_steer_input = clampf(axis, -1.0, 1.0)
		elif _touch_active:
			var diff_t: float = _touch_target_x - position.x
			if absf(diff_t) > 5.0:
				target_vx = clampf(diff_t * 10.0, -max_lat_speed * 1.15, max_lat_speed * 1.15)
				_steer_input = clampf(target_vx / maxf(max_lat_speed, 1.0), -1.0, 1.0)
			else:
				target_vx = 0.0
				_steer_input = 0.0
		elif absf(_tilt_steer_axis) > 0.005:
			target_vx = _tilt_steer_axis * max_lat_speed * 1.15
			_steer_input = _tilt_steer_axis
		else:
			_steer_input = 0.0

	var is_slipping: bool = slip_timer > 0.0 and not _autopilot
	var accel: float = 4.2 if is_slipping else 16.5
	if is_slipping:
		var slip_ratio: float = clampf(slip_timer / 1.45, 0.0, 1.0)
		target_vx = target_vx * 0.72 + _slip_drift_vx * slip_ratio

	lateral_velocity = lerpf(lateral_velocity, target_vx, clampf(delta * accel, 0.0, 1.0))
	position.x = clampf(position.x + lateral_velocity * delta, min_x, max_x)
	if (position.x <= min_x + 0.5 and lateral_velocity < 0.0) or (position.x >= max_x - 0.5 and lateral_velocity > 0.0):
		lateral_velocity = 0.0

	# Dynamic banking tilt when steering (+ fishtail wobble when hydroplaning on oil)
	var target_rot: float = clampf(lateral_velocity / maxf(max_lat_speed, 1.0), -1.0, 1.0) * 0.14
	if is_slipping:
		target_rot += sin(_slip_wobble_phase) * 0.15 * clampf(slip_timer, 0.0, 1.0)
	rotation = lerpf(rotation, target_rot, clampf(delta * 14.0, 0.0, 1.0))

	# Hitstun blink, shield flash, or oil-slip iridescent tint feedback
	if sprite != null:
		if _shield_flash_timer > 0.0:
			var s_pulse: float = 0.5 + 0.5 * sin(_shield_flash_timer * 32.0)
			sprite.modulate = _base_tint.lerp(Color(0.35, 1.55, 1.65, 1.0), 0.65 * s_pulse)
		elif invuln_timer > 0.0:
			var blink: bool = fmod(invuln_timer * 18.0, 1.0) > 0.45
			sprite.modulate = Color(1.6, 0.45, 0.45, 0.9) if blink else Color(_base_tint.r, _base_tint.g, _base_tint.b, 0.45)
		elif is_slipping:
			var shimmer: float = 0.5 + 0.5 * sin(_slip_wobble_phase * 1.4)
			sprite.modulate = _base_tint.lerp(Color(0.85, 0.55, 1.35, 1.0), 0.35 * shimmer)
		else:
			sprite.modulate = _base_tint

	# Update exhaust neon trail in local space
	var max_trail_y: float = 250.0 if _siren_fx_timer > 0.0 else 210.0
	for i in range(_trail_points.size() - 1, -1, -1):
		var tp: Dictionary = _trail_points[i]
		tp["y"] = float(tp["y"]) + forward_speed * delta
		tp["x"] = float(tp["x"]) - lateral_velocity * delta * 0.25
		if float(tp["y"]) > max_trail_y:
			_trail_points.remove_at(i)
	_trail_points.insert(0, {"x": 0.0, "y": 54.0})
	if _trail_points.size() > 18:
		_trail_points.resize(18)

	# Motion-blur afterimage trail at high speeds or during Siren Burst
	var speed_ratio: float = clampf((forward_speed - 780.0) / 420.0, 0.0, 1.0)
	var siren_ratio: float = get_siren_fx_ratio()
	var blur_intensity: float = maxf(speed_ratio * 0.72, siren_ratio)
	for i in range(_afterimages.size() - 1, -1, -1):
		var ai: Dictionary = _afterimages[i]
		ai["y"] = float(ai["y"]) + forward_speed * delta * 0.42
		ai["x"] = float(ai["x"]) - lateral_velocity * delta * 0.35
		ai["life"] = float(ai["life"]) - delta
		if float(ai["life"]) <= 0.0:
			_afterimages.remove_at(i)

	if blur_intensity > 0.12 and not _autopilot:
		var spawn_interval: float = lerpf(0.055, 0.024, blur_intensity)
		_afterimage_spawn_accum += delta
		if _afterimage_spawn_accum >= spawn_interval:
			_afterimage_spawn_accum = 0.0
			var use_magenta: bool = siren_ratio > 0.15 and (_afterimages.size() % 2 == 0)
			var ghost_col: Color = Color(1.0, 0.17, 0.84, 1.0) if use_magenta else _glow_color
			_afterimages.append({
				"x": 0.0,
				"y": 6.0,
				"rot": 0.0,
				"life": lerpf(0.11, 0.19, blur_intensity),
				"max_life": lerpf(0.11, 0.19, blur_intensity),
				"color": ghost_col,
				"alpha": lerpf(0.18, 0.42, blur_intensity),
			})
			if _afterimages.size() > 6:
				_afterimages.remove_at(0)

	# Update expanding siren shockwave rings
	for i in range(_shockwaves.size() - 1, -1, -1):
		var sw: Dictionary = _shockwaves[i]
		sw["radius"] = float(sw["radius"]) + 960.0 * delta
		var progress: float = float(sw["radius"]) / float(sw["max_radius"])
		sw["alpha"] = clampf(1.0 - progress, 0.0, 1.0)
		if progress >= 1.0:
			_shockwaves.remove_at(i)

	queue_redraw()
	if _lightbar_overlay != null:
		_lightbar_overlay.queue_redraw()


func _draw() -> void:
	var speed_ratio: float = clampf((_current_forward_speed - 760.0) / 460.0, 0.0, 1.0)
	var siren_ratio: float = get_siren_fx_ratio()
	var boost_fx: float = maxf(speed_ratio, siren_ratio)

	# Motion-blur neon afterimage silhouettes behind the ambulance
	if sprite != null and sprite.texture != null and not _afterimages.is_empty():
		var tex: Texture2D = sprite.texture
		var base_sz: Vector2 = tex.get_size() * sprite.scale
		for ai in _afterimages:
			var life_t: float = clampf(float(ai["life"]) / maxf(0.01, float(ai["max_life"])), 0.0, 1.0)
			var col: Color = ai["color"]
			var a: float = float(ai["alpha"]) * life_t * life_t
			var stretch_y: float = 1.0 + (1.0 - life_t) * (0.22 + siren_ratio * 0.25)
			var draw_sz := Vector2(base_sz.x * (0.94 + life_t * 0.06), base_sz.y * stretch_y)
			var pos := Vector2(float(ai["x"]), float(ai["y"]))
			draw_texture_rect(tex, Rect2(pos - draw_sz * 0.5, draw_sz), false, Color(col.r, col.g, col.b, a))

	# Pulsing Neon Underglow (rendered beneath chassis when selected)
	if _lightbar_style == "neon_underglow":
		var under_pulse: float = 0.55 + 0.45 * sin(_light_phase * 0.45)
		var under_col: Color = _glow_color.lerp(Color(1.0, 0.17, 0.84, 1.0), 0.35 + 0.35 * sin(_light_phase * 0.22))
		var rx: float = 34.0 + under_pulse * 12.0
		var ry: float = 64.0 + under_pulse * 16.0
		for layer_i in range(3):
			var mult: float = 1.35 - float(layer_i) * 0.25
			var alpha: float = (0.14 + 0.14 * float(layer_i)) * (0.65 + 0.35 * under_pulse)
			var pts := PackedVector2Array()
			for seg in range(24):
				var ang: float = (TAU * float(seg)) / 24.0
				pts.append(Vector2(cos(ang) * rx * mult, sin(ang) * ry * mult))
			draw_colored_polygon(pts, Color(under_col.r, under_col.g, under_col.b, alpha))
		# Crisp neon under-chassis rim line
		var rim_pts := PackedVector2Array()
		for seg in range(25):
			var ang: float = (TAU * float(seg)) / 24.0
			rim_pts.append(Vector2(cos(ang) * 32.0, sin(ang) * 60.0))
		draw_polyline(rim_pts, Color(under_col.r, under_col.g, under_col.b, 0.72 * under_pulse + 0.2), 2.5)

	# Neon dual exhaust & high-speed plasma tire ribbons behind the ambulance
	if _trail_points.size() >= 2:
		var use_slip_col: bool = slip_timer > 0.0 and not _autopilot
		for wheel_x in [-16.0, 16.0]:
			for i in range(_trail_points.size() - 1):
				var t: float = 1.0 - float(i) / float(_trail_points.size())
				var tp1: Dictionary = _trail_points[i]
				var tp2: Dictionary = _trail_points[i + 1]
				var p1 := Vector2(wheel_x + float(tp1["x"]), float(tp1["y"]))
				var p2 := Vector2(wheel_x + float(tp2["x"]), float(tp2["y"]))
				var base_col: Color = Color(0.88, 0.22, 1.0, 1.0) if use_slip_col else _trail_color
				if siren_ratio > 0.05 and not use_slip_col:
					base_col = base_col.lerp(Color(1.0, 0.17, 0.84, 1.0), siren_ratio * 0.75)
				# Wide soft neon bloom
				var outer_w: float = (9.5 if use_slip_col else (7.0 + boost_fx * 5.5)) * t + 1.5
				draw_line(p1, p2, Color(base_col.r, base_col.g, base_col.b, t * (0.28 + boost_fx * 0.26)), outer_w)
				# Hot core neon line
				var core_w: float = (4.0 + boost_fx * 2.5) * t + 0.8
				draw_line(p1, p2, Color(minf(1.0, base_col.r + 0.35), minf(1.0, base_col.g + 0.35), minf(1.0, base_col.b + 0.35), t * (0.55 + boost_fx * 0.35)), core_w)

		# Extra outer plasma streak ribbons during high speed / siren burst
		if boost_fx > 0.22 and not _autopilot:
			for wing_x in [-24.0, 24.0]:
				var seg_limit: int = mini(_trail_points.size() - 1, 10)
				for i in range(seg_limit):
					var t: float = 1.0 - float(i) / float(seg_limit)
					var tp1: Dictionary = _trail_points[i]
					var tp2: Dictionary = _trail_points[i + 1]
					var p1 := Vector2(wing_x + float(tp1["x"]) * 1.15, float(tp1["y"]) - 8.0)
					var p2 := Vector2(wing_x + float(tp2["x"]) * 1.15, float(tp2["y"]) - 8.0)
					var wing_col: Color = Color(1.0, 0.2, 0.86, t * boost_fx * 0.55) if siren_ratio > 0.1 else Color(_glow_color.r, _glow_color.g, _glow_color.b, t * boost_fx * 0.42)
					draw_line(p1, p2, wing_col, 2.2 * t + 0.6)

	# Active Paramedic Crew Crash Shield aura (Dr. Elena Vance)
	if active_shields > 0:
		var sh_pulse: float = 0.65 + 0.35 * sin(_light_phase * 0.55)
		var sh_col := Color(0.0, 0.96, 1.0, 0.20 + 0.14 * sh_pulse)
		draw_arc(Vector2.ZERO, 56.0, 0.0, TAU, 36, Color(0.0, 0.96, 1.0, 0.12 * sh_pulse), 9.0)
		draw_arc(Vector2.ZERO, 56.0, 0.0, TAU, 36, sh_col, 2.4)
		if active_shields >= 2:
			draw_arc(Vector2.ZERO, 62.0, _beacon_angle, _beacon_angle + PI * 0.7, 18, Color(0.45, 1.0, 1.0, 0.55), 2.0)
			draw_arc(Vector2.ZERO, 62.0, _beacon_angle + PI, _beacon_angle + PI * 1.7, 18, Color(0.45, 1.0, 1.0, 0.55), 2.0)

	# Hydroplane oil-slip warning ring around chassis
	if slip_timer > 0.0 and not _autopilot:
		var s_alpha: float = clampf(slip_timer / 1.45, 0.0, 1.0) * 0.55
		draw_arc(Vector2.ZERO, 48.0, 0.0, TAU, 32, Color(0.88, 0.24, 1.0, s_alpha), 2.5)

	# Forward glowing headlight beams
	var beam_col := Color(_glow_color.r, _glow_color.g, _glow_color.b, 0.14 + siren_ratio * 0.08)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-19.0, -52.0),
		Vector2(-52.0, -210.0),
		Vector2(-2.0, -210.0),
		Vector2(-10.0, -52.0),
	]), beam_col)
	draw_colored_polygon(PackedVector2Array([
		Vector2(10.0, -52.0),
		Vector2(2.0, -210.0),
		Vector2(52.0, -210.0),
		Vector2(19.0, -52.0),
	]), beam_col)

	# Expanding Siren Burst neon shockwave rings
	for sw in _shockwaves:
		var r: float = float(sw["radius"])
		var a: float = float(sw["alpha"])
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(0.0, 0.96, 1.0, a * 0.42), 14.0)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(1.0, 0.22, 0.86, a * 0.88), 4.0)
		draw_arc(Vector2.ZERO, maxf(4.0, r - 10.0), 0.0, TAU, 48, Color(1.0, 1.0, 1.0, a * 0.72), 2.0)


func _draw_lightbar_overlay() -> void:
	if _lightbar_overlay == null:
		return
	var bar_y: float = -10.0
	if _lightbar_style == "classic_strobe":
		# Rapid alternating red/cyan emergency roof strobe flashes
		var red_on: float = 0.5 + 0.5 * sin(_light_phase)
		var blue_on: float = 0.5 + 0.5 * sin(_light_phase + PI)
		_lightbar_overlay.draw_circle(Vector2(-11.0, bar_y), 19.0 + red_on * 15.0, Color(1.0, 0.14, 0.24, 0.26 * red_on))
		_lightbar_overlay.draw_circle(Vector2(-11.0, bar_y), 7.5 + red_on * 4.5, Color(1.0, 0.35, 0.42, 0.65 * red_on))
		_lightbar_overlay.draw_circle(Vector2(-11.0, bar_y), 3.0 + red_on * 2.0, Color(1.0, 0.95, 0.95, 0.85 * red_on))
		_lightbar_overlay.draw_circle(Vector2(11.0, bar_y), 19.0 + blue_on * 15.0, Color(0.08, 0.62, 1.0, 0.26 * blue_on))
		_lightbar_overlay.draw_circle(Vector2(11.0, bar_y), 7.5 + blue_on * 4.5, Color(0.32, 0.85, 1.0, 0.65 * blue_on))
		_lightbar_overlay.draw_circle(Vector2(11.0, bar_y), 3.0 + blue_on * 2.0, Color(0.92, 0.98, 1.0, 0.85 * blue_on))
	elif _lightbar_style == "rotating_beacon":
		# Dual counter-rotating sweeping light cones
		var origin_l := Vector2(-10.0, bar_y)
		var origin_r := Vector2(10.0, bar_y)
		var beam_len: float = 78.0
		var cone_half: float = 0.30
		for pair_i in range(2):
			var orig: Vector2 = origin_l if pair_i == 0 else origin_r
			var ang: float = _beacon_angle if pair_i == 0 else -_beacon_angle + PI * 0.5
			var col: Color = Color(1.0, 0.18, 0.36, 0.30) if pair_i == 0 else Color(0.0, 0.92, 1.0, 0.30)
			var core_col: Color = Color(1.0, 0.45, 0.58, 0.85) if pair_i == 0 else Color(0.45, 0.98, 1.0, 0.85)
			for side in [0.0, PI]:
				var a0: float = ang + side - cone_half
				var a1: float = ang + side + cone_half
				var p1: Vector2 = orig + Vector2(cos(a0), sin(a0)) * beam_len
				var p2: Vector2 = orig + Vector2(cos(a1), sin(a1)) * beam_len
				_lightbar_overlay.draw_colored_polygon(PackedVector2Array([orig, p1, p2]), col)
			_lightbar_overlay.draw_circle(orig, 7.0, core_col)
			_lightbar_overlay.draw_circle(orig, 3.2, Color(1.0, 1.0, 1.0, 0.92))
	elif _lightbar_style == "neon_underglow":
		# Soft synced roof accent strip complementing the pulsing chassis underglow
		var pulse: float = 0.55 + 0.45 * sin(_light_phase * 0.45)
		var col: Color = _glow_color.lerp(Color(1.0, 0.17, 0.84, 1.0), 0.4)
		_lightbar_overlay.draw_line(Vector2(-14.0, bar_y), Vector2(14.0, bar_y), Color(col.r, col.g, col.b, 0.35 + 0.35 * pulse), 7.0)
		_lightbar_overlay.draw_line(Vector2(-12.0, bar_y), Vector2(12.0, bar_y), Color(1.0, 1.0, 1.0, 0.55 + 0.35 * pulse), 2.5)


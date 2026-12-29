extends Node2D

signal sweep_clear_requested(chopper_pos: Vector2, searchlight_pos: Vector2, target_lane_idx: int)
signal drop_crate_requested(lane_idx: int, drop_pos: Vector2)
signal escort_finished

enum Phase { INBOUND, ESCORT, OUTBOUND }

const LANE_CENTERS: Array[float] = [-165.0, -55.0, 55.0, 165.0]
const ROTOR_HUB_LOCAL := Vector2(0.0, -34.0)

@export var escort_duration: float = 9.5
@export var crate_drop_interval: float = 2.35
@export var sweep_interval: float = 0.22

@onready var hull_sprite: Sprite2D = $HullSprite
@onready var rotor_overlay: Node2D = $RotorOverlay

var phase: Phase = Phase.INBOUND
var escort_time_left: float = 9.5
var _phase_timer: float = 0.0
var _rotor_angle: float = 0.0
var _nav_blink_time: float = 0.0
var _target_lane_idx: int = 1
var _lane_switch_timer: float = 1.4
var _crate_drop_timer: float = 1.25
var _sweep_timer: float = 0.15
var _entry_side: float = 1.0
var _hover_y: float = -80.0
var _velocity_x: float = 0.0
var _searchlight_offset: Vector2 = Vector2(0.0, -220.0)
var _pulse_beams: Array[Dictionary] = []
var _last_crate_lane: int = -1


func _ready() -> void:
	if rotor_overlay != null:
		rotor_overlay.draw.connect(_on_draw_rotor)


func setup(amb_y: float, top_y: float, duration_sec: float = 9.5) -> void:
	escort_duration = maxf(5.0, duration_sec)
	escort_time_left = escort_duration
	phase = Phase.INBOUND
	_phase_timer = 0.0
	_entry_side = -1.0 if randf() < 0.5 else 1.0
	_hover_y = clampf(amb_y - 255.0, top_y + 190.0, amb_y - 180.0)
	_target_lane_idx = 1 if _entry_side < 0.0 else 2
	position = Vector2(_entry_side * 660.0, top_y - 220.0)
	_velocity_x = 0.0
	_lane_switch_timer = 1.35
	_crate_drop_timer = 1.15
	_sweep_timer = 0.18
	_last_crate_lane = -1
	_pulse_beams.clear()
	queue_redraw()
	if rotor_overlay != null:
		rotor_overlay.queue_redraw()


func is_escort_active() -> bool:
	return phase == Phase.ESCORT


func is_inbound() -> bool:
	return phase == Phase.INBOUND


func add_pulse_beam(target_world_pos: Vector2, col: Color = UITheme.COL_CYAN) -> void:
	_pulse_beams.append({
		"target": target_world_pos,
		"color": col,
		"life": 0.26,
		"max_life": 0.26,
	})


func update_chopper(delta: float, amb_pos: Vector2, top_y: float) -> void:
	_rotor_angle = fmod(_rotor_angle + delta * 26.0, TAU)
	_nav_blink_time += delta
	_hover_y = clampf(amb_pos.y - 255.0, top_y + 190.0, amb_pos.y - 180.0)

	# Decay active laser/pulse beams
	for i in range(_pulse_beams.size() - 1, -1, -1):
		var b: Dictionary = _pulse_beams[i]
		b["life"] = float(b["life"]) - delta
		if float(b["life"]) <= 0.0:
			_pulse_beams.remove_at(i)

	var prev_x: float = position.x

	if phase == Phase.INBOUND:
		_phase_timer += delta
		var target_pos := Vector2(LANE_CENTERS[_target_lane_idx], _hover_y)
		position = position.lerp(target_pos, clampf(delta * 4.0, 0.0, 1.0))
		if _phase_timer >= 1.15 or position.distance_to(target_pos) < 18.0:
			phase = Phase.ESCORT
			_phase_timer = 0.0
	elif phase == Phase.ESCORT:
		escort_time_left = maxf(0.0, escort_time_left - delta)

		# Periodically sweep across lanes, favoring lanes near the ambulance to clear a path
		_lane_switch_timer -= delta
		if _lane_switch_timer <= 0.0:
			_lane_switch_timer = randf_range(1.25, 1.95)
			var amb_lane: int = _nearest_lane_index(amb_pos.x)
			if randf() < 0.62:
				_target_lane_idx = amb_lane
			else:
				var choices: Array[int] = []
				for i in range(LANE_CENTERS.size()):
					if i != _target_lane_idx:
						choices.append(i)
				_target_lane_idx = choices[randi() % choices.size()]

		var target_x: float = LANE_CENTERS[_target_lane_idx] + sin(_nav_blink_time * 2.4) * 14.0
		var target_y: float = _hover_y + sin(_nav_blink_time * 3.1) * 12.0
		position.x = lerpf(position.x, target_x, clampf(delta * 3.6, 0.0, 1.0))
		position.y = lerpf(position.y, target_y, clampf(delta * 4.2, 0.0, 1.0))

		# Searchlight sweeps slightly ahead of the chopper along its current lane
		var sway_x: float = sin(_nav_blink_time * 4.2) * 32.0
		_searchlight_offset = Vector2(sway_x, -210.0)

		# Tactical path-clearing sweep tick
		_sweep_timer -= delta
		if _sweep_timer <= 0.0:
			_sweep_timer = sweep_interval
			var cur_lane: int = _nearest_lane_index(position.x)
			sweep_clear_requested.emit(position, position + _searchlight_offset, cur_lane)

		# Periodic glowing health crate airdrop
		_crate_drop_timer -= delta
		if _crate_drop_timer <= 0.0 and escort_time_left > 1.0:
			_crate_drop_timer = crate_drop_interval
			var drop_lane: int = _nearest_lane_index(position.x)
			if drop_lane == _last_crate_lane and randf() < 0.6:
				drop_lane = clampi(drop_lane + (-1 if drop_lane > 1 else 1), 0, LANE_CENTERS.size() - 1)
			_last_crate_lane = drop_lane
			drop_crate_requested.emit(drop_lane, Vector2(LANE_CENTERS[drop_lane], position.y + 18.0))

		if escort_time_left <= 0.0:
			phase = Phase.OUTBOUND
			_phase_timer = 0.0
	else:
		# Dramatic climb & bank away off-screen
		_phase_timer += delta
		var exit_vx: float = -_entry_side * 460.0
		var exit_vy: float = -640.0
		position += Vector2(exit_vx, exit_vy) * delta
		if _phase_timer >= 1.35 or position.y < top_y - 260.0:
			escort_finished.emit()
			queue_free()
			return

	_velocity_x = (position.x - prev_x) / maxf(delta, 0.001)
	var target_rot: float = clampf(_velocity_x / 950.0, -0.24, 0.24)
	if hull_sprite != null:
		hull_sprite.rotation = lerpf(hull_sprite.rotation, target_rot, clampf(delta * 8.0, 0.0, 1.0))

	queue_redraw()
	if rotor_overlay != null:
		rotor_overlay.queue_redraw()


func _nearest_lane_index(x_pos: float) -> int:
	var best_idx: int = 0
	var best_dist: float = 99999.0
	for i in range(LANE_CENTERS.size()):
		var d: float = absf(x_pos - LANE_CENTERS[i])
		if d < best_dist:
			best_dist = d
			best_idx = i
	return best_idx


func _draw() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_nav_blink_time * 10.0)
	var hull_rot: float = hull_sprite.rotation if hull_sprite != null else 0.0

	# 1. Ground shadow offset to give strong overhead flying altitude read
	var shadow_off := Vector2(42.0, 68.0)
	draw_circle(shadow_off + Vector2(0.0, -18.0), 46.0, Color(0.0, 0.01, 0.04, 0.34))
	draw_line(shadow_off + Vector2(0.0, 10.0), shadow_off + Vector2(0.0, 86.0), Color(0.0, 0.01, 0.04, 0.28), 14.0)

	# 2. Volumetric neon searchlight cone sweeping the highway ahead
	if phase != Phase.OUTBOUND:
		var nose_local: Vector2 = Vector2(0.0, -76.0).rotated(hull_rot)
		var spot_center: Vector2 = _searchlight_offset
		var cone_half_w: float = 68.0 + pulse * 10.0
		var cone_pts := PackedVector2Array([
			nose_local + Vector2(-10.0, 0.0),
			nose_local + Vector2(10.0, 0.0),
			spot_center + Vector2(cone_half_w, 0.0),
			spot_center + Vector2(-cone_half_w, 0.0),
		])
		draw_colored_polygon(cone_pts, Color(0.0, 0.94, 1.0, 0.12 + 0.05 * pulse))
		draw_line(nose_local, spot_center + Vector2(-cone_half_w * 0.85, 0.0), Color(0.0, 0.94, 1.0, 0.28), 1.8)
		draw_line(nose_local, spot_center + Vector2(cone_half_w * 0.85, 0.0), Color(0.0, 0.94, 1.0, 0.28), 1.8)

		# Glowing spotlight pool & tactical lock-on reticle on the road ahead
		draw_circle(spot_center, 66.0 + pulse * 6.0, Color(0.0, 0.94, 1.0, 0.11 + 0.05 * pulse))
		draw_arc(spot_center, 58.0 + pulse * 5.0, 0.0, TAU, 32, Color(0.0, 0.96, 1.0, 0.52), 2.2)
		draw_arc(spot_center, 26.0, _rotor_angle * 0.35, _rotor_angle * 0.35 + PI * 1.4, 24, Color(0.25, 1.0, 0.56, 0.65), 2.0)

	# 3. Tactical clearing pulse beams from chopper to blasted traffic/obstacles
	for b in _pulse_beams:
		var t_world: Vector2 = b["target"]
		var t_local: Vector2 = to_local(t_world)
		var b_col: Color = b["color"]
		var alpha: float = clampf(float(b["life"]) / float(b["max_life"]), 0.0, 1.0)
		var origin_local: Vector2 = Vector2(0.0, -58.0).rotated(hull_rot)
		draw_line(origin_local, t_local, Color(b_col.r, b_col.g, b_col.b, alpha * 0.45), 11.0 * alpha)
		draw_line(origin_local, t_local, Color(b_col.r, b_col.g, b_col.b, alpha * 0.95), 4.0)
		draw_line(origin_local, t_local, Color(1.0, 1.0, 1.0, alpha), 1.6)
		var ring_r: float = 18.0 + (1.0 - alpha) * 68.0
		draw_arc(t_local, ring_r, 0.0, TAU, 28, Color(b_col.r, b_col.g, b_col.b, alpha * 0.85), 3.2)


func _on_draw_rotor() -> void:
	if rotor_overlay == null:
		return
	var pulse: float = 0.5 + 0.5 * sin(_nav_blink_time * 10.0)
	var hull_rot: float = hull_sprite.rotation if hull_sprite != null else 0.0

	# Wingtip / fuselage emergency strobes
	var strobe_a: bool = sin(_nav_blink_time * 18.0) > 0.0
	var left_nav: Vector2 = Vector2(-46.0, -8.0).rotated(hull_rot)
	var right_nav: Vector2 = Vector2(46.0, -8.0).rotated(hull_rot)
	if strobe_a:
		rotor_overlay.draw_circle(left_nav, 14.0, Color(1.0, 0.2, 0.32, 0.42))
		rotor_overlay.draw_circle(left_nav, 4.5, Color(1.0, 0.72, 0.78, 0.95))
	else:
		rotor_overlay.draw_circle(right_nav, 14.0, Color(0.0, 0.94, 1.0, 0.42))
		rotor_overlay.draw_circle(right_nav, 4.5, Color(0.75, 0.98, 1.0, 0.95))

	# Spinning 4-blade neon wireframe main rotor & motion-blur disc
	var hub: Vector2 = ROTOR_HUB_LOCAL.rotated(hull_rot)
	var blade_len: float = 108.0
	rotor_overlay.draw_arc(hub, blade_len, 0.0, TAU, 40, Color(0.0, 0.94, 1.0, 0.26 + 0.08 * pulse), 3.0)
	rotor_overlay.draw_arc(hub, blade_len * 0.65, 0.0, TAU, 32, Color(0.0, 0.94, 1.0, 0.14), 1.6)
	rotor_overlay.draw_circle(hub, blade_len, Color(0.0, 0.88, 1.0, 0.055))

	for i in range(4):
		var ang: float = _rotor_angle + float(i) * (PI * 0.5)
		var tip: Vector2 = hub + Vector2(cos(ang), sin(ang)) * blade_len
		var ghost_ang: float = ang - 0.22
		var ghost_tip: Vector2 = hub + Vector2(cos(ghost_ang), sin(ghost_ang)) * blade_len
		rotor_overlay.draw_line(hub, ghost_tip, Color(0.0, 0.94, 1.0, 0.22), 5.0)
		rotor_overlay.draw_line(hub, tip, Color(0.0, 0.94, 1.0, 0.88), 3.2)
		rotor_overlay.draw_line(hub, tip, Color(0.85, 1.0, 1.0, 0.95), 1.3)
		rotor_overlay.draw_circle(tip, 3.2, Color(0.25, 1.0, 0.56, 0.9))

	# Central glowing rotor hub cap
	rotor_overlay.draw_circle(hub, 8.5, Color(0.02, 0.05, 0.14, 0.95))
	rotor_overlay.draw_arc(hub, 8.5, 0.0, TAU, 20, Color(0.0, 0.96, 1.0, 0.95), 2.2)
	rotor_overlay.draw_circle(hub, 3.5, Color(1.0, 0.24, 0.36, 0.95))

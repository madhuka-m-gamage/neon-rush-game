extends Node2D

enum Mode { TITLE, PLAYING, PAUSED, RESULT, GARAGE }

const TRAFFIC_SCENE: PackedScene = preload("res://scenes/traffic_car.tscn")
const ROADWORK_SCENE: PackedScene = preload("res://scenes/roadwork_hazard.tscn")

const LANE_CENTERS: Array[float] = [-165.0, -55.0, 55.0, 165.0]
const PIXELS_PER_METER := 14.0
const RUSH_HOUR_DURATION := 10.0

@onready var camera: Camera2D = $Camera2D
@onready var road_renderer: Node2D = $RoadRenderer
@onready var traffic_container: Node2D = $TrafficContainer
@onready var ambulance: Area2D = $Ambulance
@onready var effects: Node2D = $NeonEffects
@onready var hud: CanvasLayer = $HUD
@onready var overlay_ui: CanvasLayer = $OverlayUI

@export var landscape_camera_zoom: float = 0.58

var mode: Mode = Mode.TITLE
var _route_cfg: Dictionary = {}
var _total_dist_m: float = 1100.0
var _dist_rem_m: float = 1100.0
var _time_left: float = 34.0
var _current_speed_px: float = 760.0
var _score: float = 0.0
var _near_misses: int = 0
var _rush_hour_near_misses: int = 0
var _siren_clears: int = 0
var _impacts: int = 0
var _spawn_timer: float = 0.6
var _low_time_beep_timer: float = 0.0
var _drag_touch_id: int = -1
var _touch_start_pos: Vector2 = Vector2.ZERO
var _touch_start_time_ms: int = 0
var _touch_is_dragging: bool = false
var _touch_siren_fired: bool = false
var _tilt_controller: TiltController = null
var _last_viewport_size: Vector2 = Vector2.ZERO
var _visible_half_w: float = 1100.0
var _visible_top_y: float = -620.0
var _visible_bottom_y: float = 620.0

# Dynamic trauma-based screen shake state
var _shake_trauma: float = 0.0
var _shake_max_amp: float = 0.0
var _shake_max_rot_rad: float = 0.0
var _shake_decay_rate: float = 3.2
var _shake_time: float = 0.0
var _shake_kick: Vector2 = Vector2.ZERO

# Rush Hour surge state
var _rush_hour_active: bool = false
var _rush_hour_timer: float = 0.0
var _rush_hour_cooldown: float = 7.0

# Paramedic Crew & high-speed neon trail state
var _crash_shields: int = 0
var _speed_spark_accum: float = 0.0

# Background emergency dispatch / police radio chatter scheduler
var _radio_chatter_timer: float = 2.5


func _ready() -> void:
	var win_sz: Vector2i = DisplayServer.window_get_size()
	if (OS.has_feature("android") or OS.has_feature("ios")) and win_sz.x < win_sz.y:
		get_window().content_scale_size = Vector2i(720, 1280)
	camera.ignore_rotation = false
	_tilt_controller = TiltController.new()
	_tilt_controller.name = "TiltController"
	add_child(_tilt_controller)
	GameState.tilt_settings_changed.connect(_on_tilt_settings_changed)

	ambulance.siren_burst_triggered.connect(_on_siren_burst)
	ambulance.hit_obstacle.connect(_on_ambulance_hit)
	ambulance.area_entered.connect(_on_ambulance_area_entered)

	hud.siren_button_pressed.connect(_on_siren_button_pressed)
	hud.pause_button_pressed.connect(_on_pause_pressed)
	hud.mute_button_pressed.connect(_on_mute_pressed)

	overlay_ui.start_run_requested.connect(_start_new_run)
	overlay_ui.open_garage_requested.connect(_open_garage)
	overlay_ui.close_garage_requested.connect(_return_to_title)
	overlay_ui.resume_requested.connect(_resume_game)
	overlay_ui.restart_requested.connect(_start_new_run)
	overlay_ui.return_title_requested.connect(_return_to_title)
	overlay_ui.paint_or_upgrade_changed.connect(_on_garage_updated)

	_update_camera_framing()
	_return_to_title()


func _on_tilt_settings_changed() -> void:
	if _tilt_controller != null:
		_tilt_controller.request_web_permission()
		if GameState.tilt_steer_enabled:
			_tilt_controller.request_auto_calibrate()


func _update_camera_framing() -> void:
	var vp_size: Vector2 = get_viewport_rect().size
	if vp_size == _last_viewport_size:
		return
	_last_viewport_size = vp_size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return

	# Zoom out for extended forward road visibility while keeping the 4-lane highway clear on all aspect ratios
	var aspect: float = vp_size.x / vp_size.y
	if aspect < 0.85:
		var target_zoom: float = clampf(vp_size.x / 540.0, 0.85, 1.55)
		camera.zoom = Vector2(target_zoom, target_zoom)
	else:
		var z: float = clampf(landscape_camera_zoom, 0.45, 1.0)
		camera.zoom = Vector2(z, z)

	var vis_w: float = vp_size.x / camera.zoom.x
	var vis_h: float = vp_size.y / camera.zoom.y
	_visible_half_w = vis_w * 0.5
	_visible_top_y = -vis_h * 0.5
	_visible_bottom_y = vis_h * 0.5

	# Bottom center is completely clear of HUD modules; keep a light bottom edge margin for maximum forward visibility
	var safe: Dictionary = UITheme.get_safe_insets(vp_size)
	var bottom_hud_px: float = (175.0 if aspect < 0.85 else 40.0) + float(safe["bottom"])
	var max_amb_y: float = _visible_bottom_y - (bottom_hud_px / camera.zoom.y) - 56.0
	var amb_ratio: float = 0.27 if aspect < 0.85 else 0.34
	var min_amb_y: float = 130.0 if aspect < 0.85 else 160.0
	var amb_y: float = clampf(vis_h * amb_ratio, min_amb_y, maxf(min_amb_y, max_amb_y))
	ambulance.position.y = amb_y


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo and ke.keycode == KEY_M:
			_on_mute_pressed()
			if mode == Mode.PLAYING:
				hud.show_banner("AUDIO MUTED" if AudioManager.muted else "AUDIO ON", UITheme.COL_CYAN, 0.9)
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("pause_game"):
		if mode == Mode.PLAYING:
			_on_pause_pressed()
			get_viewport().set_input_as_handled()
		elif mode == Mode.PAUSED:
			_resume_game()
			get_viewport().set_input_as_handled()
		return

	if mode != Mode.PLAYING:
		return

	if event.is_action_pressed("siren_burst"):
		ambulance.try_trigger_siren()
		get_viewport().set_input_as_handled()
		return

	# Mobile Tap-to-Siren + subtle Drag-Steer fallback when tilting is off or unavailable
	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		if te.pressed:
			if _tilt_controller != null:
				_tilt_controller.request_web_permission()
			if _drag_touch_id == -1:
				_drag_touch_id = te.index
				_touch_start_pos = te.position
				_touch_start_time_ms = Time.get_ticks_msec()
				_touch_is_dragging = false
				_touch_siren_fired = false
				# When tilt steering is active with live sensors, fire Siren Burst immediately on tap press
				if GameState.tilt_steer_enabled and _tilt_controller != null and _tilt_controller.is_sensor_active():
					_touch_siren_fired = true
					ambulance.try_trigger_siren()
			else:
				# Multi-touch tap anywhere fires Siren Burst immediately
				ambulance.try_trigger_siren()
		elif te.index == _drag_touch_id:
			var elapsed_ms: int = Time.get_ticks_msec() - _touch_start_time_ms
			var moved_px: float = te.position.distance_to(_touch_start_pos)
			if not _touch_siren_fired and not _touch_is_dragging and moved_px < 28.0 and elapsed_ms < 360:
				ambulance.try_trigger_siren()
			_drag_touch_id = -1
			_touch_is_dragging = false
			_touch_siren_fired = false
			ambulance.clear_touch_steer()
	elif event is InputEventScreenDrag:
		var de := event as InputEventScreenDrag
		if de.index == _drag_touch_id or _drag_touch_id == -1:
			if _drag_touch_id == -1:
				_drag_touch_id = de.index
				_touch_start_pos = de.position
				_touch_start_time_ms = Time.get_ticks_msec()
			if not _touch_is_dragging:
				var tilt_live: bool = GameState.tilt_steer_enabled and _tilt_controller != null and _tilt_controller.is_sensor_active()
				var drag_thresh: float = 28.0 if tilt_live else 18.0
				if de.position.distance_to(_touch_start_pos) >= drag_thresh:
					_touch_is_dragging = true
			if _touch_is_dragging:
				var world_pos: Vector2 = _screen_to_world(de.position)
				ambulance.set_touch_steer_x(world_pos.x)


func _screen_to_world(screen_pos: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * screen_pos


func _process(delta: float) -> void:
	_update_camera_framing()

	if mode == Mode.TITLE or mode == Mode.GARAGE or mode == Mode.RESULT:
		# Live synthwave demo background scrolling
		var demo_speed: float = 540.0
		var demo_accent: Color = GameState.get_selected_paint_data().get("glow", UITheme.COL_CYAN)
		road_renderer.accent_color = demo_accent
		road_renderer.siren_boost = 0.0
		road_renderer.update_road(delta, demo_speed, 99999.0, ambulance.position.y)
		ambulance.update_ambulance(delta, demo_speed)
		effects.update_effects(delta, 0.0, 0.0, demo_accent)
		_reset_camera_shake()
		AudioManager.set_rush_hour_intensity(0.0)
		AudioManager.set_siren_active(false)
		return

	if mode != Mode.PLAYING:
		return

	# Smooth acceleration toward upgraded top speed
	var target_speed: float = GameState.get_top_speed_px()
	_current_speed_px = lerpf(_current_speed_px, target_speed, clampf(delta * 2.4, 0.0, 1.0))

	# Advance distance & score
	var meters_step: float = (_current_speed_px * delta) / PIXELS_PER_METER
	_dist_rem_m = maxf(0.0, _dist_rem_m - meters_step)
	_score += meters_step * (3.5 if _rush_hour_active else 2.5)

	# Countdown timer (Med-Tech Jax passive stasis slows timer drain by 12%)
	_time_left = maxf(0.0, _time_left - delta * GameState.get_timer_drain_scale())
	if _time_left <= 8.0 and _time_left > 0.0:
		_low_time_beep_timer -= delta
		if _low_time_beep_timer <= 0.0:
			_low_time_beep_timer = 0.85 if _time_left > 4.0 else 0.45
			AudioManager.play_sfx("time_low", -6.0, 1.0 if _time_left > 4.0 else 1.2)

	# Rush Hour surge, dynamic music intensity, & background dispatch radio chatter
	_update_rush_hour(delta)
	AudioManager.set_rush_hour_intensity(1.0 if _rush_hour_active else 0.0)
	_update_radio_chatter(delta)

	# Compute high-speed & siren-burst visual intensity
	var paint_glow: Color = GameState.get_selected_paint_data().get("glow", UITheme.COL_CYAN)
	var speed_ratio: float = clampf((_current_speed_px - 740.0) / 480.0, 0.0, 1.0)
	var siren_ratio: float = ambulance.get_siren_fx_ratio()
	var active_accent: Color = UITheme.COL_AMBER if _rush_hour_active else paint_glow

	# Emit vibrant neon trail sparks from ambulance rear wheels at high speed or during Siren Burst
	var fx_drive: float = maxf(speed_ratio, siren_ratio)
	if fx_drive > 0.14:
		var interval: float = lerpf(0.085, 0.022, fx_drive)
		_speed_spark_accum += delta
		while _speed_spark_accum >= interval:
			_speed_spark_accum -= interval
			var wheel_side: float = -17.0 if randf() < 0.5 else 17.0
			var spawn_pos: Vector2 = ambulance.position + Vector2(wheel_side + randf_range(-4.0, 4.0), 50.0)
			var spark_vel := Vector2(randf_range(-55.0, 55.0) - ambulance.lateral_velocity * 0.2, _current_speed_px * randf_range(0.42, 0.68))
			var spark_col: Color = UITheme.COL_MAGENTA if (siren_ratio > 0.12 and randf() < 0.55) else active_accent
			effects.spawn_speed_spark(spawn_pos, spark_vel, spark_col, randf_range(3.2, 5.4 + siren_ratio * 2.0), randf_range(0.20, 0.36))

	# Update mobile tilt-to-steer sensor input
	if _tilt_controller != null:
		var tilt_axis: float = _tilt_controller.update_tilt(delta, GameState.tilt_steer_enabled, GameState.tilt_sensitivity)
		ambulance.set_tilt_steer_axis(tilt_axis)

	# Update ambulance, road, traffic, and effects
	road_renderer.accent_color = active_accent
	road_renderer.siren_boost = siren_ratio
	road_renderer.update_road(delta, _current_speed_px, _dist_rem_m * PIXELS_PER_METER, ambulance.position.y)
	ambulance.update_ambulance(delta, _current_speed_px)
	_update_spawning(delta)
	_update_traffic_and_hazards(delta)
	effects.update_effects(delta, speed_ratio, siren_ratio, active_accent)

	# Dynamic trauma-based camera screen shake
	_update_screen_shake(delta)

	# Update HUD & Ambulance Dashboard
	var speed_kmh: int = int(roundf(_current_speed_px * 0.235))
	var max_speed_kmh: int = GameState.get_top_speed_kmh_for_level(GameState.get_upgrade_level("top_speed"))
	hud.update_hud(
		delta,
		_time_left,
		_dist_rem_m,
		_total_dist_m,
		speed_kmh,
		int(_score),
		GameState.credits,
		int(_route_cfg.get("level", 1)),
		ambulance.get_siren_charge_ratio(),
		ambulance.get_bonus_siren_charges(),
		0,
		1.0
	)
	hud.update_dashboard_cockpit(
		delta,
		speed_kmh,
		max_speed_kmh,
		ambulance.get_siren_charge_ratio(),
		ambulance.get_bonus_siren_charges(),
		siren_ratio,
		ambulance.is_slipping(),
		_rush_hour_active,
		active_accent
	)
	hud.update_crew_status(GameState.get_selected_crew_data(), _crash_shields, GameState.get_starting_crash_shields())
	hud.update_rush_hour(delta, _rush_hour_active, _rush_hour_timer, RUSH_HOUR_DURATION, false)

	# Check win / loss conditions
	if _dist_rem_m <= 0.0:
		_complete_run(true)
	elif _time_left <= 0.0:
		_complete_run(false)


func trigger_screen_shake(amp: float, duration: float = 0.30, rot_deg: float = 1.2, kick: Vector2 = Vector2.ZERO) -> void:
	var clamped_dur: float = maxf(0.08, duration)
	if amp >= _shake_max_amp * (_shake_trauma * _shake_trauma):
		_shake_max_amp = maxf(_shake_max_amp * _shake_trauma, amp)
		_shake_max_rot_rad = maxf(_shake_max_rot_rad * _shake_trauma, deg_to_rad(rot_deg))
		_shake_decay_rate = 1.0 / clamped_dur
	_shake_trauma = clampf(maxf(_shake_trauma, 1.0), 0.0, 1.0)
	_shake_kick += kick
	if _shake_kick.length() > 28.0:
		_shake_kick = _shake_kick.normalized() * 28.0


func _update_screen_shake(delta: float) -> void:
	if _shake_trauma > 0.005 or _shake_kick.length_squared() > 0.25:
		_shake_time += delta * 54.0
		var energy: float = _shake_trauma * _shake_trauma
		var jitter_x: float = (sin(_shake_time * 1.13) * 0.55 + randf_range(-0.45, 0.45)) * _shake_max_amp * energy
		var jitter_y: float = (cos(_shake_time * 1.37) * 0.55 + randf_range(-0.45, 0.45)) * _shake_max_amp * energy
		camera.offset = Vector2(jitter_x, jitter_y) + _shake_kick
		camera.rotation = sin(_shake_time * 0.89) * _shake_max_rot_rad * energy
		_shake_trauma = maxf(0.0, _shake_trauma - delta * _shake_decay_rate)
		_shake_kick = _shake_kick.lerp(Vector2.ZERO, clampf(delta * 16.0, 0.0, 1.0))
		if _shake_trauma <= 0.005:
			_shake_trauma = 0.0
			_shake_max_amp = 0.0
			_shake_max_rot_rad = 0.0
	else:
		_reset_camera_shake()


func _reset_camera_shake() -> void:
	_shake_trauma = 0.0
	_shake_max_amp = 0.0
	_shake_max_rot_rad = 0.0
	_shake_kick = Vector2.ZERO
	camera.offset = Vector2.ZERO
	camera.rotation = 0.0


func _update_rush_hour(delta: float) -> void:
	if GameState.daily_challenge_enabled:
		_rush_hour_active = true
		_rush_hour_timer = RUSH_HOUR_DURATION
		return

	if _rush_hour_active:
		_rush_hour_timer -= delta
		if _rush_hour_timer <= 0.0:
			_rush_hour_active = false
			_rush_hour_timer = 0.0
			_rush_hour_cooldown = randf_range(11.0, 14.5)
			hud.show_banner("RUSH HOUR CLEARED — NORMAL TRAFFIC", UITheme.COL_CYAN, 1.2)
	else:
		# Don't start a brand-new surge right before the hospital bay
		if _dist_rem_m > 220.0:
			_rush_hour_cooldown -= delta
			if _rush_hour_cooldown <= 0.0:
				_rush_hour_active = true
				_rush_hour_timer = RUSH_HOUR_DURATION
				AudioManager.play_sfx("rush_hour", -4.0, 1.0)
				hud.show_banner("RUSH HOUR SURGE! 2X TRAFFIC & 2X CREDITS!", UITheme.COL_AMBER, 1.8)


func _update_radio_chatter(delta: float) -> void:
	# Play quiet filtered emergency dispatch & police radio chatter during high-speed runs
	if _current_speed_px < 560.0:
		return
	_radio_chatter_timer -= delta
	if _radio_chatter_timer <= 0.0:
		AudioManager.play_radio_chatter(-16.0)
		_radio_chatter_timer = randf_range(6.2, 10.5)


func _update_spawning(delta: float) -> void:
	# Spawn cleanly above the extended top edge of the viewport so nothing pops in visibly
	var spawn_y: float = _visible_top_y - 160.0

	# Stop spawning traffic before the hospital arrival bay enters from above the viewport
	var stop_spawn_m: float = ((ambulance.position.y - spawn_y) + 300.0) / PIXELS_PER_METER
	if _dist_rem_m < stop_spawn_m:
		return

	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return

	var base_interval: float = float(_route_cfg.get("spawn_interval", 0.85))
	if _rush_hour_active:
		base_interval *= 0.5 # Temporarily double traffic density during Rush Hour
	_spawn_timer = randf_range(base_interval * 0.72, base_interval * 1.18)

	# Find lanes that don't have a freshly spawned obstacle near the top
	var min_lane_gap: float = 195.0 if _rush_hour_active else 230.0
	var open_lanes: Array[int] = []
	for lane_i in range(LANE_CENTERS.size()):
		if _is_lane_clear_near(lane_i, spawn_y, min_lane_gap):
			open_lanes.append(lane_i)

	if open_lanes.is_empty():
		return

	# Never block all 4 lanes at once: ensure at least 1 lane remains passable
	var occupied_top: int = LANE_CENTERS.size() - open_lanes.size()
	if occupied_top >= 3:
		return

	var chosen_lane: int = open_lanes[randi() % open_lanes.size()]
	var hazard_chance: float = clampf(float(_route_cfg.get("hazard_chance", 0.12)) + 0.10, 0.18, 0.34)
	if _rush_hour_active:
		hazard_chance *= 0.75 # Emphasize dense civilian traffic during Rush Hour

	if randf() < hazard_chance:
		var rw: Area2D = ROADWORK_SCENE.instantiate()
		rw.position = Vector2(LANE_CENTERS[chosen_lane], spawn_y)
		rw.lane_index = chosen_lane
		traffic_container.add_child(rw)
	else:
		var car: Area2D = TRAFFIC_SCENE.instantiate()
		var types: Array[String] = ["sedan", "sport", "van"]
		var chosen_type: String = types[randi() % types.size()]
		var erratic_chance: float = float(_route_cfg.get("erratic_chance", 0.32))
		var behav: int = 0
		var drift_dir: int = 0
		if randf() < erratic_chance:
			if randf() < 0.55:
				behav = 1 # BRAKER
			else:
				behav = 2 # DRIFTER
				var possible_dirs: Array[int] = []
				if chosen_lane > 0 and _is_lane_clear_near(chosen_lane - 1, spawn_y, 190.0):
					possible_dirs.append(-1)
				if chosen_lane < LANE_CENTERS.size() - 1 and _is_lane_clear_near(chosen_lane + 1, spawn_y, 190.0):
					possible_dirs.append(1)
				if not possible_dirs.is_empty():
					drift_dir = possible_dirs[randi() % possible_dirs.size()]
				else:
					behav = 1
		car.position = Vector2(LANE_CENTERS[chosen_lane], spawn_y)
		var speed_mult: float = 1.18 if _rush_hour_active else 1.0
		car.setup(chosen_type, chosen_lane, behav, drift_dir, speed_mult)
		car.horn_triggered.connect(_on_traffic_car_horn)
		traffic_container.add_child(car)


func _on_traffic_car_horn(car: Area2D, reason: String) -> void:
	if mode != Mode.PLAYING or not is_instance_valid(car) or not car.is_inside_tree():
		return
	if car.has_honked or car.is_pushed or car.collided:
		return
	var amb_pos: Vector2 = ambulance.position
	var dy: float = car.position.y - amb_pos.y
	var dx: float = absf(car.position.x - amb_pos.x)
	# Only honk if reasonably near the ambulance corridor
	if dy < -460.0 or dy > 140.0 or dx > 210.0:
		return
	var vol_db: float = -7.8 if reason == "brake" else -8.4
	if AudioManager.play_traffic_horn(car, str(car.car_type), amb_pos, _current_speed_px, vol_db, true):
		car.has_honked = true


func _is_lane_clear_near(lane_idx: int, y_ref: float, min_gap: float) -> bool:
	var lane_x: float = LANE_CENTERS[lane_idx]
	for child in traffic_container.get_children():
		if not is_instance_valid(child) or child.is_queued_for_deletion():
			continue
		if child is Node2D:
			var n := child as Node2D
			if absf(n.position.x - lane_x) < 60.0 and absf(n.position.y - y_ref) < min_gap:
				return false
	return true


func _update_traffic_and_hazards(delta: float) -> void:
	var amb_pos: Vector2 = ambulance.position
	var despawn_y: float = _visible_bottom_y + 180.0
	var despawn_x: float = maxf(540.0, _visible_half_w + 140.0)
	var active_traffic: Array[Node2D] = []
	for child in traffic_container.get_children():
		if child.is_in_group("traffic"):
			child.update_car(delta, _current_speed_px)
			active_traffic.append(child as Node2D)
			# High-speed approaching pass-by Doppler horn trigger
			if not child.has_honked and not child.pass_horn_checked and not child.collided and not child.is_pushed:
				var dy_app: float = child.position.y - amb_pos.y
				if dy_app >= -205.0 and dy_app <= -80.0:
					var dx_app: float = absf(child.position.x - amb_pos.x)
					var rel_spd: float = _current_speed_px - float(child.forward_speed)
					if dx_app < 135.0 and rel_spd > 260.0:
						child.pass_horn_checked = true
						var honk_chance: float = 0.58 if dx_app < 58.0 else 0.36
						if randf() < honk_chance:
							if AudioManager.play_traffic_horn(child, str(child.car_type), amb_pos, _current_speed_px, -8.5, false):
								child.has_honked = true
			# Near-miss check when passing closely without colliding
			if not child.near_miss_awarded and not child.collided and not child.is_pushed:
				var dy: float = child.position.y - amb_pos.y
				if dy > 22.0 and dy < 110.0:
					var dx: float = absf(child.position.x - amb_pos.x)
					if dx < 96.0:
						child.near_miss_awarded = true
						_award_near_miss(amb_pos)
						if not child.has_honked:
							if AudioManager.play_traffic_horn(child, str(child.car_type), amb_pos, _current_speed_px, -6.8, true):
								child.has_honked = true
			if child.position.y > despawn_y or absf(child.position.x) > despawn_x:
				child.queue_free()
		elif child.is_in_group("hazard"):
			child.update_hazard(delta, _current_speed_px)
			if not child.near_miss_awarded and not child.collided:
				var dy_h: float = child.position.y - amb_pos.y
				if dy_h > 25.0 and dy_h < 105.0 and absf(child.position.x - amb_pos.x) < 108.0:
					child.near_miss_awarded = true
					_award_near_miss(amb_pos)
			if child.position.y > despawn_y or absf(child.position.x) > despawn_x:
				child.queue_free()

	AudioManager.update_doppler_audio(delta, amb_pos, _current_speed_px, active_traffic)


func _award_near_miss(pos: Vector2) -> void:
	_near_misses += 1
	var is_rush: bool = _rush_hour_active
	if is_rush:
		_rush_hour_near_misses += 1
	var pts: float = 300.0 if is_rush else 150.0
	_score += pts
	var time_bonus: float = GameState.get_near_miss_time_bonus()
	var is_jax: bool = GameState.selected_crew == "med_jax"
	_time_left += time_bonus
	AudioManager.play_sfx("near_miss", -4.5, randf_range(0.96, 1.12))
	var fx_col: Color = UITheme.COL_AMBER if is_rush else (UITheme.COL_GREEN if is_jax else UITheme.COL_CYAN)
	effects.spawn_sparks(pos + Vector2(0.0, -10.0), fx_col, 12 if is_rush else 10, 90.0, 220.0)
	var heal_tag: String = " (JAX)" if is_jax else ""
	if is_rush:
		effects.spawn_popup(pos + Vector2(0.0, -58.0), "NEAR MISS! +%.1fs%s (2X CR)" % [time_bonus, heal_tag], UITheme.COL_AMBER)
		hud.show_banner("RUSH HOUR NEAR MISS! +300 PTS  +%.1fs%s  2X CR" % [time_bonus, heal_tag], UITheme.COL_AMBER, 0.95)
	else:
		effects.spawn_popup(pos + Vector2(0.0, -58.0), "NEAR MISS! +%.1fs%s" % [time_bonus, heal_tag], fx_col)
		hud.show_banner("NEAR MISS!  +150 PTS  +%.1fs%s" % [time_bonus, heal_tag], fx_col, 0.9)


func _haptic(ms: int) -> void:
	if OS.has_feature("android") or OS.has_feature("ios"):
		Input.vibrate_handheld(ms)


func _on_siren_burst(origin: Vector2, radius: float) -> void:
	_haptic(45)
	var paint_glow: Color = GameState.get_selected_paint_data().get("glow", UITheme.COL_CYAN)
	effects.spawn_siren_burst_particles(ambulance.position, paint_glow, UITheme.COL_MAGENTA)
	var cleared_count: int = 0
	var burst_horn_played: bool = false
	for child in traffic_container.get_children():
		if child.is_in_group("traffic") and not child.is_pushed:
			var dist: float = child.global_position.distance_to(origin)
			if dist <= radius:
				child.push_aside_by_siren(origin.x)
				if not burst_horn_played and not child.has_honked and randf() < 0.55:
					if AudioManager.play_traffic_horn(child, str(child.car_type), ambulance.position, _current_speed_px, -8.8, false):
						child.has_honked = true
						burst_horn_played = true
				effects.spawn_sparks(child.position, UITheme.COL_MAGENTA, 14, 120.0, 310.0)
				cleared_count += 1
	var burst_amp: float = 15.0 + minf(7.0, float(cleared_count) * 1.5)
	trigger_screen_shake(burst_amp, 0.32, 0.85, Vector2(0.0, -10.0))
	if cleared_count > 0:
		_siren_clears += cleared_count
		_score += float(cleared_count) * 80.0
		effects.spawn_popup(ambulance.position + Vector2(0.0, -72.0), "SIREN CLEAR x%d!" % cleared_count, UITheme.COL_MAGENTA)
		var car_word: String = "CAR" if cleared_count == 1 else "CARS"
		hud.show_banner("SIREN BURST! %d %s CLEARED" % [cleared_count, car_word], UITheme.COL_MAGENTA, 1.15)
	else:
		effects.spawn_popup(ambulance.position + Vector2(0.0, -72.0), "SIREN BURST!", UITheme.COL_MAGENTA)


func _try_absorb_with_shield() -> bool:
	if _crash_shields <= 0 or ambulance.invuln_timer > 0.0:
		return false
	_crash_shields -= 1
	ambulance.trigger_shield_absorb(_crash_shields)
	trigger_screen_shake(10.0, 0.20, 0.65, Vector2(0.0, 7.0))
	effects.spawn_sparks(ambulance.position + Vector2(0.0, -18.0), UITheme.COL_CYAN, 20, 140.0, 340.0)
	var msg: String = "TRAUMA SHIELD ABSORBED! (%d LEFT)" % _crash_shields
	effects.spawn_popup(ambulance.position + Vector2(0.0, -68.0), msg, UITheme.COL_CYAN)
	hud.show_banner(msg, UITheme.COL_CYAN, 1.15)
	return true


func _on_ambulance_area_entered(area: Area2D) -> void:
	if mode != Mode.PLAYING:
		return
	if area.is_in_group("traffic"):
		if area.is_pushed or area.collided:
			return
		area.collided = true
		area.near_miss_awarded = true
		_impacts += 1
		if _try_absorb_with_shield():
			area.push_aside_by_siren(ambulance.position.x)
		elif ambulance.apply_collision_impact(false):
			var side_kick: float = -12.0 if area.position.x > ambulance.position.x else 12.0
			trigger_screen_shake(22.0, 0.35, 1.6, Vector2(side_kick, 12.0))
			area.push_aside_by_siren(ambulance.position.x)
	elif area.is_in_group("hazard"):
		if area.collided:
			return
		area.collided = true
		area.near_miss_awarded = true
		_impacts += 1
		if not _try_absorb_with_shield():
			ambulance.apply_collision_impact(true)


func _on_ambulance_hit(is_roadwork: bool) -> void:
	_haptic(110)
	_current_speed_px = maxf(240.0, _current_speed_px * ambulance.hit_slowdown_factor)
	var time_penalty: float = 2.0 if is_roadwork else 1.5
	_time_left = maxf(0.0, _time_left - time_penalty)
	if is_roadwork:
		trigger_screen_shake(28.0, 0.42, 2.2, Vector2(0.0, 16.0))
	else:
		trigger_screen_shake(22.0, 0.35, 1.6, Vector2(0.0, 12.0))
	var spark_col: Color = UITheme.COL_AMBER if is_roadwork else UITheme.COL_RED
	effects.spawn_sparks(ambulance.position + Vector2(0.0, -24.0), spark_col, 22, 140.0, 380.0)
	var msg: String = "ROADWORK HIT! -%.1fs" % time_penalty if is_roadwork else "TRAFFIC IMPACT! -%.1fs" % time_penalty
	effects.spawn_popup(ambulance.position + Vector2(0.0, -64.0), msg, UITheme.COL_RED)
	hud.show_banner(msg, UITheme.COL_RED, 1.2)


func _clear_traffic() -> void:
	for child in traffic_container.get_children():
		child.queue_free()
	effects.clear_all()


func _start_new_run() -> void:
	get_tree().paused = false
	_clear_traffic()
	_reset_camera_shake()
	AudioManager.stop_radio_chatter()
	if GameState.daily_challenge_enabled:
		seed(GameState.get_daily_seed())
		_route_cfg = GameState.get_daily_route_config()
	else:
		randomize()
		_route_cfg = GameState.get_route_config(GameState.route_level)
	_total_dist_m = float(_route_cfg["distance_meters"])
	_dist_rem_m = _total_dist_m
	_time_left = float(_route_cfg["time_limit"])
	_current_speed_px = GameState.get_top_speed_px() * 0.72
	_score = 0.0
	_near_misses = 0
	_rush_hour_near_misses = 0
	_siren_clears = 0
	_impacts = 0
	_crash_shields = GameState.get_starting_crash_shields()
	_speed_spark_accum = 0.0
	_spawn_timer = 0.65
	_drag_touch_id = -1
	_touch_is_dragging = false
	_touch_siren_fired = false
	if _tilt_controller != null:
		_tilt_controller.request_web_permission()
		_tilt_controller.request_auto_calibrate()

	if GameState.daily_challenge_enabled:
		_rush_hour_active = true
		_rush_hour_timer = RUSH_HOUR_DURATION
		_rush_hour_cooldown = 0.0
	else:
		_rush_hour_active = false
		_rush_hour_timer = 0.0
		_rush_hour_cooldown = 6.5

	AudioManager.set_rush_hour_intensity(1.0 if _rush_hour_active else 0.0)
	AudioManager.stop_traffic_horns()
	AudioManager.set_siren_active(true)
	_radio_chatter_timer = 2.4

	_update_camera_framing()
	ambulance.reset_for_run(ambulance.position.y)
	mode = Mode.PLAYING
	overlay_ui.hide_all()
	hud.set_hud_visible(true)
	hud.update_mute_label(AudioManager.muted)
	hud.update_crew_status(GameState.get_selected_crew_data(), _crash_shields, GameState.get_starting_crash_shields())
	hud.update_rush_hour(0.0, _rush_hour_active, _rush_hour_timer, RUSH_HOUR_DURATION, false)
	if GameState.daily_challenge_enabled:
		AudioManager.play_sfx("rush_hour", -4.5, 1.0)
		hud.show_banner("DAILY DISPATCH — RUSH HOUR (2X CR)!", UITheme.COL_AMBER, 1.8)
	else:
		hud.show_banner("ROUTE %d — REACH THE HOSPITAL!" % int(_route_cfg["level"]), UITheme.COL_CYAN, 1.5)


func _complete_run(victory: bool) -> void:
	mode = Mode.RESULT
	_reset_camera_shake()
	AudioManager.stop_radio_chatter()
	AudioManager.stop_traffic_horns()
	AudioManager.set_siren_active(false)
	AudioManager.set_rush_hour_intensity(0.0)
	hud.set_hud_visible(false)
	ambulance.set_autopilot(true)
	_clear_traffic()

	var route_lvl: int = int(_route_cfg.get("level", GameState.route_level))
	var final_score: int = int(_score)
	var credits_earned: int = 0
	var rush_bonus_credits: int = 0
	var crew_bonus_credits: int = 0
	var crew_mult: float = GameState.get_credit_multiplier()

	if victory:
		AudioManager.play_sfx("hospital_arrive", -1.5)
		var base_rew: int = int(_route_cfg.get("base_reward", 100))
		var time_bonus: int = int(_time_left * 8.0)
		var normal_misses: int = _near_misses - _rush_hour_near_misses
		var miss_bonus: int = normal_misses * 25 + _rush_hour_near_misses * 50
		var rush_miss_extra: int = _rush_hour_near_misses * 25
		var delivery_rush_extra: int = (base_rew + time_bonus) if _rush_hour_active else 0
		rush_bonus_credits = rush_miss_extra + delivery_rush_extra
		final_score += int(_time_left * 100.0)
		var pre_bonus_credits: int = base_rew + time_bonus + miss_bonus + delivery_rush_extra
		if crew_mult > 1.001:
			crew_bonus_credits = int(roundf(float(pre_bonus_credits) * (crew_mult - 1.0)))
		credits_earned = pre_bonus_credits + crew_bonus_credits
		GameState.record_delivery(final_score, credits_earned)
		if GameState.daily_challenge_enabled:
			credits_earned += GameState.mark_daily_completed()
	else:
		AudioManager.play_sfx("crash", -3.0, 0.75)
		var progress_ratio: float = clampf(1.0 - (_dist_rem_m / maxf(_total_dist_m, 1.0)), 0.0, 1.0)
		var normal_misses_p: int = _near_misses - _rush_hour_near_misses
		rush_bonus_credits = _rush_hour_near_misses * 10
		var pre_bonus_partial: int = int(roundf(progress_ratio * 45.0)) + normal_misses_p * 10 + _rush_hour_near_misses * 20
		if crew_mult > 1.001:
			crew_bonus_credits = int(roundf(float(pre_bonus_partial) * (crew_mult - 1.0)))
		credits_earned = pre_bonus_partial + crew_bonus_credits
		GameState.record_attempt_credits(final_score, credits_earned)

	GameState.evaluate_run_achievements(victory, _siren_clears, _near_misses, _impacts, GameState.daily_challenge_enabled)

	overlay_ui.show_result(
		victory,
		route_lvl,
		_time_left,
		_near_misses,
		_siren_clears,
		final_score,
		credits_earned,
		rush_bonus_credits,
		crew_bonus_credits,
		0,
		0,
		0,
		1.0,
		0,
		0,
		0
	)


func _open_garage() -> void:
	get_tree().paused = false
	_reset_camera_shake()
	AudioManager.stop_radio_chatter()
	AudioManager.stop_traffic_horns()
	AudioManager.set_siren_active(false)
	AudioManager.set_rush_hour_intensity(0.0)
	mode = Mode.GARAGE
	hud.set_hud_visible(false)
	ambulance.set_autopilot(true)
	_clear_traffic()
	overlay_ui.show_garage()


func _return_to_title() -> void:
	get_tree().paused = false
	_reset_camera_shake()
	AudioManager.stop_radio_chatter()
	AudioManager.stop_traffic_horns()
	AudioManager.set_siren_active(false)
	AudioManager.set_rush_hour_intensity(0.0)
	mode = Mode.TITLE
	hud.set_hud_visible(false)
	ambulance.set_autopilot(true)
	_clear_traffic()
	overlay_ui.show_title()


func _on_pause_pressed() -> void:
	if mode != Mode.PLAYING:
		return
	mode = Mode.PAUSED
	_reset_camera_shake()
	AudioManager.stop_radio_chatter()
	AudioManager.stop_traffic_horns()
	AudioManager.set_siren_active(false)
	AudioManager.set_rush_hour_intensity(0.0)
	get_tree().paused = true
	overlay_ui.show_pause()


func _resume_game() -> void:
	if mode != Mode.PAUSED:
		return
	mode = Mode.PLAYING
	_drag_touch_id = -1
	_touch_is_dragging = false
	_touch_siren_fired = false
	ambulance.clear_touch_steer()
	if _tilt_controller != null and GameState.tilt_steer_enabled:
		_tilt_controller.request_auto_calibrate()
	overlay_ui.hide_all()
	get_tree().paused = false
	AudioManager.set_siren_active(true)


func _on_mute_pressed() -> void:
	var m: bool = AudioManager.toggle_mute()
	hud.update_mute_label(m)


func _on_siren_button_pressed() -> void:
	if mode == Mode.PLAYING:
		ambulance.try_trigger_siren()


func _on_garage_updated() -> void:
	ambulance.apply_paint_from_state()
	ambulance.refresh_upgrades()

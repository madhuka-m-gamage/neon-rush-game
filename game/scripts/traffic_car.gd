extends Area2D

signal horn_triggered(car: Area2D, reason: String)

enum Behavior { NORMAL, BRAKER, DRIFTER }

const CAR_CONFIGS: Dictionary = {
	"sedan": {
		"tex": "res://assets/sprites/car_sedan.png",
		"scale": 0.32,
		"hit_w": 42.0,
		"hit_h": 90.0,
		"speed_min": 290.0,
		"speed_max": 390.0,
	},
	"sport": {
		"tex": "res://assets/sprites/car_sport.png",
		"scale": 0.32,
		"hit_w": 44.0,
		"hit_h": 90.0,
		"speed_min": 360.0,
		"speed_max": 470.0,
	},
	"van": {
		"tex": "res://assets/sprites/car_van.png",
		"scale": 0.31,
		"hit_w": 48.0,
		"hit_h": 110.0,
		"speed_min": 220.0,
		"speed_max": 310.0,
	},
}

const LANE_CENTERS: Array[float] = [-165.0, -55.0, 55.0, 165.0]

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var car_type: String = "sedan"
var lane_index: int = 0
var forward_speed: float = 320.0
var base_speed: float = 320.0
var behavior: Behavior = Behavior.NORMAL

# Braking state
var _brake_trigger_y: float = -220.0
var _is_warning_brake: bool = false
var _is_braking: bool = false
var _brake_warn_timer: float = 0.0

# Lane drift/merge state
var _drift_trigger_y: float = -260.0
var _drift_dir: int = 0
var _drift_target_x: float = 0.0
var _is_warning_drift: bool = false
var _is_drifting: bool = false
var _drift_warn_timer: float = 0.0

# Siren push & horn state
var is_pushed: bool = false
var push_vx: float = 0.0
var push_rot_speed: float = 0.0
var near_miss_awarded: bool = false
var collided: bool = false
var has_honked: bool = false
var pass_horn_checked: bool = false
var _blink_time: float = 0.0


func setup(p_type: String, p_lane: int, p_behavior: int, p_drift_dir: int = 0, p_speed_mult: float = 1.0) -> void:
	car_type = p_type if CAR_CONFIGS.has(p_type) else "sedan"
	lane_index = clampi(p_lane, 0, LANE_CENTERS.size() - 1)
	behavior = p_behavior as Behavior
	_drift_dir = p_drift_dir
	var cfg: Dictionary = CAR_CONFIGS[car_type]
	base_speed = randf_range(float(cfg["speed_min"]), float(cfg["speed_max"])) * p_speed_mult
	forward_speed = base_speed
	_brake_trigger_y = randf_range(-340.0, -80.0)
	_drift_trigger_y = randf_range(-400.0, -120.0)
	has_honked = false
	pass_horn_checked = false

	if is_node_ready():
		_apply_visuals()


func _ready() -> void:
	_apply_visuals()


func _apply_visuals() -> void:
	var cfg: Dictionary = CAR_CONFIGS[car_type]
	if sprite != null and ResourceLoader.exists(str(cfg["tex"])):
		sprite.texture = load(str(cfg["tex"]))
		var sc: float = float(cfg["scale"])
		sprite.scale = Vector2(sc, sc)
	if collision_shape != null:
		var shape := RectangleShape2D.new()
		shape.size = Vector2(float(cfg["hit_w"]), float(cfg["hit_h"]))
		collision_shape.shape = shape


func push_aside_by_siren(ambulance_x: float) -> void:
	if is_pushed:
		return
	is_pushed = true
	near_miss_awarded = true
	var dir: float = 1.0 if position.x >= ambulance_x else -1.0
	if absf(position.x - ambulance_x) < 18.0:
		dir = -1.0 if position.x < 0.0 else 1.0
	push_vx = dir * randf_range(520.0, 680.0)
	push_rot_speed = dir * randf_range(2.2, 3.8)
	_is_braking = false
	_is_drifting = false
	_is_warning_brake = false
	_is_warning_drift = false


func update_car(delta: float, ambulance_speed: float) -> void:
	_blink_time += delta * 14.0

	if is_pushed:
		position.x += push_vx * delta
		position.y += (ambulance_speed - forward_speed * 0.45) * delta
		rotation = clampf(rotation + push_rot_speed * delta, -0.75, 0.75)
		push_vx = lerpf(push_vx, 0.0, clampf(delta * 2.2, 0.0, 1.0))
		modulate = Color(0.65, 1.15, 1.35, clampf(modulate.a - delta * 0.45, 0.25, 1.0))
		queue_redraw()
		return

	# Vertical scrolling relative to ambulance speed
	position.y += (ambulance_speed - forward_speed) * delta

	# Erratic Braking behavior
	if behavior == Behavior.BRAKER:
		if not _is_warning_brake and not _is_braking and position.y > _brake_trigger_y:
			_is_warning_brake = true
			_brake_warn_timer = 0.62
			AudioManager.play_sfx("brake_warn", -9.0, randf_range(0.95, 1.1))
		elif _is_warning_brake:
			_brake_warn_timer -= delta
			if _brake_warn_timer <= 0.0:
				_is_warning_brake = false
				_is_braking = true
				if not has_honked:
					horn_triggered.emit(self, "brake")
		elif _is_braking:
			forward_speed = lerpf(forward_speed, base_speed * 0.34, clampf(delta * 5.2, 0.0, 1.0))

	# Erratic Lane Drift/Merge behavior
	elif behavior == Behavior.DRIFTER and _drift_dir != 0:
		if not _is_warning_drift and not _is_drifting and position.y > _drift_trigger_y:
			var next_lane: int = clampi(lane_index + _drift_dir, 0, LANE_CENTERS.size() - 1)
			if next_lane != lane_index:
				_is_warning_drift = true
				_drift_warn_timer = 0.72
				_drift_target_x = LANE_CENTERS[next_lane]
				lane_index = next_lane
		elif _is_warning_drift:
			_drift_warn_timer -= delta
			if _drift_warn_timer <= 0.0:
				_is_warning_drift = false
				_is_drifting = true
				if not has_honked:
					horn_triggered.emit(self, "drift")
		elif _is_drifting:
			var diff_x: float = _drift_target_x - position.x
			var step_x: float = clampf(diff_x * 4.2, -175.0, 175.0)
			position.x += step_x * delta
			rotation = lerpf(rotation, clampf(step_x / 180.0, -1.0, 1.0) * 0.16, clampf(delta * 10.0, 0.0, 1.0))
			if absf(diff_x) < 3.0:
				position.x = _drift_target_x
				_is_drifting = false
		else:
			rotation = lerpf(rotation, 0.0, clampf(delta * 8.0, 0.0, 1.0))

	queue_redraw()


func _draw() -> void:
	# Bright glowing neon brake lights when warning or braking
	if _is_warning_brake or _is_braking:
		var pulse: float = 1.0 if _is_braking else (0.45 + 0.55 * sin(_blink_time * 1.8))
		var tail_y: float = 48.0 if car_type != "van" else 56.0
		draw_circle(Vector2(-15.0, tail_y), 14.0, Color(1.0, 0.08, 0.18, 0.48 * pulse))
		draw_circle(Vector2(15.0, tail_y), 14.0, Color(1.0, 0.08, 0.18, 0.48 * pulse))
		draw_circle(Vector2(-15.0, tail_y), 5.5, Color(1.0, 0.65, 0.65, 0.95 * pulse))
		draw_circle(Vector2(15.0, tail_y), 5.5, Color(1.0, 0.65, 0.65, 0.95 * pulse))
		# Glowing brake warning bar behind car
		draw_line(Vector2(-20.0, tail_y + 10.0), Vector2(20.0, tail_y + 10.0), Color(1.0, 0.15, 0.22, 0.85 * pulse), 3.0)

	# Glowing amber turn signal indicator before/during lane drift
	if _is_warning_drift or _is_drifting:
		var blink_on: bool = sin(_blink_time * 1.6) > -0.15
		if blink_on:
			var side_x: float = 24.0 * float(_drift_dir)
			draw_circle(Vector2(side_x, -36.0), 9.0, Color(1.0, 0.72, 0.08, 0.55))
			draw_circle(Vector2(side_x, 42.0), 9.0, Color(1.0, 0.72, 0.08, 0.55))
			draw_circle(Vector2(side_x, -36.0), 4.0, Color(1.0, 0.95, 0.6, 0.95))
			draw_circle(Vector2(side_x, 42.0), 4.0, Color(1.0, 0.95, 0.6, 0.95))
			# Directional chevron arrow showing merge direction
			var ax: float = float(_drift_dir) * 34.0
			var tip := Vector2(ax + float(_drift_dir) * 12.0, 0.0)
			var top := Vector2(ax, -10.0)
			var bot := Vector2(ax, 10.0)
			draw_line(top, tip, Color(1.0, 0.78, 0.12, 0.92), 3.0)
			draw_line(bot, tip, Color(1.0, 0.78, 0.12, 0.92), 3.0)

	# Siren blast stun sparks
	if is_pushed:
		draw_arc(Vector2.ZERO, 44.0, 0.0, TAU, 24, Color(0.0, 0.95, 1.0, 0.5), 2.5)
		return

	# Tactical Night-Vision enhanced thermal tracking & erratic behavior highlights
	if GameState.night_vision_enabled and not collided:
		var pulse: float = 0.55 + 0.45 * sin(_blink_time * 0.9)
		var half_w: float = 30.0 if car_type != "van" else 34.0
		var half_h: float = 54.0 if car_type != "van" else 64.0
		var is_braker_threat: bool = _is_warning_brake or _is_braking or behavior == Behavior.BRAKER
		var is_drifter_threat: bool = _is_warning_drift or _is_drifting or (behavior == Behavior.DRIFTER and _drift_dir != 0)

		if is_braker_threat or is_drifter_threat:
			# High-contrast hot-thermal target brackets for erratic civilian vehicles
			var hot_col := Color(1.0, 0.96, 0.72, 0.75 + 0.25 * pulse)
			var glow_col := Color(1.0, 0.42, 0.18, 0.34 + 0.22 * pulse)
			var blen: float = 14.0
			# Subtle thermal halo box
			draw_rect(Rect2(-half_w, -half_h, half_w * 2.0, half_h * 2.0), glow_col, false, 5.0)
			# Crisp 4 corner target brackets
			for sx in [-1.0, 1.0]:
				for sy in [-1.0, 1.0]:
					var cx: float = sx * half_w
					var cy: float = sy * half_h
					draw_line(Vector2(cx, cy), Vector2(cx - sx * blen, cy), hot_col, 2.8)
					draw_line(Vector2(cx, cy), Vector2(cx, cy - sy * blen), hot_col, 2.8)

			if is_drifter_threat and _drift_dir != 0:
				# Projected merge trajectory vector into adjacent lane
				var target_dx: float = float(_drift_dir) * 110.0
				draw_dashed_line(Vector2(0.0, 0.0), Vector2(target_dx, 0.0), hot_col, 2.4, 8.0)
				draw_arc(Vector2(target_dx, 0.0), 10.0 + pulse * 4.0, 0.0, TAU, 16, hot_col, 2.2)

			var nvg_font: Font = UITheme.get_bold_font()
			if nvg_font != null:
				var tag: String = "BRAKING!" if is_braker_threat else ("MERGE <<" if _drift_dir < 0 else "MERGE >>")
				var fsz: int = 13
				var tsz: Vector2 = nvg_font.get_string_size(tag, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz)
				var tpos := Vector2(-tsz.x * 0.5, -half_h - 8.0)
				draw_string_outline(nvg_font, tpos, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 3, Color(0.0, 0.05, 0.01, 0.95))
				draw_string(nvg_font, tpos, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, hot_col)
		else:
			# Subtle thermal signature outline for standard civilian traffic
			var norm_col := Color(0.55, 1.0, 0.62, 0.42)
			draw_rect(Rect2(-half_w + 3.0, -half_h + 4.0, (half_w - 3.0) * 2.0, (half_h - 4.0) * 2.0), norm_col, false, 1.6)

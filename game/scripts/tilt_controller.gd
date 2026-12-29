class_name TiltController
extends Node

const DEADZONE: float = 0.045
const SMOOTH_RATE: float = 18.0
const MAX_CALIBRATION_OFFSET: float = 0.36
const WEB_FULL_TILT_DEG: float = 28.0
const NATIVE_FULL_TILT_G: float = 0.32

var _sensor_detected: bool = false
var _web_orient_received: bool = false
var _raw_tilt: float = 0.0
var _baseline: float = 0.0
var _needs_calibration: bool = true
var _smoothed_axis: float = 0.0
var _permission_requested: bool = false

# Retain JS callbacks on this node so Godot never GCs them while registered on window
var _web_orient_cb: JavaScriptObject = null
var _web_motion_cb: JavaScriptObject = null
var _web_listeners_bound: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_web_sensors()


func _exit_tree() -> void:
	_teardown_web_sensors()


func _setup_web_sensors() -> void:
	if not OS.has_feature("web"):
		return
	var win: JavaScriptObject = JavaScriptBridge.get_interface("window")
	if win == null:
		return
	_web_orient_cb = JavaScriptBridge.create_callback(_on_web_device_orientation)
	_web_motion_cb = JavaScriptBridge.create_callback(_on_web_device_motion)
	win.addEventListener("deviceorientation", _web_orient_cb)
	win.addEventListener("devicemotion", _web_motion_cb)
	_web_listeners_bound = true


func _teardown_web_sensors() -> void:
	if not _web_listeners_bound or not OS.has_feature("web"):
		return
	var win: JavaScriptObject = JavaScriptBridge.get_interface("window")
	if win != null:
		if _web_orient_cb != null:
			win.removeEventListener("deviceorientation", _web_orient_cb)
		if _web_motion_cb != null:
			win.removeEventListener("devicemotion", _web_motion_cb)
	_web_listeners_bound = false
	_web_orient_cb = null
	_web_motion_cb = null


func request_web_permission() -> void:
	if _permission_requested or not OS.has_feature("web"):
		return
	_permission_requested = true
	if bool(JavaScriptBridge.eval("typeof DeviceOrientationEvent !== 'undefined'")):
		var doe: JavaScriptObject = JavaScriptBridge.get_interface("DeviceOrientationEvent")
		if doe != null:
			var req_fn: Variant = doe.requestPermission
			if req_fn != null:
				doe.requestPermission()
	if bool(JavaScriptBridge.eval("typeof DeviceMotionEvent !== 'undefined'")):
		var dme: JavaScriptObject = JavaScriptBridge.get_interface("DeviceMotionEvent")
		if dme != null:
			var req_m_fn: Variant = dme.requestPermission
			if req_m_fn != null:
				dme.requestPermission()


func _get_web_screen_angle() -> int:
	if OS.has_feature("web"):
		var win: JavaScriptObject = JavaScriptBridge.get_interface("window")
		if win != null:
			var scr: Variant = win.screen
			if scr is JavaScriptObject:
				var orient: Variant = (scr as JavaScriptObject).orientation
				if orient is JavaScriptObject:
					var ang_v: Variant = (orient as JavaScriptObject).angle
					if ang_v is int or ang_v is float:
						return (int(ang_v) % 360 + 360) % 360
			var win_orient: Variant = win.orientation
			if win_orient is int or win_orient is float:
				return (int(win_orient) % 360 + 360) % 360
	var vp: Viewport = get_viewport()
	if vp != null:
		var sz: Vector2 = vp.get_visible_rect().size
		if sz.x > sz.y:
			return 90
	return 0


func _on_web_device_orientation(args: Array) -> void:
	if args.is_empty():
		return
	var ev: Variant = args[0]
	if not (ev is JavaScriptObject):
		return
	var jsev := ev as JavaScriptObject
	var gamma_v: Variant = jsev.gamma
	var beta_v: Variant = jsev.beta
	if not (gamma_v is int or gamma_v is float) or not (beta_v is int or beta_v is float):
		return
	var gamma: float = float(gamma_v)
	var beta: float = float(beta_v)
	if is_nan(gamma) or is_nan(beta):
		return

	var angle: int = _get_web_screen_angle()
	var tilt_deg: float = gamma
	if angle == 90:
		tilt_deg = beta
	elif angle == 270:
		tilt_deg = -beta
	elif angle == 180:
		tilt_deg = -gamma

	_raw_tilt = clampf(tilt_deg / WEB_FULL_TILT_DEG, -1.5, 1.5)
	_web_orient_received = true
	_sensor_detected = true


func _on_web_device_motion(args: Array) -> void:
	if _web_orient_received or args.is_empty():
		return
	var ev: Variant = args[0]
	if not (ev is JavaScriptObject):
		return
	var acc_v: Variant = (ev as JavaScriptObject).accelerationIncludingGravity
	if not (acc_v is JavaScriptObject):
		return
	var acc := acc_v as JavaScriptObject
	var ax_v: Variant = acc.x
	var ay_v: Variant = acc.y
	if not (ax_v is int or ax_v is float) or not (ay_v is int or ay_v is float):
		return
	var ax: float = float(ax_v)
	var ay: float = float(ay_v)
	if is_nan(ax) or is_nan(ay):
		return
	if absf(ax) < 0.001 and absf(ay) < 0.001:
		return

	var angle: int = _get_web_screen_angle()
	var lat_g: float = ax / 9.81
	if angle == 90:
		lat_g = -ay / 9.81
	elif angle == 270:
		lat_g = ay / 9.81
	elif angle == 180:
		lat_g = -ax / 9.81

	_raw_tilt = clampf(lat_g / NATIVE_FULL_TILT_G, -1.5, 1.5)
	_sensor_detected = true


func _poll_native_sensor() -> void:
	if _web_orient_received:
		return
	var grav: Vector3 = Input.get_gravity()
	if grav.length_squared() < 0.01:
		grav = Input.get_accelerometer()
	if grav.length_squared() > 0.1:
		var orient: DisplayServer.ScreenOrientation = DisplayServer.screen_get_orientation()
		var lat_g: float = grav.x / 9.81
		if orient == DisplayServer.SCREEN_REVERSE_PORTRAIT:
			lat_g = -grav.x / 9.81
		elif orient == DisplayServer.SCREEN_LANDSCAPE:
			lat_g = -grav.y / 9.81
		elif orient == DisplayServer.SCREEN_REVERSE_LANDSCAPE:
			lat_g = grav.y / 9.81
		_raw_tilt = clampf(lat_g / NATIVE_FULL_TILT_G, -1.5, 1.5)
		_sensor_detected = true


func request_auto_calibrate() -> void:
	_needs_calibration = true
	_smoothed_axis = 0.0


func calibrate_now() -> void:
	_poll_native_sensor()
	if _sensor_detected:
		_baseline = clampf(_raw_tilt, -MAX_CALIBRATION_OFFSET, MAX_CALIBRATION_OFFSET)
		_needs_calibration = false
	else:
		_baseline = 0.0
		_needs_calibration = true
	_smoothed_axis = 0.0


func is_sensor_active() -> bool:
	return _sensor_detected


func get_smoothed_axis() -> float:
	return _smoothed_axis


func update_tilt(delta: float, enabled: bool, sensitivity: float) -> float:
	_poll_native_sensor()
	if not enabled or not _sensor_detected:
		_smoothed_axis = lerpf(_smoothed_axis, 0.0, clampf(delta * 16.0, 0.0, 1.0))
		if absf(_smoothed_axis) < 0.002:
			_smoothed_axis = 0.0
		return _smoothed_axis

	if _needs_calibration:
		_baseline = clampf(_raw_tilt, -MAX_CALIBRATION_OFFSET, MAX_CALIBRATION_OFFSET)
		_needs_calibration = false

	var centered: float = _raw_tilt - _baseline
	var abs_t: float = absf(centered)
	var target: float = 0.0
	if abs_t > DEADZONE:
		var mag: float = (abs_t - DEADZONE) / (1.0 - DEADZONE)
		mag = clampf(mag * maxf(0.35, sensitivity), 0.0, 1.0)
		target = signf(centered) * pow(mag, 1.18)

	_smoothed_axis = lerpf(_smoothed_axis, target, clampf(delta * SMOOTH_RATE, 0.0, 1.0))
	if absf(_smoothed_axis) < 0.002 and target == 0.0:
		_smoothed_axis = 0.0
	return _smoothed_axis

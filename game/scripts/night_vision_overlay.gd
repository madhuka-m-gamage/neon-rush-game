extends CanvasLayer

const NVG_SHADER: Shader = preload("res://shaders/night_vision.gdshader")

var _filter_rect: ColorRect
var _filter_mat: ShaderMaterial
var _reticle_overlay: Control
var _intensity: float = 0.0
var _target_intensity: float = 0.0
var _boot_flash: float = 0.0
var _time_sec: float = 0.0
var _active_markers: Array = []
var _is_playing: bool = false
var _font: Font


class TacticalReticleControl extends Control:
	var owner_layer: CanvasLayer

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if owner_layer != null:
			owner_layer.draw_tactical_overlay(self)


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font = UITheme.get_bold_font()

	_filter_rect = ColorRect.new()
	_filter_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_filter_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_filter_rect.color = Color.WHITE

	_filter_mat = ShaderMaterial.new()
	_filter_mat.shader = NVG_SHADER
	_filter_mat.set_shader_parameter("intensity", 0.0)
	_filter_mat.set_shader_parameter("boot_flash", 0.0)
	_filter_mat.set_shader_parameter("time_sec", 0.0)
	_filter_rect.material = _filter_mat
	_filter_rect.visible = false
	add_child(_filter_rect)

	_reticle_overlay = TacticalReticleControl.new()
	_reticle_overlay.owner_layer = self
	_reticle_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_reticle_overlay.visible = false
	add_child(_reticle_overlay)

	set_night_vision(GameState.night_vision_enabled, false)


func set_night_vision(enabled: bool, with_boot_flash: bool = true) -> void:
	_target_intensity = 1.0 if enabled else 0.0
	if enabled and with_boot_flash:
		_boot_flash = 1.0
	if enabled:
		_filter_rect.visible = true
		_reticle_overlay.visible = true


func update_tactical_scan(_delta: float, is_playing: bool, markers: Array = []) -> void:
	_is_playing = is_playing
	_active_markers = markers
	if _reticle_overlay != null and _reticle_overlay.visible:
		_reticle_overlay.queue_redraw()


func _process(delta: float) -> void:
	_time_sec += delta
	var rate: float = 6.5 if _target_intensity > _intensity else 7.5
	_intensity = move_toward(_intensity, _target_intensity, delta * rate)
	if _boot_flash > 0.0:
		_boot_flash = maxf(0.0, _boot_flash - delta * 3.8)

	var active: bool = _intensity > 0.002 or _target_intensity > 0.002
	if _filter_rect != null:
		_filter_rect.visible = active
		if active and _filter_mat != null:
			_filter_mat.set_shader_parameter("intensity", _intensity)
			_filter_mat.set_shader_parameter("boot_flash", _boot_flash)
			_filter_mat.set_shader_parameter("time_sec", _time_sec)

	if _reticle_overlay != null:
		_reticle_overlay.visible = active
		if active:
			_reticle_overlay.queue_redraw()


func draw_tactical_overlay(ctrl: Control) -> void:
	if _intensity <= 0.02:
		return
	var sz: Vector2 = ctrl.size
	if sz.x <= 10.0 or sz.y <= 10.0:
		return

	var a: float = _intensity
	var line_col := Color(0.32, 1.0, 0.45, 0.42 * a)
	var bright_col := Color(0.62, 1.0, 0.68, 0.72 * a)

	# 1. Crisp tactical NVG corner framing brackets
	var m: float = 16.0
	var b_len: float = 28.0
	# Top-left
	ctrl.draw_line(Vector2(m, m + b_len), Vector2(m, m), line_col, 2.0)
	ctrl.draw_line(Vector2(m, m), Vector2(m + b_len, m), line_col, 2.0)
	# Top-right
	ctrl.draw_line(Vector2(sz.x - m - b_len, m), Vector2(sz.x - m, m), line_col, 2.0)
	ctrl.draw_line(Vector2(sz.x - m, m), Vector2(sz.x - m, m + b_len), line_col, 2.0)
	# Bottom-left
	ctrl.draw_line(Vector2(m, sz.y - m - b_len), Vector2(m, sz.y - m), line_col, 2.0)
	ctrl.draw_line(Vector2(m, sz.y - m), Vector2(m + b_len, sz.y - m), line_col, 2.0)
	# Bottom-right
	ctrl.draw_line(Vector2(sz.x - m - b_len, sz.y - m), Vector2(sz.x - m, sz.y - m), line_col, 2.0)
	ctrl.draw_line(Vector2(sz.x - m, sz.y - m), Vector2(sz.x - m, sz.y - m - b_len), line_col, 2.0)

	# Subtle vertical tactical rangefinder ticks on left & right margins
	var mid_y: float = sz.y * 0.5
	for i in range(-3, 4):
		var ty: float = mid_y + float(i) * 44.0
		var tw: float = 14.0 if i == 0 else 8.0
		ctrl.draw_line(Vector2(m + 4.0, ty), Vector2(m + 4.0 + tw, ty), Color(0.32, 1.0, 0.45, 0.28 * a), 1.5)
		ctrl.draw_line(Vector2(sz.x - m - 4.0 - tw, ty), Vector2(sz.x - m - 4.0, ty), Color(0.32, 1.0, 0.45, 0.28 * a), 1.5)

	# 2. Long-range early-warning tactical markers along top corridor during active runs
	if not _is_playing or _active_markers.is_empty():
		return

	var pulse: float = 0.55 + 0.45 * sin(_time_sec * 11.0)
	var strip_y: float = 44.0
	for mk in _active_markers:
		var sx: float = clampf(float(mk.get("screen_x", sz.x * 0.5)), 86.0, sz.x - 86.0)
		var tag: String = str(mk.get("tag", "HAZARD"))
		var dist_m: int = int(mk.get("dist_m", 0))
		var col: Color = mk.get("color", bright_col)
		var is_friendly: bool = bool(mk.get("friendly", false))

		var draw_col := Color(col.r, col.g, col.b, (0.72 + 0.28 * pulse) * a)
		var bg_col := Color(0.01, 0.08, 0.03, 0.84 * a)
		var pill_w: float = 104.0
		var pill_h: float = 24.0
		var pill_rect := Rect2(sx - pill_w * 0.5, strip_y, pill_w, pill_h)
		ctrl.draw_rect(pill_rect, bg_col, true)
		ctrl.draw_rect(pill_rect, draw_col, false, 1.8)

		# Directional pointer chevron below/above pill
		if is_friendly:
			var diamond := PackedVector2Array([
				Vector2(sx, strip_y + pill_h + 11.0),
				Vector2(sx - 6.0, strip_y + pill_h + 5.0),
				Vector2(sx, strip_y + pill_h - 1.0),
				Vector2(sx + 6.0, strip_y + pill_h + 5.0),
			])
			ctrl.draw_colored_polygon(diamond, draw_col)
		else:
			var chev := PackedVector2Array([
				Vector2(sx - 7.0, strip_y + pill_h + 3.0),
				Vector2(sx, strip_y + pill_h + 11.0),
				Vector2(sx + 7.0, strip_y + pill_h + 3.0),
			])
			ctrl.draw_polyline(chev, draw_col, 2.4)

		if _font != null:
			var txt: String = "%s %dm" % [tag, dist_m]
			var fsz: int = 12
			var tsz: Vector2 = _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz)
			var tpos := Vector2(sx - tsz.x * 0.5, strip_y + pill_h - 6.0)
			ctrl.draw_string_outline(_font, tpos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 3, Color(0.0, 0.04, 0.01, 0.95 * a))
			ctrl.draw_string(_font, tpos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, draw_col)

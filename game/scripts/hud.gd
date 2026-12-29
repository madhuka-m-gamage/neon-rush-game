extends CanvasLayer

signal siren_button_pressed
signal pause_button_pressed
signal mute_button_pressed

var _root: Control
var _top_center: VBoxContainer
var _timer_lbl: Label
var _dist_bar: ProgressBar
var _pause_btn: Button
var _siren_btn: Button
var _siren_bar: ProgressBar
var _siren_bonus_lbl: Label
var _banner_label: Label
var _banner_timer: float = 0.0
var _hud_visible: bool = false
var _last_vp_size: Vector2 = Vector2.ZERO
var _last_pulse_sec: int = -1


func _ready() -> void:
	layer = 10
	_build_ui()
	_update_layout()
	set_hud_visible(false)


func _build_ui() -> void:
	var bold: Font = UITheme.get_bold_font()
	var reg: Font = UITheme.get_regular_font()

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UITheme.get_theme()
	add_child(_root)

	# Top centre: big countdown timer + thin distance bar
	_top_center = VBoxContainer.new()
	_top_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_center.alignment = BoxContainer.ALIGNMENT_CENTER
	_top_center.add_theme_constant_override("separation", 6)
	_root.add_child(_top_center)

	_timer_lbl = Label.new()
	_timer_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_timer_lbl.text = "34.0"
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_lbl.add_theme_font_override("font", bold)
	_timer_lbl.add_theme_font_size_override("font_size", 56)
	_timer_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT)
	_timer_lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	_timer_lbl.add_theme_constant_override("outline_size", 5)
	_top_center.add_child(_timer_lbl)

	_dist_bar = ProgressBar.new()
	_dist_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dist_bar.show_percentage = false
	_dist_bar.min_value = 0.0
	_dist_bar.max_value = 100.0
	_dist_bar.value = 0.0
	_dist_bar.custom_minimum_size = Vector2(280, 8)
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.08, 0.11, 0.22, 0.82)
	bar_bg.set_corner_radius_all(4)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = UITheme.COL_CYAN
	bar_fill.set_corner_radius_all(4)
	_dist_bar.add_theme_stylebox_override("background", bar_bg)
	_dist_bar.add_theme_stylebox_override("fill", bar_fill)
	_top_center.add_child(_dist_bar)

	# Decoupled toast banner (never shifts top timer or pause button)
	_banner_label = Label.new()
	_banner_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner_label.clip_contents = true
	_banner_label.add_theme_font_override("font", bold)
	_banner_label.add_theme_font_size_override("font_size", 20)
	_banner_label.add_theme_color_override("font_color", UITheme.COL_CYAN)
	_banner_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_banner_label.add_theme_constant_override("outline_size", 4)
	_banner_label.visible = false
	_root.add_child(_banner_label)

	# Top right: pause button (>= 64x64, STOP so taps never steer)
	_pause_btn = Button.new()
	_pause_btn.text = "❚❚"
	_pause_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_btn.custom_minimum_size = Vector2(64, 64)
	UITheme.style_button(_pause_btn, UITheme.COL_CYAN, 22)
	_pause_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -5.0)
		pause_button_pressed.emit()
	)
	_root.add_child(_pause_btn)

	# Bottom centre: big siren thumb button (>= 120x120, STOP so taps never steer)
	_siren_btn = Button.new()
	_siren_btn.text = "SIREN"
	_siren_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_siren_btn.custom_minimum_size = Vector2(128, 128)
	UITheme.style_button(_siren_btn, UITheme.COL_MAGENTA, 22)
	_siren_btn.pressed.connect(func() -> void:
		siren_button_pressed.emit()
	)
	_root.add_child(_siren_btn)

	_siren_bar = ProgressBar.new()
	_siren_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_siren_bar.show_percentage = false
	_siren_bar.min_value = 0.0
	_siren_bar.max_value = 100.0
	_siren_bar.value = 100.0
	_siren_bar.custom_minimum_size = Vector2(116, 8)
	var s_bg := StyleBoxFlat.new()
	s_bg.bg_color = Color(0.08, 0.11, 0.22, 0.85)
	s_bg.set_corner_radius_all(4)
	var s_fill := StyleBoxFlat.new()
	s_fill.bg_color = UITheme.COL_MAGENTA
	s_fill.set_corner_radius_all(4)
	_siren_bar.add_theme_stylebox_override("background", s_bg)
	_siren_bar.add_theme_stylebox_override("fill", s_fill)
	_root.add_child(_siren_bar)

	_siren_bonus_lbl = Label.new()
	_siren_bonus_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_siren_bonus_lbl.add_theme_font_override("font", reg)
	_siren_bonus_lbl.add_theme_font_size_override("font_size", 18)
	_siren_bonus_lbl.add_theme_color_override("font_color", UITheme.COL_AMBER)
	_siren_bonus_lbl.visible = false
	_root.add_child(_siren_bonus_lbl)


func _process(delta: float) -> void:
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0 and _banner_label != null:
			_banner_label.visible = false
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	if vp_size != _last_vp_size:
		_update_layout()


func _update_layout() -> void:
	if _root == null:
		return
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	_last_vp_size = vp_size
	var insets: Dictionary = UITheme.get_safe_insets(vp_size)
	var pad_top: float = float(insets["top"]) + 10.0
	var pad_right: float = float(insets["right"]) + 14.0
	var pad_bottom: float = float(insets["bottom"]) + 22.0

	var bar_w: float = clampf(vp_size.x * 0.44, 220.0, 380.0)
	_dist_bar.custom_minimum_size = Vector2(bar_w, 8.0)
	_top_center.size = Vector2(bar_w, 78.0)
	_top_center.position = Vector2((vp_size.x - bar_w) * 0.5, pad_top)

	_pause_btn.size = Vector2(64.0, 64.0)
	_pause_btn.position = Vector2(vp_size.x - pad_right - 64.0, pad_top + 4.0)

	var banner_w: float = minf(vp_size.x - 48.0, 560.0)
	_banner_label.size = Vector2(banner_w, 56.0)
	_banner_label.position = Vector2((vp_size.x - banner_w) * 0.5, pad_top + 88.0)

	var btn_sz: float = 128.0
	_siren_btn.size = Vector2(btn_sz, btn_sz)
	_siren_btn.position = Vector2((vp_size.x - btn_sz) * 0.5, vp_size.y - pad_bottom - btn_sz)

	_siren_bar.size = Vector2(btn_sz - 12.0, 8.0)
	_siren_bar.position = Vector2((vp_size.x - (btn_sz - 12.0)) * 0.5, vp_size.y - pad_bottom + 6.0)

	_siren_bonus_lbl.position = Vector2((vp_size.x + btn_sz) * 0.5 + 8.0, vp_size.y - pad_bottom - btn_sz * 0.5 - 12.0)


func set_hud_visible(show_hud: bool) -> void:
	_hud_visible = show_hud
	if _root != null:
		_root.visible = show_hud
	if not show_hud and _banner_label != null:
		_banner_label.visible = false
		_banner_timer = 0.0


func update_mute_label(_is_muted: bool) -> void:
	pass


func show_banner(text: String, color: Color = UITheme.COL_CYAN, duration: float = 1.15) -> void:
	if _banner_label == null:
		return
	_banner_label.text = text
	_banner_label.add_theme_color_override("font_color", color)
	_banner_label.visible = true
	_banner_timer = duration


func update_hud(time_left: float, dist_rem_m: float, total_dist_m: float, siren_ratio: float, bonus_charges: int = 0, rush_active: bool = false) -> void:
	if not _hud_visible or _timer_lbl == null:
		return
	var clamped_t: float = maxf(0.0, time_left)
	_timer_lbl.text = "%.1f" % clamped_t

	if rush_active:
		_timer_lbl.add_theme_color_override("font_outline_color", UITheme.COL_MAGENTA)
	else:
		_timer_lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))

	if clamped_t <= 8.0:
		_timer_lbl.add_theme_color_override("font_color", UITheme.COL_AMBER)
		var whole_sec: int = int(ceilf(clamped_t))
		if whole_sec != _last_pulse_sec and whole_sec > 0:
			_last_pulse_sec = whole_sec
			_timer_lbl.pivot_offset = _timer_lbl.size * 0.5
			var tw := create_tween()
			tw.tween_property(_timer_lbl, "scale", Vector2(1.16, 1.16), 0.06)
			tw.tween_property(_timer_lbl, "scale", Vector2.ONE, 0.12)
	else:
		_last_pulse_sec = -1
		_timer_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT)
		_timer_lbl.scale = Vector2.ONE

	var progress: float = clampf(1.0 - (dist_rem_m / maxf(total_dist_m, 1.0)), 0.0, 1.0)
	_dist_bar.value = progress * 100.0

	var ready: bool = siren_ratio >= 0.999 or bonus_charges > 0
	_siren_bar.value = clampf(siren_ratio, 0.0, 1.0) * 100.0
	_siren_btn.modulate = Color(1.0, 1.0, 1.0, 1.0) if ready else Color(0.62, 0.68, 0.80, 0.62)
	_siren_btn.text = "SIREN" if ready else "%d%%" % int(roundf(siren_ratio * 100.0))

	if bonus_charges > 0:
		_siren_bonus_lbl.text = "×%d" % bonus_charges
		_siren_bonus_lbl.visible = true
	else:
		_siren_bonus_lbl.visible = false

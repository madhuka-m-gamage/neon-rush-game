class_name AmbulanceDashboard
extends Node

signal siren_button_pressed

var _touch: bool = false
var _pulse_time: float = 0.0
var _siren_flash_timer: float = 0.0
var _siren_ready_state: bool = true
var _siren_reserve_only: bool = false
var _last_siren_ratio: float = 1.0
var _accent_color: Color = UITheme.COL_CYAN

# Mission detail widgets (Left side margin)
var _mission_panel: PanelContainer
var _route_label: Label
var _credits_label: Label
var _timer_label: Label
var _dist_label: Label
var _dist_bar: ProgressBar
var _status_badge_label: Label

# Speedometer & Siren widgets (Right side margin)
var _speedo_panel: PanelContainer
var _speedo: _SpeedometerGauge
var _siren_btn: Button
var _siren_title_label: Label
var _siren_sub_label: Label
var _siren_bar: ProgressBar
var _siren_strobe: _SirenStrobeStrip

var _last_rim_col: Color = Color(-1.0, -1.0, -1.0, -1.0)


func build_side_modules(left_parent: Control, right_parent: Control) -> void:
	_touch = UITheme.is_touch_device()
	var bold_font: Font = UITheme.get_bold_font()
	var reg_font: Font = UITheme.get_regular_font()

	# =========================================================================
	# 1. MISSION DETAIL / EMS DISPATCH MDT (Left Side Margin)
	# =========================================================================
	_mission_panel = PanelContainer.new()
	_mission_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mission_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mission_panel.custom_minimum_size = Vector2(252 if _touch else 238, 0)
	_mission_panel.add_theme_stylebox_override("panel", _make_module_style(UITheme.COL_CYAN, 12, 9))
	left_parent.add_child(_mission_panel)

	var mission_vb := VBoxContainer.new()
	mission_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mission_vb.add_theme_constant_override("separation", 5)
	_mission_panel.add_child(mission_vb)

	var top_meta := HBoxContainer.new()
	top_meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_meta.add_theme_constant_override("separation", 6)
	mission_vb.add_child(top_meta)

	_route_label = _make_label("DISPATCH • R1", bold_font, 15 if _touch else 12, UITheme.COL_CYAN)
	top_meta.add_child(_route_label)

	var m_sp := Control.new()
	m_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_meta.add_child(m_sp)

	_credits_label = _make_label("0 CR", bold_font, 15 if _touch else 12, UITheme.COL_AMBER)
	top_meta.add_child(_credits_label)

	var mid_row := HBoxContainer.new()
	mid_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid_row.add_theme_constant_override("separation", 8)
	mission_vb.add_child(mid_row)

	_timer_label = _make_label("34.0s", bold_font, 30 if _touch else 26, UITheme.COL_TEXT)
	mid_row.add_child(_timer_label)

	var mid_sp := Control.new()
	mid_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid_row.add_child(mid_sp)

	_dist_label = _make_label("1100m TO ER", bold_font, 15 if _touch else 13, UITheme.COL_GREEN)
	_dist_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mid_row.add_child(_dist_label)

	_dist_bar = ProgressBar.new()
	_dist_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dist_bar.show_percentage = false
	_dist_bar.min_value = 0.0
	_dist_bar.max_value = 100.0
	_dist_bar.value = 0.0
	_dist_bar.custom_minimum_size = Vector2(0, 9 if _touch else 7)
	var dist_bg := StyleBoxFlat.new()
	dist_bg.bg_color = Color(0.03, 0.05, 0.12, 0.9)
	dist_bg.border_color = Color(0.16, 0.50, 0.42, 0.75)
	dist_bg.set_border_width_all(1)
	dist_bg.set_corner_radius_all(3)
	_dist_bar.add_theme_stylebox_override("background", dist_bg)
	var dist_fill := StyleBoxFlat.new()
	dist_fill.bg_color = UITheme.COL_GREEN
	dist_fill.set_corner_radius_all(3)
	_dist_bar.add_theme_stylebox_override("fill", dist_fill)
	mission_vb.add_child(_dist_bar)

	_status_badge_label = _make_label("CODE 3 • PRIORITY", reg_font, 13 if _touch else 11, UITheme.COL_TEXT_DIM)
	_status_badge_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mission_vb.add_child(_status_badge_label)

	# =========================================================================
	# 2. RADIAL SPEEDOMETER & RPM/BOOST GAUGE (Right Side Margin)
	# =========================================================================
	_speedo_panel = PanelContainer.new()
	_speedo_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speedo_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_speedo_panel.custom_minimum_size = Vector2(228 if _touch else 210, 132 if _touch else 118)
	_speedo_panel.add_theme_stylebox_override("panel", _make_module_style(UITheme.COL_CYAN, 8, 6))
	right_parent.add_child(_speedo_panel)

	_speedo = _SpeedometerGauge.new()
	_speedo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_speedo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_speedo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_speedo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speedo_panel.add_child(_speedo)

	# =========================================================================
	# 3. TACTILE SPACEBAR SIREN BUTTON (Right Side Margin, below Speedometer)
	# =========================================================================
	_siren_btn = Button.new()
	_siren_btn.text = ""
	_siren_btn.focus_mode = Control.FOCUS_NONE
	_siren_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_siren_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_siren_btn.custom_minimum_size = Vector2(228 if _touch else 210, 92 if _touch else 84)
	_siren_btn.pressed.connect(func() -> void:
		siren_button_pressed.emit()
	)
	_apply_siren_button_style(UITheme.COL_MAGENTA, 1.0, false)
	right_parent.add_child(_siren_btn)

	var siren_pad := MarginContainer.new()
	siren_pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	siren_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	siren_pad.add_theme_constant_override("margin_left", 10)
	siren_pad.add_theme_constant_override("margin_right", 10)
	siren_pad.add_theme_constant_override("margin_top", 7)
	siren_pad.add_theme_constant_override("margin_bottom", 8)
	_siren_btn.add_child(siren_pad)

	var siren_vb := VBoxContainer.new()
	siren_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	siren_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	siren_vb.add_theme_constant_override("separation", 4)
	siren_pad.add_child(siren_vb)

	_siren_strobe = _SirenStrobeStrip.new()
	_siren_strobe.custom_minimum_size = Vector2(0, 7)
	_siren_strobe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	siren_vb.add_child(_siren_strobe)

	_siren_title_label = _make_label("SIREN [SPACE]" if not _touch else "TAP: SIREN", bold_font, 20 if _touch else 16, Color.WHITE)
	_siren_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	siren_vb.add_child(_siren_title_label)

	_siren_sub_label = _make_label("TAP SCREEN TO CLEAR" if _touch else "READY TO CLEAR", bold_font, 13 if _touch else 11, UITheme.COL_MAGENTA)
	_siren_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	siren_vb.add_child(_siren_sub_label)

	_siren_bar = ProgressBar.new()
	_siren_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_siren_bar.show_percentage = false
	_siren_bar.min_value = 0.0
	_siren_bar.max_value = 100.0
	_siren_bar.value = 100.0
	_siren_bar.custom_minimum_size = Vector2(0, 9 if _touch else 7)
	var sb_bg := StyleBoxFlat.new()
	sb_bg.bg_color = Color(0.04, 0.03, 0.10, 0.92)
	sb_bg.border_color = Color(0.65, 0.22, 0.58, 0.72)
	sb_bg.set_border_width_all(1)
	sb_bg.set_corner_radius_all(3)
	_siren_bar.add_theme_stylebox_override("background", sb_bg)
	var sb_fill := StyleBoxFlat.new()
	sb_fill.bg_color = UITheme.COL_MAGENTA
	sb_fill.set_corner_radius_all(3)
	_siren_bar.add_theme_stylebox_override("fill", sb_fill)
	siren_vb.add_child(_siren_bar)


func _make_module_style(accent: Color, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.018, 0.026, 0.078, 0.84)
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.72)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.shadow_color = Color(accent.r, accent.g, accent.b, 0.16)
	sb.shadow_size = 6
	return sb


func _apply_siren_button_style(accent: Color, glow_intensity: float, is_disabled: bool) -> void:
	if _siren_btn == null:
		return
	var normal_sb := StyleBoxFlat.new()
	if is_disabled:
		normal_sb.bg_color = Color(0.04, 0.045, 0.10, 0.76)
		normal_sb.border_color = Color(0.32, 0.36, 0.50, 0.55)
		normal_sb.set_border_width_all(1)
		normal_sb.shadow_size = 0
	else:
		normal_sb.bg_color = Color(
			accent.r * (0.20 + 0.14 * glow_intensity) + 0.025,
			accent.g * (0.18 + 0.12 * glow_intensity) + 0.025,
			accent.b * (0.22 + 0.14 * glow_intensity) + 0.07,
			0.92
		)
		normal_sb.border_color = accent.lerp(Color.WHITE, 0.25 * glow_intensity)
		normal_sb.set_border_width_all(2)
		normal_sb.shadow_color = Color(accent.r, accent.g, accent.b, 0.22 + 0.30 * glow_intensity)
		normal_sb.shadow_size = 8
	normal_sb.set_corner_radius_all(10)

	var hover_sb := normal_sb.duplicate() as StyleBoxFlat
	hover_sb.bg_color = normal_sb.bg_color.lightened(0.12)
	hover_sb.border_color = accent.lightened(0.28)

	var pressed_sb := normal_sb.duplicate() as StyleBoxFlat
	pressed_sb.bg_color = Color(accent.r * 0.55, accent.g * 0.55, accent.b * 0.55, 0.96)
	pressed_sb.border_color = Color.WHITE

	_siren_btn.add_theme_stylebox_override("normal", normal_sb)
	_siren_btn.add_theme_stylebox_override("hover", hover_sb)
	_siren_btn.add_theme_stylebox_override("pressed", pressed_sb)
	_siren_btn.add_theme_stylebox_override("disabled", normal_sb)
	_siren_btn.add_theme_stylebox_override("focus", hover_sb)


func _make_label(text_val: String, font_res: Font, size_px: int, col: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text_val
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", font_res)
	lbl.add_theme_font_size_override("font_size", size_px)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_constant_override("outline_size", 2)
	lbl.add_theme_color_override("font_outline_color", Color(0.01, 0.015, 0.05, 0.92))
	return lbl


func update_mission(time_left: float, dist_rem_m: float, total_dist_m: float, credits: int, route_lvl: int, badge_text: String, badge_color: Color) -> void:
	if _route_label == null:
		return
	_route_label.text = "DISPATCH • R%d" % route_lvl
	_credits_label.text = "%d CR" % credits
	_dist_label.text = "%dm TO ER" % maxi(0, int(ceilf(dist_rem_m)))
	var progress_pct: float = clampf((1.0 - dist_rem_m / maxf(total_dist_m, 1.0)) * 100.0, 0.0, 100.0)
	_dist_bar.value = progress_pct

	_timer_label.text = "%.1fs" % maxf(0.0, time_left)
	if time_left <= 8.0:
		var flash: bool = fmod(time_left * 5.0, 1.0) > 0.45
		_timer_label.add_theme_color_override("font_color", UITheme.COL_RED if flash else Color.WHITE)
	else:
		_timer_label.add_theme_color_override("font_color", UITheme.COL_TEXT)

	if badge_text.is_empty():
		_status_badge_label.text = "CODE 3 • PRIORITY"
		_status_badge_label.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
	else:
		_status_badge_label.text = badge_text
		_status_badge_label.add_theme_color_override("font_color", badge_color)


func update_siren(delta: float, siren_ratio: float, bonus_siren_charges: int, siren_fx_ratio: float) -> void:
	if _siren_btn == null:
		return
	_pulse_time += delta
	if siren_ratio < _last_siren_ratio - 0.25 or siren_fx_ratio > 0.75:
		_siren_flash_timer = maxf(_siren_flash_timer, 0.35)
	_last_siren_ratio = siren_ratio
	if _siren_flash_timer > 0.0:
		_siren_flash_timer = maxf(0.0, _siren_flash_timer - delta)

	_siren_bar.value = siren_ratio * 100.0
	var primary_ready: bool = siren_ratio >= 0.999
	var can_fire: bool = primary_ready or bonus_siren_charges > 0
	_siren_ready_state = primary_ready
	_siren_reserve_only = (not primary_ready) and bonus_siren_charges > 0

	var pulse: float = 0.5 + 0.5 * sin(_pulse_time * 7.0)
	var flash_boost: float = clampf(_siren_flash_timer / 0.35, 0.0, 1.0)
	var accent: Color = UITheme.COL_MAGENTA if primary_ready else (UITheme.COL_AMBER if _siren_reserve_only else UITheme.COL_CYAN)
	if flash_boost > 0.01:
		accent = accent.lerp(Color.WHITE, flash_boost * 0.55)

	_siren_btn.disabled = not can_fire
	if primary_ready:
		if _touch:
			_siren_sub_label.text = ("TAP • +%d RES" % bonus_siren_charges) if bonus_siren_charges > 0 else "TAP SCREEN TO CLEAR"
		else:
			_siren_sub_label.text = ("READY  +%d RES" % bonus_siren_charges) if bonus_siren_charges > 0 else "READY TO CLEAR"
		_siren_sub_label.add_theme_color_override("font_color", UITheme.COL_MAGENTA.lerp(Color.WHITE, pulse * 0.35))
		_siren_title_label.add_theme_color_override("font_color", Color.WHITE)
		_apply_siren_button_style(accent, maxf(pulse, flash_boost), false)
	elif _siren_reserve_only:
		_siren_sub_label.text = ("TAP • RES +%d" % bonus_siren_charges) if _touch else ("RESERVE +%d READY" % bonus_siren_charges)
		_siren_sub_label.add_theme_color_override("font_color", UITheme.COL_AMBER.lerp(Color.WHITE, pulse * 0.25))
		_siren_title_label.add_theme_color_override("font_color", Color.WHITE)
		_apply_siren_button_style(accent, maxf(pulse * 0.75, flash_boost), false)
	else:
		_siren_sub_label.text = "CHARGING %d%%" % int(siren_ratio * 100.0)
		_siren_sub_label.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
		_siren_title_label.add_theme_color_override("font_color", Color(0.66, 0.72, 0.84, 0.85))
		_apply_siren_button_style(UITheme.COL_MAGENTA, 0.0, true)

	if _siren_strobe != null:
		_siren_strobe.update_strobe(delta, can_fire, siren_fx_ratio)


func set_side_widths(left_w: float, right_w: float) -> void:
	if _mission_panel != null:
		_mission_panel.custom_minimum_size.x = maxf(140.0, left_w - 8.0)
	if _speedo_panel != null:
		_speedo_panel.custom_minimum_size.x = maxf(140.0, right_w - 8.0)
	if _siren_btn != null:
		_siren_btn.custom_minimum_size.x = maxf(140.0, right_w - 8.0)


func set_portrait_compact(compact: bool) -> void:
	if compact:
		if _speedo_panel != null:
			_speedo_panel.custom_minimum_size.y = 82.0
		if _siren_btn != null:
			_siren_btn.custom_minimum_size.y = 66.0
		if _mission_panel != null:
			_mission_panel.add_theme_stylebox_override("panel", _make_module_style(_accent_color, 8, 6))
		if _timer_label != null:
			_timer_label.add_theme_font_size_override("font_size", 24)
		if _route_label != null:
			_route_label.add_theme_font_size_override("font_size", 13)
		if _credits_label != null:
			_credits_label.add_theme_font_size_override("font_size", 13)
		if _dist_label != null:
			_dist_label.add_theme_font_size_override("font_size", 13)
		if _status_badge_label != null:
			_status_badge_label.add_theme_font_size_override("font_size", 11)
	else:
		if _speedo_panel != null:
			_speedo_panel.custom_minimum_size.y = 132.0 if _touch else 118.0
		if _siren_btn != null:
			_siren_btn.custom_minimum_size.y = 92.0 if _touch else 84.0
		if _mission_panel != null:
			_mission_panel.add_theme_stylebox_override("panel", _make_module_style(_accent_color, 12, 9))
		if _timer_label != null:
			_timer_label.add_theme_font_size_override("font_size", 30 if _touch else 26)
		if _route_label != null:
			_route_label.add_theme_font_size_override("font_size", 15 if _touch else 12)
		if _credits_label != null:
			_credits_label.add_theme_font_size_override("font_size", 15 if _touch else 12)
		if _dist_label != null:
			_dist_label.add_theme_font_size_override("font_size", 15 if _touch else 13)
		if _status_badge_label != null:
			_status_badge_label.add_theme_font_size_override("font_size", 13 if _touch else 11)


func update_cockpit(delta: float, speed_kmh: int, max_speed_kmh: int, siren_fx_ratio: float, is_slipping: bool, rush_active: bool, accent_col: Color) -> void:
	_accent_color = accent_col
	var rim_col: Color = accent_col
	if siren_fx_ratio > 0.08:
		rim_col = rim_col.lerp(UITheme.COL_MAGENTA, siren_fx_ratio * 0.75)
	elif rush_active:
		rim_col = rim_col.lerp(UITheme.COL_AMBER, 0.55)

	if not rim_col.is_equal_approx(_last_rim_col):
		_last_rim_col = rim_col
		if _mission_panel != null:
			_mission_panel.add_theme_stylebox_override("panel", _make_module_style(rim_col, 12, 9))
		if _speedo_panel != null:
			_speedo_panel.add_theme_stylebox_override("panel", _make_module_style(rim_col, 8, 6))

	if _speedo != null:
		_speedo.update_speed(delta, speed_kmh, max_speed_kmh, siren_fx_ratio, is_slipping, rush_active, accent_col)


# =============================================================================
# INNER CUSTOM-DRAWN COCKPIT COMPONENTS
# =============================================================================

class _SpeedometerGauge extends Control:
	var _display_speed: float = 160.0
	var _max_speed: float = 290.0
	var _siren_fx: float = 0.0
	var _is_slipping: bool = false
	var _rush_active: bool = false
	var _accent: Color = UITheme.COL_CYAN
	var _pulse: float = 0.0

	func update_speed(delta: float, speed_kmh: int, max_speed_kmh: int, siren_fx: float, is_slipping: bool, rush_active: bool, accent: Color) -> void:
		_display_speed = lerpf(_display_speed, float(speed_kmh), clampf(delta * 12.0, 0.0, 1.0))
		_max_speed = maxf(220.0, float(max_speed_kmh) + 25.0)
		_siren_fx = siren_fx
		_is_slipping = is_slipping
		_rush_active = rush_active
		_accent = accent
		_pulse += delta * 8.0
		queue_redraw()

	func _draw() -> void:
		var r: Vector2 = size
		if r.x < 20.0 or r.y < 20.0:
			return
		var center := Vector2(r.x * 0.5, r.y * 0.58)
		var radius: float = minf(r.x * 0.40, r.y * 0.48)

		# Sweep from 145 deg (bottom-left) clockwise over top (270 deg) to 395 deg (bottom-right)
		var start_ang: float = deg_to_rad(145.0)
		var sweep_ang: float = deg_to_rad(250.0)
		var speed_norm: float = clampf(_display_speed / _max_speed, 0.0, 1.0)
		var rpm_ratio: float = clampf(speed_norm + _siren_fx * 0.22, 0.0, 1.0)

		# Dark dial backing arc
		draw_arc(center, radius, start_ang, start_ang + sweep_ang, 32, Color(0.08, 0.14, 0.26, 0.85), 8.0, true)

		# Segmented neon RPM / speed bars
		var seg_count: int = 16
		var seg_gap: float = 0.032
		var seg_span: float = (sweep_ang / float(seg_count)) - seg_gap
		for i in range(seg_count):
			var t: float = float(i) / float(seg_count - 1)
			var a0: float = start_ang + float(i) * (seg_span + seg_gap)
			var a1: float = a0 + seg_span
			var lit: bool = t <= rpm_ratio + 0.01
			var seg_col: Color
			if t < 0.55:
				seg_col = UITheme.COL_CYAN
			elif t < 0.80:
				seg_col = UITheme.COL_AMBER
			else:
				seg_col = UITheme.COL_MAGENTA
			if lit:
				draw_arc(center, radius, a0, a1, 4, Color(seg_col.r, seg_col.g, seg_col.b, 0.30), 11.5, true)
				draw_arc(center, radius, a0, a1, 4, seg_col, 5.5, true)
			else:
				draw_arc(center, radius, a0, a1, 4, Color(0.16, 0.24, 0.38, 0.45), 4.0, true)

		# Inner fine bezel ring
		draw_arc(center, radius - 9.0, start_ang, start_ang + sweep_ang, 28, Color(_accent.r, _accent.g, _accent.b, 0.32), 1.2, true)

		# Glowing sweeping needle along the outer dial rim so digital speed stays 100% unobstructed
		var needle_ang: float = start_ang + sweep_ang * rpm_ratio
		var needle_dir := Vector2(cos(needle_ang), sin(needle_ang))
		var tip: Vector2 = center + needle_dir * (radius - 2.0)
		var base_pt: Vector2 = center + needle_dir * (radius - 16.0)
		var needle_col: Color = UITheme.COL_MAGENTA if (_siren_fx > 0.15 or rpm_ratio > 0.82) else UITheme.COL_CYAN
		draw_line(base_pt, tip, Color(needle_col.r, needle_col.g, needle_col.b, 0.45), 5.5, true)
		draw_line(base_pt, tip, Color.WHITE, 2.2, true)
		draw_circle(tip, 2.6, Color.WHITE)

		# Crisp digital speed readout
		var bold_font: Font = UITheme.get_bold_font()
		var speed_str: String = "%d" % int(roundf(_display_speed))
		var spd_size: int = 24 if r.y >= 96.0 else 20
		var str_w: float = bold_font.get_string_size(speed_str, HORIZONTAL_ALIGNMENT_CENTER, -1, spd_size).x
		draw_string(bold_font, Vector2(center.x - str_w * 0.5, center.y + 8.0), speed_str, HORIZONTAL_ALIGNMENT_LEFT, -1, spd_size, UITheme.COL_TEXT)

		var unit_str: String = "KM/H"
		var unit_col: Color = UITheme.COL_CYAN
		if _is_slipping:
			unit_str = "SLIP!"
			unit_col = UITheme.COL_MAGENTA
		elif _siren_fx > 0.15:
			unit_str = "BOOST"
			unit_col = UITheme.COL_MAGENTA
		elif _rush_active:
			unit_str = "RUSH"
			unit_col = UITheme.COL_AMBER
		var unit_size: int = 11
		var unit_w: float = bold_font.get_string_size(unit_str, HORIZONTAL_ALIGNMENT_CENTER, -1, unit_size).x
		draw_string(bold_font, Vector2(center.x - unit_w * 0.5, center.y + 23.0), unit_str, HORIZONTAL_ALIGNMENT_LEFT, -1, unit_size, unit_col)


class _SirenStrobeStrip extends Control:
	var _phase: float = 0.0
	var _ready_flag: bool = true
	var _fx_ratio: float = 0.0

	func update_strobe(delta: float, is_ready: bool, fx_ratio: float) -> void:
		var spd: float = 20.0 if fx_ratio > 0.05 else (9.0 if is_ready else 2.5)
		_phase += delta * spd
		_ready_flag = is_ready
		_fx_ratio = fx_ratio
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 10.0 or h < 2.0:
			return
		var mid: float = w * 0.5
		var gap: float = 6.0
		var left_on: float = 0.35 + 0.65 * (0.5 + 0.5 * sin(_phase))
		var right_on: float = 0.35 + 0.65 * (0.5 + 0.5 * sin(_phase + PI))
		if not _ready_flag and _fx_ratio <= 0.05:
			left_on *= 0.32
			right_on *= 0.32
		draw_rect(Rect2(0.0, 1.0, mid - gap * 0.5, h - 2.0), Color(1.0, 0.16, 0.32, left_on), true)
		draw_rect(Rect2(mid + gap * 0.5, 1.0, mid - gap * 0.5, h - 2.0), Color(0.0, 0.94, 1.0, right_on), true)

extends CanvasLayer

signal siren_button_pressed
signal pause_button_pressed
signal mute_button_pressed
signal nvg_button_pressed

var _root_margin: MarginContainer
var _left_col: VBoxContainer
var _right_col: VBoxContainer
var _dashboard: AmbulanceDashboard
var _banner_label: Label
var _rush_hour_panel: PanelContainer
var _rush_hour_label: Label
var _rush_hour_bar: ProgressBar
var _rush_pulse_phase: float = 0.0
var _rescue_panel: PanelContainer
var _rescue_label: Label
var _rescue_bar: ProgressBar
var _rescue_pulse_phase: float = 0.0
var _medevac_panel: PanelContainer
var _medevac_label: Label
var _medevac_bar: ProgressBar
var _medevac_pulse_phase: float = 0.0
var _nvg_btn: Button
var _pause_btn: Button
var _banner_timer: float = 0.0
var _hud_visible: bool = false
var _nvg_active: bool = false
var _crew_badge_text: String = ""
var _crew_badge_color: Color = UITheme.COL_CYAN
var _ward_badge_text: String = ""
var _combined_badge_text: String = ""
var _combined_badge_color: Color = UITheme.COL_TEXT_DIM


func _ready() -> void:
	layer = 10
	_build_ui()
	get_viewport().size_changed.connect(_update_responsive_hud)
	_update_responsive_hud()
	set_hud_visible(false)


func _make_hud_glass(border_color: Color, pad_x: int = 12, pad_y: int = 7) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.024, 0.034, 0.092, 0.76)
	sb.border_color = Color(border_color.r, border_color.g, border_color.b, 0.76)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.shadow_color = Color(border_color.r, border_color.g, border_color.b, 0.14)
	sb.shadow_size = 4
	return sb


func _style_compact_corner_btn(btn: Button, accent: Color, font_size: int) -> void:
	btn.add_theme_font_override("font", UITheme.get_bold_font())
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", UITheme.COL_TEXT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", Color(0.5, 0.56, 0.68, 0.75))

	var normal_sb := StyleBoxFlat.new()
	normal_sb.bg_color = Color(accent.r * 0.18 + 0.02, accent.g * 0.18 + 0.03, accent.b * 0.18 + 0.08, 0.76)
	normal_sb.border_color = Color(accent.r, accent.g, accent.b, 0.78)
	normal_sb.set_border_width_all(1)
	normal_sb.set_corner_radius_all(7)
	normal_sb.content_margin_left = 8
	normal_sb.content_margin_right = 8
	normal_sb.content_margin_top = 4
	normal_sb.content_margin_bottom = 4

	var hover_sb := normal_sb.duplicate() as StyleBoxFlat
	hover_sb.bg_color = Color(accent.r * 0.32 + 0.03, accent.g * 0.32 + 0.04, accent.b * 0.32 + 0.10, 0.88)
	hover_sb.border_color = accent

	var pressed_sb := normal_sb.duplicate() as StyleBoxFlat
	pressed_sb.bg_color = Color(accent.r * 0.45, accent.g * 0.45, accent.b * 0.45, 0.94)
	pressed_sb.border_color = accent.lightened(0.25)

	var disabled_sb := normal_sb.duplicate() as StyleBoxFlat
	disabled_sb.bg_color = Color(0.05, 0.06, 0.12, 0.55)
	disabled_sb.border_color = Color(0.32, 0.36, 0.48, 0.5)

	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", pressed_sb)
	btn.add_theme_stylebox_override("disabled", disabled_sb)
	btn.add_theme_stylebox_override("focus", hover_sb)


func _build_ui() -> void:
	var touch: bool = UITheme.is_touch_device()
	var theme_res: Theme = UITheme.get_theme()
	var bold_font: Font = UITheme.get_bold_font()

	_root_margin = MarginContainer.new()
	_root_margin.theme = theme_res
	_root_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_margin.add_theme_constant_override("margin_left", 16)
	_root_margin.add_theme_constant_override("margin_right", 16)
	_root_margin.add_theme_constant_override("margin_top", 14)
	_root_margin.add_theme_constant_override("margin_bottom", 14)
	add_child(_root_margin)

	# Full-height 3-column layout: Left Side Margin | Open Center Roadway | Right Side Margin
	var side_cols := HBoxContainer.new()
	side_cols.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	side_cols.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side_cols.add_theme_constant_override("separation", 12)
	_root_margin.add_child(side_cols)

	var left_w: float = 264.0 if touch else 248.0
	var right_w: float = 240.0 if touch else 222.0

	# Left margin column: Top-left kept clear for host Play menu; Mission/Dispatch MDT docked cleanly at bottom-left
	_left_col = VBoxContainer.new()
	_left_col.custom_minimum_size = Vector2(left_w, 0)
	_left_col.clip_contents = true
	_left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_col.add_theme_constant_override("separation", 10)
	side_cols.add_child(_left_col)

	var left_top_spacer := Control.new()
	left_top_spacer.custom_minimum_size = Vector2(0, 64)
	left_top_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_top_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_col.add_child(left_top_spacer)

	# Center column: Completely Open 4-Lane Roadway
	var center_col := Control.new()
	center_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side_cols.add_child(center_col)

	# Floating top-center toast decoupled from side_cols so banners never push the right HUD off-screen
	_banner_label = _make_label("", bold_font, 17 if not touch else 20, UITheme.COL_CYAN)
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_banner_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_banner_label.visible = false
	_root_margin.add_child(_banner_label)

	# Right margin column: Top-right utility buttons & active event alerts | Open mid spacer | Bottom-right Speedometer & Siren button
	_right_col = VBoxContainer.new()
	_right_col.custom_minimum_size = Vector2(right_w, 0)
	_right_col.clip_contents = true
	_right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_col.mouse_filter = Control.MOUSE_FILTER_PASS
	_right_col.add_theme_constant_override("separation", 10)
	side_cols.add_child(_right_col)

	var util_hbox := HBoxContainer.new()
	util_hbox.mouse_filter = Control.MOUSE_FILTER_PASS
	util_hbox.alignment = BoxContainer.ALIGNMENT_END
	util_hbox.add_theme_constant_override("separation", 8)
	_right_col.add_child(util_hbox)

	# Compact NVG toggle button (desktop: subtle [N] pill, touch: 82x82 tap target)
	_nvg_btn = Button.new()
	_nvg_btn.text = "NVG" if touch else "NVG [N]"
	_nvg_btn.tooltip_text = "Toggle Night Vision [N]"
	_nvg_btn.focus_mode = Control.FOCUS_NONE
	_nvg_btn.custom_minimum_size = Vector2(82, 82) if touch else Vector2(74, 32)
	_style_compact_corner_btn(_nvg_btn, Color(0.42, 0.72, 0.62), 20 if touch else 12)
	_nvg_btn.pressed.connect(func() -> void:
		nvg_button_pressed.emit()
	)
	util_hbox.add_child(_nvg_btn)

	# Top-right Pause icon button (desktop: 40x32, touch: 82x82)
	_pause_btn = Button.new()
	_pause_btn.text = "❚❚"
	_pause_btn.tooltip_text = "Pause [ESC]"
	_pause_btn.focus_mode = Control.FOCUS_NONE
	_pause_btn.custom_minimum_size = Vector2(82, 82) if touch else Vector2(40, 32)
	_style_compact_corner_btn(_pause_btn, UITheme.COL_MAGENTA, 22 if touch else 14)
	_pause_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -5.0)
		pause_button_pressed.emit()
	)
	util_hbox.add_child(_pause_btn)

	# Compact Right-Edge Active Event Alerts (only visible during active events, off the road)
	_rush_hour_panel = PanelContainer.new()
	_rush_hour_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rush_hour_panel.add_theme_stylebox_override("panel", _make_hud_glass(UITheme.COL_AMBER, 10, 6))
	_rush_hour_panel.visible = false
	_right_col.add_child(_rush_hour_panel)

	var rush_vb := VBoxContainer.new()
	rush_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rush_vb.add_theme_constant_override("separation", 4)
	_rush_hour_panel.add_child(rush_vb)

	_rush_hour_label = _make_label("⚡ RUSH 2X • 10.0s", bold_font, 13 if not touch else 17, UITheme.COL_AMBER)
	_rush_hour_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rush_vb.add_child(_rush_hour_label)

	_rush_hour_bar = ProgressBar.new()
	_rush_hour_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rush_hour_bar.show_percentage = false
	_rush_hour_bar.min_value = 0.0
	_rush_hour_bar.max_value = 100.0
	_rush_hour_bar.value = 100.0
	_rush_hour_bar.custom_minimum_size = Vector2(0, 6 if not touch else 8)
	var rush_fill := StyleBoxFlat.new()
	rush_fill.bg_color = UITheme.COL_AMBER
	rush_fill.set_corner_radius_all(3)
	_rush_hour_bar.add_theme_stylebox_override("fill", rush_fill)
	rush_vb.add_child(_rush_hour_bar)

	_rescue_panel = PanelContainer.new()
	_rescue_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rescue_panel.add_theme_stylebox_override("panel", _make_hud_glass(UITheme.COL_GREEN, 10, 6))
	_rescue_panel.visible = false
	_right_col.add_child(_rescue_panel)

	var rescue_vb := VBoxContainer.new()
	rescue_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rescue_vb.add_theme_constant_override("separation", 4)
	_rescue_panel.add_child(rescue_vb)

	_rescue_label = _make_label("◀ RESCUE LEFT • 5.5s", bold_font, 13 if not touch else 17, UITheme.COL_GREEN)
	_rescue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rescue_vb.add_child(_rescue_label)

	_rescue_bar = ProgressBar.new()
	_rescue_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rescue_bar.show_percentage = false
	_rescue_bar.min_value = 0.0
	_rescue_bar.max_value = 100.0
	_rescue_bar.value = 100.0
	_rescue_bar.custom_minimum_size = Vector2(0, 6 if not touch else 8)
	var rescue_fill := StyleBoxFlat.new()
	rescue_fill.bg_color = UITheme.COL_GREEN
	rescue_fill.set_corner_radius_all(3)
	_rescue_bar.add_theme_stylebox_override("fill", rescue_fill)
	rescue_vb.add_child(_rescue_bar)

	_medevac_panel = PanelContainer.new()
	_medevac_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_medevac_panel.add_theme_stylebox_override("panel", _make_hud_glass(UITheme.COL_CYAN, 10, 6))
	_medevac_panel.visible = false
	_right_col.add_child(_medevac_panel)

	var medevac_vb := VBoxContainer.new()
	medevac_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	medevac_vb.add_theme_constant_override("separation", 4)
	_medevac_panel.add_child(medevac_vb)

	_medevac_label = _make_label("✦ MEDEVAC ESCORT", bold_font, 13 if not touch else 17, UITheme.COL_CYAN)
	_medevac_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	medevac_vb.add_child(_medevac_label)

	_medevac_bar = ProgressBar.new()
	_medevac_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_medevac_bar.show_percentage = false
	_medevac_bar.min_value = 0.0
	_medevac_bar.max_value = 100.0
	_medevac_bar.value = 100.0
	_medevac_bar.custom_minimum_size = Vector2(0, 6 if not touch else 8)
	var medevac_fill := StyleBoxFlat.new()
	medevac_fill.bg_color = UITheme.COL_CYAN
	medevac_fill.set_corner_radius_all(3)
	_medevac_bar.add_theme_stylebox_override("fill", medevac_fill)
	medevac_vb.add_child(_medevac_bar)

	var right_mid_spacer := Control.new()
	right_mid_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_mid_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_col.add_child(right_mid_spacer)

	# Side-docked Ambulance Dashboard controller (Mission on Left, Speedometer + Siren on Right)
	_dashboard = AmbulanceDashboard.new()
	add_child(_dashboard)
	_dashboard.build_side_modules(_left_col, _right_col)
	_dashboard.siren_button_pressed.connect(func() -> void:
		siren_button_pressed.emit()
	)


func _update_responsive_hud() -> void:
	if _left_col == null or _right_col == null or _root_margin == null:
		return
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var vp_size: Vector2 = vp.get_visible_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return
	var touch: bool = UITheme.is_touch_device()
	var is_portrait: bool = vp_size.x < vp_size.y
	var safe: Dictionary = UITheme.get_safe_insets(vp_size)
	var pad_x: int = 12 if is_portrait else 16
	var pad_y: int = 18 if is_portrait else 14
	_root_margin.add_theme_constant_override("margin_left", pad_x + int(safe["left"]))
	_root_margin.add_theme_constant_override("margin_right", pad_x + int(safe["right"]))
	_root_margin.add_theme_constant_override("margin_top", pad_y + int(safe["top"]))
	_root_margin.add_theme_constant_override("margin_bottom", pad_y + int(safe["bottom"]))

	var left_w: float
	var right_w: float
	if is_portrait:
		left_w = clampf(vp_size.x * 0.43, 148.0, 290.0)
		right_w = clampf(vp_size.x * 0.43, 148.0, 290.0)
		if _nvg_btn != null:
			_nvg_btn.custom_minimum_size = Vector2(56, 56)
		if _pause_btn != null:
			_pause_btn.custom_minimum_size = Vector2(56, 56)
	else:
		left_w = clampf(vp_size.x * 0.22, 196.0, 264.0 if touch else 248.0)
		right_w = clampf(vp_size.x * 0.205, 186.0, 240.0 if touch else 222.0)
		if _nvg_btn != null:
			_nvg_btn.custom_minimum_size = Vector2(82, 82) if touch else Vector2(74, 32)
		if _pause_btn != null:
			_pause_btn.custom_minimum_size = Vector2(82, 82) if touch else Vector2(40, 32)
	_left_col.custom_minimum_size.x = left_w
	_right_col.custom_minimum_size.x = right_w
	if _dashboard != null:
		_dashboard.set_side_widths(left_w, right_w)
		_dashboard.set_portrait_compact(is_portrait)


func _make_label(text_val: String, font_res: Font, size_px: int, col: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text_val
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", font_res)
	lbl.add_theme_font_size_override("font_size", size_px)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.add_theme_color_override("font_outline_color", Color(0.01, 0.015, 0.05, 0.92))
	return lbl


func _refresh_status_badge() -> void:
	var parts: Array[String] = []
	if _nvg_active:
		parts.append("NVG ON")
	if not _ward_badge_text.is_empty():
		parts.append(_ward_badge_text)
	if not _crew_badge_text.is_empty():
		parts.append(_crew_badge_text)
	if parts.is_empty():
		_combined_badge_text = ""
		_combined_badge_color = UITheme.COL_TEXT_DIM
	else:
		_combined_badge_text = " • ".join(parts)
		_combined_badge_color = UITheme.COL_GREEN if _nvg_active else _crew_badge_color


func set_hud_visible(show_hud: bool) -> void:
	_hud_visible = show_hud
	if _root_margin != null:
		_root_margin.visible = show_hud


func update_mute_label(_is_muted: bool) -> void:
	# Audio mute toggle lives in the Pause menu & [M] key to keep the live HUD uncluttered
	pass


func update_nvg_state(enabled: bool) -> void:
	_nvg_active = enabled
	var touch: bool = UITheme.is_touch_device()
	if _nvg_btn != null:
		if touch:
			_nvg_btn.text = "NVG\nON" if enabled else "NVG"
		else:
			_nvg_btn.text = "NVG ON" if enabled else "NVG [N]"
		_style_compact_corner_btn(_nvg_btn, UITheme.COL_GREEN if enabled else Color(0.42, 0.72, 0.62), 18 if touch else 12)
	_refresh_status_badge()


func show_banner(text: String, color: Color = UITheme.COL_CYAN, duration: float = 1.15) -> void:
	if _banner_label == null:
		return
	_banner_label.text = text
	_banner_label.add_theme_color_override("font_color", color)
	_banner_label.visible = true
	_banner_timer = duration


func update_hud(delta: float, time_left: float, dist_rem_m: float, total_dist_m: float, _speed_kmh: int, _score: int, credits: int, route_lvl: int, siren_ratio: float, bonus_siren_charges: int = 0, ward_tier: int = 0, ward_mult: float = 1.0) -> void:
	if not _hud_visible:
		return

	var new_ward: String = "W%d %.2fX" % [ward_tier, ward_mult] if ward_tier > 0 else ""
	if new_ward != _ward_badge_text:
		_ward_badge_text = new_ward
		_refresh_status_badge()

	if _dashboard != null:
		_dashboard.update_mission(time_left, dist_rem_m, total_dist_m, credits, route_lvl, _combined_badge_text, _combined_badge_color)

	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			_banner_label.visible = false


func update_dashboard_cockpit(delta: float, speed_kmh: int, max_speed_kmh: int, siren_ratio: float, bonus_siren_charges: int, siren_fx_ratio: float, is_slipping: bool, rush_active: bool, accent_col: Color) -> void:
	if not _hud_visible or _dashboard == null:
		return
	_dashboard.update_siren(delta, siren_ratio, bonus_siren_charges, siren_fx_ratio)
	_dashboard.update_cockpit(delta, speed_kmh, max_speed_kmh, siren_fx_ratio, is_slipping, rush_active, accent_col)


func update_rush_hour(delta: float, active: bool, time_left: float, duration: float, always_on: bool) -> void:
	if _rush_hour_panel == null:
		return
	if not _hud_visible or not active:
		_rush_hour_panel.visible = false
		return
	_rush_hour_panel.visible = true
	_rush_pulse_phase += delta * 7.5
	var pulse: float = 0.5 + 0.5 * sin(_rush_pulse_phase)
	var border_col: Color = UITheme.COL_AMBER.lerp(UITheme.COL_MAGENTA, pulse * 0.65)
	_rush_hour_panel.add_theme_stylebox_override("panel", _make_hud_glass(border_col, 10, 6))
	_rush_hour_label.add_theme_color_override("font_color", UITheme.COL_AMBER.lerp(Color.WHITE, pulse * 0.25))
	if always_on:
		_rush_hour_label.text = "⚡ RUSH HOUR 2X"
		_rush_hour_bar.value = 100.0
	else:
		_rush_hour_label.text = "⚡ RUSH 2X • %.1fs" % maxf(0.0, time_left)
		_rush_hour_bar.value = clampf((time_left / maxf(duration, 0.01)) * 100.0, 0.0, 100.0)


func update_crew_status(crew_data: Dictionary, shields_left: int, shields_max: int) -> void:
	if not _hud_visible or crew_data.is_empty():
		if not _crew_badge_text.is_empty():
			_crew_badge_text = ""
			_refresh_status_badge()
		return
	var cid: String = str(crew_data.get("id", ""))
	var accent: Color = crew_data.get("accent", UITheme.COL_CYAN)
	var next_txt: String = ""
	var next_col: Color = accent
	if cid == "elena_vance":
		var pips: String = "◆".repeat(maxi(0, shields_left)) + "◇".repeat(maxi(0, shields_max - shields_left))
		next_txt = "SHIELD %s" % pips
		next_col = accent if shields_left > 0 else UITheme.COL_TEXT_DIM
	elif cid == "med_jax":
		next_txt = "JAX STASIS"
	elif cid == "dispatcher_mia":
		next_txt = "MIA +30% CR"
	else:
		next_txt = str(crew_data.get("badge", ""))
	if next_txt != _crew_badge_text or next_col != _crew_badge_color:
		_crew_badge_text = next_txt
		_crew_badge_color = next_col
		_refresh_status_badge()


func update_rescue_event(delta: float, active: bool, side: int, time_left: float, duration: float) -> void:
	if _rescue_panel == null or _rescue_label == null or _rescue_bar == null:
		return
	if not _hud_visible or not active:
		_rescue_panel.visible = false
		return
	_rescue_panel.visible = true
	_rescue_pulse_phase += delta * 10.5
	var pulse: float = 0.5 + 0.5 * sin(_rescue_pulse_phase)
	var ratio: float = clampf(time_left / maxf(duration, 0.01), 0.0, 1.0)
	var urgent: float = 1.0 - ratio
	var base_col: Color = UITheme.COL_GREEN.lerp(UITheme.COL_AMBER, urgent * 0.75)
	if time_left <= 1.8:
		base_col = UITheme.COL_AMBER.lerp(UITheme.COL_RED, pulse * 0.65)
	var border_col: Color = base_col.lerp(UITheme.COL_CYAN, pulse * 0.45)
	_rescue_panel.add_theme_stylebox_override("panel", _make_hud_glass(border_col, 10, 6))
	_rescue_label.add_theme_color_override("font_color", base_col.lerp(Color.WHITE, pulse * 0.30))

	var arrow_count: int = 1 + int(fmod(_rescue_pulse_phase * 0.65, 3.0))
	if side < 0:
		var arrows: String = "◀".repeat(arrow_count)
		_rescue_label.text = "%s RESCUE LEFT • %.1fs" % [arrows, maxf(0.0, time_left)]
	else:
		var arrows: String = "▶".repeat(arrow_count)
		_rescue_label.text = "RESCUE RIGHT %s • %.1fs" % [arrows, maxf(0.0, time_left)]

	_rescue_bar.value = ratio * 100.0
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = base_col
	fill_sb.set_corner_radius_all(3)
	_rescue_bar.add_theme_stylebox_override("fill", fill_sb)


func update_medevac_event(delta: float, active: bool, is_inbound: bool, time_left: float, duration: float) -> void:
	if _medevac_panel == null or _medevac_label == null or _medevac_bar == null:
		return
	if not _hud_visible or not active:
		_medevac_panel.visible = false
		return
	_medevac_panel.visible = true
	_medevac_pulse_phase += delta * 8.5
	var pulse: float = 0.5 + 0.5 * sin(_medevac_pulse_phase)
	var ratio: float = 1.0 if is_inbound else clampf(time_left / maxf(duration, 0.01), 0.0, 1.0)
	var accent_col: Color = UITheme.COL_CYAN.lerp(UITheme.COL_GREEN, 0.35 + 0.35 * pulse)
	_medevac_panel.add_theme_stylebox_override("panel", _make_hud_glass(accent_col, 10, 6))
	_medevac_label.add_theme_color_override("font_color", accent_col.lerp(Color.WHITE, pulse * 0.28))

	if is_inbound:
		_medevac_label.text = "✦ MEDEVAC INBOUND"
	else:
		_medevac_label.text = "✦ MEDEVAC • %.1fs" % maxf(0.0, time_left)

	_medevac_bar.value = ratio * 100.0
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = UITheme.COL_CYAN.lerp(UITheme.COL_GREEN, 1.0 - ratio * 0.5)
	fill_sb.set_corner_radius_all(3)
	_medevac_bar.add_theme_stylebox_override("fill", fill_sb)

extends CanvasLayer

signal start_run_requested
signal open_garage_requested
signal close_garage_requested
signal resume_requested
signal restart_requested
signal return_title_requested
signal paint_or_upgrade_changed

class MetricBar extends Control:
	var base_color: Color = UITheme.COL_CYAN
	var staged_color: Color = UITheme.COL_AMBER
	var preview_color: Color = UITheme.COL_GREEN
	var current_ratio: float = 0.3
	var staged_ratio: float = 0.3
	var preview_ratio: float = 0.3
	var is_hovered: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_values(cur: float, staged: float, preview: float, hovered: bool) -> void:
		current_ratio = clampf(cur, 0.0, 1.0)
		staged_ratio = clampf(staged, current_ratio, 1.0)
		preview_ratio = clampf(preview, current_ratio, 1.0)
		is_hovered = hovered
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 4.0 or h <= 4.0:
			return
		var full_rect := Rect2(Vector2.ZERO, size)
		draw_rect(full_rect, Color(0.025, 0.04, 0.10, 0.96), true)

		var pad: float = 2.0
		var inner_w: float = maxf(0.0, w - pad * 2.0)
		var inner_h: float = maxf(0.0, h - pad * 2.0)

		# Current stat fill
		var cur_w: float = inner_w * current_ratio
		if cur_w > 0.5:
			draw_rect(Rect2(pad, pad, cur_w, inner_h), base_color, true)
			draw_rect(Rect2(pad, pad, cur_w, maxf(2.0, inner_h * 0.28)), Color(1.0, 1.0, 1.0, 0.22), true)

		# Staged increase segment (amber)
		var stg_w: float = inner_w * maxf(0.0, staged_ratio - current_ratio)
		if stg_w > 0.5:
			var stg_col: Color = staged_color.lightened(0.18) if is_hovered else staged_color
			draw_rect(Rect2(pad + cur_w, pad, stg_w, inner_h), stg_col, true)
			draw_rect(Rect2(pad + cur_w, pad, stg_w, maxf(2.0, inner_h * 0.35)), Color(1.0, 1.0, 1.0, 0.32), true)

		# Hover preview segment (bright green) extending beyond current/staged
		var base_end: float = maxf(current_ratio, staged_ratio)
		var prev_w: float = inner_w * maxf(0.0, preview_ratio - base_end)
		if prev_w > 0.5:
			var px: float = pad + inner_w * base_end
			draw_rect(Rect2(px, pad, prev_w, inner_h), preview_color, true)
			draw_rect(Rect2(px, pad, prev_w, maxf(2.0, inner_h * 0.4)), Color(1.0, 1.0, 1.0, 0.48), true)

		# Subtle 5-tier dividers
		for i in range(1, 5):
			var tx: float = pad + inner_w * (0.30 + 0.70 * (float(i) / 5.0))
			draw_line(Vector2(tx, pad), Vector2(tx, h - pad), Color(0.015, 0.02, 0.06, 0.6), 1.0)

		var border_col: Color = preview_color if is_hovered else Color(base_color.r, base_color.g, base_color.b, 0.72)
		draw_rect(full_rect, border_col, false, 1.5 if is_hovered else 1.0)


class GarageAmbulancePreview extends Control:
	var ambulance_tex: Texture2D
	var paint_tint: Color = Color.WHITE
	var glow_color: Color = UITheme.COL_CYAN
	var lightbar_style: String = "classic_strobe"
	var _phase: float = 0.0
	var _beacon_ang: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ResourceLoader.exists("res://assets/sprites/ambulance.png"):
			ambulance_tex = load("res://assets/sprites/ambulance.png")

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_phase += delta * 12.0
		_beacon_ang = fmod(_beacon_ang + delta * 6.0, TAU)
		queue_redraw()

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		if lightbar_style == "neon_underglow":
			var pulse: float = 0.55 + 0.45 * sin(_phase * 0.45)
			var ucol: Color = glow_color.lerp(UITheme.COL_MAGENTA, 0.35 + 0.35 * sin(_phase * 0.22))
			for i in range(3):
				var rx: float = (20.0 + pulse * 6.0) * (1.28 - float(i) * 0.22)
				var ry: float = (34.0 + pulse * 7.0) * (1.28 - float(i) * 0.22)
				var pts := PackedVector2Array()
				for seg in range(20):
					var a: float = (TAU * float(seg)) / 20.0
					pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
				draw_colored_polygon(pts, Color(ucol.r, ucol.g, ucol.b, (0.16 + 0.12 * float(i)) * (0.7 + 0.3 * pulse)))

		if ambulance_tex != null:
			var tex_sz: Vector2 = ambulance_tex.get_size()
			var fit_h: float = size.y * 0.84
			var sc: float = fit_h / maxf(1.0, tex_sz.y)
			var draw_sz := tex_sz * sc
			draw_texture_rect(ambulance_tex, Rect2(c - draw_sz * 0.5, draw_sz), false, paint_tint)

		var bar_y: float = c.y - 5.0
		if lightbar_style == "classic_strobe":
			var r_on: float = 0.5 + 0.5 * sin(_phase)
			var b_on: float = 0.5 + 0.5 * sin(_phase + PI)
			draw_circle(Vector2(c.x - 6.0, bar_y), 10.0 + r_on * 7.0, Color(1.0, 0.14, 0.24, 0.32 * r_on))
			draw_circle(Vector2(c.x - 6.0, bar_y), 3.5 + r_on * 2.0, Color(1.0, 0.5, 0.55, 0.85 * r_on))
			draw_circle(Vector2(c.x + 6.0, bar_y), 10.0 + b_on * 7.0, Color(0.08, 0.62, 1.0, 0.32 * b_on))
			draw_circle(Vector2(c.x + 6.0, bar_y), 3.5 + b_on * 2.0, Color(0.4, 0.9, 1.0, 0.85 * b_on))
		elif lightbar_style == "rotating_beacon":
			var beam_len: float = 34.0
			for pair_i in range(2):
				var orig := Vector2(c.x + (-5.5 if pair_i == 0 else 5.5), bar_y)
				var ang: float = _beacon_ang if pair_i == 0 else -_beacon_ang + PI * 0.5
				var col: Color = Color(1.0, 0.18, 0.36, 0.38) if pair_i == 0 else Color(0.0, 0.92, 1.0, 0.38)
				for side in [0.0, PI]:
					var p1: Vector2 = orig + Vector2(cos(ang + side - 0.32), sin(ang + side - 0.32)) * beam_len
					var p2: Vector2 = orig + Vector2(cos(ang + side + 0.32), sin(ang + side + 0.32)) * beam_len
					draw_colored_polygon(PackedVector2Array([orig, p1, p2]), col)
				draw_circle(orig, 3.6, Color(1.0, 1.0, 1.0, 0.9))
		elif lightbar_style == "neon_underglow":
			var pulse2: float = 0.55 + 0.45 * sin(_phase * 0.45)
			var scol: Color = glow_color.lerp(UITheme.COL_MAGENTA, 0.4)
			draw_line(Vector2(c.x - 8.0, bar_y), Vector2(c.x + 8.0, bar_y), Color(scol.r, scol.g, scol.b, 0.5 + 0.4 * pulse2), 4.0)
			draw_line(Vector2(c.x - 6.0, bar_y), Vector2(c.x + 6.0, bar_y), Color(1.0, 1.0, 1.0, 0.7 + 0.3 * pulse2), 1.6)


var _root_margin: MarginContainer
var _dim_bg: ColorRect
var _center: CenterContainer

var _title_panel: PanelContainer
var _title_ctrl_lbl: Label
var _title_route_lbl: Label
var _title_stats_lbl: Label
var _title_rush_btn: Button
var _title_nvg_btn: Button
var _title_tilt_btn: Button

var _garage_panel: PanelContainer
var _garage_scroll: ScrollContainer
var _garage_credits_lbl: Label
var _garage_route_lbl: Label
var _garage_is_portrait: bool = false
var _garage_status_panel: PanelContainer
var _garage_tab_parts_btn: Button
var _garage_tab_paint_btn: Button
var _garage_tab_crew_btn: Button
var _garage_tab_wards_btn: Button
var _garage_parts_page: BoxContainer
var _garage_paint_page: VBoxContainer
var _garage_crew_page: VBoxContainer
var _garage_wards_page: VBoxContainer
var _garage_crew_active_lbl: Label
var _garage_wards_status_lbl: Label
var _garage_preview_ctrl: GarageAmbulancePreview
var _garage_paint_name_lbl: Label
var _garage_paint_sub_lbl: Label
var _garage_pending_lbl: Label
var _garage_clear_btn: Button
var _garage_confirm_btn: Button
var _garage_confirm_bar: PanelContainer
var _upgrade_rows: Dictionary = {}
var _paint_buttons: Dictionary = {}
var _lightbar_buttons: Dictionary = {}
var _crew_rows: Dictionary = {}
var _ward_rows: Dictionary = {}
var _metric_rows: Dictionary = {}

var _garage_tab: String = "parts"
var _staged_upgrades: Dictionary = {
	"top_speed": false,
	"handling": false,
	"siren_recharge": false,
}
var _staged_paint_id: String = ""
var _staged_crew_id: String = ""
var _staged_ward_ids: Array[String] = []
var _hovered_upgrade_key: String = ""
var _hovered_paint_id: String = ""

var _result_panel: PanelContainer
var _result_title_lbl: Label
var _result_subtitle_lbl: Label
var _result_breakdown_lbl: Label
var _result_primary_btn: Button
var _result_secondary_btn: Button
var _result_is_victory: bool = false

var _pause_panel: PanelContainer
var _pause_keys_lbl: Label
var _pause_mute_btn: Button
var _pause_nvg_btn: Button
var _pause_tilt_btn: Button
var _pause_sens_btn: Button

var _leaderboard_panel: PanelContainer
var _lb_status_lbl: Label
var _lb_rows_box: VBoxContainer
var _lb_callsign_edit: LineEdit

var _title_daily_btn: Button
var _title_ach_btn: Button
var _achievements_panel: PanelContainer
var _ach_rows_box: VBoxContainer


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	get_viewport().size_changed.connect(_update_responsive_layout)
	_update_responsive_layout()
	GameState.state_changed.connect(_refresh_dynamic_labels)
	LeaderboardClient.leaderboard_loaded.connect(_on_leaderboard_loaded)


func _build_ui() -> void:
	var theme_res: Theme = UITheme.get_theme()
	var bold: Font = UITheme.get_bold_font()
	var reg: Font = UITheme.get_regular_font()
	var touch: bool = UITheme.is_touch_device()

	_dim_bg = ColorRect.new()
	_dim_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim_bg.color = Color(0.015, 0.02, 0.06, 0.68)
	_dim_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim_bg)

	_root_margin = MarginContainer.new()
	_root_margin.theme = theme_res
	_root_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root_margin.add_theme_constant_override("margin_left", 20)
	_root_margin.add_theme_constant_override("margin_right", 20)
	_root_margin.add_theme_constant_override("margin_top", 20)
	_root_margin.add_theme_constant_override("margin_bottom", 20)
	add_child(_root_margin)

	_center = CenterContainer.new()
	_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root_margin.add_child(_center)

	_build_title_panel(bold, reg, touch)
	_build_garage_panel(bold, reg, touch)
	_build_leaderboard_panel(bold, reg, touch)
	_build_achievements_panel(bold, reg, touch)
	_build_result_panel(bold, reg, touch)
	_build_pause_panel(bold, reg, touch)

	hide_all()


func _make_lbl(txt: String, font_res: Font, sz: int, col: Color, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", font_res)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _build_title_panel(bold: Font, reg: Font, touch: bool) -> void:
	_title_panel = PanelContainer.new()
	_title_panel.custom_minimum_size = Vector2(540 if not touch else 580, 0)
	_title_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_CYAN, UITheme.COL_BG_PANEL, 2, 14, 28, 24))
	_center.add_child(_title_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_title_panel.add_child(vb)

	var tag := _make_lbl("METRO EMERGENCY INTERCEPTOR", bold, 14 if not touch else 18, UITheme.COL_MAGENTA)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(tag)

	var title := _make_lbl("NEON SIREN RUSH", bold, 46 if not touch else 50, UITheme.COL_CYAN)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("outline_size", 4)
	title.add_theme_color_override("font_outline_color", Color(0.0, 0.22, 0.35, 0.95))
	vb.add_child(title)

	var desc := _make_lbl(
		"Race against the clock through dense synthwave traffic to deliver critical patients to the ER. Watch for braking cars, sudden lane mergers, and roadwork—then fire your Siren Burst to clear a path!",
		reg,
		16 if not touch else 20,
		UITheme.COL_TEXT,
		true
	)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(desc)

	var controls_box := PanelContainer.new()
	controls_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.24, 0.52, 0.78, 0.75), UITheme.COL_BG_CARD, 1, 8, 14, 10))
	vb.add_child(controls_box)

	var ctrl_txt: String = "TILT SIDE-TO-SIDE: Steer   |   TAP SCREEN: Siren Burst   |   DRAG: Fallback" if touch else "A / D or ARROWS: Steer   |   SPACE / W: Siren Burst   |   N: Night Vision"
	_title_ctrl_lbl = _make_lbl(ctrl_txt, bold, 14 if not touch else 18, UITheme.COL_AMBER, true)
	_title_ctrl_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls_box.add_child(_title_ctrl_lbl)

	_title_route_lbl = _make_lbl("NEXT DISPATCH: ROUTE 1  (1100m)", bold, 18 if not touch else 22, UITheme.COL_GREEN)
	_title_route_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_title_route_lbl)

	_title_stats_lbl = _make_lbl("CREDITS: 0 CR   •   BEST SCORE: 0   •   DELIVERIES: 0", reg, 14 if not touch else 18, UITheme.COL_TEXT_DIM)
	_title_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_title_stats_lbl)

	var mod_row := HBoxContainer.new()
	mod_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mod_row.add_theme_constant_override("separation", 10)
	vb.add_child(mod_row)

	_title_rush_btn = Button.new()
	_title_rush_btn.text = "RUSH HOUR: AUTO"
	_title_rush_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_rush_btn.custom_minimum_size = Vector2(0, 44 if not touch else 64)
	UITheme.style_button(_title_rush_btn, UITheme.COL_CYAN, 14 if not touch else 17)
	_title_rush_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		GameState.toggle_rush_hour_mode()
	)
	mod_row.add_child(_title_rush_btn)

	_title_nvg_btn = Button.new()
	_title_nvg_btn.text = "NVG: OFF [N]"
	_title_nvg_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_nvg_btn.custom_minimum_size = Vector2(0, 44 if not touch else 64)
	UITheme.style_button(_title_nvg_btn, Color(0.42, 0.72, 0.62), 14 if not touch else 17)
	_title_nvg_btn.pressed.connect(func() -> void:
		var on: bool = GameState.toggle_night_vision()
		AudioManager.play_sfx("nvg_on" if on else "nvg_off", -4.0)
	)
	mod_row.add_child(_title_nvg_btn)

	_title_tilt_btn = Button.new()
	_title_tilt_btn.text = "TILT: ON"
	_title_tilt_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_tilt_btn.custom_minimum_size = Vector2(0, 44 if not touch else 64)
	UITheme.style_button(_title_tilt_btn, UITheme.COL_GREEN, 14 if not touch else 17)
	_title_tilt_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		GameState.toggle_tilt_steer()
	)
	mod_row.add_child(_title_tilt_btn)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	vb.add_child(btn_row)

	var start_btn := Button.new()
	start_btn.text = "LAUNCH ROUTE"
	start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_btn.custom_minimum_size = Vector2(0, 54 if not touch else 60)
	UITheme.style_button(start_btn, UITheme.COL_CYAN, 22)
	start_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		start_run_requested.emit()
	)
	btn_row.add_child(start_btn)

	var garage_btn := Button.new()
	garage_btn.text = "HOSPITAL GARAGE"
	garage_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	garage_btn.custom_minimum_size = Vector2(0, 54 if not touch else 60)
	UITheme.style_button(garage_btn, UITheme.COL_MAGENTA, 20)
	garage_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		open_garage_requested.emit()
	)
	btn_row.add_child(garage_btn)

	_title_daily_btn = Button.new()
	_title_daily_btn.text = "DAILY DISPATCH"
	_title_daily_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_daily_btn.custom_minimum_size = Vector2(0, 40 if not touch else 56)
	UITheme.style_button(_title_daily_btn, UITheme.COL_AMBER, 14 if not touch else 17)
	_title_daily_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		GameState.toggle_daily_challenge()
	)
	vb.add_child(_title_daily_btn)

	var social_row := HBoxContainer.new()
	social_row.alignment = BoxContainer.ALIGNMENT_CENTER
	social_row.add_theme_constant_override("separation", 12)
	vb.add_child(social_row)

	var lb_btn := Button.new()
	lb_btn.text = "GLOBAL TOP 10"
	lb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lb_btn.custom_minimum_size = Vector2(0, 44 if not touch else 62)
	UITheme.style_button(lb_btn, UITheme.COL_AMBER, 16 if not touch else 19)
	lb_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		show_leaderboard()
	)
	social_row.add_child(lb_btn)

	_title_ach_btn = Button.new()
	_title_ach_btn.text = "ACHIEVEMENTS (0/6)"
	_title_ach_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_ach_btn.custom_minimum_size = Vector2(0, 44 if not touch else 62)
	UITheme.style_button(_title_ach_btn, UITheme.COL_GREEN, 16 if not touch else 19)
	_title_ach_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		show_achievements()
	)
	social_row.add_child(_title_ach_btn)


func _build_garage_panel(bold: Font, reg: Font, touch: bool) -> void:
	_garage_is_portrait = (OS.has_feature("android") or OS.has_feature("ios")) or (get_viewport() != null and get_viewport().get_visible_rect().size.x < get_viewport().get_visible_rect().size.y)
	var is_portrait_ui: bool = _garage_is_portrait
	_garage_panel = PanelContainer.new()
	_garage_panel.clip_contents = true
	_garage_panel.custom_minimum_size = Vector2(960 if not touch else 680, 0)
	_garage_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_MAGENTA, UITheme.COL_BG_PANEL, 2, 14, 14 if is_portrait_ui else 20, 10 if is_portrait_ui else 12))
	_center.add_child(_garage_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_garage_panel.add_child(vb)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	vb.add_child(hdr)

	var hdr_title := _make_lbl("HOSPITAL GARAGE", bold, 21 if not touch else 24, UITheme.COL_CYAN)
	hdr.add_child(hdr_title)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)

	var tabs_parent: HBoxContainer = hdr
	if touch:
		var tab_row := HBoxContainer.new()
		tab_row.add_theme_constant_override("separation", 6 if is_portrait_ui else 8)
		vb.add_child(tab_row)
		tabs_parent = tab_row

	_garage_tab_parts_btn = Button.new()
	_garage_tab_parts_btn.text = "PARTS" if is_portrait_ui else "PARTS & PAINT"
	_garage_tab_parts_btn.clip_text = is_portrait_ui
	_garage_tab_parts_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL if touch else Control.SIZE_SHRINK_CENTER
	_garage_tab_parts_btn.custom_minimum_size = Vector2(0, 44 if is_portrait_ui else (36 if not touch else 54))
	UITheme.style_button(_garage_tab_parts_btn, UITheme.COL_CYAN, 12 if is_portrait_ui else 13)
	_garage_tab_parts_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		_set_garage_tab("parts")
	)
	tabs_parent.add_child(_garage_tab_parts_btn)

	if is_portrait_ui:
		_garage_tab_paint_btn = Button.new()
		_garage_tab_paint_btn.text = "PAINT"
		_garage_tab_paint_btn.clip_text = true
		_garage_tab_paint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_garage_tab_paint_btn.custom_minimum_size = Vector2(0, 44)
		UITheme.style_button(_garage_tab_paint_btn, UITheme.COL_CYAN, 12)
		_garage_tab_paint_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click", -4.0)
			_set_garage_tab("paint")
		)
		tabs_parent.add_child(_garage_tab_paint_btn)

	_garage_tab_crew_btn = Button.new()
	_garage_tab_crew_btn.text = "CREW" if is_portrait_ui else "PARAMEDIC CREW"
	_garage_tab_crew_btn.clip_text = is_portrait_ui
	_garage_tab_crew_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL if touch else Control.SIZE_SHRINK_CENTER
	_garage_tab_crew_btn.custom_minimum_size = Vector2(0, 44 if is_portrait_ui else (36 if not touch else 54))
	UITheme.style_button(_garage_tab_crew_btn, UITheme.COL_MAGENTA, 12 if is_portrait_ui else 13)
	_garage_tab_crew_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		_set_garage_tab("crew")
	)
	tabs_parent.add_child(_garage_tab_crew_btn)

	_garage_tab_wards_btn = Button.new()
	_garage_tab_wards_btn.text = "WARDS" if is_portrait_ui else "HOSPITAL WARDS"
	_garage_tab_wards_btn.clip_text = is_portrait_ui
	_garage_tab_wards_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL if touch else Control.SIZE_SHRINK_CENTER
	_garage_tab_wards_btn.custom_minimum_size = Vector2(0, 44 if is_portrait_ui else (36 if not touch else 54))
	UITheme.style_button(_garage_tab_wards_btn, UITheme.COL_AMBER, 12 if is_portrait_ui else 13)
	_garage_tab_wards_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		_set_garage_tab("wards")
	)
	tabs_parent.add_child(_garage_tab_wards_btn)

	_garage_credits_lbl = _make_lbl("0 CR", bold, 20 if not touch else 24, UITheme.COL_AMBER)
	hdr.add_child(_garage_credits_lbl)

	# Ambulance Status Metrics Panel (with hover & staged preview bars)
	var status_panel := PanelContainer.new()
	_garage_status_panel = status_panel
	status_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.0, 0.85, 0.95, 0.72), Color(0.025, 0.038, 0.10, 0.94), 1, 10, 14, 7))
	vb.add_child(status_panel)

	var status_vb := VBoxContainer.new()
	status_vb.add_theme_constant_override("separation", 4)
	status_panel.add_child(status_vb)

	var status_hdr_row := HBoxContainer.new()
	status_hdr_row.add_theme_constant_override("separation", 10)
	status_vb.add_child(status_hdr_row)

	var status_title := _make_lbl("AMBULANCE STATUS", bold, 13 if not touch else 16, UITheme.COL_CYAN)
	status_hdr_row.add_child(status_title)

	var status_sp := Control.new()
	status_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_hdr_row.add_child(status_sp)

	var status_hint_txt: String = "TAP TO STAGE" if is_portrait_ui else ("TAP PARTS TO STAGE & PREVIEW" if touch else "HOVER PARTS TO PREVIEW GAIN  •  CLICK TO STAGE")
	var status_hint := _make_lbl(status_hint_txt, reg, 12 if is_portrait_ui else (12 if not touch else 15), UITheme.COL_TEXT_DIM)
	status_hdr_row.add_child(status_hint)

	var metrics_hb: BoxContainer = VBoxContainer.new() if is_portrait_ui else HBoxContainer.new()
	metrics_hb.add_theme_constant_override("separation", 5 if is_portrait_ui else 16)
	status_vb.add_child(metrics_hb)

	var metric_defs: Array[Dictionary] = [
		{"key": "top_speed", "label": "TOP SPEED", "color": UITheme.COL_CYAN},
		{"key": "handling", "label": "HANDLING", "color": UITheme.COL_GREEN},
		{"key": "siren_recharge", "label": "SIREN RECHARGE", "color": UITheme.COL_MAGENTA},
	]
	for mdef in metric_defs:
		var mkey: String = str(mdef["key"])
		var mcol: Color = mdef["color"]
		var mbox := VBoxContainer.new()
		mbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mbox.add_theme_constant_override("separation", 3)
		metrics_hb.add_child(mbox)

		var mrow := HBoxContainer.new()
		mrow.add_theme_constant_override("separation", 6)
		mbox.add_child(mrow)

		var mlbl := _make_lbl(str(mdef["label"]), bold, 13 if is_portrait_ui else (13 if not touch else 16), mcol)
		mrow.add_child(mlbl)

		var msp := Control.new()
		msp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mrow.add_child(msp)

		var mval := _make_lbl("", bold, 13 if is_portrait_ui else (13 if not touch else 16), UITheme.COL_TEXT)
		mrow.add_child(mval)

		var mdelta := _make_lbl("", bold, 13 if is_portrait_ui else (13 if not touch else 16), UITheme.COL_GREEN)
		mdelta.visible = false
		mrow.add_child(mdelta)

		var mbar := MetricBar.new()
		mbar.base_color = mcol
		mbar.staged_color = UITheme.COL_AMBER
		mbar.preview_color = UITheme.COL_GREEN
		mbar.custom_minimum_size = Vector2(0, 11 if is_portrait_ui else (13 if not touch else 17))
		mbox.add_child(mbar)

		_metric_rows[mkey] = {
			"bar": mbar,
			"val_lbl": mval,
			"delta_lbl": mdelta,
			"base_color": mcol,
		}

	# Scrollable tab body on landscape/desktop; zero-scroll natural sizing on portrait mobile
	_garage_scroll = ScrollContainer.new()
	_garage_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_garage_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_garage_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if is_portrait_ui else ScrollContainer.SCROLL_MODE_AUTO
	if is_portrait_ui:
		_garage_scroll.follow_focus = false
	vb.add_child(_garage_scroll)

	var pages_vb := VBoxContainer.new()
	pages_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pages_vb.add_theme_constant_override("separation", 0)
	_garage_scroll.add_child(pages_vb)

	# TAB 1: PARTS & PAINT + EMERGENCY LIGHTBAR
	_garage_parts_page = VBoxContainer.new() if is_portrait_ui else HBoxContainer.new()
	_garage_parts_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_garage_parts_page.add_theme_constant_override("separation", 12 if is_portrait_ui else 16)
	pages_vb.add_child(_garage_parts_page)

	# Left Column: Performance Upgrades
	var upg_col := VBoxContainer.new()
	upg_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upg_col.add_theme_constant_override("separation", 7)
	_garage_parts_page.add_child(upg_col)

	var upg_hdr := _make_lbl("PERFORMANCE PARTS", bold, 15 if not touch else 19, UITheme.COL_MAGENTA)
	upg_col.add_child(upg_hdr)

	for key in ["top_speed", "handling", "siren_recharge"]:
		var meta: Dictionary = GameState.UPGRADE_META[key]
		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.18, 0.65, 0.85, 0.8), UITheme.COL_BG_CARD, 1, 8, 12, 6 if is_portrait_ui else 7))
		upg_col.add_child(card)

		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.mouse_filter = Control.MOUSE_FILTER_PASS
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		row.add_child(info)

		var name_lbl := _make_lbl(str(meta["name"]), bold, 16 if not touch else 19, UITheme.COL_TEXT)
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(name_lbl)

		var desc_lbl := _make_lbl(str(meta["desc"]), reg, 12 if not touch else 15, UITheme.COL_TEXT_DIM, true)
		desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(desc_lbl)

		var lvl_lbl := _make_lbl("LVL 0 / 5", bold, 13 if not touch else 16, UITheme.COL_CYAN)
		lvl_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(lvl_lbl)

		var buy_btn := Button.new()
		buy_btn.text = "100 CR"
		buy_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		buy_btn.custom_minimum_size = Vector2(108 if is_portrait_ui else 124, 48 if is_portrait_ui else (46 if not touch else 64))
		UITheme.style_button(buy_btn, UITheme.COL_GREEN, 14)
		var captured_key: String = key
		buy_btn.pressed.connect(func() -> void:
			_on_upgrade_clicked(captured_key)
		)
		buy_btn.mouse_entered.connect(func() -> void:
			_set_hovered_upgrade(captured_key)
		)
		buy_btn.mouse_exited.connect(func() -> void:
			_clear_hovered_upgrade(captured_key)
		)
		buy_btn.focus_entered.connect(func() -> void:
			_set_hovered_upgrade(captured_key)
		)
		buy_btn.focus_exited.connect(func() -> void:
			_clear_hovered_upgrade(captured_key)
		)
		card.mouse_entered.connect(func() -> void:
			_set_hovered_upgrade(captured_key)
		)
		card.mouse_exited.connect(func() -> void:
			_clear_hovered_upgrade(captured_key)
		)
		row.add_child(buy_btn)

		_upgrade_rows[key] = {
			"card": card,
			"lvl_lbl": lvl_lbl,
			"buy_btn": buy_btn,
		}

	# Right Column (or separate PAINT tab on portrait): Live Ambulance Preview + Emergency Lightbar Toggle + Paint Jobs
	var paint_col := VBoxContainer.new()
	paint_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paint_col.add_theme_constant_override("separation", 6)
	if is_portrait_ui:
		_garage_paint_page = VBoxContainer.new()
		_garage_paint_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_garage_paint_page.add_theme_constant_override("separation", 8)
		_garage_paint_page.visible = false
		pages_vb.add_child(_garage_paint_page)
		_garage_paint_page.add_child(paint_col)
	else:
		_garage_parts_page.add_child(paint_col)

	var paint_hdr := _make_lbl("LIGHTBAR & NEON PAINT", bold, 15 if not touch else 19, UITheme.COL_CYAN)
	paint_col.add_child(paint_hdr)

	# Ambulance Preview Box (shows live animated paint + lightbar style)
	var prev_card := PanelContainer.new()
	prev_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_CYAN, Color(0.02, 0.03, 0.08, 0.95), 1, 8, 12, 5))
	paint_col.add_child(prev_card)

	var prev_hb := HBoxContainer.new()
	prev_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	prev_hb.add_theme_constant_override("separation", 12)
	prev_card.add_child(prev_hb)

	_garage_preview_ctrl = GarageAmbulancePreview.new()
	_garage_preview_ctrl.custom_minimum_size = Vector2(72, 82)
	prev_hb.add_child(_garage_preview_ctrl)

	var prev_info := VBoxContainer.new()
	prev_info.alignment = BoxContainer.ALIGNMENT_CENTER
	prev_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prev_hb.add_child(prev_info)

	_garage_paint_name_lbl = _make_lbl("CYAN PULSE", bold, 16 if not touch else 19, UITheme.COL_CYAN)
	prev_info.add_child(_garage_paint_name_lbl)

	_garage_paint_sub_lbl = _make_lbl("Equipped Neon Wireframe Finish", reg, 12 if not touch else 15, UITheme.COL_TEXT_DIM, true)
	prev_info.add_child(_garage_paint_sub_lbl)

	# Emergency Lightbar 3-way Toggle Row
	var lb_row := HBoxContainer.new()
	lb_row.add_theme_constant_override("separation", 6)
	paint_col.add_child(lb_row)

	var lb_cap := _make_lbl("LIGHTBAR:", bold, 12 if not touch else 15, UITheme.COL_TEXT_DIM)
	lb_row.add_child(lb_cap)

	for lb in GameState.LIGHTBAR_STYLES:
		var lbid: String = str(lb["id"])
		var lbbtn := Button.new()
		lbbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbbtn.custom_minimum_size = Vector2(0 if is_portrait_ui else 92, 44 if is_portrait_ui else (34 if not touch else 52))
		lbbtn.clip_text = is_portrait_ui
		lbbtn.text = str(lb["short_name"])
		UITheme.style_button(lbbtn, lb["accent"], 12)
		lbbtn.pressed.connect(func() -> void:
			_on_lightbar_clicked(lbid)
		)
		lb_row.add_child(lbbtn)
		_lightbar_buttons[lbid] = lbbtn

	# Paint Grid (3 columns x 3 rows: 6 standard + 3 prestige skins)
	var paint_grid := GridContainer.new()
	paint_grid.columns = 3
	paint_grid.add_theme_constant_override("h_separation", 6)
	paint_grid.add_theme_constant_override("v_separation", 6)
	paint_col.add_child(paint_grid)

	for p in GameState.PAINT_JOBS:
		var pid: String = str(p["id"])
		var pbtn := Button.new()
		pbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pbtn.custom_minimum_size = Vector2(0 if is_portrait_ui else 126, 48 if is_portrait_ui else (42 if not touch else 58))
		pbtn.clip_text = is_portrait_ui
		UITheme.style_button(pbtn, p["glow"], 10 if is_portrait_ui else 11)
		pbtn.pressed.connect(func() -> void:
			_on_paint_clicked(pid)
		)
		pbtn.mouse_entered.connect(func() -> void:
			_hovered_paint_id = pid
			_refresh_paint_preview()
		)
		pbtn.mouse_exited.connect(func() -> void:
			if _hovered_paint_id == pid:
				_hovered_paint_id = ""
				_refresh_paint_preview()
		)
		paint_grid.add_child(pbtn)
		_paint_buttons[pid] = pbtn

	# TAB 2: PARAMEDIC CREW ROSTER
	_garage_crew_page = VBoxContainer.new()
	_garage_crew_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_garage_crew_page.add_theme_constant_override("separation", 8)
	_garage_crew_page.visible = false
	pages_vb.add_child(_garage_crew_page)

	var crew_hdr_row: BoxContainer = VBoxContainer.new() if is_portrait_ui else HBoxContainer.new()
	crew_hdr_row.add_theme_constant_override("separation", 4 if is_portrait_ui else 10)
	_garage_crew_page.add_child(crew_hdr_row)

	var crew_hdr := _make_lbl("UNLOCKABLE PARAMEDIC CREW  (1 ACTIVE PER RUN)", bold, 14 if is_portrait_ui else (15 if not touch else 19), UITheme.COL_MAGENTA, is_portrait_ui)
	crew_hdr_row.add_child(crew_hdr)

	if not is_portrait_ui:
		var crew_sp := Control.new()
		crew_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		crew_hdr_row.add_child(crew_sp)

	_garage_crew_active_lbl = _make_lbl("ACTIVE CREW: NONE", bold, 13 if is_portrait_ui else (14 if not touch else 17), UITheme.COL_TEXT_DIM)
	crew_hdr_row.add_child(_garage_crew_active_lbl)

	for c in GameState.CREW_MEMBERS:
		var cid: String = str(c["id"])
		var c_accent: Color = c["accent"]
		var c_card := PanelContainer.new()
		c_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(c_accent, UITheme.COL_BG_CARD, 1, 8, 14, 9))
		_garage_crew_page.add_child(c_card)

		var c_row := HBoxContainer.new()
		c_row.add_theme_constant_override("separation", 12)
		c_card.add_child(c_row)

		var c_info := VBoxContainer.new()
		c_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c_info.add_theme_constant_override("separation", 3)
		c_row.add_child(c_info)

		var c_title_row := HBoxContainer.new()
		c_title_row.add_theme_constant_override("separation", 10)
		c_info.add_child(c_title_row)

		var c_name_lbl := _make_lbl(str(c["name"]), bold, 14 if is_portrait_ui else (17 if not touch else 20), UITheme.COL_TEXT)
		c_title_row.add_child(c_name_lbl)

		var c_role_lbl := _make_lbl(str(c["role"]), bold, 12 if is_portrait_ui else (13 if not touch else 16), c_accent)
		c_title_row.add_child(c_role_lbl)

		var c_badge_lbl := _make_lbl("[%s]" % str(c["badge"]), bold, 12 if is_portrait_ui else (13 if not touch else 16), UITheme.COL_AMBER)
		c_title_row.add_child(c_badge_lbl)

		var c_desc_lbl := _make_lbl(str(c["desc"]), reg, 12 if is_portrait_ui else (13 if not touch else 16), UITheme.COL_TEXT_DIM, true)
		c_info.add_child(c_desc_lbl)

		var c_btn := Button.new()
		c_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		c_btn.custom_minimum_size = Vector2(118 if is_portrait_ui else 158, 54 if is_portrait_ui else (48 if not touch else 64))
		UITheme.style_button(c_btn, c_accent, 14)
		c_btn.pressed.connect(func() -> void:
			_on_crew_clicked(cid)
		)
		c_row.add_child(c_btn)

		_crew_rows[cid] = {
			"card": c_card,
			"btn": c_btn,
			"accent": c_accent,
		}

	# TAB 3: HOSPITAL WARD WINGS & SPECIALIZED TRAUMA UNITS
	_garage_wards_page = VBoxContainer.new()
	_garage_wards_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_garage_wards_page.add_theme_constant_override("separation", 5)
	_garage_wards_page.visible = false
	pages_vb.add_child(_garage_wards_page)

	var wards_hdr_row: BoxContainer = VBoxContainer.new() if is_portrait_ui else HBoxContainer.new()
	wards_hdr_row.add_theme_constant_override("separation", 4 if is_portrait_ui else 10)
	_garage_wards_page.add_child(wards_hdr_row)

	var wards_hdr := _make_lbl("HOSPITAL WARD WINGS & TRAUMA UNITS", bold, 14 if is_portrait_ui else (15 if not touch else 18), UITheme.COL_AMBER, is_portrait_ui)
	wards_hdr_row.add_child(wards_hdr)

	if not is_portrait_ui:
		var wards_sp := Control.new()
		wards_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wards_hdr_row.add_child(wards_sp)

	_garage_wards_status_lbl = _make_lbl("TIER 0 / 5  •  PAYOUT: 1.00X", bold, 13 if is_portrait_ui else (13 if not touch else 16), UITheme.COL_CYAN)
	wards_hdr_row.add_child(_garage_wards_status_lbl)

	for w in GameState.HOSPITAL_WARDS:
		var wid: String = str(w["id"])
		var w_tier: int = int(w["tier"])
		var w_accent: Color = w["accent"]
		var w_card := PanelContainer.new()
		w_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(w_accent, UITheme.COL_BG_CARD, 1, 8, 10 if is_portrait_ui else 12, 4 if is_portrait_ui else 5))
		_garage_wards_page.add_child(w_card)

		var w_row := HBoxContainer.new()
		w_row.add_theme_constant_override("separation", 10)
		w_card.add_child(w_row)

		var w_info := VBoxContainer.new()
		w_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		w_info.add_theme_constant_override("separation", 1)
		w_row.add_child(w_info)

		var w_title_row := HBoxContainer.new()
		w_title_row.add_theme_constant_override("separation", 8)
		w_info.add_child(w_title_row)

		var w_tier_lbl := _make_lbl("TIER %d" % w_tier, bold, 12 if is_portrait_ui else (13 if not touch else 16), w_accent)
		w_title_row.add_child(w_tier_lbl)

		var w_name_lbl := _make_lbl(str(w["name"]), bold, 14 if is_portrait_ui else (15 if not touch else 18), UITheme.COL_TEXT)
		w_title_row.add_child(w_name_lbl)

		var w_badge_lbl := _make_lbl("[%s]" % str(w["badge"]), bold, 12 if is_portrait_ui else (12 if not touch else 15), UITheme.COL_AMBER)
		w_title_row.add_child(w_badge_lbl)

		var w_desc_lbl := _make_lbl(str(w["desc"]), reg, 11 if is_portrait_ui else (12 if not touch else 14), UITheme.COL_TEXT_DIM, true)
		w_info.add_child(w_desc_lbl)

		var w_btn := Button.new()
		w_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		w_btn.custom_minimum_size = Vector2(106 if is_portrait_ui else 146, 40 if is_portrait_ui else (40 if not touch else 56))
		UITheme.style_button(w_btn, w_accent, 12)
		w_btn.pressed.connect(func() -> void:
			_on_ward_clicked(wid)
		)
		w_row.add_child(w_btn)

		_ward_rows[wid] = {
			"card": w_card,
			"btn": w_btn,
			"accent": w_accent,
			"tier": w_tier,
		}

	# Staged Selection / Confirm Checkout Bar
	_garage_confirm_bar = PanelContainer.new()
	_garage_confirm_bar.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.28, 0.45, 0.65, 0.8), UITheme.COL_BG_CARD, 1, 10, 14, 8))
	vb.add_child(_garage_confirm_bar)

	var confirm_root: BoxContainer = VBoxContainer.new() if is_portrait_ui else HBoxContainer.new()
	confirm_root.alignment = BoxContainer.ALIGNMENT_CENTER
	confirm_root.add_theme_constant_override("separation", 6 if is_portrait_ui else 12)
	_garage_confirm_bar.add_child(confirm_root)

	_garage_pending_lbl = _make_lbl("SELECT UPGRADES OR PAINT TO STAGE CHANGES", bold, 13 if is_portrait_ui else (14 if not touch else 17), UITheme.COL_TEXT_DIM, true)
	_garage_pending_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm_root.add_child(_garage_pending_lbl)

	var confirm_btns_hb: BoxContainer = confirm_root
	if is_portrait_ui:
		confirm_btns_hb = HBoxContainer.new()
		confirm_btns_hb.add_theme_constant_override("separation", 8)
		confirm_root.add_child(confirm_btns_hb)

	_garage_clear_btn = Button.new()
	_garage_clear_btn.text = "CLEAR"
	_garage_clear_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL if is_portrait_ui else Control.SIZE_SHRINK_CENTER
	_garage_clear_btn.custom_minimum_size = Vector2(0 if is_portrait_ui else 102, 46 if is_portrait_ui else (42 if not touch else 60))
	UITheme.style_button(_garage_clear_btn, Color(0.75, 0.45, 0.55), 15)
	_garage_clear_btn.pressed.connect(_on_clear_staged_pressed)
	confirm_btns_hb.add_child(_garage_clear_btn)

	_garage_confirm_btn = Button.new()
	_garage_confirm_btn.text = "CONFIRM"
	_garage_confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL if is_portrait_ui else Control.SIZE_SHRINK_CENTER
	_garage_confirm_btn.custom_minimum_size = Vector2(0 if is_portrait_ui else 188, 46 if is_portrait_ui else (42 if not touch else 60))
	UITheme.style_button(_garage_confirm_btn, UITheme.COL_GREEN, 16)
	_garage_confirm_btn.pressed.connect(_on_confirm_staged_pressed)
	confirm_btns_hb.add_child(_garage_confirm_btn)

	# Footer Actions
	var footer: BoxContainer = VBoxContainer.new() if is_portrait_ui else HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 6 if is_portrait_ui else 14)
	vb.add_child(footer)

	_garage_route_lbl = _make_lbl("READY FOR ROUTE 1", bold, 14 if is_portrait_ui else (15 if not touch else 19), UITheme.COL_GREEN)
	if is_portrait_ui:
		_garage_route_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_child(_garage_route_lbl)

	if not is_portrait_ui:
		var fsp := Control.new()
		fsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		footer.add_child(fsp)

	var footer_btns_hb: BoxContainer = footer
	if is_portrait_ui:
		footer_btns_hb = HBoxContainer.new()
		footer_btns_hb.add_theme_constant_override("separation", 8)
		footer.add_child(footer_btns_hb)

	var back_btn := Button.new()
	back_btn.text = "TITLE MENU"
	back_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL if is_portrait_ui else Control.SIZE_SHRINK_CENTER
	back_btn.custom_minimum_size = Vector2(0, 48 if is_portrait_ui else (44 if not touch else 56))
	UITheme.style_button(back_btn, Color(0.55, 0.65, 0.85), 15)
	back_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		_clear_staged_selections()
		close_garage_requested.emit()
	)
	footer_btns_hb.add_child(back_btn)

	var launch_btn := Button.new()
	launch_btn.text = "LAUNCH ROUTE" if is_portrait_ui else "LAUNCH NEXT ROUTE"
	launch_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL if is_portrait_ui else Control.SIZE_SHRINK_CENTER
	launch_btn.custom_minimum_size = Vector2(0, 48 if is_portrait_ui else (44 if not touch else 56))
	UITheme.style_button(launch_btn, UITheme.COL_CYAN, 17)
	launch_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		_clear_staged_selections()
		start_run_requested.emit()
	)
	footer_btns_hb.add_child(launch_btn)


func _build_result_panel(bold: Font, reg: Font, touch: bool) -> void:
	_result_panel = PanelContainer.new()
	_result_panel.custom_minimum_size = Vector2(520 if not touch else 560, 0)
	_result_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_GREEN, UITheme.COL_BG_PANEL, 2, 14, 28, 24))
	_center.add_child(_result_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_result_panel.add_child(vb)

	_result_title_lbl = _make_lbl("PATIENT DELIVERED!", bold, 38 if not touch else 42, UITheme.COL_GREEN)
	_result_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_result_title_lbl)

	_result_subtitle_lbl = _make_lbl("Emergency arrival complete.", reg, 17 if not touch else 21, UITheme.COL_TEXT, true)
	_result_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_result_subtitle_lbl)

	var stats_box := PanelContainer.new()
	stats_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_CYAN, UITheme.COL_BG_CARD, 1, 8, 18, 14))
	vb.add_child(stats_box)

	_result_breakdown_lbl = _make_lbl("", bold, 17 if not touch else 21, UITheme.COL_TEXT, true)
	_result_breakdown_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_box.add_child(_result_breakdown_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	vb.add_child(btn_row)

	_result_primary_btn = Button.new()
	_result_primary_btn.text = "HOSPITAL GARAGE"
	_result_primary_btn.custom_minimum_size = Vector2(215, 52 if not touch else 68)
	UITheme.style_button(_result_primary_btn, UITheme.COL_MAGENTA, 19)
	_result_primary_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		if _result_is_victory:
			open_garage_requested.emit()
		else:
			restart_requested.emit()
	)
	btn_row.add_child(_result_primary_btn)

	_result_secondary_btn = Button.new()
	_result_secondary_btn.text = "NEXT ROUTE"
	_result_secondary_btn.custom_minimum_size = Vector2(195, 52 if not touch else 68)
	UITheme.style_button(_result_secondary_btn, UITheme.COL_CYAN, 19)
	_result_secondary_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		if _result_is_victory:
			start_run_requested.emit()
		else:
			open_garage_requested.emit()
	)
	btn_row.add_child(_result_secondary_btn)


func _build_pause_panel(bold: Font, reg: Font, touch: bool) -> void:
	_pause_panel = PanelContainer.new()
	_pause_panel.custom_minimum_size = Vector2(440 if not touch else 520, 0)
	_pause_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_CYAN, UITheme.COL_BG_PANEL, 2, 14, 28, 22))
	_center.add_child(_pause_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10 if not touch else 12)
	_pause_panel.add_child(vb)

	var title := _make_lbl("DISPATCH PAUSED", bold, 32 if not touch else 36, UITheme.COL_CYAN)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	_pause_keys_lbl = _make_lbl(
		"TILT: Steer  •  TAP SCREEN: Siren  •  DRAG: Fallback" if touch else "A/D: Steer  •  SPACE: Siren  •  N: NVG  •  M: Mute",
		reg,
		13 if not touch else 17,
		UITheme.COL_TEXT_DIM,
		true
	)
	_pause_keys_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_pause_keys_lbl)

	var toggle_row := HBoxContainer.new()
	toggle_row.alignment = BoxContainer.ALIGNMENT_CENTER
	toggle_row.add_theme_constant_override("separation", 10)
	vb.add_child(toggle_row)

	_pause_mute_btn = Button.new()
	_pause_mute_btn.text = "AUDIO: ON"
	_pause_mute_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_mute_btn.custom_minimum_size = Vector2(0, 42 if not touch else 64)
	UITheme.style_button(_pause_mute_btn, UITheme.COL_CYAN, 15)
	_pause_mute_btn.pressed.connect(func() -> void:
		AudioManager.toggle_mute()
		if not AudioManager.muted:
			AudioManager.play_sfx("ui_click", -4.0)
		_refresh_pause_toggles()
	)
	toggle_row.add_child(_pause_mute_btn)

	_pause_nvg_btn = Button.new()
	_pause_nvg_btn.text = "NVG: OFF"
	_pause_nvg_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_nvg_btn.custom_minimum_size = Vector2(0, 42 if not touch else 64)
	UITheme.style_button(_pause_nvg_btn, Color(0.42, 0.72, 0.62), 15)
	_pause_nvg_btn.pressed.connect(func() -> void:
		var on: bool = GameState.toggle_night_vision()
		AudioManager.play_sfx("nvg_on" if on else "nvg_off", -4.0)
		_refresh_pause_toggles()
	)
	toggle_row.add_child(_pause_nvg_btn)

	var tilt_row := HBoxContainer.new()
	tilt_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tilt_row.add_theme_constant_override("separation", 10)
	vb.add_child(tilt_row)

	_pause_tilt_btn = Button.new()
	_pause_tilt_btn.text = "TILT STEER: ON"
	_pause_tilt_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_tilt_btn.custom_minimum_size = Vector2(0, 42 if not touch else 64)
	UITheme.style_button(_pause_tilt_btn, UITheme.COL_GREEN, 14)
	_pause_tilt_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		GameState.toggle_tilt_steer()
		_refresh_pause_toggles()
	)
	tilt_row.add_child(_pause_tilt_btn)

	_pause_sens_btn = Button.new()
	_pause_sens_btn.text = "SENS: NORMAL"
	_pause_sens_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_sens_btn.custom_minimum_size = Vector2(0, 42 if not touch else 64)
	UITheme.style_button(_pause_sens_btn, UITheme.COL_AMBER, 14)
	_pause_sens_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		GameState.cycle_tilt_sensitivity()
		_refresh_pause_toggles()
	)
	tilt_row.add_child(_pause_sens_btn)

	var resume_btn := Button.new()
	resume_btn.text = "RESUME"
	resume_btn.custom_minimum_size = Vector2(240, 48 if not touch else 70)
	UITheme.style_button(resume_btn, UITheme.COL_CYAN, 20)
	resume_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		resume_requested.emit()
	)
	vb.add_child(resume_btn)

	var restart_btn := Button.new()
	restart_btn.text = "RETRY ROUTE"
	restart_btn.custom_minimum_size = Vector2(240, 48 if not touch else 70)
	UITheme.style_button(restart_btn, UITheme.COL_AMBER, 18)
	restart_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		restart_requested.emit()
	)
	vb.add_child(restart_btn)

	var garage_btn := Button.new()
	garage_btn.text = "HOSPITAL GARAGE"
	garage_btn.custom_minimum_size = Vector2(240, 48 if not touch else 70)
	UITheme.style_button(garage_btn, UITheme.COL_MAGENTA, 18)
	garage_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		open_garage_requested.emit()
	)
	vb.add_child(garage_btn)

	var title_btn := Button.new()
	title_btn.text = "TITLE MENU"
	title_btn.custom_minimum_size = Vector2(240, 46 if not touch else 68)
	UITheme.style_button(title_btn, Color(0.55, 0.65, 0.85), 17)
	title_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		return_title_requested.emit()
	)
	vb.add_child(title_btn)


func _refresh_pause_toggles() -> void:
	var touch: bool = UITheme.is_touch_device()
	if _pause_keys_lbl != null and touch:
		if GameState.tilt_steer_enabled:
			_pause_keys_lbl.text = "TILT: Steer  •  TAP SCREEN: Siren  •  DRAG: Fallback"
		else:
			_pause_keys_lbl.text = "DRAG: Steer  •  TAP SCREEN: Siren  •  Tilt Off"
	if _pause_mute_btn != null:
		_pause_mute_btn.text = "AUDIO: OFF" if AudioManager.muted else "AUDIO: ON"
		UITheme.style_button(_pause_mute_btn, Color(0.45, 0.50, 0.62) if AudioManager.muted else UITheme.COL_CYAN, 15)
	if _pause_nvg_btn != null:
		var on: bool = GameState.night_vision_enabled
		_pause_nvg_btn.text = "NVG: ON" if on else "NVG: OFF"
		UITheme.style_button(_pause_nvg_btn, UITheme.COL_GREEN if on else Color(0.42, 0.72, 0.62), 15)
	if _pause_tilt_btn != null:
		var tilt_on: bool = GameState.tilt_steer_enabled
		_pause_tilt_btn.text = "TILT STEER: ON" if tilt_on else "TILT STEER: OFF"
		UITheme.style_button(_pause_tilt_btn, UITheme.COL_GREEN if tilt_on else Color(0.45, 0.50, 0.62), 14)
	if _pause_sens_btn != null:
		var tilt_on2: bool = GameState.tilt_steer_enabled
		_pause_sens_btn.text = "SENS: %s" % GameState.get_tilt_sensitivity_label()
		_pause_sens_btn.disabled = not tilt_on2
		UITheme.style_button(_pause_sens_btn, UITheme.COL_AMBER if tilt_on2 else Color(0.42, 0.46, 0.56), 14)


func _update_responsive_layout() -> void:
	var vp: Viewport = get_viewport()
	if vp == null or _root_margin == null:
		return
	var vp_size: Vector2 = vp.get_visible_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return
	var touch: bool = UITheme.is_touch_device()
	var is_portrait: bool = vp_size.x < vp_size.y
	var safe: Dictionary = UITheme.get_safe_insets(vp_size)
	var pad_x: int = 14 if is_portrait else 20
	var pad_y: int = 16 if is_portrait else 14
	_root_margin.add_theme_constant_override("margin_left", pad_x + int(safe["left"]))
	_root_margin.add_theme_constant_override("margin_right", pad_x + int(safe["right"]))
	_root_margin.add_theme_constant_override("margin_top", pad_y + int(safe["top"]))
	_root_margin.add_theme_constant_override("margin_bottom", pad_y + int(safe["bottom"]))

	var max_w: float = maxf(320.0, vp_size.x - float(pad_x * 2 + int(safe["left"]) + int(safe["right"])) - 8.0)
	if _title_panel != null:
		var target_title_w: float = 920.0 if is_portrait else (640.0 if touch else 580.0)
		_title_panel.custom_minimum_size.x = minf(target_title_w, max_w)
	if _result_panel != null:
		var target_res_w: float = 880.0 if is_portrait else (600.0 if touch else 540.0)
		_result_panel.custom_minimum_size.x = minf(target_res_w, max_w)
	if _pause_panel != null:
		var target_pause_w: float = 760.0 if is_portrait else (520.0 if touch else 440.0)
		_pause_panel.custom_minimum_size.x = minf(target_pause_w, max_w)
	if _garage_panel != null:
		_garage_panel.custom_minimum_size.x = minf(980.0 if is_portrait else 960.0, max_w)
	if _leaderboard_panel != null:
		_leaderboard_panel.custom_minimum_size.x = minf(640.0, max_w)
	if _achievements_panel != null:
		_achievements_panel.custom_minimum_size.x = minf(640.0, max_w)
	if _garage_scroll != null:
		if is_portrait:
			_garage_scroll.custom_minimum_size.y = 0
			_garage_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		else:
			_garage_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
			var chrome_h: float = 340.0 if touch else 258.0
			var safe_v: float = float(int(safe["top"]) + int(safe["bottom"]))
			var scroll_h: float = clampf(vp_size.y - float(pad_y * 2) - safe_v - chrome_h, 220.0, 385.0)
			_garage_scroll.custom_minimum_size.y = scroll_h


func hide_all() -> void:
	_clear_staged_selections()
	_dim_bg.visible = false
	_root_margin.visible = false
	_title_panel.visible = false
	_garage_panel.visible = false
	_result_panel.visible = false
	_pause_panel.visible = false
	if _leaderboard_panel != null:
		_leaderboard_panel.visible = false
	if _achievements_panel != null:
		_achievements_panel.visible = false


func show_title() -> void:
	hide_all()
	_update_responsive_layout()
	_refresh_dynamic_labels()
	_dim_bg.visible = true
	_root_margin.visible = true
	_title_panel.visible = true


func show_garage() -> void:
	hide_all()
	_update_responsive_layout()
	_set_garage_tab("parts")
	_refresh_dynamic_labels()
	_dim_bg.visible = true
	_root_margin.visible = true
	_garage_panel.visible = true


func _set_garage_tab(tab_name: String) -> void:
	_garage_tab = tab_name
	if _garage_parts_page != null:
		_garage_parts_page.visible = (tab_name == "parts")
	if _garage_paint_page != null:
		_garage_paint_page.visible = (tab_name == "paint")
	if _garage_crew_page != null:
		_garage_crew_page.visible = (tab_name == "crew")
	if _garage_wards_page != null:
		_garage_wards_page.visible = (tab_name == "wards")
	if _garage_status_panel != null:
		_garage_status_panel.visible = (not _garage_is_portrait) or (tab_name == "parts")
	if _garage_scroll != null:
		_garage_scroll.scroll_vertical = 0
	_refresh_dynamic_labels()


func show_pause() -> void:
	hide_all()
	_update_responsive_layout()
	_refresh_pause_toggles()
	_dim_bg.visible = true
	_root_margin.visible = true
	_pause_panel.visible = true


func show_result(
	victory: bool,
	route_lvl: int,
	time_left: float,
	near_misses: int,
	cars_cleared: int,
	score: int,
	credits_earned: int,
	rush_bonus_credits: int = 0,
	crew_bonus_credits: int = 0,
	alley_rescues: int = 0,
	alley_bonus_credits: int = 0,
	ward_tier: int = 0,
	ward_mult: float = 1.0,
	ward_bonus_credits: int = 0,
	medevac_crates: int = 0,
	medevac_bonus_credits: int = 0
) -> void:
	hide_all()
	_update_responsive_layout()
	_result_is_victory = victory
	var rush_line: String = ("\nRUSH HOUR 2X BONUS: +%d CR" % rush_bonus_credits) if rush_bonus_credits > 0 else ""
	var ward_line: String = ("\nWARD T%d PAYOUT (%.2fX): +%d CR" % [ward_tier, ward_mult, ward_bonus_credits]) if (ward_tier > 0 and ward_bonus_credits > 0) else ""
	var crew_line: String = ("\nVIP CREW TIP (+30%%): +%d CR" % crew_bonus_credits) if crew_bonus_credits > 0 else ""
	var rescue_line: String = ("\nSIDE-ALLEY RESCUES: %d (+%d CR)" % [alley_rescues, alley_bonus_credits]) if alley_rescues > 0 else ""
	var crate_line: String = ("\nMEDEVAC CRATES: %d (+%d CR)" % [medevac_crates, medevac_bonus_credits]) if medevac_crates > 0 else ""
	if victory:
		_result_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_GREEN, UITheme.COL_BG_PANEL, 2, 14, 28, 24))
		_result_title_lbl.text = "PATIENT DELIVERED!"
		_result_title_lbl.add_theme_color_override("font_color", UITheme.COL_GREEN)
		_result_subtitle_lbl.text = "Route %d completed! Hospital bay cleared for upgrades." % route_lvl
		_result_breakdown_lbl.text = "TIME REMAINING: %.1fs\nNEAR MISSES: %d   •   SIREN CLEARS: %d\nRUN SCORE: %d%s%s%s%s%s\nCREDITS EARNED: +%d CR  (TOTAL: %d CR)" % [
			time_left, near_misses, cars_cleared, score, rescue_line, crate_line, rush_line, ward_line, crew_line, credits_earned, GameState.credits
		]
		_result_primary_btn.text = "HOSPITAL GARAGE"
		_result_secondary_btn.text = "ROUTE %d" % GameState.route_level
	else:
		_result_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_RED, UITheme.COL_BG_PANEL, 2, 14, 28, 24))
		_result_title_lbl.text = "TIME EXPIRED!"
		_result_title_lbl.add_theme_color_override("font_color", UITheme.COL_RED)
		_result_subtitle_lbl.text = "Traffic slowed you down on Route %d. Upgrade or retry!" % route_lvl
		_result_breakdown_lbl.text = "NEAR MISSES: %d   •   SIREN CLEARS: %d\nRUN SCORE: %d%s%s%s%s%s\nPARTIAL CREDITS: +%d CR  (TOTAL: %d CR)" % [
			near_misses, cars_cleared, score, rescue_line, crate_line, rush_line, ward_line, crew_line, credits_earned, GameState.credits
		]
		_result_primary_btn.text = "RETRY ROUTE %d" % route_lvl
		_result_secondary_btn.text = "HOSPITAL GARAGE"

	_dim_bg.visible = true
	_root_margin.visible = true
	_result_panel.visible = true


func _clear_staged_selections() -> void:
	for k in _staged_upgrades.keys():
		_staged_upgrades[k] = false
	_staged_paint_id = ""
	_staged_crew_id = ""
	_staged_ward_ids.clear()
	_hovered_upgrade_key = ""
	_hovered_paint_id = ""


func _get_staged_summary() -> Dictionary:
	var count: int = 0
	var total_cost: int = 0
	for k in _staged_upgrades.keys():
		if bool(_staged_upgrades.get(k, false)):
			var cost: int = GameState.get_upgrade_cost(k)
			if cost >= 0:
				count += 1
				total_cost += cost
			else:
				_staged_upgrades[k] = false
	if _staged_paint_id != "":
		if GameState.unlocked_paints.has(_staged_paint_id) or GameState.is_paint_prestige(_staged_paint_id):
			_staged_paint_id = ""
		else:
			var pdata: Dictionary = GameState.get_paint_data(_staged_paint_id)
			if not pdata.is_empty():
				count += 1
				total_cost += int(pdata.get("cost", 0))
			else:
				_staged_paint_id = ""
	if _staged_crew_id != "":
		if GameState.unlocked_crew.has(_staged_crew_id):
			_staged_crew_id = ""
		else:
			var cdata: Dictionary = GameState.get_crew_data(_staged_crew_id)
			if not cdata.is_empty():
				count += 1
				total_cost += int(cdata.get("cost", 0))
			else:
				_staged_crew_id = ""
	var valid_staged_wards: Array[String] = []
	for w in GameState.HOSPITAL_WARDS:
		var wid: String = str(w.get("id", ""))
		if _staged_ward_ids.has(wid) and not GameState.is_ward_unlocked(wid):
			if GameState.is_ward_prereq_met(wid, valid_staged_wards):
				valid_staged_wards.append(wid)
				count += 1
				total_cost += int(w.get("cost", 0))
	_staged_ward_ids = valid_staged_wards
	return {"count": count, "total_cost": total_cost}


func _on_upgrade_clicked(key: String) -> void:
	if GameState.get_upgrade_cost(key) < 0:
		return
	_staged_upgrades[key] = not bool(_staged_upgrades.get(key, false))
	AudioManager.play_sfx("ui_click", -4.0)
	_refresh_dynamic_labels()


func _on_paint_clicked(pid: String) -> void:
	if GameState.unlocked_paints.has(pid):
		_staged_paint_id = ""
		if GameState.select_or_buy_paint(pid):
			AudioManager.play_sfx("ui_click", -4.0)
			paint_or_upgrade_changed.emit()
		_refresh_dynamic_labels()
		return
	if GameState.is_paint_prestige(pid):
		# Locked prestige skin: jump to Hospital Wards tab so player can unlock its ward tier
		AudioManager.play_sfx("ui_click", -4.0)
		_set_garage_tab("wards")
		return
	if _staged_paint_id == pid:
		_staged_paint_id = ""
	else:
		_staged_paint_id = pid
	AudioManager.play_sfx("ui_click", -4.0)
	_refresh_dynamic_labels()


func _on_lightbar_clicked(lbid: String) -> void:
	if GameState.set_lightbar_style(lbid):
		AudioManager.play_sfx("ui_click", -4.0)
		paint_or_upgrade_changed.emit()
		_refresh_dynamic_labels()


func _on_crew_clicked(cid: String) -> void:
	if GameState.unlocked_crew.has(cid):
		_staged_crew_id = ""
		if GameState.select_or_buy_crew(cid):
			AudioManager.play_sfx("ui_click", -4.0)
			paint_or_upgrade_changed.emit()
		_refresh_dynamic_labels()
		return
	if _staged_crew_id == cid:
		_staged_crew_id = ""
	else:
		_staged_crew_id = cid
	AudioManager.play_sfx("ui_click", -4.0)
	_refresh_dynamic_labels()


func _on_ward_clicked(wid: String) -> void:
	if GameState.is_ward_unlocked(wid):
		return
	var wdata: Dictionary = GameState.get_ward_data(wid)
	if wdata.is_empty():
		return
	if _staged_ward_ids.has(wid):
		# Unstaging a tier also unstages any higher tiers that depend on it
		var tier_removed: int = int(wdata.get("tier", 1))
		var kept: Array[String] = []
		for sid in _staged_ward_ids:
			var sw: Dictionary = GameState.get_ward_data(sid)
			if int(sw.get("tier", 0)) < tier_removed:
				kept.append(sid)
		_staged_ward_ids = kept
		AudioManager.play_sfx("ui_click", -4.0)
		_refresh_dynamic_labels()
		return
	if not GameState.is_ward_prereq_met(wid, _staged_ward_ids):
		return
	_staged_ward_ids.append(wid)
	AudioManager.play_sfx("ui_click", -4.0)
	_refresh_dynamic_labels()


func _on_clear_staged_pressed() -> void:
	_clear_staged_selections()
	AudioManager.play_sfx("ui_click", -4.0)
	_refresh_dynamic_labels()


func _on_confirm_staged_pressed() -> void:
	if GameState.commit_garage_purchases(_staged_upgrades, _staged_paint_id, _staged_crew_id, _staged_ward_ids):
		_clear_staged_selections()
		AudioManager.play_sfx("upgrade", -3.0)
		paint_or_upgrade_changed.emit()
		_refresh_dynamic_labels()


func _set_hovered_upgrade(key: String) -> void:
	if _hovered_upgrade_key != key:
		_hovered_upgrade_key = key
		_refresh_status_metrics()


func _clear_hovered_upgrade(key: String) -> void:
	if _hovered_upgrade_key == key:
		_hovered_upgrade_key = ""
		_refresh_status_metrics()


func _get_metric_ratio(key: String, lvl: int) -> float:
	var clamped: int = clampi(lvl, 0, GameState.MAX_UPGRADE_LEVEL)
	if key == "top_speed":
		var min_v: float = GameState.get_top_speed_px_for_level(0)
		var max_v: float = GameState.get_top_speed_px_for_level(GameState.MAX_UPGRADE_LEVEL)
		var cur_v: float = GameState.get_top_speed_px_for_level(clamped)
		return 0.30 + 0.70 * ((cur_v - min_v) / maxf(1.0, max_v - min_v))
	elif key == "handling":
		var min_v: float = GameState.get_handling_speed_px_for_level(0)
		var max_v: float = GameState.get_handling_speed_px_for_level(GameState.MAX_UPGRADE_LEVEL)
		var cur_v: float = GameState.get_handling_speed_px_for_level(clamped)
		return 0.30 + 0.70 * ((cur_v - min_v) / maxf(1.0, max_v - min_v))
	else:
		var max_cd: float = GameState.get_siren_cooldown_for_level(0)
		var min_cd: float = GameState.get_siren_cooldown_for_level(GameState.MAX_UPGRADE_LEVEL)
		var cur_cd: float = GameState.get_siren_cooldown_for_level(clamped)
		return 0.30 + 0.70 * ((max_cd - cur_cd) / maxf(0.1, max_cd - min_cd))


func _format_metric_value(key: String, lvl: int) -> String:
	if key == "top_speed":
		return "%d KM/H" % GameState.get_top_speed_kmh_for_level(lvl)
	elif key == "handling":
		return "%d%%" % GameState.get_handling_pct_for_level(lvl)
	else:
		return "%.1fs" % GameState.get_siren_cooldown_for_level(lvl)


func _format_metric_delta(key: String, cur_lvl: int, target_lvl: int) -> String:
	if target_lvl <= cur_lvl:
		return ""
	if key == "top_speed":
		var diff: int = GameState.get_top_speed_kmh_for_level(target_lvl) - GameState.get_top_speed_kmh_for_level(cur_lvl)
		return "+%d" % diff
	elif key == "handling":
		var diff: int = GameState.get_handling_pct_for_level(target_lvl) - GameState.get_handling_pct_for_level(cur_lvl)
		return "+%d%%" % diff
	else:
		var diff: float = GameState.get_siren_cooldown_for_level(cur_lvl) - GameState.get_siren_cooldown_for_level(target_lvl)
		return "-%.1fs" % diff


func _refresh_status_metrics() -> void:
	for key in _metric_rows.keys():
		var mrow: Dictionary = _metric_rows[key]
		var bar: MetricBar = mrow["bar"]
		var val_lbl: Label = mrow["val_lbl"]
		var delta_lbl: Label = mrow["delta_lbl"]

		var cur_lvl: int = GameState.get_upgrade_level(key)
		var is_maxed: bool = cur_lvl >= GameState.MAX_UPGRADE_LEVEL
		var is_staged: bool = (not is_maxed) and bool(_staged_upgrades.get(key, false))
		var is_hovered: bool = (_hovered_upgrade_key == key)

		var staged_lvl: int = cur_lvl + (1 if is_staged else 0)
		var preview_lvl: int = cur_lvl
		if is_hovered and not is_maxed:
			preview_lvl = cur_lvl + 1
		elif is_staged:
			preview_lvl = staged_lvl

		var cur_ratio: float = _get_metric_ratio(key, cur_lvl)
		var staged_ratio: float = _get_metric_ratio(key, staged_lvl)
		var preview_ratio: float = _get_metric_ratio(key, preview_lvl)

		bar.set_values(cur_ratio, staged_ratio, preview_ratio, is_hovered)
		val_lbl.text = _format_metric_value(key, cur_lvl)

		if is_maxed:
			delta_lbl.visible = true
			delta_lbl.text = "MAX"
			delta_lbl.add_theme_color_override("font_color", UITheme.COL_CYAN)
		elif is_hovered and not is_staged:
			delta_lbl.visible = true
			delta_lbl.text = _format_metric_delta(key, cur_lvl, cur_lvl + 1)
			delta_lbl.add_theme_color_override("font_color", UITheme.COL_GREEN)
		elif is_staged:
			delta_lbl.visible = true
			delta_lbl.text = _format_metric_delta(key, cur_lvl, staged_lvl)
			delta_lbl.add_theme_color_override("font_color", UITheme.COL_AMBER)
		else:
			delta_lbl.visible = false
			delta_lbl.text = ""


func _style_compact_paint_btn(btn: Button, accent: Color, font_size: int) -> void:
	UITheme.style_button(btn, accent, font_size)
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb: StyleBox = btn.get_theme_stylebox(st)
		if sb is StyleBoxFlat:
			var sbf := sb as StyleBoxFlat
			sbf.content_margin_left = 6
			sbf.content_margin_right = 6
			sbf.content_margin_top = 6
			sbf.content_margin_bottom = 6


func _refresh_paint_preview() -> void:
	var preview_id: String = GameState.selected_paint
	var lb_data: Dictionary = GameState.get_lightbar_data()
	var lb_name: String = str(lb_data.get("name", "CLASSIC STROBE"))
	var status_text: String = "LIGHTBAR: %s" % lb_name
	var sub_col: Color = UITheme.COL_TEXT_DIM

	if _hovered_paint_id != "":
		preview_id = _hovered_paint_id
		var p_hov: Dictionary = GameState.get_paint_data(preview_id)
		var is_prestige: bool = GameState.is_paint_prestige(preview_id)
		if preview_id == GameState.selected_paint:
			status_text = "Equipped  •  LIGHTBAR: %s" % lb_name
		elif preview_id == _staged_paint_id:
			status_text = "Staged Purchase Preview (%d CR)" % int(p_hov.get("cost", 0))
			sub_col = UITheme.COL_AMBER
		elif GameState.unlocked_paints.has(preview_id):
			status_text = "Prestige Unlocked — Click to Equip" if is_prestige else "Owned — Click to Equip Immediately"
			sub_col = UITheme.COL_CYAN
		elif is_prestige:
			var req_tier: int = int(p_hov.get("prestige_tier", 2))
			var req_ward: Dictionary = GameState.get_ward_data(str(p_hov.get("prestige_ward", "")))
			var ward_name: String = str(req_ward.get("short_name", "WARD"))
			status_text = "Prestige Skin — Unlock Tier %d %s (Click to View)" % [req_tier, ward_name]
			sub_col = UITheme.COL_AMBER
		else:
			status_text = "Hover Preview — %d CR (Click to Stage)" % int(p_hov.get("cost", 0))
			sub_col = UITheme.COL_GREEN
	elif _staged_paint_id != "":
		preview_id = _staged_paint_id
		var p_stg: Dictionary = GameState.get_paint_data(preview_id)
		status_text = "Staged Purchase (%d CR) — Press Confirm" % int(p_stg.get("cost", 0))
		sub_col = UITheme.COL_AMBER

	var sel_paint: Dictionary = GameState.get_paint_data(preview_id)
	if sel_paint.is_empty():
		sel_paint = GameState.get_selected_paint_data()
	if _garage_preview_ctrl != null:
		_garage_preview_ctrl.paint_tint = sel_paint.get("tint", Color.WHITE)
		_garage_preview_ctrl.glow_color = sel_paint.get("glow", UITheme.COL_CYAN)
		_garage_preview_ctrl.lightbar_style = GameState.selected_lightbar
		_garage_preview_ctrl.queue_redraw()
	if _garage_paint_name_lbl != null:
		_garage_paint_name_lbl.text = str(sel_paint.get("name", "CYAN PULSE"))
		_garage_paint_name_lbl.add_theme_color_override("font_color", sel_paint.get("glow", UITheme.COL_CYAN))
	if _garage_paint_sub_lbl != null:
		_garage_paint_sub_lbl.text = status_text
		_garage_paint_sub_lbl.add_theme_color_override("font_color", sub_col)


func _refresh_dynamic_labels() -> void:
	var cfg: Dictionary = GameState.get_route_config(GameState.route_level)
	var ward_tier: int = GameState.get_unlocked_ward_tier()
	var ward_mult: float = GameState.get_ward_payout_multiplier()
	var timer_buf: float = GameState.get_prestige_timer_buffer()
	var bonus_sirens: int = GameState.get_starting_bonus_siren_charges()

	if _title_route_lbl != null:
		var total_time_s: float = float(cfg["time_limit"]) + timer_buf
		if timer_buf > 0.01:
			_title_route_lbl.text = "NEXT DISPATCH: ROUTE %d  (%dm  •  %.1fs +PRESTIGE)" % [
				int(cfg["level"]), int(cfg["distance_meters"]), total_time_s
			]
		else:
			_title_route_lbl.text = "NEXT DISPATCH: ROUTE %d  (%dm  •  %ds)" % [
				int(cfg["level"]), int(cfg["distance_meters"]), int(cfg["time_limit"])
			]
	if _title_stats_lbl != null:
		var ward_str: String = ("   •   WARD T%d (%.2fX)" % [ward_tier, ward_mult]) if ward_tier > 0 else ""
		_title_stats_lbl.text = "CREDITS: %d CR   •   BEST SCORE: %d   •   DELIVERIES: %d%s" % [
			GameState.credits, GameState.best_score, GameState.total_deliveries, ward_str
		]
	if _title_daily_btn != null:
		if GameState.is_daily_completed_today():
			_title_daily_btn.text = "DAILY: DONE TODAY"
		elif GameState.daily_challenge_enabled:
			_title_daily_btn.text = "DAILY: ON (+250 CR)"
		else:
			_title_daily_btn.text = "DAILY DISPATCH"
	if _title_ach_btn != null:
		_title_ach_btn.text = "ACHIEVEMENTS (%d/%d)" % [GameState.unlocked_achievements.size(), GameState.ACHIEVEMENTS.size()]
	if _title_rush_btn != null:
		var touch: bool = UITheme.is_touch_device()
		if GameState.rush_hour_mode_enabled:
			_title_rush_btn.text = "⚡ RUSH HOUR: ALWAYS ON (2X)"
			UITheme.style_button(_title_rush_btn, UITheme.COL_AMBER, 14 if not touch else 17)
		else:
			_title_rush_btn.text = "RUSH HOUR: AUTO SURGES"
			UITheme.style_button(_title_rush_btn, UITheme.COL_CYAN, 14 if not touch else 17)
	if _title_nvg_btn != null:
		var touch_nvg: bool = UITheme.is_touch_device()
		var key_hint: String = "" if touch_nvg else " [N]"
		if GameState.night_vision_enabled:
			_title_nvg_btn.text = "◉ NVG: ON%s" % key_hint
			UITheme.style_button(_title_nvg_btn, UITheme.COL_GREEN, 14 if not touch_nvg else 17)
		else:
			_title_nvg_btn.text = "NVG: OFF%s" % key_hint
			UITheme.style_button(_title_nvg_btn, Color(0.42, 0.72, 0.62), 14 if not touch_nvg else 17)
	if _title_tilt_btn != null:
		var touch_t: bool = UITheme.is_touch_device()
		if GameState.tilt_steer_enabled:
			_title_tilt_btn.text = "TILT: ON (%s)" % GameState.get_tilt_sensitivity_label()
			UITheme.style_button(_title_tilt_btn, UITheme.COL_GREEN, 13 if not touch_t else 16)
		else:
			_title_tilt_btn.text = "TILT: OFF"
			UITheme.style_button(_title_tilt_btn, Color(0.45, 0.50, 0.62), 13 if not touch_t else 16)
	if _title_ctrl_lbl != null:
		if UITheme.is_touch_device():
			if GameState.tilt_steer_enabled:
				_title_ctrl_lbl.text = "TILT SIDE-TO-SIDE: Steer   |   TAP SCREEN: Siren Burst   |   DRAG: Fallback"
			else:
				_title_ctrl_lbl.text = "DRAG ON ROAD: Steer   |   TAP SCREEN: Siren Burst   |   NVG: Thermal Scan"
		else:
			_title_ctrl_lbl.text = "A / D or ARROWS: Steer   |   SPACE / W: Siren Burst   |   N: Night Vision"

	# Garage tab button highlight states
	if _garage_tab_parts_btn != null and _garage_tab_crew_btn != null and _garage_tab_wards_btn != null:
		var parts_active: bool = (_garage_tab == "parts")
		var paint_active: bool = (_garage_tab == "paint")
		var crew_active: bool = (_garage_tab == "crew")
		var wards_active: bool = (_garage_tab == "wards")
		var tab_fs: int = 12 if _garage_is_portrait else 13
		_garage_tab_parts_btn.text = "PARTS" if _garage_is_portrait else "PARTS & PAINT"
		UITheme.style_button(_garage_tab_parts_btn, UITheme.COL_CYAN if parts_active else Color(0.42, 0.52, 0.68), tab_fs)
		if _garage_tab_paint_btn != null:
			_garage_tab_paint_btn.text = "PAINT"
			UITheme.style_button(_garage_tab_paint_btn, UITheme.COL_CYAN if paint_active else Color(0.42, 0.52, 0.68), tab_fs)
		var crew_data_sel: Dictionary = GameState.get_selected_crew_data()
		var crew_tag: String = ("CREW (1)" if not crew_data_sel.is_empty() else "CREW") if _garage_is_portrait else ("PARAMEDIC CREW (1)" if not crew_data_sel.is_empty() else "PARAMEDIC CREW")
		_garage_tab_crew_btn.text = crew_tag
		UITheme.style_button(_garage_tab_crew_btn, UITheme.COL_MAGENTA if crew_active else Color(0.55, 0.42, 0.68), tab_fs)
		var ward_tag: String = ("WARDS T%d" % ward_tier if ward_tier > 0 else "WARDS") if _garage_is_portrait else ("HOSPITAL WARDS (T%d)" % ward_tier if ward_tier > 0 else "HOSPITAL WARDS")
		_garage_tab_wards_btn.text = ward_tag
		UITheme.style_button(_garage_tab_wards_btn, UITheme.COL_AMBER if wards_active else Color(0.62, 0.52, 0.36), tab_fs)

	var summary: Dictionary = _get_staged_summary()
	var staged_count: int = int(summary["count"])
	var staged_cost: int = int(summary["total_cost"])
	var can_afford: bool = staged_cost <= GameState.credits

	if _garage_credits_lbl != null:
		if staged_count > 0:
			_garage_credits_lbl.text = "%d CR  (-%d)" % [GameState.credits, staged_cost]
			_garage_credits_lbl.add_theme_color_override("font_color", UITheme.COL_AMBER if can_afford else UITheme.COL_RED)
		else:
			_garage_credits_lbl.text = "%d CR" % GameState.credits
			_garage_credits_lbl.add_theme_color_override("font_color", UITheme.COL_AMBER)

	if _garage_route_lbl != null:
		if ward_tier > 0:
			_garage_route_lbl.text = "NEXT: ROUTE %d (%dm)  •  WARD T%d (%.2fX)" % [
				int(cfg["level"]), int(cfg["distance_meters"]), ward_tier, ward_mult
			]
		else:
			_garage_route_lbl.text = "NEXT: ROUTE %d (%dm)" % [int(cfg["level"]), int(cfg["distance_meters"])]

	for key in _upgrade_rows.keys():
		var row_dict: Dictionary = _upgrade_rows[key]
		var card: PanelContainer = row_dict["card"]
		var lvl: int = GameState.get_upgrade_level(key)
		var cost: int = GameState.get_upgrade_cost(key)
		var is_staged: bool = (cost >= 0) and bool(_staged_upgrades.get(key, false))
		var lvl_lbl: Label = row_dict["lvl_lbl"]
		var buy_btn: Button = row_dict["buy_btn"]
		var pips: String = "■".repeat(lvl) + "□".repeat(GameState.MAX_UPGRADE_LEVEL - lvl)
		if is_staged:
			lvl_lbl.text = "%s  LVL %d -> %d" % [pips, lvl, lvl + 1]
			lvl_lbl.add_theme_color_override("font_color", UITheme.COL_AMBER)
			card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_AMBER, Color(0.09, 0.08, 0.14, 0.96), 2, 8, 12, 8))
			UITheme.style_button(buy_btn, UITheme.COL_AMBER, 14)
			buy_btn.text = "STAGED\n%d CR" % cost
			buy_btn.disabled = false
		else:
			lvl_lbl.text = "%s  LVL %d/%d" % [pips, lvl, GameState.MAX_UPGRADE_LEVEL]
			lvl_lbl.add_theme_color_override("font_color", UITheme.COL_CYAN)
			card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.18, 0.65, 0.85, 0.8), UITheme.COL_BG_CARD, 1, 8, 12, 8))
			if cost < 0:
				UITheme.style_button(buy_btn, UITheme.COL_CYAN, 15)
				buy_btn.text = "MAXED"
				buy_btn.disabled = true
			else:
				UITheme.style_button(buy_btn, UITheme.COL_GREEN, 15)
				buy_btn.text = "STAGE\n%d CR" % cost
				buy_btn.disabled = false

	# Refresh Emergency Lightbar Toggle buttons
	for lb in GameState.LIGHTBAR_STYLES:
		var lbid: String = str(lb["id"])
		if not _lightbar_buttons.has(lbid):
			continue
		var lbbtn: Button = _lightbar_buttons[lbid]
		var is_active: bool = (GameState.selected_lightbar == lbid)
		var short_n: String = str(lb["short_name"])
		if is_active:
			UITheme.style_button(lbbtn, lb["accent"], 12)
			lbbtn.text = "● %s" % short_n
		else:
			UITheme.style_button(lbbtn, Color(0.40, 0.48, 0.64), 12)
			lbbtn.text = short_n

	for p in GameState.PAINT_JOBS:
		var pid: String = str(p["id"])
		if not _paint_buttons.has(pid):
			continue
		var btn: Button = _paint_buttons[pid]
		var unlocked: bool = GameState.unlocked_paints.has(pid)
		var equipped: bool = GameState.selected_paint == pid
		var is_prestige: bool = GameState.is_paint_prestige(pid)
		var is_staged: bool = (_staged_paint_id == pid) and not unlocked and not is_prestige
		var cost: int = int(p["cost"])
		var label_name: String = str(p.get("short_name", p.get("name", "")))
		if equipped:
			_style_compact_paint_btn(btn, p["glow"], 11)
			btn.text = "%s\n[EQUIPPED]" % label_name
			btn.disabled = false
		elif unlocked:
			_style_compact_paint_btn(btn, p["glow"], 11)
			btn.text = "%s\n%s" % [label_name, "★ EQUIP" if is_prestige else "EQUIP"]
			btn.disabled = false
		elif is_prestige:
			var req_tier: int = int(p.get("prestige_tier", 2))
			_style_compact_paint_btn(btn, Color(0.55, 0.48, 0.34), 11)
			btn.text = "★ %s\n[WARD T%d]" % [label_name, req_tier]
			btn.disabled = false
		elif is_staged:
			_style_compact_paint_btn(btn, UITheme.COL_AMBER, 11)
			btn.text = "%s\n[STAGED %d]" % [label_name, cost]
			btn.disabled = false
		else:
			_style_compact_paint_btn(btn, p["glow"], 11)
			btn.text = "%s\n%d CR" % [label_name, cost]
			btn.disabled = false

	# Refresh Paramedic Crew Cards
	if _garage_crew_active_lbl != null:
		var active_c: Dictionary = GameState.get_selected_crew_data()
		if active_c.is_empty():
			_garage_crew_active_lbl.text = "ACTIVE CREW: NONE"
			_garage_crew_active_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
		else:
			_garage_crew_active_lbl.text = "ACTIVE: %s (%s)" % [str(active_c["name"]), str(active_c["badge"])]
			_garage_crew_active_lbl.add_theme_color_override("font_color", active_c["accent"])

	for c in GameState.CREW_MEMBERS:
		var cid: String = str(c["id"])
		if not _crew_rows.has(cid):
			continue
		var crow: Dictionary = _crew_rows[cid]
		var c_card: PanelContainer = crow["card"]
		var c_btn: Button = crow["btn"]
		var c_accent: Color = crow["accent"]
		var unlocked: bool = GameState.unlocked_crew.has(cid)
		var equipped: bool = (GameState.selected_crew == cid)
		var is_staged: bool = (_staged_crew_id == cid) and not unlocked
		var cost: int = int(c["cost"])

		if equipped:
			c_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(c_accent, Color(0.05, 0.11, 0.18, 0.96), 2, 8, 14, 9))
			UITheme.style_button(c_btn, c_accent, 14)
			c_btn.text = "EQUIPPED\n(CLICK OFF)"
		elif unlocked:
			c_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(c_accent.r, c_accent.g, c_accent.b, 0.7), UITheme.COL_BG_CARD, 1, 8, 14, 9))
			UITheme.style_button(c_btn, UITheme.COL_CYAN, 14)
			c_btn.text = "EQUIP CREW"
		elif is_staged:
			c_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_AMBER, Color(0.09, 0.08, 0.14, 0.96), 2, 8, 14, 9))
			UITheme.style_button(c_btn, UITheme.COL_AMBER, 14)
			c_btn.text = "STAGED\n%d CR" % cost
		else:
			c_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(c_accent.r, c_accent.g, c_accent.b, 0.55), UITheme.COL_BG_CARD, 1, 8, 14, 9))
			UITheme.style_button(c_btn, UITheme.COL_GREEN, 14)
			c_btn.text = "STAGE HIRE\n%d CR" % cost

	# Refresh Hospital Ward Wings & Trauma Units Cards
	if _garage_wards_status_lbl != null:
		var perk_parts: Array[String] = ["TIER %d / 5" % ward_tier, "PAYOUT: %.2fX" % ward_mult]
		if timer_buf > 0.01:
			perk_parts.append("+%.1fs TIMER" % timer_buf)
		if bonus_sirens > 0:
			perk_parts.append("+%d SIREN" % bonus_sirens)
		_garage_wards_status_lbl.text = "  •  ".join(perk_parts)
		_garage_wards_status_lbl.add_theme_color_override("font_color", UITheme.COL_GREEN if ward_tier > 0 else UITheme.COL_CYAN)

	for w in GameState.HOSPITAL_WARDS:
		var wid: String = str(w["id"])
		if not _ward_rows.has(wid):
			continue
		var wrow: Dictionary = _ward_rows[wid]
		var w_card: PanelContainer = wrow["card"]
		var w_btn: Button = wrow["btn"]
		var w_accent: Color = wrow["accent"]
		var w_tier: int = int(wrow["tier"])
		var unlocked: bool = GameState.is_ward_unlocked(wid)
		var is_staged: bool = _staged_ward_ids.has(wid) and not unlocked
		var prereq_ok: bool = GameState.is_ward_prereq_met(wid, _staged_ward_ids)
		var cost: int = int(w["cost"])

		if unlocked:
			w_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(w_accent, Color(0.05, 0.11, 0.18, 0.96), 2, 8, 12, 5))
			UITheme.style_button(w_btn, w_accent, 12)
			w_btn.text = "ACTIVE WING"
			w_btn.disabled = true
		elif is_staged:
			w_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_AMBER, Color(0.09, 0.08, 0.14, 0.96), 2, 8, 12, 5))
			UITheme.style_button(w_btn, UITheme.COL_AMBER, 12)
			w_btn.text = "STAGED\n%d CR" % cost
			w_btn.disabled = false
		elif prereq_ok:
			w_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(w_accent.r, w_accent.g, w_accent.b, 0.65), UITheme.COL_BG_CARD, 1, 8, 12, 5))
			UITheme.style_button(w_btn, UITheme.COL_GREEN, 12)
			w_btn.text = "STAGE BUILD\n%d CR" % cost
			w_btn.disabled = false
		else:
			w_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.32, 0.36, 0.48, 0.55), Color(0.04, 0.05, 0.11, 0.85), 1, 8, 12, 5))
			UITheme.style_button(w_btn, Color(0.42, 0.46, 0.58), 11)
			w_btn.text = "LOCKED\nREQ TIER %d" % (w_tier - 1)
			w_btn.disabled = true

	if _garage_pending_lbl != null and _garage_confirm_btn != null and _garage_clear_btn != null:
		if staged_count == 0:
			_garage_pending_lbl.text = "SELECT PARTS, PAINT, CREW, OR WARDS TO STAGE CHANGES"
			_garage_pending_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
			_garage_confirm_bar.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.28, 0.45, 0.65, 0.8), UITheme.COL_BG_CARD, 1, 10, 14, 8))
			_garage_clear_btn.disabled = true
			_garage_confirm_btn.disabled = true
			_garage_confirm_btn.text = "CONFIRM"
		elif can_afford:
			var item_word: String = "ITEM" if staged_count == 1 else "ITEMS"
			var left_cr: int = GameState.credits - staged_cost
			_garage_pending_lbl.text = "STAGED: %d %s  •  TOTAL: %d CR  •  AFTER: %d CR" % [staged_count, item_word, staged_cost, left_cr]
			_garage_pending_lbl.add_theme_color_override("font_color", UITheme.COL_GREEN)
			_garage_confirm_bar.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_GREEN, Color(0.04, 0.09, 0.14, 0.95), 2, 10, 14, 8))
			_garage_clear_btn.disabled = false
			_garage_confirm_btn.disabled = false
			_garage_confirm_btn.text = "CONFIRM (-%d CR)" % staged_cost
		else:
			var item_word: String = "ITEM" if staged_count == 1 else "ITEMS"
			var short_cr: int = staged_cost - GameState.credits
			_garage_pending_lbl.text = "STAGED: %d %s  •  TOTAL: %d CR  •  NEED %d MORE CR" % [staged_count, item_word, staged_cost, short_cr]
			_garage_pending_lbl.add_theme_color_override("font_color", UITheme.COL_RED)
			_garage_confirm_bar.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_RED, Color(0.12, 0.04, 0.08, 0.95), 2, 10, 14, 8))
			_garage_clear_btn.disabled = false
			_garage_confirm_btn.disabled = true
			_garage_confirm_btn.text = "INSUFFICIENT CR"

	_refresh_status_metrics()
	_refresh_paint_preview()


func _build_leaderboard_panel(bold: Font, reg: Font, touch: bool) -> void:
	_leaderboard_panel = PanelContainer.new()
	_leaderboard_panel.custom_minimum_size = Vector2(640 if not touch else 580, 0)
	_leaderboard_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_AMBER, UITheme.COL_BG_PANEL, 2, 14, 20, 14))
	_center.add_child(_leaderboard_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_leaderboard_panel.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	vb.add_child(hdr)

	var title_lbl := Label.new()
	title_lbl.text = "GLOBAL TOP 10"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_override("font", bold)
	title_lbl.add_theme_font_size_override("font_size", 22 if not touch else 25)
	title_lbl.add_theme_color_override("font_color", UITheme.COL_AMBER)
	hdr.add_child(title_lbl)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	close_btn.custom_minimum_size = Vector2(100, 38 if not touch else 48)
	UITheme.style_button(close_btn, UITheme.COL_CYAN, 14 if not touch else 17)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		show_title()
	)
	hdr.add_child(close_btn)

	var cs_row := HBoxContainer.new()
	cs_row.add_theme_constant_override("separation", 8)
	vb.add_child(cs_row)

	var cs_lbl := Label.new()
	cs_lbl.text = "CALLSIGN:"
	cs_lbl.add_theme_font_override("font", bold)
	cs_lbl.add_theme_font_size_override("font_size", 14 if not touch else 16)
	cs_lbl.add_theme_color_override("font_color", UITheme.COL_CYAN)
	cs_row.add_child(cs_lbl)

	_lb_callsign_edit = LineEdit.new()
	_lb_callsign_edit.max_length = 12
	_lb_callsign_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lb_callsign_edit.custom_minimum_size = Vector2(160, 36 if not touch else 46)
	_lb_callsign_edit.add_theme_font_override("font", bold)
	_lb_callsign_edit.add_theme_font_size_override("font_size", 15 if not touch else 17)
	cs_row.add_child(_lb_callsign_edit)

	var sync_btn := Button.new()
	sync_btn.text = "SYNC BEST"
	sync_btn.custom_minimum_size = Vector2(130, 36 if not touch else 46)
	UITheme.style_button(sync_btn, UITheme.COL_GREEN, 14 if not touch else 16)
	sync_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		var clean := GameState.set_player_callsign(_lb_callsign_edit.text)
		_lb_callsign_edit.text = clean
		_lb_status_lbl.text = "SYNCING..."
		if GameState.best_score > 0:
			LeaderboardClient.submit_score(clean, GameState.best_score, GameState.route_level, GameState.total_deliveries)
		else:
			LeaderboardClient.fetch_top_scores()
	)
	cs_row.add_child(sync_btn)

	_lb_status_lbl = Label.new()
	_lb_status_lbl.text = "SYNCING..."
	_lb_status_lbl.add_theme_font_override("font", reg)
	_lb_status_lbl.add_theme_font_size_override("font_size", 13 if not touch else 15)
	_lb_status_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
	vb.add_child(_lb_status_lbl)

	_lb_rows_box = VBoxContainer.new()
	_lb_rows_box.add_theme_constant_override("separation", 6)
	vb.add_child(_lb_rows_box)


func show_leaderboard() -> void:
	hide_all()
	_update_responsive_layout()
	_dim_bg.visible = true
	_root_margin.visible = true
	_leaderboard_panel.visible = true
	if _lb_callsign_edit != null:
		_lb_callsign_edit.text = GameState.player_callsign
	if not LeaderboardClient.cached_entries.is_empty():
		_on_leaderboard_loaded(LeaderboardClient.cached_entries, true, "SYNCING LATEST...")
	elif _lb_status_lbl != null:
		_lb_status_lbl.text = "SYNCING..."
	LeaderboardClient.fetch_top_scores()


func _on_leaderboard_loaded(entries: Array, ok: bool, status_msg: String) -> void:
	if _lb_status_lbl != null:
		_lb_status_lbl.text = status_msg
		_lb_status_lbl.add_theme_color_override("font_color", UITheme.COL_GREEN if ok else UITheme.COL_AMBER)
	if _lb_rows_box == null:
		return
	for child in _lb_rows_box.get_children():
		child.queue_free()
	if entries.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "NO SCORES RECORDED YET — COMPLETE A ROUTE TO CLAIM #1!"
		empty_lbl.add_theme_font_size_override("font_size", 14)
		empty_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
		_lb_rows_box.add_child(empty_lbl)
		return
	var rank := 1
	for item in entries:
		if not (item is Dictionary):
			continue
		var d := item as Dictionary
		var row_lbl := Label.new()
		var cname := str(d.get("name", "MEDIC-01"))
		var cscore := int(d.get("score", 0))
		var croute := int(d.get("route", 1))
		row_lbl.text = "#%d   %-12s   %d PTS   ROUTE %d" % [rank, cname, cscore, croute]
		row_lbl.add_theme_font_size_override("font_size", 15)
		row_lbl.add_theme_color_override("font_color", UITheme.COL_AMBER if rank == 1 else UITheme.COL_TEXT)
		_lb_rows_box.add_child(row_lbl)
		rank += 1


func _build_achievements_panel(bold: Font, reg: Font, touch: bool) -> void:
	_achievements_panel = PanelContainer.new()
	_achievements_panel.custom_minimum_size = Vector2(640 if not touch else 580, 0)
	_achievements_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_GREEN, UITheme.COL_BG_PANEL, 2, 14, 20, 14))
	_center.add_child(_achievements_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_achievements_panel.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	vb.add_child(hdr)

	var title_lbl := Label.new()
	title_lbl.text = "ACHIEVEMENTS"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_override("font", bold)
	title_lbl.add_theme_font_size_override("font_size", 22 if not touch else 25)
	title_lbl.add_theme_color_override("font_color", UITheme.COL_GREEN)
	hdr.add_child(title_lbl)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	close_btn.custom_minimum_size = Vector2(100, 38 if not touch else 48)
	UITheme.style_button(close_btn, UITheme.COL_CYAN, 14 if not touch else 17)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		show_title()
	)
	hdr.add_child(close_btn)

	_ach_rows_box = VBoxContainer.new()
	_ach_rows_box.add_theme_constant_override("separation", 8)
	vb.add_child(_ach_rows_box)


func show_achievements() -> void:
	hide_all()
	_update_responsive_layout()
	_dim_bg.visible = true
	_root_margin.visible = true
	_achievements_panel.visible = true
	if _ach_rows_box == null:
		return
	for child in _ach_rows_box.get_children():
		child.queue_free()
	for ach in GameState.ACHIEVEMENTS:
		var aid: String = str(ach.get("id", ""))
		var unlocked: bool = GameState.unlocked_achievements.has(aid)
		var row_lbl := Label.new()
		var badge: String = "[UNLOCKED]" if unlocked else "[LOCKED]"
		row_lbl.text = "%s  %s (+%d CR) — %s" % [badge, str(ach.get("name", "")), int(ach.get("reward", 0)), str(ach.get("desc", ""))]
		row_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row_lbl.add_theme_font_size_override("font_size", 14)
		row_lbl.add_theme_color_override("font_color", UITheme.COL_GREEN if unlocked else UITheme.COL_TEXT_DIM)
		_ach_rows_box.add_child(row_lbl)

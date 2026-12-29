extends CanvasLayer

signal start_run_requested
signal open_garage_requested
signal close_garage_requested
signal resume_requested
signal restart_requested
signal return_title_requested
signal paint_or_upgrade_changed

var _root: Control
var _title_panel: PanelContainer
var _settings_panel: PanelContainer
var _garage_panel: PanelContainer
var _pause_panel: PanelContainer
var _result_panel: PanelContainer
var _leaderboard_panel: PanelContainer
var _achievements_panel: PanelContainer

# Title dynamic controls
var _title_route_lbl: Label
var _title_daily_btn: Button
var _title_ach_btn: Button

# Settings / Pause controls
var _settings_audio_btn: Button
var _settings_tilt_btn: Button
var _settings_sens_btn: Button
var _pause_audio_btn: Button
var _pause_tilt_btn: Button

# Garage controls (3-tab zero-scroll instant-buy)
var _garage_tab: String = "upgrades"
var _garage_tab_upgrades_btn: Button
var _garage_tab_style_btn: Button
var _garage_tab_crew_btn: Button
var _garage_upgrades_page: VBoxContainer
var _garage_style_page: VBoxContainer
var _garage_crew_page: VBoxContainer
var _garage_credits_lbl: Label
var _upgrade_rows: Dictionary = {}
var _paint_buttons: Dictionary = {}
var _lightbar_buttons: Dictionary = {}
var _crew_rows: Dictionary = {}
var _preview_sprite: TextureRect
var _preview_name_lbl: Label

# Result controls
var _result_title_lbl: Label
var _result_body_lbl: Label
var _result_primary_btn: Button
var _result_secondary_btn: Button
var _last_result_victory: bool = false

# Leaderboard & Achievements
var _lb_status_lbl: Label
var _lb_list: VBoxContainer
var _ach_list: VBoxContainer


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	GameState.state_changed.connect(_refresh_all)
	if LeaderboardClient != null:
		LeaderboardClient.leaderboard_loaded.connect(_on_leaderboard_loaded)
	_refresh_all()
	show_title()


func _make_lbl(txt: String, font_res: Font, sz: int, col: Color, wrap: bool = false) -> Label:
	var lbl := Label.new()
	lbl.text = txt
	lbl.add_theme_font_override("font", font_res)
	lbl.add_theme_font_size_override("font_size", sz)
	lbl.add_theme_color_override("font_color", col)
	if wrap:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return lbl


func _make_centered_panel(max_w: float, accent: Color = UITheme.COL_CYAN) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.make_panel_style(accent, UITheme.COL_BG_PANEL, 2, 14, 20, 16))
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.custom_minimum_size = Vector2(minf(max_w, 660.0), 0.0)
	p.visible = false
	_root.add_child(p)
	return p


func _pulse_control(c: Control) -> void:
	if c == null:
		return
	c.pivot_offset = c.size * 0.5
	var tw := create_tween()
	tw.tween_property(c, "scale", Vector2(1.08, 1.08), 0.08)
	tw.tween_property(c, "scale", Vector2.ONE, 0.10)


func _build_ui() -> void:
	var bold: Font = UITheme.get_bold_font()
	var reg: Font = UITheme.get_regular_font()
	var touch: bool = UITheme.is_touch_device()

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UITheme.get_theme()
	add_child(_root)

	_build_title_panel(bold, reg, touch)
	_build_settings_panel(bold, reg, touch)
	_build_garage_panel(bold, reg, touch)
	_build_pause_panel(bold, reg, touch)
	_build_result_panel(bold, reg, touch)
	_build_leaderboard_panel(bold, reg, touch)
	_build_achievements_panel(bold, reg, touch)


func _build_title_panel(bold: Font, reg: Font, touch: bool) -> void:
	_title_panel = _make_centered_panel(540.0, UITheme.COL_CYAN)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_title_panel.add_child(vb)

	var logo := _make_lbl("NEON SIREN RUSH", bold, 38 if touch else 42, UITheme.COL_CYAN)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(logo)

	_title_route_lbl = _make_lbl("ROUTE 1", reg, 20 if touch else 18, UITheme.COL_TEXT_DIM)
	_title_route_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_title_route_lbl)

	var play_btn := Button.new()
	play_btn.text = "PLAY"
	play_btn.custom_minimum_size = Vector2(0, 96)
	UITheme.style_button(play_btn, UITheme.COL_CYAN, 32)
	play_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		start_run_requested.emit()
	)
	vb.add_child(play_btn)

	var mid_row := HBoxContainer.new()
	mid_row.add_theme_constant_override("separation", 12)
	vb.add_child(mid_row)

	var garage_btn := Button.new()
	garage_btn.text = "GARAGE"
	garage_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	garage_btn.custom_minimum_size = Vector2(0, 64)
	UITheme.style_button(garage_btn, UITheme.COL_MAGENTA, 22)
	garage_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		open_garage_requested.emit()
	)
	mid_row.add_child(garage_btn)

	_title_daily_btn = Button.new()
	_title_daily_btn.text = "DAILY"
	_title_daily_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_daily_btn.custom_minimum_size = Vector2(0, 64)
	UITheme.style_button(_title_daily_btn, UITheme.COL_MAGENTA, 22)
	_title_daily_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		GameState.toggle_daily_challenge()
	)
	mid_row.add_child(_title_daily_btn)

	var icon_row := HBoxContainer.new()
	icon_row.alignment = BoxContainer.ALIGNMENT_CENTER
	icon_row.add_theme_constant_override("separation", 16)
	vb.add_child(icon_row)

	var lb_btn := Button.new()
	lb_btn.text = "TOP 10"
	lb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lb_btn.custom_minimum_size = Vector2(64, 64)
	UITheme.style_button(lb_btn, UITheme.COL_AMBER, 18)
	lb_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		show_leaderboard()
	)
	icon_row.add_child(lb_btn)

	_title_ach_btn = Button.new()
	_title_ach_btn.text = "0/6"
	_title_ach_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_ach_btn.custom_minimum_size = Vector2(64, 64)
	UITheme.style_button(_title_ach_btn, UITheme.COL_AMBER, 18)
	_title_ach_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		show_achievements()
	)
	icon_row.add_child(_title_ach_btn)

	var set_btn := Button.new()
	set_btn.text = "SETTINGS"
	set_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	set_btn.custom_minimum_size = Vector2(64, 64)
	UITheme.style_button(set_btn, UITheme.COL_CYAN, 18)
	set_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		show_settings()
	)
	icon_row.add_child(set_btn)


func _build_settings_panel(bold: Font, _reg: Font, _touch: bool) -> void:
	_settings_panel = _make_centered_panel(460.0, UITheme.COL_CYAN)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_settings_panel.add_child(vb)

	var hdr := _make_lbl("SETTINGS", bold, 28, UITheme.COL_CYAN)
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hdr)

	_settings_audio_btn = Button.new()
	_settings_audio_btn.custom_minimum_size = Vector2(0, 64)
	UITheme.style_button(_settings_audio_btn, UITheme.COL_CYAN, 22)
	_settings_audio_btn.pressed.connect(func() -> void:
		AudioManager.toggle_mute()
		AudioManager.play_sfx("ui_click", -4.0)
		_refresh_toggles()
	)
	vb.add_child(_settings_audio_btn)

	_settings_tilt_btn = Button.new()
	_settings_tilt_btn.custom_minimum_size = Vector2(0, 64)
	UITheme.style_button(_settings_tilt_btn, UITheme.COL_CYAN, 22)
	_settings_tilt_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		GameState.toggle_tilt_steer()
		_refresh_toggles()
	)
	vb.add_child(_settings_tilt_btn)

	_settings_sens_btn = Button.new()
	_settings_sens_btn.custom_minimum_size = Vector2(0, 64)
	UITheme.style_button(_settings_sens_btn, UITheme.COL_AMBER, 22)
	_settings_sens_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		GameState.cycle_tilt_sensitivity()
		_refresh_toggles()
	)
	vb.add_child(_settings_sens_btn)

	var back_btn := Button.new()
	back_btn.text = "BACK"
	back_btn.custom_minimum_size = Vector2(0, 64)
	UITheme.style_button(back_btn, UITheme.COL_MAGENTA, 22)
	back_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		show_title()
	)
	vb.add_child(back_btn)


func _build_garage_panel(bold: Font, reg: Font, _touch: bool) -> void:
	_garage_panel = _make_centered_panel(640.0, UITheme.COL_MAGENTA)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_garage_panel.add_child(vb)

	# Top bar: Back + title + credits
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	vb.add_child(top_row)

	var back_btn := Button.new()
	back_btn.text = "←"
	back_btn.custom_minimum_size = Vector2(56, 52)
	UITheme.style_button(back_btn, UITheme.COL_CYAN, 24)
	back_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		close_garage_requested.emit()
	)
	top_row.add_child(back_btn)

	var hdr := _make_lbl("GARAGE", bold, 28, UITheme.COL_MAGENTA)
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_row.add_child(hdr)

	_garage_credits_lbl = _make_lbl("0 CR", bold, 22, UITheme.COL_AMBER)
	top_row.add_child(_garage_credits_lbl)

	# 3 tabs (zero-scroll on every orientation)
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	vb.add_child(tab_row)

	_garage_tab_upgrades_btn = Button.new()
	_garage_tab_upgrades_btn.text = "UPGRADES"
	_garage_tab_upgrades_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_garage_tab_upgrades_btn.custom_minimum_size = Vector2(0, 52)
	_garage_tab_upgrades_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		_set_garage_tab("upgrades")
	)
	tab_row.add_child(_garage_tab_upgrades_btn)

	_garage_tab_style_btn = Button.new()
	_garage_tab_style_btn.text = "STYLE"
	_garage_tab_style_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_garage_tab_style_btn.custom_minimum_size = Vector2(0, 52)
	_garage_tab_style_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		_set_garage_tab("style")
	)
	tab_row.add_child(_garage_tab_style_btn)

	_garage_tab_crew_btn = Button.new()
	_garage_tab_crew_btn.text = "CREW"
	_garage_tab_crew_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_garage_tab_crew_btn.custom_minimum_size = Vector2(0, 52)
	_garage_tab_crew_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		_set_garage_tab("crew")
	)
	tab_row.add_child(_garage_tab_crew_btn)

	# Page 1: UPGRADES (3 instant-buy rows)
	_garage_upgrades_page = VBoxContainer.new()
	_garage_upgrades_page.add_theme_constant_override("separation", 10)
	vb.add_child(_garage_upgrades_page)

	for key in ["top_speed", "handling", "siren_recharge"]:
		var meta: Dictionary = GameState.UPGRADE_META[key]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_CYAN, UITheme.COL_BG_CARD, 2, 14, 16, 12))
		_garage_upgrades_page.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		info.add_child(_make_lbl(str(meta["name"]), bold, 20, UITheme.COL_TEXT))
		var lvl_lbl := _make_lbl("Lv 0/5  ○○○○○", reg, 18, UITheme.COL_TEXT_DIM)
		info.add_child(lvl_lbl)

		var buy_btn := Button.new()
		buy_btn.custom_minimum_size = Vector2(128, 56)
		buy_btn.pressed.connect(func() -> void:
			if GameState.buy_upgrade(key):
				AudioManager.play_sfx("upgrade", -3.0)
				_pulse_control(card)
				paint_or_upgrade_changed.emit()
				_refresh_all()
		)
		row.add_child(buy_btn)
		_upgrade_rows[key] = {"lvl_lbl": lvl_lbl, "btn": buy_btn, "card": card}

	# Page 2: STYLE (live preview + paint swatches + 3 lightbars)
	_garage_style_page = VBoxContainer.new()
	_garage_style_page.add_theme_constant_override("separation", 10)
	_garage_style_page.visible = false
	vb.add_child(_garage_style_page)

	var preview_row := HBoxContainer.new()
	preview_row.alignment = BoxContainer.ALIGNMENT_CENTER
	preview_row.add_theme_constant_override("separation", 14)
	_garage_style_page.add_child(preview_row)

	_preview_sprite = TextureRect.new()
	_preview_sprite.texture = load("res://assets/sprites/ambulance.png")
	_preview_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview_sprite.custom_minimum_size = Vector2(64, 96)
	preview_row.add_child(_preview_sprite)

	_preview_name_lbl = _make_lbl("CYAN PULSE", bold, 22, UITheme.COL_CYAN)
	preview_row.add_child(_preview_name_lbl)

	var paint_grid := GridContainer.new()
	paint_grid.columns = 3
	paint_grid.add_theme_constant_override("h_separation", 8)
	paint_grid.add_theme_constant_override("v_separation", 8)
	_garage_style_page.add_child(paint_grid)

	for p in GameState.PAINT_JOBS:
		var pid: String = str(p["id"])
		var pbtn := Button.new()
		pbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pbtn.custom_minimum_size = Vector2(0, 56)
		pbtn.pressed.connect(func() -> void:
			if GameState.select_or_buy_paint(pid):
				AudioManager.play_sfx("upgrade", -4.0)
				_pulse_control(pbtn)
				paint_or_upgrade_changed.emit()
				_refresh_all()
		)
		paint_grid.add_child(pbtn)
		_paint_buttons[pid] = pbtn

	var lb_row := HBoxContainer.new()
	lb_row.add_theme_constant_override("separation", 8)
	_garage_style_page.add_child(lb_row)

	for lb in GameState.LIGHTBAR_STYLES:
		var lbid: String = str(lb["id"])
		var lbbtn := Button.new()
		lbbtn.text = str(lb.get("short_name", lbid))
		lbbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbbtn.custom_minimum_size = Vector2(0, 52)
		lbbtn.pressed.connect(func() -> void:
			if GameState.set_lightbar_style(lbid):
				AudioManager.play_sfx("ui_click", -4.0)
				_pulse_control(lbbtn)
				paint_or_upgrade_changed.emit()
				_refresh_all()
		)
		lb_row.add_child(lbbtn)
		_lightbar_buttons[lbid] = lbbtn

	# Page 3: CREW (3 instant-buy cards)
	_garage_crew_page = VBoxContainer.new()
	_garage_crew_page.add_theme_constant_override("separation", 10)
	_garage_crew_page.visible = false
	vb.add_child(_garage_crew_page)

	for c in GameState.CREW_MEMBERS:
		var cid: String = str(c["id"])
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_MAGENTA, UITheme.COL_BG_CARD, 2, 14, 16, 12))
		_garage_crew_page.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		info.add_child(_make_lbl(str(c["name"]), bold, 20, UITheme.COL_TEXT))
		info.add_child(_make_lbl(str(c["badge"]), reg, 18, UITheme.COL_AMBER))

		var cbtn := Button.new()
		cbtn.custom_minimum_size = Vector2(128, 56)
		cbtn.pressed.connect(func() -> void:
			if GameState.select_or_buy_crew(cid):
				AudioManager.play_sfx("upgrade", -3.0)
				_pulse_control(card)
				paint_or_upgrade_changed.emit()
				_refresh_all()
		)
		row.add_child(cbtn)
		_crew_rows[cid] = {"btn": cbtn, "card": card}

	# Bottom bar: PLAY
	var play_btn := Button.new()
	play_btn.text = "PLAY"
	play_btn.custom_minimum_size = Vector2(0, 64)
	UITheme.style_button(play_btn, UITheme.COL_CYAN, 24)
	play_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		start_run_requested.emit()
	)
	vb.add_child(play_btn)


func _build_pause_panel(bold: Font, _reg: Font, _touch: bool) -> void:
	_pause_panel = _make_centered_panel(460.0, UITheme.COL_CYAN)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_pause_panel.add_child(vb)

	var hdr := _make_lbl("PAUSED", bold, 30, UITheme.COL_CYAN)
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hdr)

	var resume_btn := Button.new()
	resume_btn.text = "RESUME"
	resume_btn.custom_minimum_size = Vector2(0, 64)
	UITheme.style_button(resume_btn, UITheme.COL_CYAN, 24)
	resume_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		resume_requested.emit()
	)
	vb.add_child(resume_btn)

	var retry_btn := Button.new()
	retry_btn.text = "RETRY"
	retry_btn.custom_minimum_size = Vector2(0, 60)
	UITheme.style_button(retry_btn, UITheme.COL_AMBER, 22)
	retry_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		restart_requested.emit()
	)
	vb.add_child(retry_btn)

	var t_row := HBoxContainer.new()
	t_row.add_theme_constant_override("separation", 10)
	vb.add_child(t_row)

	_pause_audio_btn = Button.new()
	_pause_audio_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_audio_btn.custom_minimum_size = Vector2(0, 56)
	_pause_audio_btn.pressed.connect(func() -> void:
		AudioManager.toggle_mute()
		AudioManager.play_sfx("ui_click", -4.0)
		_refresh_toggles()
	)
	t_row.add_child(_pause_audio_btn)

	_pause_tilt_btn = Button.new()
	_pause_tilt_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_tilt_btn.custom_minimum_size = Vector2(0, 56)
	_pause_tilt_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		GameState.toggle_tilt_steer()
		_refresh_toggles()
	)
	t_row.add_child(_pause_tilt_btn)

	var quit_btn := Button.new()
	quit_btn.text = "QUIT TO TITLE"
	quit_btn.custom_minimum_size = Vector2(0, 56)
	UITheme.style_button(quit_btn, UITheme.COL_MAGENTA, 20)
	quit_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		return_title_requested.emit()
	)
	vb.add_child(quit_btn)


func _build_result_panel(bold: Font, reg: Font, _touch: bool) -> void:
	_result_panel = _make_centered_panel(500.0, UITheme.COL_CYAN)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_result_panel.add_child(vb)

	_result_title_lbl = _make_lbl("DELIVERED", bold, 32, UITheme.COL_CYAN)
	_result_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_result_title_lbl)

	_result_body_lbl = _make_lbl("", reg, 20, UITheme.COL_TEXT, true)
	_result_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_result_body_lbl)

	_result_primary_btn = Button.new()
	_result_primary_btn.text = "NEXT ROUTE"
	_result_primary_btn.custom_minimum_size = Vector2(0, 72)
	UITheme.style_button(_result_primary_btn, UITheme.COL_CYAN, 24)
	_result_primary_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		restart_requested.emit()
	)
	vb.add_child(_result_primary_btn)

	_result_secondary_btn = Button.new()
	_result_secondary_btn.text = "GARAGE"
	_result_secondary_btn.custom_minimum_size = Vector2(0, 60)
	UITheme.style_button(_result_secondary_btn, UITheme.COL_MAGENTA, 22)
	_result_secondary_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		open_garage_requested.emit()
	)
	vb.add_child(_result_secondary_btn)


func _build_leaderboard_panel(bold: Font, reg: Font, _touch: bool) -> void:
	_leaderboard_panel = _make_centered_panel(520.0, UITheme.COL_AMBER)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_leaderboard_panel.add_child(vb)

	var hdr := _make_lbl("GLOBAL TOP 10", bold, 26, UITheme.COL_AMBER)
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hdr)

	_lb_status_lbl = _make_lbl("Loading...", reg, 18, UITheme.COL_TEXT_DIM)
	_lb_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_lb_status_lbl)

	_lb_list = VBoxContainer.new()
	_lb_list.add_theme_constant_override("separation", 4)
	vb.add_child(_lb_list)

	var back_btn := Button.new()
	back_btn.text = "BACK"
	back_btn.custom_minimum_size = Vector2(0, 56)
	UITheme.style_button(back_btn, UITheme.COL_CYAN, 20)
	back_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		show_title()
	)
	vb.add_child(back_btn)


func _build_achievements_panel(bold: Font, _reg: Font, _touch: bool) -> void:
	_achievements_panel = _make_centered_panel(520.0, UITheme.COL_AMBER)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_achievements_panel.add_child(vb)

	var hdr := _make_lbl("ACHIEVEMENTS", bold, 26, UITheme.COL_AMBER)
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hdr)

	_ach_list = VBoxContainer.new()
	_ach_list.add_theme_constant_override("separation", 6)
	vb.add_child(_ach_list)

	var back_btn := Button.new()
	back_btn.text = "BACK"
	back_btn.custom_minimum_size = Vector2(0, 56)
	UITheme.style_button(back_btn, UITheme.COL_CYAN, 20)
	back_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -4.0)
		show_title()
	)
	vb.add_child(back_btn)


func hide_all() -> void:
	for p in [_title_panel, _settings_panel, _garage_panel, _pause_panel, _result_panel, _leaderboard_panel, _achievements_panel]:
		if p != null:
			p.visible = false


func show_title() -> void:
	hide_all()
	_refresh_all()
	_title_panel.visible = true


func show_settings() -> void:
	hide_all()
	_refresh_toggles()
	_settings_panel.visible = true


func show_garage() -> void:
	hide_all()
	_set_garage_tab(_garage_tab)
	_refresh_all()
	_garage_panel.visible = true


func show_pause() -> void:
	hide_all()
	_refresh_toggles()
	_pause_panel.visible = true


func show_result(victory: bool, route_lvl: int, time_left: float, near_misses: int, siren_clears: int, final_score: int, credits_earned: int, new_achs: Array[String] = []) -> void:
	hide_all()
	_last_result_victory = victory
	_result_title_lbl.text = ("DELIVERED!" if victory else "TIME OUT")
	_result_title_lbl.add_theme_color_override("font_color", UITheme.COL_CYAN if victory else UITheme.COL_AMBER)
	var lines: Array[String] = [
		"ROUTE %d  •  SCORE %d" % [route_lvl, final_score],
		"+%d CR  •  %.1fs LEFT" % [credits_earned, maxf(0.0, time_left)],
		"NEAR MISS %d  •  SIREN %d" % [near_misses, siren_clears],
	]
	if not new_achs.is_empty():
		lines.append("NEW: " + ", ".join(new_achs))
	_result_body_lbl.text = "\n".join(lines)
	_result_primary_btn.text = "NEXT ROUTE" if victory else "RETRY"
	_result_panel.visible = true


func show_leaderboard() -> void:
	hide_all()
	_lb_status_lbl.text = "Loading..."
	_leaderboard_panel.visible = true
	if LeaderboardClient != null:
		LeaderboardClient.fetch_top_10()


func show_achievements() -> void:
	hide_all()
	for child in _ach_list.get_children():
		child.queue_free()
	var bold: Font = UITheme.get_bold_font()
	var reg: Font = UITheme.get_regular_font()
	for ach in GameState.ACHIEVEMENTS:
		var aid: String = str(ach["id"])
		var done: bool = GameState.unlocked_achievements.has(aid)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_CYAN if done else Color(0.35, 0.42, 0.56, 0.6), UITheme.COL_BG_CARD, 2, 14, 14, 10))
		var vb := VBoxContainer.new()
		card.add_child(vb)
		vb.add_child(_make_lbl(("✓ " if done else "○ ") + str(ach["name"]), bold, 19, UITheme.COL_CYAN if done else UITheme.COL_TEXT))
		vb.add_child(_make_lbl(str(ach["desc"]), reg, 18, UITheme.COL_TEXT_DIM, true))
		_ach_list.add_child(card)
	_achievements_panel.visible = true


func _set_garage_tab(tab_name: String) -> void:
	_garage_tab = tab_name
	_garage_upgrades_page.visible = (tab_name == "upgrades")
	_garage_style_page.visible = (tab_name == "style")
	_garage_crew_page.visible = (tab_name == "crew")
	UITheme.style_button(_garage_tab_upgrades_btn, UITheme.COL_CYAN if tab_name == "upgrades" else Color(0.45, 0.52, 0.66), 18)
	UITheme.style_button(_garage_tab_style_btn, UITheme.COL_MAGENTA if tab_name == "style" else Color(0.45, 0.52, 0.66), 18)
	UITheme.style_button(_garage_tab_crew_btn, UITheme.COL_AMBER if tab_name == "crew" else Color(0.45, 0.52, 0.66), 18)


func _refresh_toggles() -> void:
	var audio_txt: String = "AUDIO: OFF" if AudioManager.muted else "AUDIO: ON"
	var tilt_txt: String = "TILT: ON" if GameState.tilt_steer_enabled else "TILT: OFF"
	if _settings_audio_btn != null:
		_settings_audio_btn.text = audio_txt
	if _pause_audio_btn != null:
		_pause_audio_btn.text = audio_txt
	if _settings_tilt_btn != null:
		_settings_tilt_btn.text = tilt_txt
	if _pause_tilt_btn != null:
		_pause_tilt_btn.text = tilt_txt
	if _settings_sens_btn != null:
		_settings_sens_btn.visible = GameState.tilt_steer_enabled
		_settings_sens_btn.text = "SENSITIVITY: %s" % GameState.get_tilt_sensitivity_label()


func _refresh_all() -> void:
	if _title_route_lbl != null:
		var cfg: Dictionary = GameState.get_route_config(GameState.route_level)
		_title_route_lbl.text = "ROUTE %d  •  %d CR" % [int(cfg["level"]), GameState.credits]
	if _title_daily_btn != null:
		if GameState.is_daily_completed_today():
			_title_daily_btn.text = "DAILY ✓"
		elif GameState.daily_challenge_enabled:
			_title_daily_btn.text = "DAILY: ON"
		else:
			_title_daily_btn.text = "DAILY"
	if _title_ach_btn != null:
		_title_ach_btn.text = "%d/6" % GameState.get_visible_achievement_count()
	if _garage_credits_lbl != null:
		_garage_credits_lbl.text = "%d CR" % GameState.credits

	for key in _upgrade_rows.keys():
		var row: Dictionary = _upgrade_rows[key]
		var lvl: int = GameState.get_upgrade_level(key)
		var cost: int = GameState.get_upgrade_cost(key)
		var pips: String = "●".repeat(lvl) + "○".repeat(GameState.MAX_UPGRADE_LEVEL - lvl)
		(row["lvl_lbl"] as Label).text = "Lv %d/5  %s" % [lvl, pips]
		var btn: Button = row["btn"]
		if cost < 0:
			btn.text = "MAX"
			btn.disabled = true
			UITheme.style_button(btn, UITheme.COL_CYAN, 18)
		else:
			btn.text = "%d CR" % cost
			btn.disabled = GameState.credits < cost
			UITheme.style_button(btn, UITheme.COL_AMBER if GameState.credits >= cost else Color(0.45, 0.52, 0.66), 18)

	var sel_paint: Dictionary = GameState.get_selected_paint_data()
	if _preview_sprite != null:
		_preview_sprite.modulate = sel_paint.get("tint", Color.WHITE)
	if _preview_name_lbl != null:
		_preview_name_lbl.text = str(sel_paint.get("name", "CYAN PULSE"))
		_preview_name_lbl.add_theme_color_override("font_color", sel_paint.get("glow", UITheme.COL_CYAN))

	for pid in _paint_buttons.keys():
		var btn: Button = _paint_buttons[pid]
		var p: Dictionary = GameState.get_paint_data(pid)
		var owned: bool = GameState.unlocked_paints.has(pid)
		var equipped: bool = GameState.selected_paint == pid
		var label_short: String = str(p.get("short_name", p.get("name", pid))).split(" ")[0]
		if equipped:
			btn.text = "✓ " + label_short
			btn.disabled = false
			UITheme.style_button(btn, p.get("glow", UITheme.COL_CYAN), 18)
		elif owned:
			btn.text = label_short
			btn.disabled = false
			UITheme.style_button(btn, p.get("glow", UITheme.COL_CYAN), 18)
		elif GameState.is_paint_prestige(pid):
			btn.text = "LEGACY"
			btn.disabled = true
			UITheme.style_button(btn, Color(0.40, 0.45, 0.56), 18)
		else:
			var cost: int = int(p.get("cost", 0))
			btn.text = "%s\n%d CR" % [label_short, cost]
			btn.disabled = GameState.credits < cost
			UITheme.style_button(btn, UITheme.COL_AMBER if GameState.credits >= cost else Color(0.45, 0.52, 0.66), 18)

	for lbid in _lightbar_buttons.keys():
		var lbbtn: Button = _lightbar_buttons[lbid]
		var active: bool = GameState.selected_lightbar == lbid
		UITheme.style_button(lbbtn, UITheme.COL_MAGENTA if active else Color(0.45, 0.52, 0.66), 18)

	for cid in _crew_rows.keys():
		var crow: Dictionary = _crew_rows[cid]
		var c: Dictionary = GameState.get_crew_data(cid)
		var owned: bool = GameState.unlocked_crew.has(cid)
		var active: bool = GameState.selected_crew == cid
		var btn: Button = crow["btn"]
		if active:
			btn.text = "EQUIPPED"
			btn.disabled = false
			UITheme.style_button(btn, UITheme.COL_CYAN, 18)
		elif owned:
			btn.text = "EQUIP"
			btn.disabled = false
			UITheme.style_button(btn, UITheme.COL_MAGENTA, 18)
		else:
			var cost: int = int(c.get("cost", 0))
			btn.text = "%d CR" % cost
			btn.disabled = GameState.credits < cost
			UITheme.style_button(btn, UITheme.COL_AMBER if GameState.credits >= cost else Color(0.45, 0.52, 0.66), 18)

	_refresh_toggles()


func _on_leaderboard_loaded(entries: Array, ok: bool, status_msg: String) -> void:
	if _lb_list == null:
		return
	for child in _lb_list.get_children():
		child.queue_free()
	_lb_status_lbl.text = status_msg if not status_msg.is_empty() else ("" if ok else "Offline")
	var reg: Font = UITheme.get_regular_font()
	for i in range(entries.size()):
		var e: Dictionary = entries[i]
		var line := _make_lbl("#%d  %s  —  %d" % [i + 1, str(e.get("callsign", "MEDIC")), int(e.get("score", 0))], reg, 18, UITheme.COL_TEXT)
		_lb_list.add_child(line)

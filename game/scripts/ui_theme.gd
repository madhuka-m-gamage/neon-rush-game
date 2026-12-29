class_name UITheme
extends RefCounted

const FONT_BOLD_PATH := "res://assets/fonts/ChakraPetch-Bold.ttf"
const FONT_REG_PATH := "res://assets/fonts/ChakraPetch-Regular.ttf"
const FONT_SYM_PATH := "res://assets/fonts/NotoSansSymbols2-Regular.ttf"
const FONT_EMOJI_PATH := "res://assets/fonts/NotoEmoji-Regular.ttf"

const COL_BG_PANEL := Color(0.035, 0.045, 0.115, 0.92)
const COL_BG_CARD := Color(0.055, 0.072, 0.165, 0.94)
const COL_CYAN := Color(0.0, 0.94, 1.0, 1.0)
const COL_MAGENTA := Color(1.0, 0.17, 0.84, 1.0)
const COL_AMBER := Color(1.0, 0.72, 0.16, 1.0)
const COL_GREEN := Color(0.25, 1.0, 0.56, 1.0)
const COL_RED := Color(1.0, 0.24, 0.36, 1.0)
const COL_TEXT := Color(0.94, 0.97, 1.0, 1.0)
const COL_TEXT_DIM := Color(0.66, 0.76, 0.90, 1.0)

static var _bold_font: FontVariation
static var _reg_font: FontVariation
static var _cached_theme: Theme


static func get_bold_font() -> FontVariation:
	if _bold_font == null:
		_bold_font = _make_font(FONT_BOLD_PATH)
	return _bold_font


static func get_regular_font() -> FontVariation:
	if _reg_font == null:
		_reg_font = _make_font(FONT_REG_PATH)
	return _reg_font


static func _make_font(ttf_path: String) -> FontVariation:
	var fv := FontVariation.new()
	if ResourceLoader.exists(ttf_path):
		fv.base_font = load(ttf_path)
	var fallbacks: Array[Font] = []
	if ResourceLoader.exists(FONT_SYM_PATH):
		fallbacks.append(load(FONT_SYM_PATH))
	if ResourceLoader.exists(FONT_EMOJI_PATH):
		fallbacks.append(load(FONT_EMOJI_PATH))
	fv.fallbacks = fallbacks
	return fv


static func is_touch_device() -> bool:
	return DisplayServer.is_touchscreen_available() or OS.has_feature("web_android") or OS.has_feature("web_ios")


static func get_safe_insets(vp_size: Vector2) -> Dictionary:
	var out := {"left": 0, "right": 0, "top": 0, "bottom": 0}
	if not (OS.has_feature("android") or OS.has_feature("ios")):
		return out
	var screen_sz: Vector2i = DisplayServer.screen_get_size()
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	if screen_sz.x <= 0 or screen_sz.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0:
		return out
	var sx: float = vp_size.x / float(screen_sz.x)
	var sy: float = vp_size.y / float(screen_sz.y)
	out["left"] = maxi(0, int(ceilf(float(safe.position.x) * sx)))
	out["top"] = maxi(0, int(ceilf(float(safe.position.y) * sy)))
	out["right"] = maxi(0, int(ceilf(float(screen_sz.x - (safe.position.x + safe.size.x)) * sx)))
	out["bottom"] = maxi(0, int(ceilf(float(screen_sz.y - (safe.position.y + safe.size.y)) * sy)))
	return out


static func make_panel_style(border_color: Color = COL_CYAN, bg_color: Color = COL_BG_PANEL, border_w: int = 2, radius: int = 10, pad_x: int = 18, pad_y: int = 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.shadow_color = Color(border_color.r, border_color.g, border_color.b, 0.22)
	sb.shadow_size = 8
	return sb


static func make_button_style(accent: Color, fill_alpha: float = 0.22, border_w: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(accent.r * 0.25 + 0.03, accent.g * 0.25 + 0.04, accent.b * 0.25 + 0.10, 0.92 if fill_alpha > 0.5 else 0.88)
	if fill_alpha > 0.35:
		sb.bg_color = Color(accent.r * 0.45, accent.g * 0.45, accent.b * 0.45, 0.94)
	sb.border_color = accent
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(accent.r, accent.g, accent.b, 0.28)
	sb.shadow_size = 6
	return sb


static func style_button(btn: Button, accent: Color = COL_CYAN, font_size: int = 20) -> void:
	btn.add_theme_font_override("font", get_bold_font())
	var final_size: int = maxi(font_size, 18) if is_touch_device() else font_size
	btn.add_theme_font_size_override("font_size", final_size)
	btn.add_theme_color_override("font_color", COL_TEXT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", Color(0.5, 0.56, 0.68, 0.85))
	btn.add_theme_stylebox_override("normal", make_button_style(accent, 0.22, 2))
	btn.add_theme_stylebox_override("hover", make_button_style(accent.lightened(0.18), 0.42, 2))
	btn.add_theme_stylebox_override("pressed", make_button_style(accent.lightened(0.3), 0.6, 3))
	btn.add_theme_stylebox_override("disabled", make_button_style(Color(0.32, 0.36, 0.48, 0.7), 0.12, 1))
	btn.add_theme_stylebox_override("focus", make_button_style(accent.lightened(0.25), 0.3, 2))
	if is_touch_device():
		btn.custom_minimum_size.y = maxf(btn.custom_minimum_size.y, 54.0)


static func get_theme() -> Theme:
	if _cached_theme != null:
		return _cached_theme
	var t := Theme.new()
	var bold := get_bold_font()
	var reg := get_regular_font()
	t.default_font = reg
	t.default_font_size = 18 if not is_touch_device() else 22

	t.set_font("font", "Label", bold)
	t.set_color("font_color", "Label", COL_TEXT)
	t.set_font("font", "Button", bold)
	t.set_stylebox("panel", "PanelContainer", make_panel_style(COL_CYAN))

	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.04, 0.06, 0.14, 0.92)
	pb_bg.border_color = Color(0.18, 0.45, 0.65, 0.9)
	pb_bg.set_border_width_all(2)
	pb_bg.set_corner_radius_all(6)
	t.set_stylebox("background", "ProgressBar", pb_bg)

	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = COL_CYAN
	pb_fill.set_corner_radius_all(4)
	t.set_stylebox("fill", "ProgressBar", pb_fill)

	_cached_theme = t
	return t

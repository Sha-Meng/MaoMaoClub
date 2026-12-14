extends RefCounted
class_name PhonePixelTheme

## 手机壳层与微信界面像素主题：统一使用 zpix 12px 像素字体与九宫格像素边框。
const INK := TavernTheme.DEEP
const PANEL := TavernTheme.PANEL
const PANEL_RAISED := TavernTheme.PANEL_RAISED
const WOOD := TavernTheme.RIM
const COPPER := TavernTheme.BRASS
const GOLD := TavernTheme.GOLD
const CREAM := TavernTheme.TEXT
const MUTED := TavernTheme.MUTED
const WECHAT_GREEN := TavernTheme.SAGE
const DANGER := TavernTheme.CORAL


static func panel(background: Color = PANEL, border: Color = WOOD, width: int = 2, _radius: int = 2) -> StyleBoxTexture:
	var style := TavernTheme.pixel_frame(background, border, width)
	style.content_margin_left = 8.0
	style.content_margin_top = 6.0
	style.content_margin_right = 8.0
	style.content_margin_bottom = 6.0
	return style


static func style_button(button: Button, accent: Color = COPPER, unavailable: bool = false) -> void:
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_ARROW if unavailable else Control.CURSOR_POINTING_HAND
	var normal_color := PANEL_RAISED if not unavailable else Color("191e36")
	var edge_color := accent if not unavailable else Color("3c4569")
	button.add_theme_stylebox_override("normal", TavernTheme.pixel_button_face(normal_color, edge_color, unavailable))
	button.add_theme_stylebox_override("hover", TavernTheme.pixel_button_face(Color("3b487a") if not unavailable else normal_color, GOLD if not unavailable else edge_color, unavailable))
	button.add_theme_stylebox_override("pressed", TavernTheme.pixel_button_face(INK, GOLD if not unavailable else DANGER, true))
	button.add_theme_stylebox_override("focus", TavernTheme.pixel_frame(Color(0, 0, 0, 0), GOLD, 1))
	button.add_theme_stylebox_override("disabled", TavernTheme.pixel_button_face(PANEL, WOOD, true))
	button.add_theme_font_override("font", TavernTheme.pixel_font())
	button.add_theme_color_override("font_color", CREAM if not unavailable else MUTED)
	button.add_theme_color_override("font_hover_color", Color.WHITE if not unavailable else MUTED)
	button.add_theme_color_override("font_pressed_color", GOLD)
	button.add_theme_color_override("font_disabled_color", MUTED.darkened(0.25))
	button.add_theme_font_size_override("font_size", 12)


static func style_tab(button: Button, active: bool) -> void:
	TavernTheme.style_button(button, active, WECHAT_GREEN if active else WOOD)
	button.add_theme_font_override("font", TavernTheme.pixel_font())
	button.add_theme_font_size_override("font_size", 12)
	if active:
		button.add_theme_stylebox_override("disabled", TavernTheme.pixel_button_face(WECHAT_GREEN, GOLD, false))
		button.add_theme_color_override("font_disabled_color", INK)


static func style_line_edit(line_edit: LineEdit) -> void:
	line_edit.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	line_edit.add_theme_font_override("font", TavernTheme.pixel_font())
	line_edit.add_theme_stylebox_override("normal", panel(INK, WOOD, 1))
	line_edit.add_theme_stylebox_override("focus", panel(PANEL, WECHAT_GREEN, 2))
	line_edit.add_theme_color_override("font_color", CREAM)
	line_edit.add_theme_color_override("font_placeholder_color", MUTED)
	line_edit.add_theme_color_override("caret_color", WECHAT_GREEN)
	line_edit.add_theme_font_size_override("font_size", 12)

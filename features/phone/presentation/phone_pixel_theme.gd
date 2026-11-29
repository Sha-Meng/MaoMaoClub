extends RefCounted
class_name PhonePixelTheme

const INK := TavernTheme.INK
const PANEL := TavernTheme.PANEL
const PANEL_RAISED := TavernTheme.PANEL_RAISED
const WOOD := TavernTheme.RIM
const COPPER := TavernTheme.BRASS
const GOLD := TavernTheme.GOLD
const CREAM := TavernTheme.TEXT
const MUTED := TavernTheme.MUTED
const WECHAT_GREEN := TavernTheme.SAGE
const DANGER := Color("c47765")


static func panel(background: Color = PANEL, border: Color = WOOD, width: int = 2, radius: int = 2) -> StyleBoxFlat:
	var style := TavernTheme.frame(background, border, width, radius)
	style.content_margin_left = 8.0
	style.content_margin_top = 6.0
	style.content_margin_right = 8.0
	style.content_margin_bottom = 6.0
	return style


static func style_button(button: Button, accent: Color = COPPER, unavailable: bool = false) -> void:
	var normal_color := PANEL_RAISED if not unavailable else PANEL
	var normal := panel(normal_color, accent.darkened(0.32), 2, 2)
	var hover := panel(Color("4c6c66"), accent, 2, 2)
	var pressed := panel(INK, GOLD, 3, 2)
	var disabled := panel(PANEL, WOOD, 2, 2)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	var focus := panel(Color.TRANSPARENT, GOLD, 2, 2)
	focus.draw_center = false
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_color_override("font_color", CREAM if not unavailable else MUTED)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", GOLD)
	button.add_theme_color_override("font_disabled_color", MUTED.darkened(0.25))
	button.add_theme_font_size_override("font_size", 15)
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func style_tab(button: Button, active: bool) -> void:
	style_button(button, WECHAT_GREEN if active else WOOD)
	if active:
		button.add_theme_stylebox_override("disabled", panel(WECHAT_GREEN, WECHAT_GREEN, 2, 2))
		button.add_theme_color_override("font_disabled_color", INK)


static func style_line_edit(line_edit: LineEdit) -> void:
	line_edit.add_theme_stylebox_override("normal", panel(INK, WOOD, 2, 2))
	line_edit.add_theme_stylebox_override("focus", panel(PANEL, WECHAT_GREEN, 2, 2))
	line_edit.add_theme_color_override("font_color", CREAM)
	line_edit.add_theme_color_override("font_placeholder_color", MUTED)
	line_edit.add_theme_color_override("caret_color", WECHAT_GREEN)
	line_edit.add_theme_font_size_override("font_size", 14)

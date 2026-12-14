extends RefCounted
class_name TavernTheme

## 桌面酒馆、CatBar 大厅、研发台与手机共用的像素字体与九宫格搪瓷/黄铜/暖木材质。

const OUTLINE := Color("120e24")
const DEEP := Color("14182e")
const INK := Color("1a203c")
const PANEL := Color("22294a")
const PANEL_RAISED := Color("2e3761")
const WOOD_DARK := Color("24182a")
const WOOD := Color("3b273c")
const RIM := Color("62739e")
const BRASS := Color("d69d58")
const GOLD := Color("ffe082")
const PAPER := Color("fff1d4")
const TEXT := Color("fff5e0")
const MUTED := Color("b4c2e0")
const SAGE := Color("8be6b0")
const CORAL := Color("ff877d")
const CYAN := Color("2cf5ff")
const NEON_PINK := Color("ff3e9d")

const PIXEL_FONT_RAW: FontFile = preload("res://ui/fonts/zpix.ttf")

enum Symbol { MENU, RESEARCH, CAT, BUILD, BUSINESS, WECHAT, TAXI, BOOK, CAMERA, PHONE }

static var _font: FontFile
static var _tex_cache: Dictionary = {}


static func pixel_font() -> FontFile:
	if _font == null:
		_font = PIXEL_FONT_RAW.duplicate() as FontFile
		_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		_font.hinting = TextServer.HINTING_NONE
		_font.multichannel_signed_distance_field = false
		_font.oversampling = 1.0
		_font.allow_system_fallback = true
	return _font


static func apply_pixel_theme(target: Control, font_size: int = 12) -> Theme:
	target.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var ui_theme := Theme.new()
	var font := pixel_font()
	ui_theme.default_font = font
	ui_theme.default_font_size = font_size
	ui_theme.set_stylebox("panel", "Panel", frame(PANEL, BRASS, 1))
	ui_theme.set_stylebox("panel", "PanelContainer", frame(PANEL, BRASS, 1))
	ui_theme.set_stylebox("panel", "TooltipPanel", frame(DEEP, GOLD, 1))
	ui_theme.set_color("font_color", "TooltipLabel", TEXT)
	ui_theme.set_font_size("font_size", "TooltipLabel", 12)
	ui_theme.set_color("font_color", "Label", TEXT)
	target.theme = ui_theme
	return ui_theme


static func icon(symbol: Symbol) -> Texture2D:
	match symbol:
		Symbol.MENU: return PixelIcons.tex(PixelIcons.Id.MENU)
		Symbol.RESEARCH: return PixelIcons.tex(PixelIcons.Id.RESEARCH)
		Symbol.CAT: return PixelIcons.tex(PixelIcons.Id.CAT)
		Symbol.BUILD: return PixelIcons.tex(PixelIcons.Id.BUILD)
		Symbol.BUSINESS: return PixelIcons.tex(PixelIcons.Id.BUSINESS)
		Symbol.WECHAT: return PixelIcons.tex(PixelIcons.Id.WECHAT)
		Symbol.TAXI: return PixelIcons.tex(PixelIcons.Id.TAXI)
		Symbol.BOOK: return PixelIcons.tex(PixelIcons.Id.NOTEBOOK_APP)
		Symbol.CAMERA: return PixelIcons.tex(PixelIcons.Id.CAMERA)
		Symbol.PHONE: return PixelIcons.tex(PixelIcons.Id.PHONE)
	return PixelIcons.tex(PixelIcons.Id.SPARKLE)


static func frame(fill: Color, edge: Color = RIM, width: int = 1, radius: int = 2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	box.corner_detail = 1
	box.anti_aliasing = false
	box.shadow_color = OUTLINE
	box.shadow_size = 0
	box.content_margin_left = 6
	box.content_margin_right = 6
	box.content_margin_top = 3
	box.content_margin_bottom = 3
	return box


static func pixel_frame(fill: Color, edge: Color = RIM, width: int = 1) -> StyleBoxTexture:
	var thick := maxi(1, mini(2, width))
	var key := "f|%s|%s|%d" % [fill.to_html(), edge.to_html(), thick]
	var tex: ImageTexture = _tex_cache.get(key) as ImageTexture
	if tex == null:
		var w := 12
		var h := 12
		var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
		var top_edge := edge.lightened(0.18)
		var bot_edge := edge.darkened(0.24)
		var sheen := fill.lightened(0.08)
		for y: int in h:
			for x: int in w:
				if (x == 0 or x == w - 1) and (y == 0 or y == h - 1):
					img.set_pixel(x, y, Color(0, 0, 0, 0))
				elif x == 0 or x == w - 1 or y == 0 or y == h - 1 or ((x == 1 or x == w - 2) and (y == 1 or y == h - 2)):
					img.set_pixel(x, y, OUTLINE)
				elif x <= thick or x >= w - 1 - thick or y <= thick or y >= h - 1 - thick:
					var use_light := y <= thick or x <= thick
					img.set_pixel(x, y, top_edge if use_light else bot_edge)
				elif y == thick + 1:
					img.set_pixel(x, y, sheen)
				else:
					img.set_pixel(x, y, fill)
		tex = ImageTexture.create_from_image(img)
		_tex_cache[key] = tex
	var box := StyleBoxTexture.new()
	box.texture = tex
	box.texture_margin_left = 4
	box.texture_margin_right = 4
	box.texture_margin_top = 4
	box.texture_margin_bottom = 4
	box.content_margin_left = 6
	box.content_margin_right = 6
	box.content_margin_top = 4
	box.content_margin_bottom = 4
	return box


static func button_face(fill: Color, edge: Color) -> StyleBoxFlat:
	var box := frame(fill, edge, 1, 2)
	box.border_width_bottom = 2
	return box


static func pixel_button_face(fill: Color, edge: Color, pressed: bool = false) -> StyleBoxTexture:
	var key := "b|%s|%s|%d" % [fill.to_html(), edge.to_html(), 1 if pressed else 0]
	var tex: ImageTexture = _tex_cache.get(key) as ImageTexture
	if tex == null:
		var w := 12
		var h := 13
		var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
		var top_edge := edge.darkened(0.18) if pressed else edge.lightened(0.22)
		var bot_edge := edge.lightened(0.08) if pressed else edge.darkened(0.26)
		var lip := edge.darkened(0.46)
		var body := fill.darkened(0.12) if pressed else fill
		var sheen := fill.darkened(0.26) if pressed else fill.lightened(0.12)
		for y: int in h:
			for x: int in w:
				if (x == 0 or x == w - 1) and (y == 0 or y == h - 1):
					img.set_pixel(x, y, Color(0, 0, 0, 0))
				elif x == 0 or x == w - 1 or y == 0 or y == h - 1 or ((x == 1 or x == w - 2) and (y == 1 or y == h - 2)):
					img.set_pixel(x, y, OUTLINE)
				elif not pressed and y == h - 2:
					img.set_pixel(x, y, lip)
				elif x == 1 or x == w - 2 or y == 1 or y == (h - 2 if pressed else h - 3):
					var use_top := y == 1 or x == 1
					img.set_pixel(x, y, top_edge if use_top else bot_edge)
				elif y == 2:
					img.set_pixel(x, y, sheen)
				else:
					img.set_pixel(x, y, body)
		tex = ImageTexture.create_from_image(img)
		_tex_cache[key] = tex
	var box := StyleBoxTexture.new()
	box.texture = tex
	box.texture_margin_left = 4
	box.texture_margin_right = 4
	box.texture_margin_top = 4
	box.texture_margin_bottom = 5
	box.content_margin_left = 6
	box.content_margin_right = 6
	box.content_margin_top = 5 if pressed else 3
	box.content_margin_bottom = 3 if pressed else 5
	return box


static func style_button(button: Button, active: bool = false, accent: Color = BRASS) -> void:
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var base_fill := GOLD if active else PANEL_RAISED
	var base_edge := PAPER if active else accent
	button.add_theme_stylebox_override("normal", pixel_button_face(base_fill, base_edge, false))
	button.add_theme_stylebox_override("hover", pixel_button_face(GOLD.lightened(0.08) if active else Color("3d4a7d"), CYAN if not active else GOLD, false))
	button.add_theme_stylebox_override("pressed", pixel_button_face(BRASS if active else INK, GOLD, true))
	button.add_theme_stylebox_override("disabled", pixel_button_face(PANEL, Color("444e73"), true))
	button.add_theme_stylebox_override("focus", pixel_frame(Color(0, 0, 0, 0), GOLD, 1))
	button.add_theme_color_override("font_color", DEEP if active else TEXT)
	button.add_theme_color_override("font_hover_color", DEEP if active else Color.WHITE)
	button.add_theme_color_override("font_pressed_color", DEEP if active else GOLD)
	button.add_theme_color_override("font_disabled_color", Color("7a87ad"))


static func style_scroll(scroll: ScrollContainer) -> void:
	var bar := scroll.get_v_scroll_bar()
	bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var track := frame(DEEP, OUTLINE, 1)
	track.content_margin_left = 3
	track.content_margin_right = 3
	bar.add_theme_stylebox_override("scroll", track)
	for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var thumb := frame(RIM if state == "grabber" else GOLD, BRASS, 1)
		thumb.content_margin_left = 3
		thumb.content_margin_right = 3
		bar.add_theme_stylebox_override(state, thumb)


static func draw_pixel_bar(canvas: CanvasItem, rect: Rect2, ratio: float, fill_color: Color, bg_color: Color = DEEP, edge_color: Color = BRASS) -> void:
	var box := Rect2(rect.position.round(), rect.size.round())
	canvas.draw_rect(box, OUTLINE)
	canvas.draw_rect(box.grow(-1.0), edge_color)
	var inner := box.grow(-2.0)
	canvas.draw_rect(inner, bg_color)
	var fill_w := roundf(inner.size.x * clampf(ratio, 0.0, 1.0))
	if fill_w > 0.0:
		canvas.draw_rect(Rect2(inner.position, Vector2(fill_w, inner.size.y)), fill_color)
		if inner.size.y >= 4.0:
			canvas.draw_rect(Rect2(inner.position, Vector2(fill_w, 1.0)), fill_color.lightened(0.28))

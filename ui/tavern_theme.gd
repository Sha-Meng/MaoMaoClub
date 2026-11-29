extends RefCounted
class_name TavernTheme

## 营地、调酒台与手机共用的搪瓷、纸张和金属色。
const INK := Color("203437")
const PANEL := Color("293f40")
const PANEL_RAISED := Color("385756")
const RIM := Color("798878")
const BRASS := Color("c89c61")
const GOLD := Color("ffda95")
const PAPER := Color("f5e6c6")
const TEXT := Color("fff4da")
const MUTED := Color("bed0bc")
const SAGE := Color("b4d7a4")
const CORAL := Color("ffb19b")
const ICONS: Texture2D = preload("res://ui/tavern_symbols.svg")
enum Symbol { MENU, RESEARCH, CAT, BUILD, BUSINESS, WECHAT, TAXI, BOOK, CAMERA, PHONE }


static func icon(symbol: Symbol) -> AtlasTexture:
	var result := AtlasTexture.new()
	result.atlas = ICONS
	result.region = Rect2(int(symbol) * 16, 0, 16, 16)
	result.filter_clip = true
	return result


static func frame(fill: Color, edge: Color = RIM, width: int = 1, radius: int = 2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	box.corner_detail = 1
	box.anti_aliasing = false
	box.content_margin_left = 6
	box.content_margin_right = 6
	box.content_margin_top = 3
	box.content_margin_bottom = 3
	return box


static func style_scroll(scroll: ScrollContainer) -> void:
	var bar := scroll.get_v_scroll_bar()
	var track := frame(INK, INK, 0)
	track.content_margin_left = 4
	track.content_margin_right = 4
	bar.add_theme_stylebox_override("scroll", track)
	for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var thumb := frame(RIM if state == "grabber" else BRASS, INK)
		thumb.content_margin_left = 4
		thumb.content_margin_right = 4
		bar.add_theme_stylebox_override(state, thumb)


static func button_face(fill: Color, edge: Color) -> StyleBoxFlat:
	var box := frame(fill, edge)
	box.border_width_bottom = 2
	return box

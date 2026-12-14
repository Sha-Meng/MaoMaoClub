extends Control
class_name TavernIcon

## 面板里的小图标：素材、角色/顾客头像、酒杯液面、桌椅和像素符号均沿用场景像素资源。

var kind: String = "material"
var item_id: String = ""
var pixel_id: PixelIcons.Id = PixelIcons.Id.SPARKLE


static func make(icon_kind: String, id: String, side: float = 18.0) -> TavernIcon:
	var icon := TavernIcon.new()
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.kind = icon_kind
	icon.item_id = id
	icon.custom_minimum_size = Vector2(side, side)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return icon


static func symbol(id: PixelIcons.Id, side: float = 16.0, tint: Color = Color.WHITE) -> TavernIcon:
	var icon := TavernIcon.new()
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.kind = "pixel"
	icon.pixel_id = id
	icon.modulate = tint
	icon.custom_minimum_size = Vector2(side, side)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return icon


static func draw_portrait(canvas: CanvasItem, profile_id: String, dest: Rect2, tint: Color = Color.WHITE) -> void:
	var profile := CastCatalog.profile(profile_id)
	if profile.is_empty() or not (profile.get("portrait") is Texture2D):
		return
	var head_width := roundf(float(profile["height"]) * 1.12)
	var top := TavernWalkArt.SMOOTH_ORIGIN.y - float(profile["height"]) * TavernWalkArt.SMOOTH_SCALE
	var source := Rect2(TavernWalkArt.SMOOTH_ORIGIN.x - head_width * 0.5, top, head_width, head_width)
	canvas.draw_texture_rect_region(profile["portrait"] as Texture2D, dest, source, tint)


func _draw() -> void:
	match kind:
		"material":
			TavernPropArt.draw_material(self, item_id, size * 0.5, minf(size.x, size.y) / 18.0)
		"drink":
			var factor: float = minf(size.x, size.y) / 14.0
			TavernPropArt.draw_glass(self, Vector2(size.x * 0.5, size.y - 1.5), TavernCatalog.drink(item_id)["color"] as Color, 0.85, factor)
		"cat", "species":
			draw_portrait(self, item_id, Rect2(Vector2.ZERO, size))
		"decor":
			TavernPropArt.draw_decor_icon(self, item_id, Rect2(Vector2.ZERO, size))
		"pixel":
			draw_texture_rect(PixelIcons.tex(pixel_id), Rect2(Vector2.ZERO, size), false)
		"table":
			var look := clampi(int(item_id), 0, TavernPropArt.LOOK_TINTS.size() - 1)
			var tints: Array = TavernPropArt.LOOK_TINTS[look]
			var chair_w := roundf(size.x * 0.28)
			var chair_h := roundf(size.y * 0.72)
			var table_w := roundf(size.x * 0.56)
			var table_h := roundf(size.y * 0.52)
			draw_texture_rect(TavernArt.TERRACE_CHAIR, Rect2(0, size.y - chair_h, chair_w, chair_h), false, tints[0] as Color)
			draw_texture_rect(TavernArt.TERRACE_CHAIR, Rect2(size.x - chair_w, size.y - chair_h, chair_w, chair_h), false, tints[0] as Color)
			draw_texture_rect(TavernArt.TERRACE_TABLE, Rect2((size.x - table_w) * 0.5, size.y - table_h, table_w, table_h), false, tints[1] as Color)

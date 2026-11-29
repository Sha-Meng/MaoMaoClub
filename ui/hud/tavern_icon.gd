extends Control
class_name TavernIcon

## 面板里的小图标：素材、角色头像和杯中进度均沿用场景资源。

var kind: String = "material"
var item_id: String = ""


static func make(icon_kind: String, id: String, side: float = 18.0) -> TavernIcon:
	var icon := TavernIcon.new()
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.kind = icon_kind
	icon.item_id = id
	icon.custom_minimum_size = Vector2(side, side)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return icon


func _draw() -> void:
	match kind:
		"material":
			TavernPropArt.draw_material(self, item_id, size * 0.5, minf(size.x, size.y) / 18.0)
		"drink":
			var factor: float = minf(size.x, size.y) / 14.0
			TavernPropArt.draw_glass(self, Vector2(size.x * 0.5, size.y - 1.5), TavernCatalog.drink(item_id)["color"] as Color, 0.85, factor)
		"cat":
			var profile := CastCatalog.profile(item_id)
			var head_width := roundf(float(profile["height"]) * 1.12)
			var top := TavernWalkArt.SMOOTH_ORIGIN.y - float(profile["height"]) * TavernWalkArt.SMOOTH_SCALE
			var source := Rect2(TavernWalkArt.SMOOTH_ORIGIN.x - head_width * 0.5, top, head_width, head_width)
			draw_texture_rect_region(profile["portrait"] as Texture2D, Rect2(Vector2.ZERO, size), source)
		"decor":
			TavernPropArt.draw_decor_icon(self, item_id, Rect2(Vector2.ZERO, size))

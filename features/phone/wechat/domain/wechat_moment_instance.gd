extends RefCounted
class_name WechatMomentInstance

var instance_id: StringName = &""
var author_id: StringName = &""
var text: String = ""
var time_label: String = ""
var category: StringName = &"daily"
var image_ids: Array[StringName] = []
var sequence: int = 0
var liked: bool = false


func to_save_data() -> Dictionary:
	var images := PackedStringArray()
	for image_id: StringName in image_ids:
		images.append(String(image_id))
	return {
		"instance_id": String(instance_id), "author_id": String(author_id), "text": text,
		"time_label": time_label, "category": String(category), "image_ids": images,
		"sequence": sequence, "liked": liked,
	}


static func from_save_data(data: Dictionary) -> WechatMomentInstance:
	var value := WechatMomentInstance.new()
	var raw_inst: Variant = data.get("instance_id", "")
	value.instance_id = StringName(str(raw_inst)) if (raw_inst is String or raw_inst is StringName) else &""
	var raw_author: Variant = data.get("author_id", "")
	value.author_id = StringName(str(raw_author)) if (raw_author is String or raw_author is StringName) else &""
	value.text = str(data.get("text", ""))
	value.time_label = str(data.get("time_label", ""))
	var raw_cat: Variant = data.get("category", "daily")
	value.category = StringName(str(raw_cat)) if (raw_cat is String or raw_cat is StringName) else &"daily"
	var raw_imgs: Variant = data.get("image_ids", [])
	if raw_imgs is Array or raw_imgs is PackedStringArray:
		for image_id: Variant in raw_imgs:
			if image_id is String or image_id is StringName:
				value.image_ids.append(StringName(str(image_id)))
	var raw_seq: Variant = data.get("sequence", 0)
	value.sequence = maxi(int(raw_seq) if (raw_seq is int or raw_seq is float) else 0, 0)
	value.liked = TavernData.boolean(data.get("liked", false), false)
	return value


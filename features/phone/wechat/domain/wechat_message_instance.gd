extends RefCounted
class_name WechatMessageInstance

var instance_id: StringName = &""
var author_id: StringName = &""
var text: String = ""
var time_label: String = ""
var sequence: int = 0
var unread: bool = true
var from_player: bool = false


func to_save_data() -> Dictionary:
	return {
		"instance_id": String(instance_id), "author_id": String(author_id), "text": text,
		"time_label": time_label, "sequence": sequence, "unread": unread,
		"from_player": from_player,
	}


static func from_save_data(data: Dictionary) -> WechatMessageInstance:
	var value := WechatMessageInstance.new()
	var raw_inst: Variant = data.get("instance_id", "")
	value.instance_id = StringName(str(raw_inst)) if (raw_inst is String or raw_inst is StringName) else &""
	var raw_author: Variant = data.get("author_id", "")
	value.author_id = StringName(str(raw_author)) if (raw_author is String or raw_author is StringName) else &""
	value.text = str(data.get("text", ""))
	value.time_label = str(data.get("time_label", ""))
	var raw_seq: Variant = data.get("sequence", 0)
	value.sequence = maxi(int(raw_seq) if (raw_seq is int or raw_seq is float) else 0, 0)
	value.unread = bool(data.get("unread", false))
	value.from_player = bool(data.get("from_player", false))
	return value

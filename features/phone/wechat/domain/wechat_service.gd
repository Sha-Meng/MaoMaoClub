extends RefCounted
class_name WechatService

signal state_changed

const DEFAULT_CATALOG: WechatContentCatalog = preload("res://features/phone/wechat/configs/default_wechat_catalog.tres")
const MAX_PLAYER_MESSAGE_LENGTH: int = 180

var catalog: WechatContentCatalog
var state := WechatState.new()
var last_diagnostic: String = ""
var _generator := WechatGenerator.new()
var _reply_generator := WechatReplyGenerator.new()


func _init(content: WechatContentCatalog = DEFAULT_CATALOG) -> void:
	catalog = content
	state.make_default(catalog)
	_seed_initial_moments(catalog.initial_moment_count)


func consume_event(
	event_id: StringName,
	event_tag: StringName,
	unlock_contact_id: StringName = &""
) -> bool:
	if event_id.is_empty() or state.processed_event_ids.has(event_id):
		last_diagnostic = "事件为空或已处理"
		return false
	state.processed_event_ids.append(event_id)
	if not unlock_contact_id.is_empty() and get_contact(unlock_contact_id) != null and not state.unlocked_contact_ids.has(unlock_contact_id):
		state.unlocked_contact_ids.append(unlock_contact_id)
	var message := _generator.generate_message(state, catalog, event_tag)
	var moment := _generator.generate_moment(state, catalog, event_tag)
	state.cursor += 1
	if message != null:
		state.messages.append(message)
	if moment != null:
		state.moments.push_front(moment)
	_trim_history()
	_trim_events()
	last_diagnostic = "已生成内容" if message != null or moment != null else "没有满足条件的模板"
	state_changed.emit()
	return true


func get_contact(contact_id: StringName) -> WechatContactDefinition:
	for contact: WechatContactDefinition in catalog.contacts:
		if contact.contact_id == contact_id:
			return contact
	return null


func unlocked_contacts() -> Array[WechatContactDefinition]:
	var result: Array[WechatContactDefinition] = []
	for contact: WechatContactDefinition in catalog.contacts:
		if state.unlocked_contact_ids.has(contact.contact_id):
			result.append(contact)
	return result


func mark_conversation_read(contact_id: StringName) -> void:
	state.mark_conversation_read(contact_id)
	state_changed.emit()


func mark_all_read() -> int:
	var cleared := state.mark_all_read()
	if cleared > 0:
		last_diagnostic = "已将 %d 条未读消息标记为已读" % cleared
		state_changed.emit()
	return cleared


func toggle_moment_like(instance_id: StringName) -> bool:
	if instance_id.is_empty():
		return false
	for moment: WechatMomentInstance in state.moments:
		if moment.instance_id == instance_id:
			moment.liked = not moment.liked
			state_changed.emit()
			return moment.liked
	return false


func is_moment_liked(instance_id: StringName) -> bool:
	for moment: WechatMomentInstance in state.moments:
		if moment.instance_id == instance_id:
			return moment.liked
	return false


func is_snapshot_shared(seq: int) -> bool:
	return seq > 0 and state.processed_event_ids.has(StringName("camera_share_%d" % seq))


func share_camera_snapshot(snap: Dictionary) -> WechatMomentInstance:
	var seq := maxi(1, int(snap.get("seq", 1)))
	var event_id := StringName("camera_share_%d" % seq)
	if state.processed_event_ids.has(event_id):
		last_diagnostic = "该纪念相片已分享过"
		return null
	state.processed_event_ids.append(event_id)
	var lens := str(snap.get("lens", "hall"))
	var lens_titles := {"hall": "室内吧台", "street": "霓虹外场", "counter": "调酒特写"}
	var lens_title := str(lens_titles.get(lens, "酒馆一角"))
	var weather := str(snap.get("weather", "晴夜")).strip_edges()
	if weather.is_empty():
		weather = "夜色"
	var drink := str(snap.get("drink", "营地麦酒")).strip_edges()
	if drink.is_empty():
		drink = "营地麦酒"
	var candidates: Array[StringName] = [&"moment_daily_window", &"environment_cat_bar_hall_generated", &"moment_bar_neon"]
	if lens == "street":
		candidates = [&"ui_station_postcard", &"ingredient_daybreak_white_rum_generated", &"moment_bar_neon"]
	elif lens == "counter":
		candidates = [&"environment_research_counter", &"moment_work_shaker", &"ingredient_sunset_whiskey_generated"]
	var top_images: Array[StringName] = state.moments[0].image_ids if not state.moments.is_empty() else []
	var known_imgs := _known_image_ids()
	var chosen_img: StringName = &""
	for cand: StringName in candidates:
		if known_imgs.has(cand) and not top_images.has(cand):
			chosen_img = cand
			break
	if chosen_img.is_empty() and not candidates.is_empty() and known_imgs.has(candidates[0]):
		chosen_img = candidates[0]
	var moment := WechatMomentInstance.new()
	moment.sequence = state.moments.size() + seq + 100
	moment.instance_id = StringName("moment_camera_share_%d" % seq)
	moment.author_id = &"manager_cat"
	moment.category = &"travel_vlog"
	moment.time_label = "近期动态"
	moment.text = "纪念相册第%d张留影：%s下的%s，吧台手记「%s」。" % [seq, weather, lens_title, drink]
	if not chosen_img.is_empty():
		moment.image_ids = [chosen_img]
	moment.liked = true
	state.moments.push_front(moment)
	_deduplicate_adjacent_moment_images(state.moments)
	_trim_history()
	_trim_events()
	last_diagnostic = "已将纪念相片分享到朋友圈"
	state_changed.emit()
	return moment


func send_player_message(contact_id: StringName, raw_text: String) -> WechatMessageInstance:
	var text := raw_text.replace("\u3000", " ").replace("\r", " ").replace("\n", " ").replace("\t", " ").strip_edges()
	var contact := get_contact(contact_id)
	if text.is_empty():
		last_diagnostic = "消息不能为空"
		return null
	if text.length() > MAX_PLAYER_MESSAGE_LENGTH:
		text = text.substr(0, MAX_PLAYER_MESSAGE_LENGTH).strip_edges()
	if contact == null or not state.unlocked_contact_ids.has(contact_id):
		last_diagnostic = "联系人不存在或尚未解锁"
		return null

	var recent_replies := _recent_replies_for(contact_id, 4)
	var recent_player_texts := _recent_player_texts_for(contact_id, 2)

	var player_message := WechatMessageInstance.new()
	player_message.sequence = state.allocate_message_sequence()
	player_message.instance_id = StringName("chat_%d_player_%s" % [player_message.sequence, contact_id])
	player_message.author_id = contact_id
	player_message.text = text
	player_message.time_label = "刚刚"
	player_message.unread = false
	player_message.from_player = true
	state.messages.append(player_message)

	var reply_sequence := state.allocate_message_sequence()
	var reply_text := _reply_generator.generate_reply(contact, text, state.seed, reply_sequence, recent_replies, recent_player_texts)
	if reply_text.is_empty():
		state.messages.pop_back()
		state.next_message_sequence = maxi(state.next_message_sequence - 2, 0)
		last_diagnostic = "联系人回复配置无可用文本"
		return null
	var reply := WechatMessageInstance.new()
	reply.sequence = reply_sequence
	reply.instance_id = StringName("chat_%d_reply_%s" % [reply.sequence, contact_id])
	reply.author_id = contact_id
	reply.text = reply_text
	reply.time_label = "刚刚"
	reply.unread = false
	reply.from_player = false
	state.messages.append(reply)
	_trim_history()
	last_diagnostic = "已发送并收到秒回"
	state_changed.emit()
	return reply


func _recent_replies_for(contact_id: StringName, limit: int) -> PackedStringArray:
	var out := PackedStringArray()
	for i: int in range(state.messages.size() - 1, -1, -1):
		var msg: WechatMessageInstance = state.messages[i]
		if msg.author_id == contact_id and not msg.from_player:
			out.append(msg.text)
			if out.size() >= limit:
				break
	return out


func _recent_player_texts_for(contact_id: StringName, limit: int) -> PackedStringArray:
	var out := PackedStringArray()
	for i: int in range(state.messages.size() - 1, -1, -1):
		var msg: WechatMessageInstance = state.messages[i]
		if msg.author_id == contact_id and msg.from_player:
			out.append(msg.text)
			if out.size() >= limit:
				break
	return out


func conversation_summaries() -> Array[Dictionary]:
	var by_contact: Dictionary[StringName, Dictionary] = {}
	for message: WechatMessageInstance in state.messages:
		var summary: Dictionary = by_contact.get(message.author_id, {
			"contact_id": message.author_id, "latest_text": "", "latest_sequence": -1, "unread": 0,
		})
		if message.sequence >= int(summary["latest_sequence"]):
			summary["latest_text"] = ("我：" + message.text) if message.from_player else message.text
			summary["latest_sequence"] = message.sequence
		if message.unread:
			summary["unread"] = int(summary["unread"]) + 1
		by_contact[message.author_id] = summary
	var result: Array[Dictionary] = []
	for value: Dictionary in by_contact.values():
		result.append(value.duplicate(true))
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["latest_sequence"]) > int(b["latest_sequence"]))
	return result


func restore(save_data: Dictionary, deprecated_ids: Dictionary = {}) -> void:
	var restored := WechatState.new()
	restored.make_default(catalog)
	var raw_seed: Variant = save_data.get("seed", restored.seed)
	if raw_seed is int or raw_seed is float:
		restored.seed = int(raw_seed)
	var raw_cursor: Variant = save_data.get("cursor", 0)
	restored.cursor = clampi(int(raw_cursor) if (raw_cursor is int or raw_cursor is float) else 0, 0, 100000000)
	var raw_seq: Variant = save_data.get("next_message_sequence", 0)
	restored.next_message_sequence = clampi(int(raw_seq) if (raw_seq is int or raw_seq is float) else 0, 0, 100000000)
	var raw_contacts: Variant = save_data.get("unlocked_contact_ids", [])
	if raw_contacts is Array or raw_contacts is PackedStringArray:
		for raw_contact_id: Variant in raw_contacts:
			var contact_id := _mapped_id(raw_contact_id, deprecated_ids)
			if not contact_id.is_empty() and get_contact(contact_id) != null and not restored.unlocked_contact_ids.has(contact_id):
				restored.unlocked_contact_ids.append(contact_id)
	var seen_messages: Dictionary[StringName, bool] = {}
	var raw_messages: Variant = save_data.get("messages", [])
	if raw_messages is Array:
		for raw_message: Variant in raw_messages:
			if not raw_message is Dictionary:
				continue
			var message := WechatMessageInstance.from_save_data(raw_message)
			message.author_id = _mapped_id(message.author_id, deprecated_ids)
			if message.instance_id.is_empty() or message.text.strip_edges().is_empty() or not restored.unlocked_contact_ids.has(message.author_id) or seen_messages.has(message.instance_id):
				continue
			seen_messages[message.instance_id] = true
			restored.messages.append(message)
			restored.next_message_sequence = maxi(restored.next_message_sequence, message.sequence + 1)
	var known_images := _known_image_ids()
	var seen_moments: Dictionary[StringName, bool] = {}
	var raw_moments: Variant = save_data.get("moments", [])
	if raw_moments is Array:
		for raw_moment: Variant in raw_moments:
			if not raw_moment is Dictionary:
				continue
			var moment := WechatMomentInstance.from_save_data(raw_moment)
			moment.author_id = _mapped_id(moment.author_id, deprecated_ids)
			if moment.instance_id.is_empty() or moment.text.strip_edges().is_empty() or not restored.unlocked_contact_ids.has(moment.author_id) or seen_moments.has(moment.instance_id):
				continue
			var inst_str := String(moment.instance_id)
			if inst_str.ends_with("_moment_mingcai_rain_reflection") and moment.image_ids.has(&"moment_daily_window"):
				moment.image_ids = [&"ui_station_postcard"]
			elif inst_str.ends_with("_moment_worker_apron_knot") and moment.image_ids == [&"moment_work_shaker"]:
				moment.image_ids = []
			elif inst_str.ends_with("_moment_mingcai_quiet_sip") and moment.image_ids == [&"moment_bar_glass"]:
				moment.image_ids = [&"environment_cat_bar_hall_generated"]
			var filtered_images: Array[StringName] = []
			for image_id: StringName in moment.image_ids:
				if known_images.has(image_id) and not filtered_images.has(image_id):
					filtered_images.append(image_id)
			moment.image_ids = filtered_images
			seen_moments[moment.instance_id] = true
			restored.moments.append(moment)
	_deduplicate_adjacent_moment_images(restored.moments)
	var raw_events: Variant = save_data.get("processed_event_ids", [])
	if raw_events is Array or raw_events is PackedStringArray:
		for raw_event_id: Variant in raw_events:
			if not (raw_event_id is String or raw_event_id is StringName):
				continue
			var event_id := StringName(raw_event_id)
			if not event_id.is_empty() and not restored.processed_event_ids.has(event_id):
				restored.processed_event_ids.append(event_id)
	var known_templates := _known_template_ids()
	var raw_template_cursors: Variant = save_data.get("last_template_cursor", {})
	if raw_template_cursors is Dictionary:
		for raw_template_id: Variant in raw_template_cursors:
			if not (raw_template_id is String or raw_template_id is StringName):
				continue
			var template_id := StringName(raw_template_id)
			var cur_val: Variant = raw_template_cursors[raw_template_id]
			if known_templates.has(template_id) and (cur_val is int or cur_val is float):
				restored.last_template_cursor[template_id] = clampi(int(cur_val), 0, restored.cursor)
	var raw_mutex_cursors: Variant = save_data.get("last_mutex_cursor", {})
	if raw_mutex_cursors is Dictionary:
		for raw_mutex_id: Variant in raw_mutex_cursors:
			if not (raw_mutex_id is String or raw_mutex_id is StringName):
				continue
			var mutex_id := StringName(raw_mutex_id)
			var m_val: Variant = raw_mutex_cursors[raw_mutex_id]
			if not mutex_id.is_empty() and (m_val is int or m_val is float):
				restored.last_mutex_cursor[mutex_id] = clampi(int(m_val), 0, restored.cursor)
	state = restored
	if not save_data.has("moments"):
		_seed_initial_moments(catalog.initial_moment_count)
	_trim_history()
	_trim_events()
	state_changed.emit()


func to_save_data() -> Dictionary:
	return state.to_save_data()


func _trim_history() -> void:
	while state.messages.size() > catalog.message_history_limit:
		state.messages.pop_front()
	while state.moments.size() > catalog.moment_history_limit:
		state.moments.pop_back()


func _trim_events() -> void:
	while state.processed_event_ids.size() > catalog.processed_event_limit:
		state.processed_event_ids.pop_front()


func _mapped_id(raw_id: Variant, deprecated_ids: Dictionary) -> StringName:
	if not (raw_id is String or raw_id is StringName):
		return &""
	var str_id := String(raw_id)
	var mapped: Variant = deprecated_ids.get(raw_id, deprecated_ids.get(str_id, str_id))
	return StringName(str(mapped))


func _known_template_ids() -> Dictionary[StringName, bool]:
	var result: Dictionary[StringName, bool] = {}
	for template: WechatMessageTemplate in catalog.message_templates:
		result[template.template_id] = true
	for template: WechatMomentTemplate in catalog.moment_templates:
		result[template.template_id] = true
	return result


func _known_image_ids() -> Dictionary[StringName, bool]:
	var result: Dictionary[StringName, bool] = {}
	for template: WechatMomentTemplate in catalog.moment_templates:
		for image_id: StringName in template.image_ids:
			result[image_id] = true
	return result


func _deduplicate_adjacent_moment_images(moments: Array[WechatMomentInstance]) -> void:
	for i: int in range(moments.size() - 1):
		var cur := moments[i]
		var nxt := moments[i + 1]
		if cur.image_ids.is_empty() or nxt.image_ids.is_empty():
			continue
		var shared: Array[StringName] = []
		for img_id: StringName in cur.image_ids:
			if nxt.image_ids.has(img_id):
				shared.append(img_id)
		if shared.is_empty():
			continue
		if cur.image_ids.size() > shared.size() and nxt.image_ids.size() <= shared.size():
			for dup_id: StringName in shared:
				cur.image_ids.erase(dup_id)
		else:
			for dup_id: StringName in shared:
				nxt.image_ids.erase(dup_id)


func _seed_initial_moments(target_count: int) -> void:
	if target_count <= 0 or not state.moments.is_empty():
		return
	var primary_tags: Array[StringName] = [&"initial_seed", &"new_day"]
	var fallback_tags: Array[StringName] = [&"initial_seed", &"new_day", &"order_delivered"]
	var attempts := 0
	var generated := 0
	while state.moments.size() < target_count and attempts < target_count * 6:
		var use_tags := primary_tags if (generated > 0 or attempts < 4) else fallback_tags
		var time_lbl := _generator.seed_time_label(generated, target_count)
		var moment := _generator.generate_moment(state, catalog, use_tags[attempts % use_tags.size()], time_lbl)
		state.cursor += 1
		if moment != null:
			state.moments.push_front(moment)
			generated += 1
		attempts += 1
	_trim_history()

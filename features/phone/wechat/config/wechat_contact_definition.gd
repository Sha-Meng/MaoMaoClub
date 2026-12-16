extends Resource
class_name WechatContactDefinition

@export var contact_id: StringName = &""
@export var display_name: String = "好友"
@export var avatar_id: StringName = &"avatar_placeholder"
@export var relationship_label: String = "朋友"
@export var initially_unlocked: bool = false
@export var unlock_event: StringName = &""
@export var status_line: String = ""
@export_multiline var profile_summary: String = ""
@export var interests: PackedStringArray = []
@export var hobbies: PackedStringArray = []
@export var personality_traits: PackedStringArray = []
@export_multiline var reply_style: String = ""
@export var catchphrases: PackedStringArray = []
@export var greeting_replies: PackedStringArray = []
@export var question_replies: PackedStringArray = []
@export var interest_replies: PackedStringArray = []
@export var general_replies: PackedStringArray = []
@export var negative_replies: PackedStringArray = []
@export var repeat_replies: PackedStringArray = []
## 结构化多主题关键词与角色专属回应池：
## 每项为 {"topic_id": String, "keywords": PackedStringArray, "replies": PackedStringArray, "followup_replies": PackedStringArray(可选), "priority": int(可选), "is_clue": bool(可选)}
@export var topic_buckets: Array[Dictionary] = []
## 按批评对象与对立方向细分的具体负面反馈回应池（杜绝客服套话、反话与虚假操作承诺）：
## 每项为 {"target_id": String, "keywords": PackedStringArray, "secondary_keywords": PackedStringArray(可选), "replies": PackedStringArray, "priority": int(可选)}
@export var negative_buckets: Array[Dictionary] = []
## 混合评价（如“酒好喝但灯太暗”“招牌很好看但这杯太甜”）中承接正面分句的简短前缀，键为 "drink" / "light"
@export var mixed_praise_prefixes: Dictionary = {}
## 会话输入栏上方一键快捷话题胶囊配置，每项为 {"label": String, "prompt": String}
@export var quick_topics: Array[Dictionary] = []


func resolved_quick_topics() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item: Dictionary in quick_topics:
		var lbl := str(item.get("label", "")).strip_edges()
		var prm := str(item.get("prompt", "")).strip_edges()
		if not lbl.is_empty() and not prm.is_empty():
			out.append({"label": lbl, "prompt": prm})
	if not out.is_empty():
		return out
	out.append({"label": "打个招呼", "prompt": "晚上好"})
	for interest: String in interests:
		var clean_int := interest.strip_edges()
		if clean_int.is_empty():
			continue
		var short_lbl := clean_int.substr(0, 4)
		out.append({"label": short_lbl, "prompt": "平时你也喜欢%s吗？" % clean_int})
		if out.size() >= 4:
			break
	out.append({"label": "吃夜宵没", "prompt": "吃夜宵了吗"})
	out.append({"label": "道声晚安", "prompt": "晚安"})
	return out


func validate_definition() -> PackedStringArray:
	var errors := PackedStringArray()
	if contact_id.is_empty():
		errors.append("contact_id 不能为空")
	if display_name.strip_edges().is_empty():
		errors.append("%s: display_name 不能为空" % contact_id)
	if avatar_id.is_empty():
		errors.append("%s: avatar_id 不能为空" % contact_id)
	if profile_summary.strip_edges().is_empty():
		errors.append("%s: profile_summary 不能为空" % contact_id)
	if interests.is_empty() or hobbies.is_empty() or personality_traits.is_empty():
		errors.append("%s: 兴趣、爱好和人格特征必须完整" % contact_id)
	if reply_style.strip_edges().is_empty():
		errors.append("%s: reply_style 不能为空" % contact_id)
	for pair: Array in [
		["greeting_replies", greeting_replies], ["question_replies", question_replies],
		["interest_replies", interest_replies], ["general_replies", general_replies],
	]:
		var values := pair[1] as PackedStringArray
		if values.is_empty():
			errors.append("%s: %s 不能为空" % [contact_id, pair[0]])
			continue
		for value: String in values:
			if value.strip_edges().is_empty():
				errors.append("%s: %s 不能包含空文本" % [contact_id, pair[0]])
	for opt_pair: Array in [["negative_replies", negative_replies], ["repeat_replies", repeat_replies]]:
		for opt_val: String in (opt_pair[1] as PackedStringArray):
			if opt_val.strip_edges().is_empty():
				errors.append("%s: %s 不能包含空文本" % [contact_id, opt_pair[0]])
	for index: int in range(topic_buckets.size()):
		var bucket: Dictionary = topic_buckets[index]
		var keywords := PackedStringArray(bucket.get("keywords", []))
		var replies := PackedStringArray(bucket.get("replies", []))
		if keywords.is_empty() or replies.is_empty():
			errors.append("%s: topic_buckets[%d] keywords 与 replies 不能为空" % [contact_id, index])
			continue
		for kw: String in keywords:
			if kw.strip_edges().is_empty():
				errors.append("%s: topic_buckets[%d] 包含空关键词" % [contact_id, index])
		for rep: String in replies:
			if rep.strip_edges().is_empty():
				errors.append("%s: topic_buckets[%d] 包含空回复" % [contact_id, index])
	for neg_idx: int in range(negative_buckets.size()):
		var neg_bucket: Dictionary = negative_buckets[neg_idx]
		var neg_keywords := PackedStringArray(neg_bucket.get("keywords", []))
		var neg_replies := PackedStringArray(neg_bucket.get("replies", []))
		if neg_keywords.is_empty() or neg_replies.is_empty():
			errors.append("%s: negative_buckets[%d] keywords 与 replies 不能为空" % [contact_id, neg_idx])
			continue
		for nkw: String in neg_keywords:
			if nkw.strip_edges().is_empty():
				errors.append("%s: negative_buckets[%d] 包含空关键词" % [contact_id, neg_idx])
		for skw: String in PackedStringArray(neg_bucket.get("secondary_keywords", [])):
			if skw.strip_edges().is_empty():
				errors.append("%s: negative_buckets[%d] secondary_keywords 包含空关键词" % [contact_id, neg_idx])
		for nrep: String in neg_replies:
			if nrep.strip_edges().is_empty():
				errors.append("%s: negative_buckets[%d] 包含空回复" % [contact_id, neg_idx])
	for praise_key: Variant in mixed_praise_prefixes.keys():
		var prefix_val := String(mixed_praise_prefixes[praise_key]).strip_edges()
		if prefix_val.is_empty():
			errors.append("%s: mixed_praise_prefixes[%s] 不能为空" % [contact_id, String(praise_key)])
	for qt_idx: int in range(quick_topics.size()):
		var qt: Dictionary = quick_topics[qt_idx]
		if str(qt.get("label", "")).strip_edges().is_empty() or str(qt.get("prompt", "")).strip_edges().is_empty():
			errors.append("%s: quick_topics[%d] label 与 prompt 不能为空" % [contact_id, qt_idx])
	return errors

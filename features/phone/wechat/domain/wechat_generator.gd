extends RefCounted
class_name WechatGenerator

## 本地确定性微信消息与朋友圈生成器：
## 1. 严格校验作者解锁、事件标签、冷却步数与互斥组；
## 2. 强制活跃窗口去重：最近已发布过的朋友圈模板或相同正文绝不隔天复读刷屏；
## 3. 优先错开相邻动态作者，避免同一角色连续刷屏；全部候选冷却或已存在时安全跳过。

const RECENT_MOMENT_DEDUP_WINDOW: int = 10
const RECENT_MESSAGE_DEDUP_WINDOW: int = 6

const SEED_TIME_LABELS: Array[String] = [
	"早先动态",
	"早先动态",
	"早先动态",
	"早先动态",
	"早先动态",
]


func generate_message(
	state: WechatState, catalog: WechatContentCatalog, event_tag: StringName
) -> WechatMessageInstance:
	var candidates: Array[WechatMessageTemplate] = []
	for template: WechatMessageTemplate in catalog.message_templates:
		if _message_eligible(template, state, event_tag) and not _recent_message_has_text(state, template.text):
			candidates.append(template)
	if candidates.is_empty():
		return null
	candidates.sort_custom(func(a: WechatMessageTemplate, b: WechatMessageTemplate) -> bool: return a.template_id < b.template_id)

	var preferred := _prefer_distinct_message_author(candidates, state)
	var selected := _weighted_select(preferred, state.seed, state.cursor, 17) as WechatMessageTemplate
	var author := _select_author(selected.author_ids, state, 31)
	if author.is_empty() or selected.text.strip_edges().is_empty():
		return null
	state.last_template_cursor[selected.template_id] = state.cursor
	if not selected.mutex_key.is_empty():
		state.last_mutex_cursor[selected.mutex_key] = state.cursor
	var value := WechatMessageInstance.new()
	value.instance_id = StringName("message_%d_%s" % [state.cursor, selected.template_id])
	value.author_id = author
	value.text = selected.text
	value.time_label = _event_message_time_label(event_tag, state.processed_event_ids.size())
	value.sequence = state.allocate_message_sequence()
	return value


func generate_moment(
	state: WechatState,
	catalog: WechatContentCatalog,
	event_tag: StringName,
	custom_time_label: String = ""
) -> WechatMomentInstance:
	var candidates: Array[WechatMomentTemplate] = []
	for template: WechatMomentTemplate in catalog.moment_templates:
		if _moment_eligible(template, state, event_tag) and not _recent_moment_conflicts(state, template):
			candidates.append(template)
	if candidates.is_empty():
		return null
	candidates.sort_custom(func(a: WechatMomentTemplate, b: WechatMomentTemplate) -> bool: return a.template_id < b.template_id)

	var preferred := _prefer_distinct_moment_author(candidates, state)
	var selected := _weighted_select(preferred, state.seed, state.cursor, 73) as WechatMomentTemplate
	var author := _select_author(selected.author_ids, state, 97)
	if author.is_empty() or selected.text.strip_edges().is_empty():
		return null
	state.last_template_cursor[selected.template_id] = state.cursor
	if not selected.mutex_key.is_empty():
		state.last_mutex_cursor[selected.mutex_key] = state.cursor
	var value := WechatMomentInstance.new()
	value.instance_id = StringName("moment_%d_%s" % [state.cursor, selected.template_id])
	value.author_id = author
	value.text = selected.text
	value.time_label = custom_time_label if not custom_time_label.is_empty() else _event_moment_time_label(event_tag, state.processed_event_ids.size())
	value.category = selected.category
	value.image_ids = selected.image_ids.duplicate()
	value.sequence = state.cursor
	return value


func seed_time_label(_index: int, _total: int) -> String:
	return "早先动态"


func _event_message_time_label(_event_tag: StringName, _event_count: int) -> String:
	return "早些时候"


func _event_moment_time_label(_event_tag: StringName, _event_count: int) -> String:
	# 使用中性历史标签，绝不给持久化动态贴“今晚营业现场/今日开店备场”等可能与当前歇业状态冲突的实时标签
	return "近期动态"


func _recent_moment_conflicts(state: WechatState, template: WechatMomentTemplate) -> bool:
	var cleaned := template.text.strip_edges()
	var suffix := "_" + String(template.template_id)
	for existing: WechatMomentInstance in state.moments:
		if existing.text.strip_edges() == cleaned or String(existing.instance_id).ends_with(suffix):
			return true
	if not template.image_ids.is_empty() and not state.moments.is_empty():
		var top_moment: WechatMomentInstance = state.moments[0]
		for img_id: StringName in template.image_ids:
			if top_moment.image_ids.has(img_id):
				return true
		var last_illustrated := _latest_illustrated_moment(state)
		if last_illustrated != null:
			for img_id: StringName in template.image_ids:
				if last_illustrated.image_ids.has(img_id):
					return true
	return false


func _latest_illustrated_moment(state: WechatState) -> WechatMomentInstance:
	for existing: WechatMomentInstance in state.moments:
		if not existing.image_ids.is_empty():
			return existing
	return null


func _recent_message_has_text(state: WechatState, candidate_text: String) -> bool:
	var cleaned := candidate_text.strip_edges()
	var total := state.messages.size()
	var checked := 0
	for i: int in range(total - 1, -1, -1):
		var msg: WechatMessageInstance = state.messages[i]
		if msg.from_player:
			continue
		if msg.text.strip_edges() == cleaned:
			return true
		checked += 1
		if checked >= RECENT_MESSAGE_DEDUP_WINDOW:
			break
	return false


func _prefer_distinct_moment_author(candidates: Array[WechatMomentTemplate], state: WechatState) -> Array[WechatMomentTemplate]:
	if state.moments.is_empty():
		return candidates
	var last_author: StringName = state.moments[0].author_id
	var distinct: Array[WechatMomentTemplate] = []
	for t: WechatMomentTemplate in candidates:
		if not (t.author_ids.size() == 1 and t.author_ids[0] == last_author):
			distinct.append(t)
	return distinct if not distinct.is_empty() else candidates


func _prefer_distinct_message_author(candidates: Array[WechatMessageTemplate], state: WechatState) -> Array[WechatMessageTemplate]:
	if state.messages.is_empty():
		return candidates
	var last_author: StringName = &""
	for i: int in range(state.messages.size() - 1, -1, -1):
		if not state.messages[i].from_player:
			last_author = state.messages[i].author_id
			break
	if last_author.is_empty():
		return candidates
	var distinct: Array[WechatMessageTemplate] = []
	for t: WechatMessageTemplate in candidates:
		if not (t.author_ids.size() == 1 and t.author_ids[0] == last_author):
			distinct.append(t)
	return distinct if not distinct.is_empty() else candidates


func _message_eligible(template: WechatMessageTemplate, state: WechatState, tag: StringName) -> bool:
	return template != null and template.trigger_tags.has(tag) and _has_unlocked_author(template.author_ids, state) and _cooled_down(template.template_id, template.cooldown_events, state) and _mutex_available(template.mutex_key, state)


func _moment_eligible(template: WechatMomentTemplate, state: WechatState, tag: StringName) -> bool:
	return template != null and template.trigger_tags.has(tag) and _has_unlocked_author(template.author_ids, state) and _cooled_down(template.template_id, template.cooldown_events, state) and _mutex_available(template.mutex_key, state)


func _has_unlocked_author(authors: Array[StringName], state: WechatState) -> bool:
	for author_id: StringName in authors:
		if state.unlocked_contact_ids.has(author_id):
			return true
	return false


func _cooled_down(template_id: StringName, cooldown: int, state: WechatState) -> bool:
	return not state.last_template_cursor.has(template_id) or state.cursor - int(state.last_template_cursor[template_id]) > cooldown


func _mutex_available(mutex_key: StringName, state: WechatState) -> bool:
	return mutex_key.is_empty() or int(state.last_mutex_cursor.get(mutex_key, -1)) != state.cursor


func _select_author(authors: Array[StringName], state: WechatState, salt: int) -> StringName:
	var available: Array[StringName] = []
	for author_id: StringName in authors:
		if state.unlocked_contact_ids.has(author_id):
			available.append(author_id)
	if available.is_empty():
		return &""
	available.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = state.seed + state.cursor * 7919 + salt
	return available[rng.randi_range(0, available.size() - 1)]


func _weighted_select(candidates: Array, seed: int, cursor: int, salt: int) -> Resource:
	var total := 0
	for candidate: Resource in candidates:
		total += maxi(int(candidate.get("weight")), 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed + cursor * 7919 + salt
	var roll := rng.randi_range(1, total)
	for candidate: Resource in candidates:
		roll -= maxi(int(candidate.get("weight")), 1)
		if roll <= 0:
			return candidate
	return candidates.back()

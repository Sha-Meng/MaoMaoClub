extends Control
class_name WechatView

## 微信像素视图：
## 1. 清晰图标+中文名称三页签（消息 / 联系人 / 朋友圈），附未读数与新动态微点；
## 2. 会话头部仅展示角色头像、身份与当下店内动作状态，彻底移除重复的内层返回按钮；
## 3. 兼容单击与双击稳定进入聊天（短窗防重入，杜绝二次点击穿透）；
## 4. 空白/全角空格输入拦截并给出明确提示、长消息自适应换行与字数上限反馈、离开自动释放焦点。

signal navigation_changed

const PIXEL_THEME = preload("res://features/phone/presentation/phone_pixel_theme.gd")
const MAX_CHAT_CHARS: int = 180
const MAX_BUBBLE_TEXT_WIDTH: int = 212

const CATEGORY_LABELS: Dictionary = {
	&"daily": "日常",
	&"bar_checkin": "探店",
	&"travel_vlog": "随拍",
	&"reflection": "随想",
	&"work_grumble": "吐槽",
}

const AVATARS: Dictionary[StringName, Texture2D] = {
	&"avatar_manager_cat": preload("res://assets/cat_bar/wechat/avatar_manager_cat.png"),
	&"avatar_worker_cat": preload("res://assets/cat_bar/wechat/avatar_worker_cat.png"),
	&"avatar_regular_mingcai": preload("res://assets/cat_bar/wechat/avatar_regular_mingcai.png"),
	&"avatar_traveler_cat": preload("res://assets/cat_bar/wechat/avatar_traveler_cat.png"),
}

const TEX_STATION_POSTCARD: Texture2D = preload("res://assets/cat_bar/ui/station_postcard.png")
const TEX_HALL_SCENE: Texture2D = preload("res://assets/cat_bar/environment/cat_bar_hall_generated.png")
const TEX_RESEARCH_COUNTER: Texture2D = preload("res://assets/cat_bar/environment/research_counter.png")
const TEX_CLEAR_ICE: Texture2D = preload("res://assets/cat_bar/ingredients/clear_ice_generated.png")
const TEX_CATNIP_JAR: Texture2D = preload("res://assets/cat_bar/ingredients/catnip_generated.png")
const TEX_COUPE_GLASS: Texture2D = preload("res://assets/cat_bar/glassware/coupe_glass_generated.png")
const TEX_SHAKER: Texture2D = preload("res://assets/cat_bar/tools/shaker_generated.png")
const TEX_MOON_GIN: Texture2D = preload("res://assets/cat_bar/ingredients/moon_gin_bottle_generated.png")
const TEX_SUNSET_WHISKEY: Texture2D = preload("res://assets/cat_bar/ingredients/sunset_whiskey_bottle_generated.png")

## 朋友圈实景裁切与吧台器物相片规格（全部复用现有游戏 PNG 场景与物件，彻底停用 SVG 几何占位符）：
const MOMENT_PHOTO_SPECS: Dictionary = {
	&"ui_station_postcard": {
		"base": "station_postcard",
		"region": Rect2(4, 4, 144, 96),
		"props": [],
	},
	&"ingredient_daybreak_white_rum_generated": {
		"base": "station_postcard",
		"region": Rect2(150, 4, 144, 96),
		"props": [],
	},
	&"moment_daily_window": {
		"base": "hall_scene",
		"region": Rect2(174, 14, 132, 88),
		"props": [],
	},
	&"moment_bar_neon": {
		"base": "hall_scene",
		"region": Rect2(96, 24, 90, 60),
		"props": [],
	},
	&"environment_cat_bar_hall_generated": {
		"base": "hall_scene",
		"region": Rect2(6, 180, 126, 84),
		"props": [],
	},
	&"glass_coupe_placeholder": {
		"base": "hall_scene",
		"region": Rect2(342, 180, 126, 84),
		"props": [
			{"tex": "coupe_glass", "rect": Rect2(42, 22, 42, 44)},
		],
	},
	&"environment_research_counter": {
		"base": "research_counter",
		"region": Rect2(300, 226, 348, 232),
		"region_expanded": Rect2(600, 220, 558, 372),
		"props": [],
	},
	&"moment_work_shaker": {
		"base": "research_counter",
		"region": Rect2(36, 356, 330, 220),
		"region_expanded": Rect2(80, 440, 420, 280),
		"props": [
			{"tex": "clear_ice", "rect": Rect2(20, 28, 36, 40)},
			{"tex": "shaker", "rect": Rect2(64, 12, 38, 56)},
		],
	},
	&"moment_bar_glass": {
		"base": "hall_scene",
		"region": Rect2(96, 86, 108, 72),
		"props": [
			{"tex": "catnip_jar", "rect": Rect2(20, 26, 36, 40)},
			{"tex": "coupe_glass", "rect": Rect2(64, 22, 42, 44)},
		],
	},
	&"ingredient_sunset_whiskey_generated": {
		"base": "research_counter",
		"region": Rect2(54, 348, 330, 220),
		"region_expanded": Rect2(110, 430, 420, 280),
		"props": [
			{"tex": "moon_gin", "rect": Rect2(28, 12, 28, 54)},
			{"tex": "sunset_whiskey", "rect": Rect2(64, 14, 28, 54)},
		],
	},
}

enum Tab { MESSAGES, CONTACTS, MOMENTS }

const TAB_TITLES: Array[String] = ["消息", "联系人", "朋友圈"]

var _service: WechatService
var _tab: Tab = Tab.MESSAGES
var _origin_tab: Tab = Tab.MESSAGES
var _selected_contact_id: StringName = &""
var _scroll_positions: Dictionary[int, int] = {}
var _tab_bar: HBoxContainer
var _tab_labels: Array[Label] = []
var _chat_header_panel: PanelContainer
var _chat_header: HBoxContainer
var _composer_panel: VBoxContainer
var _composer_hint_label: Label
var _composer_bar: HBoxContainer
var _send_button: Button
var _scroll: ScrollContainer
var _list: VBoxContainer
var _tabs: Array[Button] = []
var _chat_input: LineEdit
var _has_new_moments: bool = false
var _last_send_frame: int = -1
var _last_send_contact: StringName = &""
var _composer_notice: String = ""
var _drafts: Dictionary[StringName, String] = {}
var _syncing_input: bool = false
var _quick_topic_bar: HBoxContainer
var _quick_topic_buttons: Array[Button] = []
var _quick_topic_prompts: Array[String] = ["", "", ""]
var _quick_topic_cycle_btn: Button
var _quick_topic_offsets: Dictionary[StringName, int] = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	TavernTheme.apply_pixel_theme(self, 12)
	_build_ui()


func bind(service: WechatService) -> void:
	if _service != null and _service.state_changed.is_connected(refresh):
		_service.state_changed.disconnect(refresh)
	_service = service
	_drafts.clear()
	_quick_topic_offsets.clear()
	_selected_contact_id = &""
	_restore_current_draft()
	if _service != null:
		_service.state_changed.connect(refresh)
	refresh()


func set_has_new_moments(value: bool) -> void:
	if _has_new_moments == value:
		return
	_has_new_moments = value
	_update_tab_captions()


func select_tab(tab: Tab) -> void:
	release_input_focus()
	if _scroll != null and _selected_contact_id.is_empty():
		_scroll_positions[_tab] = _scroll.scroll_vertical
	_tab = tab
	_origin_tab = tab
	_selected_contact_id = &""
	_restore_current_draft()
	_composer_notice = ""
	if tab == Tab.MOMENTS:
		_has_new_moments = false
	refresh()
	navigation_changed.emit()


func open_conversation(contact_id: StringName) -> void:
	if _service == null or not _service.state.unlocked_contact_ids.has(contact_id):
		return
	if _selected_contact_id == contact_id:
		_service.mark_conversation_read(contact_id)
		return
	if _selected_contact_id.is_empty():
		if _scroll != null:
			_scroll_positions[_tab] = _scroll.scroll_vertical
		_origin_tab = _tab if _tab != Tab.MOMENTS else Tab.MESSAGES
	else:
		_save_current_draft()
	_tab = Tab.MESSAGES
	_selected_contact_id = contact_id
	_composer_notice = ""
	_restore_current_draft()
	_service.mark_conversation_read(contact_id)
	_render()
	navigation_changed.emit()
	_focus_input_when_visible.call_deferred()
	_scroll_conversation_to_bottom()


func close_conversation() -> void:
	if _selected_contact_id.is_empty():
		return
	release_input_focus()
	_selected_contact_id = &""
	_restore_current_draft()
	_composer_notice = ""
	_tab = _origin_tab
	_render()
	navigation_changed.emit()


func origin_tab_title() -> String:
	return TAB_TITLES[clampi(int(_origin_tab), 0, TAB_TITLES.size() - 1)]


func release_input_focus() -> void:
	_save_current_draft()
	if _chat_input != null and _chat_input.has_focus():
		_chat_input.release_focus()


func get_draft(contact_id: StringName) -> String:
	if contact_id == _selected_contact_id and _chat_input != null:
		var live := _chat_input.text
		return live if not _normalize_text(live).is_empty() else ""
	return str(_drafts.get(contact_id, ""))


func _save_current_draft() -> void:
	if _selected_contact_id.is_empty() or _chat_input == null:
		return
	var raw := _chat_input.text
	if _normalize_text(raw).is_empty():
		_drafts.erase(_selected_contact_id)
	else:
		_drafts[_selected_contact_id] = raw


func _restore_current_draft() -> void:
	if _chat_input == null:
		return
	_syncing_input = true
	var restored: String = str(_drafts.get(_selected_contact_id, "")) if not _selected_contact_id.is_empty() else ""
	_chat_input.text = restored
	_chat_input.caret_column = restored.length()
	_syncing_input = false
	if restored.length() >= MAX_CHAT_CHARS:
		_set_composer_notice("已达单条 %d 字上限，可先发出再接着聊" % MAX_CHAT_CHARS, PIXEL_THEME.GOLD)
	elif restored.length() >= MAX_CHAT_CHARS - 36:
		_set_composer_notice("字数 %d / %d" % [restored.length(), MAX_CHAT_CHARS], PIXEL_THEME.MUTED)
	elif _composer_notice.begins_with("字数 ") or _composer_notice.begins_with("已达单条"):
		_set_composer_notice("", PIXEL_THEME.MUTED)


func activate_contact_double_click_for_test(contact_id: StringName) -> void:
	open_conversation(contact_id)


func submit_chat_text(raw_text: String) -> bool:
	if _service == null or _selected_contact_id.is_empty():
		return false
	var cleaned := _normalize_text(raw_text)
	var cur_frame := Engine.get_process_frames()
	if cleaned.is_empty():
		# 同一帧内重复提交（例如回车与按钮同时触发）时已正常发出并清空输入框，静默忽略第二击
		if _last_send_contact == _selected_contact_id and cur_frame == _last_send_frame:
			return false
		_drafts.erase(_selected_contact_id)
		_set_composer_notice("不能发送空白消息，请先输入想聊的话", PIXEL_THEME.DANGER)
		if _chat_input != null:
			_syncing_input = true
			_chat_input.text = ""
			_syncing_input = false
			if is_visible_in_tree():
				_chat_input.grab_focus()
		return false

	if cleaned.length() > MAX_CHAT_CHARS:
		cleaned = cleaned.substr(0, MAX_CHAT_CHARS)

	# 先移除当前联系人草稿，再发出消息（确保 state_changed 触发重绘前草稿已清除）
	_drafts.erase(_selected_contact_id)
	if _chat_input != null:
		_syncing_input = true
		_chat_input.text = ""
		_syncing_input = false
	var sent := _service.send_player_message(_selected_contact_id, cleaned) != null
	if sent:
		_last_send_frame = cur_frame
		_last_send_contact = _selected_contact_id
		_set_composer_notice("", PIXEL_THEME.MUTED)
		if _chat_input != null and is_visible_in_tree():
			_chat_input.grab_focus()
		_scroll_conversation_to_bottom()
	else:
		_set_composer_notice(_service.last_diagnostic, PIXEL_THEME.DANGER)
	return sent


func get_composer_notice() -> String:
	return _composer_notice


func get_chat_input() -> LineEdit:
	return _chat_input


func selected_contact_id() -> StringName:
	return _selected_contact_id


func current_tab() -> Tab:
	return _tab


func visible_entry_count() -> int:
	return _list.get_child_count() if _list != null else 0


func refresh() -> void:
	if not is_node_ready() or _list == null:
		return
	_render()


func _normalize_text(raw: String) -> String:
	var s := raw.replace("\u3000", " ").replace("\r", " ").replace("\n", " ").replace("\t", " ")
	return s.strip_edges()


func _focus_input_when_visible() -> void:
	if _chat_input != null and not _selected_contact_id.is_empty() and is_visible_in_tree():
		_chat_input.grab_focus()


func _build_ui() -> void:
	var background := PanelContainer.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(PIXEL_THEME.PANEL, PIXEL_THEME.WOOD, 1))
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 6.0
	root.offset_top = 6.0
	root.offset_right = -6.0
	root.offset_bottom = -6.0
	root.add_theme_constant_override("separation", 6)
	add_child(root)

	# 三枚「像素图标 + 中文标题 + 状态数」页签（零猜测）
	_tab_bar = HBoxContainer.new()
	_tab_bar.name = "WechatTabBar"
	_tab_bar.add_theme_constant_override("separation", 5)
	root.add_child(_tab_bar)
	var tab_icons: Array[PixelIcons.Id] = [PixelIcons.Id.WECHAT, PixelIcons.Id.CONTACTS, PixelIcons.Id.MOMENTS]
	var tab_names: Array[String] = ["Tab_Messages", "Tab_Contacts", "Tab_Moments"]
	for index: int in range(tab_icons.size()):
		var button := Button.new()
		button.name = tab_names[index]
		button.text = ""
		button.custom_minimum_size = Vector2(0, 34)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		PIXEL_THEME.style_tab(button, false)
		var row := HBoxContainer.new()
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 4)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(PixelIcons.rect(tab_icons[index], 16))
		var lbl := _pixel_label(TAB_TITLES[index], PIXEL_THEME.CREAM)
		row.add_child(lbl)
		button.add_child(row)
		button.pressed.connect(select_tab.bind(index as Tab))
		_tab_bar.add_child(button)
		_tabs.append(button)
		_tab_labels.append(lbl)

	# 会话角色状态栏（不含任何重复返回键！）
	_chat_header_panel = PanelContainer.new()
	_chat_header_panel.name = "ChatContactBanner"
	_chat_header_panel.visible = false
	_chat_header_panel.add_theme_stylebox_override("panel", PIXEL_THEME.panel(PIXEL_THEME.INK, PIXEL_THEME.COPPER, 1))
	_chat_header = HBoxContainer.new()
	_chat_header.add_theme_constant_override("separation", 8)
	_chat_header_panel.add_child(_chat_header)
	root.add_child(_chat_header_panel)

	_scroll = ScrollContainer.new()
	TavernTheme.style_scroll(_scroll)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(_scroll)

	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	_scroll.add_child(_list)

	_composer_panel = VBoxContainer.new()
	_composer_panel.name = "ComposerPanel"
	_composer_panel.visible = false
	_composer_panel.add_theme_constant_override("separation", 3)

	_quick_topic_bar = HBoxContainer.new()
	_quick_topic_bar.name = "QuickTopicBar"
	_quick_topic_bar.add_theme_constant_override("separation", 4)
	_quick_topic_buttons.clear()
	for chip_idx: int in range(3):
		var chip_btn := Button.new()
		chip_btn.name = "QuickTopic_%d" % chip_idx
		chip_btn.text = ""
		chip_btn.clip_text = true
		chip_btn.custom_minimum_size = Vector2(0, 24)
		chip_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_quick_chip(chip_btn, PIXEL_THEME.WOOD)
		chip_btn.pressed.connect(_on_quick_topic_pressed.bind(chip_idx))
		_quick_topic_bar.add_child(chip_btn)
		_quick_topic_buttons.append(chip_btn)
	_quick_topic_cycle_btn = Button.new()
	_quick_topic_cycle_btn.name = "QuickTopicCycle"
	_quick_topic_cycle_btn.text = "换词"
	_quick_topic_cycle_btn.tooltip_text = "换一批快捷话题"
	_quick_topic_cycle_btn.custom_minimum_size = Vector2(40, 24)
	_style_quick_chip(_quick_topic_cycle_btn, PIXEL_THEME.COPPER)
	_quick_topic_cycle_btn.pressed.connect(cycle_quick_topics)
	_quick_topic_bar.add_child(_quick_topic_cycle_btn)
	_composer_panel.add_child(_quick_topic_bar)

	_composer_hint_label = _pixel_label("", PIXEL_THEME.MUTED)
	_composer_hint_label.visible = false
	_composer_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_composer_panel.add_child(_composer_hint_label)

	_composer_bar = HBoxContainer.new()
	_composer_bar.custom_minimum_size = Vector2(0, 36)
	_composer_bar.add_theme_constant_override("separation", 5)
	_chat_input = LineEdit.new()
	_chat_input.name = "ChatInput"
	_chat_input.placeholder_text = "聊点招牌、新酒或店里日常…"
	_chat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chat_input.max_length = MAX_CHAT_CHARS
	PIXEL_THEME.style_line_edit(_chat_input)
	_chat_input.text_changed.connect(_on_input_text_changed)
	_chat_input.text_submitted.connect(func(text: String) -> void: submit_chat_text(text))
	_composer_bar.add_child(_chat_input)

	_send_button = Button.new()
	_send_button.name = "SendButton"
	_send_button.text = ""
	_send_button.custom_minimum_size = Vector2(62, 34)
	PIXEL_THEME.style_button(_send_button, PIXEL_THEME.WECHAT_GREEN)
	var s_row := HBoxContainer.new()
	s_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s_row.alignment = BoxContainer.ALIGNMENT_CENTER
	s_row.add_theme_constant_override("separation", 3)
	s_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s_row.add_child(PixelIcons.rect(PixelIcons.Id.SEND, 14))
	s_row.add_child(_pixel_label("发送", PIXEL_THEME.CREAM))
	_send_button.add_child(s_row)
	_send_button.pressed.connect(func() -> void: submit_chat_text(_chat_input.text if _chat_input != null else ""))
	_composer_bar.add_child(_send_button)

	_composer_panel.add_child(_composer_bar)
	root.add_child(_composer_panel)
	_render()


func _on_input_text_changed(new_text: String) -> void:
	if _syncing_input:
		return
	var normalized := _normalize_text(new_text)
	if not _selected_contact_id.is_empty():
		if normalized.is_empty():
			_drafts.erase(_selected_contact_id)
		else:
			_drafts[_selected_contact_id] = new_text
	if not normalized.is_empty() and _composer_notice.begins_with("不能发送空白"):
		_composer_notice = ""
	if new_text.length() >= MAX_CHAT_CHARS:
		_set_composer_notice("已达单条 %d 字上限，可先发出再接着聊" % MAX_CHAT_CHARS, PIXEL_THEME.GOLD)
	elif new_text.length() >= MAX_CHAT_CHARS - 36:
		_set_composer_notice("字数 %d / %d" % [new_text.length(), MAX_CHAT_CHARS], PIXEL_THEME.MUTED)
	elif _composer_notice.begins_with("字数 ") or _composer_notice.begins_with("已达单条"):
		_set_composer_notice("", PIXEL_THEME.MUTED)
	else:
		_refresh_composer_hint()


func _set_composer_notice(text: String, color: Color) -> void:
	_composer_notice = text
	if _composer_hint_label != null:
		_composer_hint_label.text = text
		_composer_hint_label.visible = not text.is_empty()
		_composer_hint_label.add_theme_color_override("font_color", color)


func _refresh_composer_hint() -> void:
	if _composer_hint_label != null:
		_composer_hint_label.text = _composer_notice
		_composer_hint_label.visible = not _composer_notice.is_empty()


func _update_tab_captions() -> void:
	if _tab_labels.size() < 3:
		return
	var unread := _service.state.unread_total() if _service != null else 0
	_tab_labels[0].text = ("消息(%d)" % unread) if unread > 0 else "消息"
	_tab_labels[1].text = "联系人"
	_tab_labels[2].text = "朋友圈·新" if _has_new_moments else "朋友圈"
	for index: int in range(_tabs.size()):
		var active := _selected_contact_id.is_empty() and index == _tab
		_tab_labels[index].add_theme_color_override("font_color", PIXEL_THEME.INK if active else (PIXEL_THEME.GOLD if (index == 0 and unread > 0) or (index == 2 and _has_new_moments) else PIXEL_THEME.CREAM))


func _render() -> void:
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var in_chat := not _selected_contact_id.is_empty()
	if _tab_bar != null:
		_tab_bar.visible = not in_chat
	if _chat_header_panel != null:
		_chat_header_panel.visible = in_chat
	if _composer_panel != null:
		_composer_panel.visible = in_chat
	for index: int in range(_tabs.size()):
		var active := not in_chat and index == _tab
		_tabs[index].disabled = active
		PIXEL_THEME.style_tab(_tabs[index], active)
	_update_tab_captions()
	_refresh_composer_hint()
	if in_chat:
		_refresh_quick_topics()
	if _service == null:
		_add_empty_state(PixelIcons.Id.WECHAT, "通讯服务尚未连接")
		return
	if in_chat:
		_render_conversation()
	else:
		match _tab:
			Tab.MESSAGES:
				_render_messages()
			Tab.CONTACTS:
				_render_contacts()
			Tab.MOMENTS:
				_render_moments()
		_scroll.scroll_vertical = int(_scroll_positions.get(_tab, 0))


func _render_messages() -> void:
	var summaries := _service.conversation_summaries()
	var summary_ids: Dictionary[StringName, bool] = {}
	for existing: Dictionary in summaries:
		summary_ids[existing["contact_id"]] = true
	for unlocked: WechatContactDefinition in _service.unlocked_contacts():
		if _drafts.has(unlocked.contact_id) and not summary_ids.has(unlocked.contact_id):
			summaries.push_front({
				"contact_id": unlocked.contact_id,
				"latest_text": "",
				"latest_sequence": 100000000,
				"unread": 0,
			})
	if summaries.is_empty():
		_add_empty_state(PixelIcons.Id.WECHAT, "暂无聊天记录 · 去「联系人」找店员或熟客打声招呼吧")
		return
	var total_unread := _service.state.unread_total()
	if total_unread > 0:
		var action_bar := HBoxContainer.new()
		action_bar.name = "UnreadActionBar"
		action_bar.add_theme_constant_override("separation", 6)
		var unread_summary_lbl := _pixel_label("未读消息 %d 条" % total_unread, PIXEL_THEME.GOLD)
		unread_summary_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		action_bar.add_child(unread_summary_lbl)
		var mark_all_btn := Button.new()
		mark_all_btn.name = "MarkAllReadButton"
		mark_all_btn.text = "全部已读"
		mark_all_btn.tooltip_text = "将所有联系人的未读消息一键标记为已读"
		mark_all_btn.custom_minimum_size = Vector2(72, 24)
		_style_quick_chip(mark_all_btn, PIXEL_THEME.WECHAT_GREEN)
		mark_all_btn.pressed.connect(_on_mark_all_read_pressed)
		action_bar.add_child(mark_all_btn)
		_list.add_child(action_bar)
	for summary: Dictionary in summaries:
		var contact := _service.get_contact(summary["contact_id"])
		if contact == null:
			continue
		var card := Button.new()
		card.name = "Conv_%s" % contact.contact_id
		card.text = ""
		card.custom_minimum_size = Vector2(0, 58)
		PIXEL_THEME.style_button(card, PIXEL_THEME.WECHAT_GREEN if int(summary["unread"]) > 0 else PIXEL_THEME.WOOD)
		card.pressed.connect(open_conversation.bind(contact.contact_id))

		var row := HBoxContainer.new()
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 8.0
		row.offset_right = -8.0
		row.offset_top = 5.0
		row.offset_bottom = -5.0
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(row)

		var avatar := _picture(contact.avatar_id, Vector2(32, 32))
		if avatar != null:
			row.add_child(avatar)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 3)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(col)

		var top_line := HBoxContainer.new()
		top_line.add_theme_constant_override("separation", 6)
		top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(top_line)
		var name_lbl := _pixel_label("%s · %s" % [contact.display_name, contact.relationship_label], PIXEL_THEME.GOLD)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_line.add_child(name_lbl)

		var unread := int(summary["unread"])
		if unread > 0:
			var badge := _pixel_label("未读 %d" % unread, Color("ff757c"))
			top_line.add_child(badge)

		var has_draft := _drafts.has(contact.contact_id)
		var preview_text := ("[草稿] " + _normalize_text(str(_drafts[contact.contact_id]))) if has_draft else str(summary["latest_text"])
		var preview := _pixel_label(preview_text, PIXEL_THEME.GOLD if has_draft else PIXEL_THEME.CREAM)
		preview.clip_text = true
		preview.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		col.add_child(preview)
		_list.add_child(card)


func _render_conversation() -> void:
	for child: Node in _chat_header.get_children():
		_chat_header.remove_child(child)
		child.queue_free()
	var contact := _service.get_contact(_selected_contact_id)
	if contact != null:
		var av := _picture(contact.avatar_id, Vector2(28, 28))
		if av != null:
			_chat_header.add_child(av)
		var info_col := VBoxContainer.new()
		info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_col.add_theme_constant_override("separation", 2)
		info_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var title_row := HBoxContainer.new()
		title_row.add_theme_constant_override("separation", 6)
		title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_row.add_child(_pixel_label(contact.display_name, PIXEL_THEME.GOLD))
		title_row.add_child(_pixel_label("[" + contact.relationship_label + "]", PIXEL_THEME.WECHAT_GREEN))
		info_col.add_child(title_row)
		var status_str := contact.status_line if not contact.status_line.strip_edges().is_empty() else contact.profile_summary
		var status_lbl := _pixel_label(status_str, PIXEL_THEME.MUTED)
		status_lbl.clip_text = true
		status_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		info_col.add_child(status_lbl)
		_chat_header.add_child(info_col)

	var count := 0
	var font := TavernTheme.pixel_font()
	for message: WechatMessageInstance in _service.state.messages:
		if message.author_id != _selected_contact_id:
			continue
		var wrap := HBoxContainer.new()
		wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wrap.add_theme_constant_override("separation", 6)
		wrap.alignment = BoxContainer.ALIGNMENT_END if message.from_player else BoxContainer.ALIGNMENT_BEGIN
		if not message.from_player and contact != null:
			var mini_av := _picture(contact.avatar_id, Vector2(22, 22))
			if mini_av != null:
				mini_av.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
				wrap.add_child(mini_av)
		var bubble := PanelContainer.new()
		bubble.size_flags_horizontal = Control.SIZE_SHRINK_END if message.from_player else Control.SIZE_SHRINK_BEGIN
		bubble.add_theme_stylebox_override(
			"panel",
			PIXEL_THEME.panel(Color("214840"), PIXEL_THEME.WECHAT_GREEN, 1)
			if message.from_player
			else PIXEL_THEME.panel(PIXEL_THEME.PANEL_RAISED, PIXEL_THEME.WOOD, 1)
		)
		var measured_w := ceili(font.get_string_size(message.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x)
		var label := _pixel_label(message.text, PIXEL_THEME.CREAM)
		if measured_w > MAX_BUBBLE_TEXT_WIDTH or message.text.contains("\n"):
			label.custom_minimum_size.x = MAX_BUBBLE_TEXT_WIDTH
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		else:
			label.autowrap_mode = TextServer.AUTOWRAP_OFF
		bubble.add_child(label)
		wrap.add_child(bubble)
		_list.add_child(wrap)
		count += 1
	if count == 0:
		var who := contact.display_name if contact != null else "对方"
		_add_empty_state(PixelIcons.Id.WECHAT, "还没有和%s聊过，随便聊聊招牌、新酒或吧台近况吧" % who)


func _render_contacts() -> void:
	var contacts := _service.unlocked_contacts()
	if contacts.is_empty():
		_add_empty_state(PixelIcons.Id.CONTACTS, "暂无已解锁联系人")
		return
	for contact: WechatContactDefinition in contacts:
		var button := Button.new()
		button.name = "Contact_%s" % contact.contact_id
		button.text = ""
		button.custom_minimum_size = Vector2(0, 62)
		PIXEL_THEME.style_button(button, PIXEL_THEME.WOOD)
		button.pressed.connect(open_conversation.bind(contact.contact_id))
		button.gui_input.connect(_on_contact_gui_input.bind(contact.contact_id))

		var row := HBoxContainer.new()
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 8.0
		row.offset_right = -10.0
		row.offset_top = 4.0
		row.offset_bottom = -4.0
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(row)

		var avatar := _picture(contact.avatar_id, Vector2(32, 32))
		if avatar != null:
			row.add_child(avatar)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		info.add_theme_constant_override("separation", 2)
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(info)

		var title_line := HBoxContainer.new()
		title_line.add_theme_constant_override("separation", 6)
		title_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_line.add_child(_pixel_label(contact.display_name, PIXEL_THEME.GOLD))
		title_line.add_child(_pixel_label("· " + contact.relationship_label, PIXEL_THEME.WECHAT_GREEN))
		info.add_child(title_line)

		var bio_str := contact.status_line if not contact.status_line.strip_edges().is_empty() else contact.profile_summary
		var bio_lbl := _pixel_label(bio_str, PIXEL_THEME.MUTED)
		bio_lbl.clip_text = true
		bio_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		info.add_child(bio_lbl)

		var action_lbl := _pixel_label("发消息 ▸", PIXEL_THEME.CREAM)
		row.add_child(action_lbl)
		_list.add_child(button)


func _render_moments() -> void:
	if _service.state.moments.is_empty():
		_add_empty_state(PixelIcons.Id.MOMENTS, "朋友圈还没有动态")
		return
	for moment: WechatMomentInstance in _service.state.moments:
		var contact := _service.get_contact(moment.author_id)
		if contact == null:
			continue
		var card_panel := PanelContainer.new()
		card_panel.add_theme_stylebox_override("panel", PIXEL_THEME.panel(PIXEL_THEME.PANEL_RAISED, PIXEL_THEME.WOOD, 1))
		var card := VBoxContainer.new()
		card.add_theme_constant_override("separation", 5)
		card_panel.add_child(card)

		var byline := HBoxContainer.new()
		byline.add_theme_constant_override("separation", 6)
		card.add_child(byline)
		var avatar := _picture(contact.avatar_id, Vector2(26, 26))
		if avatar != null:
			byline.add_child(avatar)
		var name_lbl := _pixel_label(contact.display_name, PIXEL_THEME.GOLD)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		byline.add_child(name_lbl)

		var cat_label_str := str(CATEGORY_LABELS.get(moment.category, "店内日常"))
		byline.add_child(_pixel_label("[" + cat_label_str + "]", PIXEL_THEME.WECHAT_GREEN))
		byline.add_child(_pixel_label(moment.time_label, PIXEL_THEME.MUTED))

		var text_label := _pixel_label(moment.text, PIXEL_THEME.CREAM)
		text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(text_label)

		if not moment.image_ids.is_empty():
			var valid_ids: Array[StringName] = []
			for candidate_id: StringName in moment.image_ids.slice(0, 3):
				if has_moment_photo(candidate_id) and not valid_ids.has(candidate_id):
					valid_ids.append(candidate_id)
			if not valid_ids.is_empty():
				var photo_size := Vector2(126, 84) if valid_ids.size() == 1 else Vector2(90, 60)
				var images := HBoxContainer.new()
				images.name = "MomentImages"
				images.add_theme_constant_override("separation", 6)
				images.mouse_filter = Control.MOUSE_FILTER_IGNORE
				for image_id: StringName in valid_ids:
					var photo := _moment_photo(image_id, photo_size)
					if photo != null:
						images.add_child(photo)
				if images.get_child_count() > 0:
					card.add_child(images)
				else:
					images.free()

		var like_bar := HBoxContainer.new()
		like_bar.add_theme_constant_override("separation", 6)
		var like_note_text := ("♥ 我与" + _moment_like_reply(moment.author_id)) if moment.liked else ""
		var like_note := _pixel_label(like_note_text, TavernTheme.CORAL if moment.liked else PIXEL_THEME.MUTED)
		like_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		like_note.clip_text = true
		like_note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		like_bar.add_child(like_note)

		var like_btn := Button.new()
		like_btn.name = "MomentLike_%s" % moment.instance_id
		like_btn.text = "♥ 已赞" if moment.liked else "♡ 点赞"
		like_btn.custom_minimum_size = Vector2(64, 22)
		like_btn.focus_mode = Control.FOCUS_NONE
		PIXEL_THEME.style_button(like_btn, TavernTheme.CORAL if moment.liked else PIXEL_THEME.WOOD)
		like_btn.pressed.connect(_on_moment_like_pressed.bind(moment.instance_id))
		like_bar.add_child(like_btn)
		card.add_child(like_bar)

		_list.add_child(card_panel)


func _moment_like_reply(author_id: StringName) -> String:
	match author_id:
		&"manager_cat":
			return "店长猫回敬了一枚猫爪印"
		&"worker_cat":
			return "打工猫开心地晃了晃耳朵"
		&"regular_mingcai":
			return "常客明财举杯致意"
		&"traveler_cat":
			return "旅行猫阿岚寄来晚风问候"
	return "街坊好友觉得很赞"


func _on_moment_like_pressed(instance_id: StringName) -> void:
	if _service == null:
		return
	var saved_scroll := _scroll.scroll_vertical if _scroll != null else 0
	_service.toggle_moment_like(instance_id)
	if _scroll != null:
		_scroll.scroll_vertical = saved_scroll
		_restore_moment_scroll.call_deferred(saved_scroll)


func _restore_moment_scroll(val: int) -> void:
	if _scroll != null and is_inside_tree() and _tab == Tab.MOMENTS and _selected_contact_id.is_empty():
		_scroll.scroll_vertical = maxi(0, val)


func _pixel_label(text: String, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", TavernTheme.pixel_font())
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", color)
	return lbl


func _add_empty_state(icon_id: PixelIcons.Id, hint: String) -> void:
	var holder := VBoxContainer.new()
	holder.custom_minimum_size = Vector2(0, 110)
	holder.alignment = BoxContainer.ALIGNMENT_CENTER
	holder.add_theme_constant_override("separation", 8)
	var center := CenterContainer.new()
	center.add_child(PixelIcons.rect(icon_id, 26, Color(1, 1, 1, 0.42)))
	holder.add_child(center)
	var lbl := _pixel_label(hint, PIXEL_THEME.MUTED)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	holder.add_child(lbl)
	_list.add_child(holder)


func _picture(id: StringName, dimensions: Vector2) -> TextureRect:
	var art := _illustration(id)
	if art == null:
		return null
	var picture := TextureRect.new()
	picture.texture = art
	picture.custom_minimum_size = dimensions
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture


func _illustration(id: StringName) -> Texture2D:
	return AVATARS.get(id) as Texture2D


static func has_moment_photo(id: StringName) -> bool:
	return MOMENT_PHOTO_SPECS.has(id)


static func resolve_moment_base_texture_for_id(id: StringName) -> Texture2D:
	if not MOMENT_PHOTO_SPECS.has(id):
		return null
	var spec: Dictionary = MOMENT_PHOTO_SPECS[id]
	return _resolve_moment_base_texture(str(spec.get("base", "")))


static func resolve_moment_raw_region(id: StringName, tex_size: Vector2) -> Rect2:
	if not MOMENT_PHOTO_SPECS.has(id):
		return Rect2()
	var spec: Dictionary = MOMENT_PHOTO_SPECS[id]
	var raw_region: Rect2 = spec.get("region", Rect2(Vector2.ZERO, tex_size)) as Rect2
	if spec.has("region_expanded") and tex_size.x >= 1000.0 and tex_size.y >= 1000.0:
		raw_region = spec["region_expanded"] as Rect2
	return raw_region


static func resolve_moment_region(id: StringName, tex_size: Vector2) -> Rect2:
	return _clamp_region_to_texture(resolve_moment_raw_region(id, tex_size), tex_size)


static func _clamp_region_to_texture(region: Rect2, tex_size: Vector2) -> Rect2:
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return Rect2()
	var w := minf(maxf(region.size.x, 1.0), tex_size.x)
	var h := minf(maxf(region.size.y, 1.0), tex_size.y)
	var x := clampf(region.position.x, 0.0, tex_size.x - w)
	var y := clampf(region.position.y, 0.0, tex_size.y - h)
	return Rect2(x, y, w, h)


static func _resolve_moment_base_texture(key: String) -> Texture2D:
	match key:
		"station_postcard":
			return TEX_STATION_POSTCARD
		"hall_scene":
			return TEX_HALL_SCENE
		"research_counter":
			return TEX_RESEARCH_COUNTER
		_:
			return null


static func _resolve_moment_prop_texture(key: String) -> Texture2D:
	match key:
		"clear_ice":
			return TEX_CLEAR_ICE
		"catnip_jar":
			return TEX_CATNIP_JAR
		"coupe_glass":
			return TEX_COUPE_GLASS
		"shaker":
			return TEX_SHAKER
		"moon_gin":
			return TEX_MOON_GIN
		"sunset_whiskey":
			return TEX_SUNSET_WHISKEY
		_:
			return null


func _moment_photo(id: StringName, dimensions: Vector2) -> Control:
	if not MOMENT_PHOTO_SPECS.has(id):
		return null
	var spec: Dictionary = MOMENT_PHOTO_SPECS[id]
	var base_tex := _resolve_moment_base_texture(str(spec.get("base", "")))
	if base_tex == null:
		return null

	var tex_size := base_tex.get_size()
	var crop_region := resolve_moment_region(id, tex_size)

	var frame := PanelContainer.new()
	frame.name = "Photo_%s" % String(id)
	frame.set_meta("moment_image_id", id)
	frame.set_meta("base_resource_path", base_tex.resource_path)
	frame.set_meta("crop_region", crop_region)
	frame.set_meta("texture_size", tex_size)
	frame.custom_minimum_size = dimensions
	frame.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = PIXEL_THEME.INK
	frame_style.border_color = PIXEL_THEME.COPPER
	frame_style.set_border_width_all(1)
	frame_style.set_content_margin_all(1)
	frame_style.anti_aliasing = false
	frame.add_theme_stylebox_override("panel", frame_style)

	var inner_size := Vector2(maxf(dimensions.x - 2.0, 16.0), maxf(dimensions.y - 2.0, 16.0))
	var canvas := Control.new()
	canvas.custom_minimum_size = inner_size
	canvas.clip_contents = true
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(canvas)

	var atlas := AtlasTexture.new()
	atlas.atlas = base_tex
	atlas.region = crop_region
	atlas.filter_clip = true

	var backdrop := TextureRect.new()
	backdrop.name = "SceneCrop"
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.texture = atlas
	backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(backdrop)

	var props: Array = spec.get("props", [])
	if not props.is_empty():
		var scale_x := inner_size.x / 124.0
		var scale_y := inner_size.y / 82.0
		var vignette := ColorRect.new()
		vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		vignette.color = Color(0.07, 0.06, 0.14, 0.22)
		vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
		canvas.add_child(vignette)
		for prop_dict: Dictionary in props:
			var prop_tex := _resolve_moment_prop_texture(str(prop_dict.get("tex", "")))
			if prop_tex == null:
				continue
			var r: Rect2 = prop_dict.get("rect", Rect2(16, 16, 32, 32))
			var scaled_rect := Rect2(
				roundf(r.position.x * scale_x),
				roundf(r.position.y * scale_y),
				roundf(r.size.x * scale_x),
				roundf(r.size.y * scale_y)
			)
			var shadow := ColorRect.new()
			shadow.position = Vector2(scaled_rect.position.x + 3.0, scaled_rect.end.y - 3.0)
			shadow.size = Vector2(maxf(scaled_rect.size.x - 6.0, 6.0), 4.0)
			shadow.color = Color(0.05, 0.03, 0.10, 0.48)
			shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			canvas.add_child(shadow)

			var prop_rect := TextureRect.new()
			prop_rect.texture = prop_tex
			prop_rect.position = scaled_rect.position
			prop_rect.size = scaled_rect.size
			prop_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			prop_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			prop_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			prop_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			canvas.add_child(prop_rect)

	return frame


func _on_mark_all_read_pressed() -> void:
	if _service == null:
		return
	_service.mark_all_read()


func _on_contact_gui_input(event: InputEvent, contact_id: StringName) -> void:
	var mouse_button := event as InputEventMouseButton
	if mouse_button == null or mouse_button.button_index != MOUSE_BUTTON_LEFT:
		return
	if mouse_button.pressed and mouse_button.double_click:
		open_conversation(contact_id)
		accept_event()


func _scroll_conversation_to_bottom() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if _scroll != null and is_instance_valid(_scroll):
		_scroll.scroll_vertical = roundi(_scroll.get_v_scroll_bar().max_value)


func _style_quick_chip(button: Button, accent: Color) -> void:
	PIXEL_THEME.style_button(button, accent)
	for state_key: String in ["normal", "hover", "pressed", "disabled"]:
		var existing := button.get_theme_stylebox(state_key)
		if existing != null:
			var sb := existing.duplicate() as StyleBox
			sb.content_margin_left = 4.0
			sb.content_margin_right = 4.0
			sb.content_margin_top = 2.0
			sb.content_margin_bottom = 2.0
			button.add_theme_stylebox_override(state_key, sb)


func _refresh_quick_topics() -> void:
	if _quick_topic_bar == null:
		return
	if _service == null or _selected_contact_id.is_empty():
		_quick_topic_bar.visible = false
		return
	var contact := _service.get_contact(_selected_contact_id)
	if contact == null:
		_quick_topic_bar.visible = false
		return
	var topics := contact.resolved_quick_topics()
	if topics.is_empty():
		_quick_topic_bar.visible = false
		return
	_quick_topic_bar.visible = true
	var offset: int = posmod(int(_quick_topic_offsets.get(_selected_contact_id, 0)), topics.size())
	var slot_count := mini(_quick_topic_buttons.size(), topics.size())
	for idx: int in range(_quick_topic_buttons.size()):
		var btn := _quick_topic_buttons[idx]
		if idx < slot_count:
			var item: Dictionary = topics[(offset + idx) % topics.size()]
			var lbl := str(item.get("label", "")).strip_edges()
			var prm := str(item.get("prompt", "")).strip_edges()
			btn.visible = true
			btn.disabled = false
			btn.text = lbl
			btn.tooltip_text = prm
			_quick_topic_prompts[idx] = prm
		else:
			btn.visible = false
			btn.disabled = true
			btn.text = ""
			btn.tooltip_text = ""
			_quick_topic_prompts[idx] = ""
	if _quick_topic_cycle_btn != null:
		_quick_topic_cycle_btn.visible = topics.size() > 3


func cycle_quick_topics() -> void:
	if _service == null or _selected_contact_id.is_empty():
		return
	var contact := _service.get_contact(_selected_contact_id)
	if contact == null:
		return
	var topics := contact.resolved_quick_topics()
	if topics.size() <= 1:
		return
	var step := 3 if topics.size() > 3 else 1
	var cur := int(_quick_topic_offsets.get(_selected_contact_id, 0))
	_quick_topic_offsets[_selected_contact_id] = posmod(cur + step, topics.size())
	_refresh_quick_topics()


func _on_quick_topic_pressed(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= _quick_topic_prompts.size():
		return
	var prompt := _quick_topic_prompts[slot_idx].strip_edges()
	if prompt.is_empty() or _selected_contact_id.is_empty():
		return
	var target_cid := _selected_contact_id
	var preserved_draft := _chat_input.text if (_chat_input != null and not _normalize_text(_chat_input.text).is_empty()) else ""
	var cur := int(_quick_topic_offsets.get(target_cid, 0))
	_quick_topic_offsets[target_cid] = cur + 1
	if submit_chat_text(prompt) and not preserved_draft.is_empty() and _selected_contact_id == target_cid and _chat_input != null:
		_drafts[target_cid] = preserved_draft
		_syncing_input = true
		_chat_input.text = preserved_draft
		_chat_input.caret_column = preserved_draft.length()
		_syncing_input = false
	_refresh_quick_topics()


func visible_quick_topic_labels() -> PackedStringArray:
	var out := PackedStringArray()
	for btn: Button in _quick_topic_buttons:
		if btn != null and btn.visible and not btn.text.is_empty():
			out.append(btn.text)
	return out

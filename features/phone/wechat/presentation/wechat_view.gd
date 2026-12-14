extends Control
class_name WechatView

## 微信像素视图：三枚纯像素图标页签（消息 / 联系人 / 朋友圈）、zpix 12px 像素字体气泡、单击或双击直达聊天。
const PIXEL_THEME = preload("res://features/phone/presentation/phone_pixel_theme.gd")

const ILLUSTRATIONS: Dictionary[StringName, Texture2D] = {
	&"avatar_manager_cat": preload("res://assets/cat_bar/wechat/avatar_manager_cat.svg"),
	&"avatar_worker_cat": preload("res://assets/cat_bar/wechat/avatar_worker_cat.svg"),
	&"avatar_regular_mingcai": preload("res://assets/cat_bar/wechat/avatar_regular_mingcai.svg"),
	&"avatar_traveler_cat": preload("res://assets/cat_bar/wechat/avatar_traveler_cat.svg"),
	&"moment_bar_glass": preload("res://assets/cat_bar/wechat/moment_bar_glass.svg"),
	&"moment_bar_neon": preload("res://assets/cat_bar/wechat/moment_bar_neon.svg"),
	&"moment_daily_window": preload("res://assets/cat_bar/wechat/moment_daily_window.svg"),
	&"moment_travel_sea": preload("res://assets/cat_bar/wechat/moment_travel_sea.svg"),
	&"moment_travel_sunset": preload("res://assets/cat_bar/wechat/moment_travel_sunset.svg"),
	&"moment_travel_train": preload("res://assets/cat_bar/wechat/moment_travel_train.svg"),
	&"moment_work_shaker": preload("res://assets/cat_bar/wechat/moment_work_shaker.svg"),
}

enum Tab { MESSAGES, CONTACTS, MOMENTS }

var _service: WechatService
var _tab: Tab = Tab.MESSAGES
var _selected_contact_id: StringName = &""
var _scroll_positions: Dictionary[int, int] = {}
var _tab_bar: HBoxContainer
var _chat_header: HBoxContainer
var _composer_bar: HBoxContainer
var _scroll: ScrollContainer
var _list: VBoxContainer
var _tabs: Array[Button] = []
var _chat_input: LineEdit


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	TavernTheme.apply_pixel_theme(self, 12)
	_build_ui()


func bind(service: WechatService) -> void:
	if _service != null and _service.state_changed.is_connected(refresh):
		_service.state_changed.disconnect(refresh)
	_service = service
	if _service != null:
		_service.state_changed.connect(refresh)
	refresh()


func select_tab(tab: Tab) -> void:
	if _scroll != null and _selected_contact_id.is_empty():
		_scroll_positions[_tab] = _scroll.scroll_vertical
	_tab = tab
	_selected_contact_id = &""
	refresh()


func open_conversation(contact_id: StringName) -> void:
	if _service == null or not _service.state.unlocked_contact_ids.has(contact_id):
		return
	_tab = Tab.MESSAGES
	_selected_contact_id = contact_id
	_service.mark_conversation_read(contact_id)
	_render()


func activate_contact_double_click_for_test(contact_id: StringName) -> void:
	open_conversation(contact_id)


func submit_chat_text(text: String) -> bool:
	if _service == null or _selected_contact_id.is_empty():
		return false
	var sent := _service.send_player_message(_selected_contact_id, text) != null
	if sent:
		if _chat_input != null:
			_chat_input.text = ""
		_scroll_conversation_to_bottom()
	return sent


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

	# 三枚纯像素图标页签（消息 / 联系人 / 朋友圈）
	_tab_bar = HBoxContainer.new()
	_tab_bar.add_theme_constant_override("separation", 5)
	root.add_child(_tab_bar)
	var tab_icons: Array[PixelIcons.Id] = [PixelIcons.Id.WECHAT, PixelIcons.Id.CONTACTS, PixelIcons.Id.MOMENTS]
	for index: int in range(tab_icons.size()):
		var button := Button.new()
		button.text = ""
		button.custom_minimum_size = Vector2(0, 32)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		PIXEL_THEME.style_tab(button, false)
		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		center.add_child(PixelIcons.rect(tab_icons[index], 20))
		button.add_child(center)
		button.pressed.connect(select_tab.bind(index as Tab))
		_tab_bar.add_child(button)
		_tabs.append(button)

	_chat_header = HBoxContainer.new()
	_chat_header.visible = false
	_chat_header.add_theme_constant_override("separation", 6)
	root.add_child(_chat_header)

	_scroll = ScrollContainer.new()
	TavernTheme.style_scroll(_scroll)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(_scroll)

	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	_scroll.add_child(_list)

	_composer_bar = HBoxContainer.new()
	_composer_bar.visible = false
	_composer_bar.custom_minimum_size = Vector2(0, 36)
	_composer_bar.add_theme_constant_override("separation", 5)
	_chat_input = LineEdit.new()
	_chat_input.placeholder_text = "..."
	_chat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chat_input.max_length = 280
	PIXEL_THEME.style_line_edit(_chat_input)
	_chat_input.text_submitted.connect(func(text: String) -> void: submit_chat_text(text))
	_composer_bar.add_child(_chat_input)
	var send := Button.new()
	send.custom_minimum_size = Vector2(40, 34)
	PIXEL_THEME.style_button(send, PIXEL_THEME.WECHAT_GREEN)
	var s_center := CenterContainer.new()
	s_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s_center.add_child(PixelIcons.rect(PixelIcons.Id.SEND, 18))
	send.add_child(s_center)
	send.pressed.connect(func() -> void: submit_chat_text(_chat_input.text if _chat_input != null else ""))
	_composer_bar.add_child(send)
	root.add_child(_composer_bar)
	_render()


func _render() -> void:
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var in_chat := not _selected_contact_id.is_empty()
	if _tab_bar != null:
		_tab_bar.visible = not in_chat
	if _chat_header != null:
		_chat_header.visible = in_chat
	if _composer_bar != null:
		_composer_bar.visible = in_chat
	for index: int in range(_tabs.size()):
		var active := not in_chat and index == _tab
		_tabs[index].disabled = active
		PIXEL_THEME.style_tab(_tabs[index], active)
	if _service == null:
		_add_empty_icon(PixelIcons.Id.WECHAT)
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
	if summaries.is_empty():
		_add_empty_icon(PixelIcons.Id.WECHAT)
		return
	for summary: Dictionary in summaries:
		var contact := _service.get_contact(summary["contact_id"])
		if contact == null:
			continue
		var card := Button.new()
		card.text = ""
		card.custom_minimum_size = Vector2(0, 56)
		PIXEL_THEME.style_button(card, PIXEL_THEME.WECHAT_GREEN)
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
		var name_lbl := _pixel_label(contact.display_name, PIXEL_THEME.GOLD)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_line.add_child(name_lbl)

		var unread := int(summary["unread"])
		if unread > 0:
			var badge := _pixel_label("●%d" % unread, Color("ff6b72"))
			top_line.add_child(badge)

		var preview := _pixel_label(str(summary["latest_text"]), PIXEL_THEME.CREAM)
		preview.clip_text = true
		preview.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		col.add_child(preview)
		_list.add_child(card)


func _render_conversation() -> void:
	for child: Node in _chat_header.get_children():
		_chat_header.remove_child(child)
		child.queue_free()
	var contact := _service.get_contact(_selected_contact_id)
	var back := Button.new()
	back.custom_minimum_size = Vector2(34, 28)
	PIXEL_THEME.style_button(back, PIXEL_THEME.COPPER)
	var b_center := CenterContainer.new()
	b_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b_center.add_child(PixelIcons.rect(PixelIcons.Id.BACK, 16))
	back.add_child(b_center)
	back.pressed.connect(func() -> void: _selected_contact_id = &""; _render())
	_chat_header.add_child(back)
	if contact != null:
		var av := _picture(contact.avatar_id, Vector2(24, 24))
		if av != null:
			_chat_header.add_child(av)
		_chat_header.add_child(_pixel_label(contact.display_name, PIXEL_THEME.GOLD))

	var count := 0
	for message: WechatMessageInstance in _service.state.messages:
		if message.author_id != _selected_contact_id:
			continue
		var wrap := HBoxContainer.new()
		wrap.add_theme_constant_override("separation", 6)
		wrap.alignment = BoxContainer.ALIGNMENT_END if message.from_player else BoxContainer.ALIGNMENT_BEGIN
		if not message.from_player and contact != null:
			var mini_av := _picture(contact.avatar_id, Vector2(22, 22))
			if mini_av != null:
				mini_av.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
				wrap.add_child(mini_av)
		var bubble := PanelContainer.new()
		bubble.add_theme_stylebox_override(
			"panel",
			PIXEL_THEME.panel(Color("244a42"), PIXEL_THEME.WECHAT_GREEN, 1)
			if message.from_player
			else PIXEL_THEME.panel(PIXEL_THEME.PANEL_RAISED, PIXEL_THEME.WOOD, 1)
		)
		var max_w := mini(216, maxi(48, message.text.length() * 13 + 16))
		var label := _pixel_label(message.text, PIXEL_THEME.CREAM)
		label.custom_minimum_size.x = max_w
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bubble.add_child(label)
		wrap.add_child(bubble)
		_list.add_child(wrap)
		count += 1
	if count == 0:
		_add_empty_icon(PixelIcons.Id.WECHAT)


func _render_contacts() -> void:
	var contacts := _service.unlocked_contacts()
	if contacts.is_empty():
		_add_empty_icon(PixelIcons.Id.CONTACTS)
		return
	for contact: WechatContactDefinition in contacts:
		var button := Button.new()
		button.name = "Contact_%s" % contact.contact_id
		button.text = ""
		button.custom_minimum_size = Vector2(0, 54)
		PIXEL_THEME.style_button(button, PIXEL_THEME.WOOD)
		# 同时兼容双击（旧测试契约）与直接单击聊天图标进入会话，无需阅读“双击聊天”提示字！
		button.pressed.connect(open_conversation.bind(contact.contact_id))
		button.gui_input.connect(_on_contact_gui_input.bind(contact.contact_id))

		var row := HBoxContainer.new()
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 8.0
		row.offset_right = -10.0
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
		info.add_child(_pixel_label(contact.display_name, PIXEL_THEME.GOLD))
		info.add_child(_pixel_label(contact.relationship_label, PIXEL_THEME.MUTED))

		row.add_child(PixelIcons.rect(PixelIcons.Id.WECHAT, 18))
		_list.add_child(button)


func _render_moments() -> void:
	if _service.state.moments.is_empty():
		_add_empty_icon(PixelIcons.Id.MOMENTS)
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
		var avatar := _picture(contact.avatar_id, Vector2(28, 28))
		if avatar != null:
			byline.add_child(avatar)
		var name_lbl := _pixel_label(contact.display_name, PIXEL_THEME.GOLD)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		byline.add_child(name_lbl)
		byline.add_child(_pixel_label(moment.time_label, PIXEL_THEME.MUTED))

		var text_label := _pixel_label(moment.text, PIXEL_THEME.CREAM)
		text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(text_label)

		if not moment.image_ids.is_empty():
			var images := HBoxContainer.new()
			images.add_theme_constant_override("separation", 6)
			for image_id: StringName in moment.image_ids.slice(0, 3):
				var illustration := _picture(image_id, Vector2(80, 54))
				if illustration != null:
					images.add_child(illustration)
			if images.get_child_count() > 0:
				card.add_child(images)
			else:
				images.free()
		_list.add_child(card_panel)


func _pixel_label(text: String, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", TavernTheme.pixel_font())
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", color)
	return lbl


func _add_empty_icon(icon_id: PixelIcons.Id) -> void:
	var holder := CenterContainer.new()
	holder.custom_minimum_size = Vector2(0, 88)
	holder.add_child(PixelIcons.rect(icon_id, 28, Color(1, 1, 1, 0.35)))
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
	return ILLUSTRATIONS.get(id) as Texture2D


func _on_contact_gui_input(event: InputEvent, contact_id: StringName) -> void:
	var mouse_button := event as InputEventMouseButton
	if mouse_button == null or mouse_button.button_index != MOUSE_BUTTON_LEFT:
		return
	if mouse_button.pressed and mouse_button.double_click:
		open_conversation(contact_id)
		accept_event()


func _scroll_conversation_to_bottom() -> void:
	await get_tree().process_frame
	if _scroll != null:
		_scroll.scroll_vertical = roundi(_scroll.get_v_scroll_bar().max_value)

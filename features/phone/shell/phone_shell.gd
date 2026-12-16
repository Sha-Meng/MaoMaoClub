extends CanvasLayer
class_name PhoneShell

## 像素手机壳层（v3）：
## 1. 主屏保留清爽非对称布局：「微信」主入口大卡 + 底部紧凑的「打车 / 小红书 / 拍照」三款街区生活像素轻应用；
## 2. 四款应用全部真实可用并共享同一营业账本与街区实况，不堆砌任何“本地内网/扩展终端”系统术语；
## 3. 手机顶栏提供全局唯一的上下文返回键：首页隐藏，应用顶层标示「← 手机首页」，微信会话页标示「← 消息 / ← 联系人」。

const PIXEL_THEME = preload("res://features/phone/presentation/phone_pixel_theme.gd")

signal open_requested
signal close_requested
signal app_sfx_requested(cue: StringName)
signal photo_captured

var _service: WechatService
var _simulation: TavernSimulation
var _entry_button: Button
var _unread_pill: PanelContainer
var _unread_badge: Label
var _entry_moment_dot: ColorRect
var _home_unread_pill: PanelContainer
var _home_unread_label: Label
var _wechat_latest_msg_label: Label
var _wechat_latest_moment_label: Label
var _shift_dot: ColorRect
var _shift_headline_label: Label
var _shift_weather_icon: TextureRect
var _shift_ambient_label: Label
var _shift_memo_label: Label
var _top_back_button: Button
var _top_back_label: Label
var _top_title_label: Label
var _close_button: Button
var _overlay: Control
var _phone_panel: PanelContainer
var _home: VBoxContainer
var _page_host: MarginContainer
var _wechat_view: WechatView
var _notes_view: PhoneCompanionApps.StreetNotesView
var _camera_view: PhoneCompanionApps.TavernCameraView
var _taxi_view: PhoneCompanionApps.NightTaxiView
var _home_notice_plate: PanelContainer
var _home_notice_label: Label
var _notice_tween: Tween
var _status_text: String = ""
var _lock_locks: Dictionary = {}
var _page_stack: Array[StringName] = [&"home"]
var _seen_moment_count: int = 0
var _shift_memo_text: String = "酒馆状态同步中"
var _shift_headline_text: String = "酒馆概览"
var _shift_is_open: bool = true


func _ready() -> void:
	layer = 30
	_build_ui()
	set_open(false)


func _unhandled_input(event: InputEvent) -> void:
	if not is_open():
		return
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		back()
		get_viewport().set_input_as_handled()


func bind_wechat(service: WechatService) -> void:
	if _service != null and _service.state_changed.is_connected(_on_service_state_changed):
		_service.state_changed.disconnect(_on_service_state_changed)
	_service = service
	if _service != null:
		_seen_moment_count = _service.state.moments.size()
		_service.state_changed.connect(_on_service_state_changed)
	_wechat_view.bind(service)
	if _camera_view != null:
		_camera_view.bind_wechat(service)
	_refresh_shell_state()


func bind_tavern(sim: TavernSimulation) -> void:
	_simulation = sim
	if _notes_view != null:
		_notes_view.bind_tavern(sim)
	if _camera_view != null:
		_camera_view.bind_tavern(sim)
	if _taxi_view != null:
		_taxi_view.bind_tavern(sim)
	_refresh_ambient_line()


func _process(_delta: float) -> void:
	if is_open() and current_page() == &"home":
		_refresh_ambient_line()


func refresh_companion_apps() -> void:
	if _notes_view != null and _notes_view.visible:
		_notes_view.refresh()
	if _camera_view != null and _camera_view.visible:
		_camera_view.refresh()
	if _taxi_view != null and _taxi_view.visible:
		_taxi_view.refresh()


func set_shift_memo(memo_text: String, headline_text: String = "", is_open_business: bool = true) -> void:
	_shift_memo_text = memo_text
	if not headline_text.is_empty():
		_shift_headline_text = headline_text
	_shift_is_open = is_open_business
	_refresh_shift_card()


func set_open(value: bool) -> void:
	if _overlay == null:
		return
	if not value and _wechat_view != null:
		_wechat_view.release_input_focus()
	_overlay.visible = value
	_entry_button.visible = not value
	if value:
		_clear_home_notice()
		_refresh_shell_state()
	else:
		_show_home()


func is_open() -> bool:
	return _overlay != null and _overlay.visible


func set_entry_enabled(value: bool) -> void:
	if _entry_button != null:
		_entry_button.disabled = not value


func open_wechat() -> void:
	if _service == null:
		_flash_home_notice("微信尚未就绪", PIXEL_THEME.DANGER)
		return
	app_sfx_requested.emit(&"ui_tab")
	_show_subpage(&"wechat")


func open_notes() -> void:
	app_sfx_requested.emit(&"ui_tab")
	if _notes_view != null:
		_notes_view.refresh()
	_show_subpage(&"notes")


func open_camera() -> void:
	app_sfx_requested.emit(&"ui_tab")
	if _camera_view != null:
		_camera_view.refresh()
	_show_subpage(&"camera")


func open_taxi() -> void:
	app_sfx_requested.emit(&"ui_tab")
	if _taxi_view != null:
		_taxi_view.refresh()
	_show_subpage(&"taxi")


func _show_subpage(page_id: StringName) -> void:
	_clear_home_notice()
	if page_id != &"wechat" and _wechat_view != null:
		_wechat_view.release_input_focus()
	_home.visible = false
	_page_host.visible = true
	if _wechat_view != null:
		_wechat_view.visible = (page_id == &"wechat")
	if _notes_view != null:
		_notes_view.visible = (page_id == &"notes")
	if _camera_view != null:
		_camera_view.visible = (page_id == &"camera")
	if _taxi_view != null:
		_taxi_view.visible = (page_id == &"taxi")
	_page_stack = [&"home", page_id]
	_status_text = ""
	_sync_top_navigation()


func press_unavailable_app(app_name: String) -> void:
	var reason := "「%s」当前暂未开放" % app_name
	_status_text = reason
	_flash_home_notice(reason, PIXEL_THEME.GOLD)
	if _lock_locks.has(app_name):
		var lock_icon: Control = _lock_locks[app_name] as Control
		var base_x := lock_icon.position.x
		var shake := lock_icon.create_tween()
		shake.tween_property(lock_icon, "position:x", base_x - 2.0, 0.04)
		shake.tween_property(lock_icon, "position:x", base_x + 2.0, 0.04)
		shake.tween_property(lock_icon, "position:x", base_x, 0.04)


func back() -> void:
	if _page_stack.size() > 1:
		if current_page() == &"wechat" and _wechat_view != null and not _wechat_view.selected_contact_id().is_empty():
			_wechat_view.close_conversation()
			_sync_top_navigation()
			return
		if _wechat_view != null:
			_wechat_view.release_input_focus()
		app_sfx_requested.emit(&"ui_tab")
		_show_home()
	else:
		close_requested.emit()


func current_page() -> StringName:
	return _page_stack.back() if not _page_stack.is_empty() else &"home"


func get_wechat_view() -> WechatView:
	return _wechat_view


func get_notes_view() -> PhoneCompanionApps.StreetNotesView:
	return _notes_view


func get_camera_view() -> PhoneCompanionApps.TavernCameraView:
	return _camera_view


func get_taxi_view() -> PhoneCompanionApps.NightTaxiView:
	return _taxi_view


func get_status_text() -> String:
	return _status_text


func get_top_back_text() -> String:
	return _top_back_label.text if _top_back_label != null and _top_back_button != null and _top_back_button.visible else ""


func is_top_back_visible() -> bool:
	return _top_back_button != null and _top_back_button.visible


func has_unread_badge() -> bool:
	return (_unread_pill != null and _unread_pill.visible) or (_home_unread_pill != null and _home_unread_pill.visible)


func _build_ui() -> void:
	_entry_button = Button.new()
	_entry_button.name = "PhoneEntry"
	_entry_button.text = ""
	_entry_button.tooltip_text = "打开手机查看微信消息与朋友圈"
	_entry_button.anchor_left = 1.0
	_entry_button.anchor_top = 1.0
	_entry_button.anchor_right = 1.0
	_entry_button.anchor_bottom = 1.0
	_entry_button.offset_left = -104.0
	_entry_button.offset_top = -48.0
	_entry_button.offset_right = -12.0
	_entry_button.offset_bottom = -12.0
	TavernTheme.apply_pixel_theme(_entry_button, 12)
	PIXEL_THEME.style_button(_entry_button, PIXEL_THEME.GOLD)
	var entry_row := HBoxContainer.new()
	entry_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	entry_row.alignment = BoxContainer.ALIGNMENT_CENTER
	entry_row.add_theme_constant_override("separation", 5)
	entry_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	entry_row.add_child(PixelIcons.rect(PixelIcons.Id.PHONE, 18))
	entry_row.add_child(_make_label("手机", PIXEL_THEME.GOLD))
	_entry_button.add_child(entry_row)
	_entry_button.pressed.connect(open_requested.emit)
	add_child(_entry_button)

	_unread_pill = _make_badge_pill(Vector2(70, -8))
	_unread_badge = _unread_pill.get_child(0) as Label
	_entry_button.add_child(_unread_pill)

	_entry_moment_dot = ColorRect.new()
	_entry_moment_dot.name = "NewMomentDot"
	_entry_moment_dot.position = Vector2(6, 6)
	_entry_moment_dot.size = Vector2(6, 6)
	_entry_moment_dot.color = TavernTheme.CYAN
	_entry_moment_dot.visible = false
	_entry_moment_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_entry_button.add_child(_entry_moment_dot)

	_overlay = Control.new()
	_overlay.name = "PhoneOverlay"
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	TavernTheme.apply_pixel_theme(_overlay, 12)
	add_child(_overlay)

	var dim := ColorRect.new()
	dim.name = "PhoneBackdrop"
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.07, 0.14, 0.56)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(_on_backdrop_gui_input)
	_overlay.add_child(dim)

	_phone_panel = PanelContainer.new()
	_phone_panel.name = "PhoneBody"
	_phone_panel.anchor_left = 1.0
	_phone_panel.anchor_top = 0.5
	_phone_panel.anchor_right = 1.0
	_phone_panel.anchor_bottom = 0.5
	_phone_panel.offset_left = -368.0
	_phone_panel.offset_top = -252.0
	_phone_panel.offset_right = -16.0
	_phone_panel.offset_bottom = 252.0
	_phone_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_phone_panel.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(PIXEL_THEME.INK, PIXEL_THEME.COPPER, 2))
	_overlay.add_child(_phone_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	_phone_panel.add_child(margin)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 6)
	margin.add_child(outer)

	var top := HBoxContainer.new()
	top.name = "PhoneTopBar"
	top.custom_minimum_size = Vector2(0, 30)
	top.add_theme_constant_override("separation", 6)
	outer.add_child(top)

	_top_back_button = Button.new()
	_top_back_button.name = "TopBackButton"
	_top_back_button.text = ""
	_top_back_button.custom_minimum_size = Vector2(98, 28)
	PIXEL_THEME.style_button(_top_back_button, PIXEL_THEME.COPPER)
	var b_row := HBoxContainer.new()
	b_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b_row.alignment = BoxContainer.ALIGNMENT_CENTER
	b_row.add_theme_constant_override("separation", 4)
	b_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b_row.add_child(PixelIcons.rect(PixelIcons.Id.BACK, 14))
	_top_back_label = _make_label("手机首页", PIXEL_THEME.CREAM)
	b_row.add_child(_top_back_label)
	_top_back_button.add_child(b_row)
	_top_back_button.pressed.connect(back)
	top.add_child(_top_back_button)

	var title_wrap := CenterContainer.new()
	title_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_title_label = _make_label("手机首页", PIXEL_THEME.CREAM)
	title_wrap.add_child(_top_title_label)
	top.add_child(title_wrap)

	_close_button = Button.new()
	_close_button.name = "TopCloseButton"
	_close_button.text = ""
	_close_button.custom_minimum_size = Vector2(64, 28)
	PIXEL_THEME.style_button(_close_button, PIXEL_THEME.DANGER)
	var c_row := HBoxContainer.new()
	c_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c_row.alignment = BoxContainer.ALIGNMENT_CENTER
	c_row.add_theme_constant_override("separation", 4)
	c_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c_row.add_child(PixelIcons.rect(PixelIcons.Id.CLOSE, 13))
	c_row.add_child(_make_label("收起", PIXEL_THEME.CREAM))
	_close_button.add_child(c_row)
	_close_button.pressed.connect(close_requested.emit)
	top.add_child(_close_button)

	_home = VBoxContainer.new()
	_home.name = "PhoneHome"
	_home.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_home.add_theme_constant_override("separation", 10)
	outer.add_child(_home)

	var postcard_card := PanelContainer.new()
	postcard_card.name = "ShiftPostcardCard"
	postcard_card.add_theme_stylebox_override("panel", PIXEL_THEME.panel(PIXEL_THEME.PANEL, PIXEL_THEME.COPPER, 1))
	postcard_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var postcard_vbox := VBoxContainer.new()
	postcard_vbox.add_theme_constant_override("separation", 4)
	postcard_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	postcard_card.add_child(postcard_vbox)

	var postcard := TextureRect.new()
	postcard.texture = preload("res://assets/cat_bar/ui/station_postcard.png")
	postcard.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	postcard.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	postcard.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	postcard.custom_minimum_size.y = 100
	postcard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	postcard_vbox.add_child(postcard)

	var shift_head_row := HBoxContainer.new()
	shift_head_row.add_theme_constant_override("separation", 5)
	shift_head_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shift_dot = ColorRect.new()
	_shift_dot.custom_minimum_size = Vector2(8, 8)
	_shift_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_shift_dot.color = PIXEL_THEME.WECHAT_GREEN
	_shift_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shift_head_row.add_child(_shift_dot)
	_shift_headline_label = _make_label(_shift_headline_text, PIXEL_THEME.GOLD)
	_shift_headline_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shift_head_row.add_child(_shift_headline_label)
	postcard_vbox.add_child(shift_head_row)

	var ambient_row := HBoxContainer.new()
	ambient_row.name = "PhoneLiveAmbientRow"
	ambient_row.add_theme_constant_override("separation", 5)
	ambient_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shift_weather_icon = PixelIcons.rect(PixelIcons.Id.MOON, 13)
	ambient_row.add_child(_shift_weather_icon)
	_shift_ambient_label = _make_label("晴夜霓虹 · ♪雨夜电钢", TavernTheme.CYAN)
	_shift_ambient_label.name = "PhoneLiveAmbientLine"
	_shift_ambient_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shift_ambient_label.clip_text = true
	ambient_row.add_child(_shift_ambient_label)
	postcard_vbox.add_child(ambient_row)

	_shift_memo_label = _make_label(_shift_memo_text, PIXEL_THEME.CREAM)
	_shift_memo_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	postcard_vbox.add_child(_shift_memo_label)
	_home.add_child(postcard_card)

	_build_wechat_hero_card()

	var dock_caption := _make_label("更多应用", PIXEL_THEME.MUTED)
	_home.add_child(dock_caption)

	var mini_dock := HBoxContainer.new()
	mini_dock.name = "SecondaryMiniDock"
	mini_dock.add_theme_constant_override("separation", 6)
	_home.add_child(mini_dock)
	_add_companion_dock_chip(mini_dock, "打车", PixelIcons.Id.TAXI, TavernTheme.CYAN, open_taxi)
	_add_companion_dock_chip(mini_dock, "小红书", PixelIcons.Id.NOTEBOOK_APP, TavernTheme.CORAL, open_notes)
	_add_companion_dock_chip(mini_dock, "拍照", PixelIcons.Id.CAMERA, PIXEL_THEME.GOLD, open_camera)

	# 默认隐藏单槽提示，仅在微信尚未就绪等极端提示时短暂显示，绝不常驻无用文案
	_home_notice_plate = PanelContainer.new()
	_home_notice_plate.name = "HomeStatusPlate"
	_home_notice_plate.visible = false
	_home_notice_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_home_notice_plate.add_theme_stylebox_override("panel", PIXEL_THEME.panel(Color("19203a"), PIXEL_THEME.COPPER, 1))
	_home_notice_label = _make_label("", PIXEL_THEME.GOLD)
	_home_notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_home_notice_plate.add_child(_home_notice_label)
	_home.add_child(_home_notice_plate)

	_page_host = MarginContainer.new()
	_page_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(_page_host)
	_wechat_view = WechatView.new()
	_wechat_view.visible = false
	_wechat_view.navigation_changed.connect(_on_wechat_navigation_changed)
	_page_host.add_child(_wechat_view)

	_notes_view = PhoneCompanionApps.StreetNotesView.new()
	_notes_view.visible = false
	_notes_view.note_endorsed.connect(func(_nid: String, _liked: bool) -> void:
		app_sfx_requested.emit(&"ui_click")
		photo_captured.emit())
	_page_host.add_child(_notes_view)

	_camera_view = PhoneCompanionApps.TavernCameraView.new()
	_camera_view.visible = false
	_camera_view.shutter_pressed.connect(_on_camera_shutter_pressed)
	_camera_view.snapshot_shared.connect(_on_camera_snapshot_shared)
	_page_host.add_child(_camera_view)

	_taxi_view = PhoneCompanionApps.NightTaxiView.new()
	_taxi_view.visible = false
	_taxi_view.vip_dispatched.connect(func(_vid: String) -> void: app_sfx_requested.emit(&"door_chime"))
	_page_host.add_child(_taxi_view)

	if _simulation != null:
		bind_tavern(_simulation)
	_sync_top_navigation()


func _build_wechat_hero_card() -> void:
	var card := Button.new()
	card.name = "App_微信"
	card.text = ""
	card.clip_contents = true
	card.custom_minimum_size = Vector2(0, 134)
	PIXEL_THEME.style_button(card, PIXEL_THEME.WECHAT_GREEN, false)
	card.pressed.connect(open_wechat)

	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.add_theme_constant_override("margin_left", 10)
	pad.add_theme_constant_override("margin_top", 8)
	pad.add_theme_constant_override("margin_right", 10)
	pad.add_theme_constant_override("margin_bottom", 8)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(pad)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(col)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(header)

	header.add_child(PixelIcons.rect(PixelIcons.Id.WECHAT, 26))
	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 2)
	title_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_col.add_child(_make_label("微信", PIXEL_THEME.GOLD))
	title_col.add_child(_make_label("消息 · 联系人 · 朋友圈", PIXEL_THEME.WECHAT_GREEN))
	header.add_child(title_col)

	_home_unread_pill = _make_badge_pill(Vector2.ZERO)
	_home_unread_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_home_unread_label = _home_unread_pill.get_child(0) as Label
	header.add_child(_home_unread_pill)

	header.add_child(_make_label("进入 ▸", PIXEL_THEME.CREAM))

	var preview_box := PanelContainer.new()
	preview_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_box.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(PIXEL_THEME.INK, PIXEL_THEME.WOOD, 1))
	var preview_col := VBoxContainer.new()
	preview_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_col.add_theme_constant_override("separation", 3)
	preview_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_box.add_child(preview_col)

	_wechat_latest_msg_label = _make_label("消息：找店长猫、打工猫或名菜聊聊", PIXEL_THEME.CREAM)
	_wechat_latest_msg_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wechat_latest_msg_label.clip_text = true
	_wechat_latest_msg_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	preview_col.add_child(_wechat_latest_msg_label)

	_wechat_latest_moment_label = _make_label("朋友圈：看看大家的日常动态", PIXEL_THEME.MUTED)
	_wechat_latest_moment_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wechat_latest_moment_label.clip_text = true
	_wechat_latest_moment_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	preview_col.add_child(_wechat_latest_moment_label)

	col.add_child(preview_box)
	_home.add_child(card)


func _add_companion_dock_chip(parent: HBoxContainer, app_key: String, icon_id: PixelIcons.Id, accent: Color, on_open: Callable) -> void:
	var button := Button.new()
	button.name = "App_" + app_key
	button.text = ""
	button.custom_minimum_size = Vector2(0, 44)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	PIXEL_THEME.style_button(button, accent, false)
	button.pressed.connect(on_open)

	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(row)

	row.add_child(PixelIcons.rect(icon_id, 15))
	row.add_child(_make_label(app_key, PIXEL_THEME.CREAM))
	parent.add_child(button)


func _on_camera_shutter_pressed() -> void:
	app_sfx_requested.emit(&"ui_click")
	photo_captured.emit()


func _on_camera_snapshot_shared(_seq: int) -> void:
	app_sfx_requested.emit(&"wechat_ping")
	photo_captured.emit()


func _make_label(text: String, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", TavernTheme.pixel_font())
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", color)
	return lbl


func _make_badge_pill(pos: Vector2) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.position = pos
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color("e84a55")
	style.border_color = TavernTheme.OUTLINE
	style.set_border_width_all(1)
	style.anti_aliasing = false
	style.content_margin_left = 5
	style.content_margin_right = 5
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	pill.add_theme_stylebox_override("panel", style)
	var lbl := _make_label("", Color.WHITE)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pill.add_child(lbl)
	return pill


func _on_backdrop_gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()


func _clear_home_notice() -> void:
	if _notice_tween != null and _notice_tween.is_valid():
		_notice_tween.kill()
	if _home_notice_plate != null:
		_home_notice_plate.visible = false
		_home_notice_plate.modulate.a = 0.0


func _flash_home_notice(message: String, color: Color) -> void:
	if _home_notice_plate == null or _home_notice_label == null:
		return
	_home_notice_label.text = message
	_home_notice_label.add_theme_color_override("font_color", color)
	_home_notice_plate.modulate.a = 1.0
	_home_notice_plate.visible = true
	if _notice_tween != null and _notice_tween.is_valid():
		_notice_tween.kill()
	_notice_tween = _home_notice_plate.create_tween()
	_notice_tween.tween_interval(2.0)
	_notice_tween.tween_property(_home_notice_plate, "modulate:a", 0.0, 0.3)
	_notice_tween.tween_callback(func() -> void: _home_notice_plate.visible = false)


func _show_home() -> void:
	_page_stack = [&"home"]
	if _home != null:
		_home.visible = true
	if _page_host != null:
		_page_host.visible = false
	if _wechat_view != null:
		_wechat_view.release_input_focus()
		_wechat_view.visible = false
	if _notes_view != null:
		_notes_view.visible = false
	if _camera_view != null:
		_camera_view.visible = false
	if _taxi_view != null:
		_taxi_view.visible = false
	_status_text = ""
	_clear_home_notice()
	_refresh_shell_state()
	_sync_top_navigation()


func _on_wechat_navigation_changed() -> void:
	if _service != null and _wechat_view != null and _wechat_view.current_tab() == WechatView.Tab.MOMENTS and _wechat_view.selected_contact_id().is_empty():
		_seen_moment_count = _service.state.moments.size()
	_refresh_shell_state()
	_sync_top_navigation()


func _sync_top_navigation() -> void:
	if _top_back_button == null or _top_title_label == null:
		return
	if current_page() == &"home":
		_top_back_button.visible = false
		_top_title_label.text = "手机首页"
		return
	_top_back_button.visible = true
	match current_page():
		&"wechat":
			_top_title_label.text = "微信"
			if _wechat_view != null and not _wechat_view.selected_contact_id().is_empty():
				_top_back_label.text = _wechat_view.origin_tab_title()
			else:
				_top_back_label.text = "手机首页"
		&"notes":
			_top_title_label.text = "小红书·探店"
			_top_back_label.text = "手机首页"
		&"camera":
			_top_title_label.text = "纪念相机"
			_top_back_label.text = "手机首页"
		&"taxi":
			_top_title_label.text = "夜巷专车"
			_top_back_label.text = "手机首页"
		_:
			_top_title_label.text = "手机应用"
			_top_back_label.text = "手机首页"


func _on_service_state_changed() -> void:
	if is_open() and current_page() == &"wechat" and _wechat_view != null and _wechat_view.current_tab() == WechatView.Tab.MOMENTS and _wechat_view.selected_contact_id().is_empty():
		_seen_moment_count = _service.state.moments.size()
	_refresh_shell_state()


func _refresh_shift_card() -> void:
	if _shift_dot != null:
		_shift_dot.color = PIXEL_THEME.WECHAT_GREEN if _shift_is_open else PIXEL_THEME.DANGER
	if _shift_headline_label != null:
		_shift_headline_label.text = _shift_headline_text
	if _shift_memo_label != null:
		_shift_memo_label.text = _shift_memo_text
		_shift_memo_label.add_theme_color_override("font_color", PIXEL_THEME.CREAM if _shift_is_open else PIXEL_THEME.GOLD)
	_refresh_ambient_line()


func _refresh_ambient_line() -> void:
	if _shift_ambient_label == null or _simulation == null or _simulation.progress == null:
		return
	var prog := _simulation.progress
	var cw := _simulation.current_weather()
	if _shift_weather_icon != null:
		_shift_weather_icon.texture = PixelIcons.tex(
			PixelIcons.Id.RAIN if cw == "rain" else (
				PixelIcons.Id.SPARKLE if cw == "firefly" else (PixelIcons.Id.MOON if _simulation.is_night() else PixelIcons.Id.SUN)
			)
		)
	var parts := PackedStringArray()
	parts.append(_simulation.weather_display_name())
	if prog.is_audio_muted():
		parts.append("已静音")
	elif not prog.bgm_enabled:
		parts.append("背景乐已关")
	else:
		parts.append("♪" + prog.bgm_track_name())
	if prog.is_focus_active():
		parts.append("专注" + prog.focus_clock_text())
	elif prog.reputation_rank() > 0:
		parts.append("名店★%d" % prog.reputation_rank())
	_shift_ambient_label.text = " · ".join(parts)


func _refresh_shell_state() -> void:
	_refresh_shift_card()
	var unread := _service.state.unread_total() if _service != null else 0
	var total_moments := _service.state.moments.size() if _service != null else 0
	var has_new_moments := total_moments > _seen_moment_count

	if _unread_pill != null and _unread_badge != null:
		_unread_pill.visible = unread > 0
		_unread_badge.text = ("99+" if unread > 99 else str(unread)) if unread > 0 else ""
	if _entry_moment_dot != null:
		_entry_moment_dot.visible = unread == 0 and has_new_moments
	if _home_unread_pill != null and _home_unread_label != null:
		_home_unread_pill.visible = unread > 0
		_home_unread_label.text = ("未读 %d" % unread) if unread > 0 else ""
	if _wechat_view != null:
		_wechat_view.set_has_new_moments(has_new_moments)

	if _service != null and _wechat_latest_msg_label != null and _wechat_latest_moment_label != null:
		var summaries := _service.conversation_summaries()
		if not summaries.is_empty():
			var latest: Dictionary = summaries[0]
			var c := _service.get_contact(latest["contact_id"])
			var cname := c.display_name if c != null else "好友"
			_wechat_latest_msg_label.text = "消息：%s「%s」" % [cname, str(latest["latest_text"])]
		else:
			_wechat_latest_msg_label.text = "消息：去联系人挑一位打声招呼吧"

		if not _service.state.moments.is_empty():
			var m: WechatMomentInstance = _service.state.moments[0]
			var mc := _service.get_contact(m.author_id)
			var mname := mc.display_name if mc != null else "店友"
			_wechat_latest_moment_label.text = "朋友圈：%s · %s" % [mname, m.text]
		else:
			_wechat_latest_moment_label.text = "朋友圈：暂时还没有新动态"

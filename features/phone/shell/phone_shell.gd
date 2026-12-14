extends CanvasLayer
class_name PhoneShell

## 像素手持手机壳层：纯图标右下角入口、明信片桌面、锁头标识未开放槽位（去除重复“即将开放”文字）。
const PIXEL_THEME = preload("res://features/phone/presentation/phone_pixel_theme.gd")

signal open_requested
signal close_requested

var _service: WechatService
var _entry_button: Button
var _unread_pill: PanelContainer
var _unread_badge: Label
var _home_unread_pill: PanelContainer
var _home_unread_label: Label
var _overlay: Control
var _phone_panel: PanelContainer
var _home: VBoxContainer
var _page_host: MarginContainer
var _wechat_view: WechatView
var _lock_toast: HBoxContainer
var _status_text: String = ""
var _lock_locks: Dictionary = {}
var _page_stack: Array[StringName] = []


func _ready() -> void:
	layer = 30
	_build_ui()
	set_open(false)


func bind_wechat(service: WechatService) -> void:
	if _service != null and _service.state_changed.is_connected(_update_badge):
		_service.state_changed.disconnect(_update_badge)
	_service = service
	if _service != null:
		_service.state_changed.connect(_update_badge)
	_wechat_view.bind(service)
	_update_badge()


func set_open(value: bool) -> void:
	if _overlay == null:
		return
	_overlay.visible = value
	_entry_button.visible = not value
	if not value:
		_show_home()


func is_open() -> bool:
	return _overlay != null and _overlay.visible


func set_entry_enabled(value: bool) -> void:
	if _entry_button != null:
		_entry_button.disabled = not value


func open_wechat() -> void:
	if _service == null:
		_status_text = "未就绪"
		return
	_home.visible = false
	_page_host.visible = true
	_wechat_view.visible = true
	_page_stack = [&"home", &"wechat"]


func press_unavailable_app(app_name: String) -> void:
	_status_text = "%s未开放" % app_name
	if _lock_toast != null:
		_lock_toast.modulate.a = 1.0
		_lock_toast.visible = true
		var tw := _lock_toast.create_tween()
		tw.tween_interval(0.9)
		tw.tween_property(_lock_toast, "modulate:a", 0.0, 0.25)
	if _lock_locks.has(app_name):
		var lock_icon: Control = _lock_locks[app_name] as Control
		var base_x := lock_icon.position.x
		var shake := lock_icon.create_tween()
		shake.tween_property(lock_icon, "position:x", base_x - 3.0, 0.05)
		shake.tween_property(lock_icon, "position:x", base_x + 3.0, 0.05)
		shake.tween_property(lock_icon, "position:x", base_x, 0.05)


func back() -> void:
	if _page_stack.size() > 1:
		if _wechat_view != null and not _wechat_view.selected_contact_id().is_empty():
			_wechat_view.select_tab(_wechat_view.current_tab())
			return
		_show_home()
	else:
		close_requested.emit()


func current_page() -> StringName:
	return _page_stack.back() if not _page_stack.is_empty() else &"home"


func get_wechat_view() -> WechatView:
	return _wechat_view


func get_status_text() -> String:
	return _status_text


func _build_ui() -> void:
	# 右下角纯像素手机图标按钮 + 像素红点数字角标
	_entry_button = Button.new()
	_entry_button.name = "PhoneEntry"
	_entry_button.text = ""
	_entry_button.anchor_left = 1.0
	_entry_button.anchor_top = 1.0
	_entry_button.anchor_right = 1.0
	_entry_button.anchor_bottom = 1.0
	_entry_button.offset_left = -64.0
	_entry_button.offset_top = -56.0
	_entry_button.offset_right = -16.0
	_entry_button.offset_bottom = -14.0
	TavernTheme.apply_pixel_theme(_entry_button, 12)
	PIXEL_THEME.style_button(_entry_button, PIXEL_THEME.GOLD)
	var entry_icon_holder := CenterContainer.new()
	entry_icon_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	entry_icon_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	entry_icon_holder.add_child(PixelIcons.rect(PixelIcons.Id.PHONE, 24))
	_entry_button.add_child(entry_icon_holder)
	_entry_button.pressed.connect(open_requested.emit)
	add_child(_entry_button)

	_unread_pill = _make_badge_pill(Vector2(31, -8))
	_unread_badge = _unread_pill.get_child(0) as Label
	_entry_button.add_child(_unread_pill)

	_overlay = Control.new()
	_overlay.name = "PhoneOverlay"
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	TavernTheme.apply_pixel_theme(_overlay, 12)
	add_child(_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.07, 0.14, 0.64)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.add_child(dim)

	_phone_panel = PanelContainer.new()
	_phone_panel.anchor_left = 1.0
	_phone_panel.anchor_top = 0.5
	_phone_panel.anchor_right = 1.0
	_phone_panel.anchor_bottom = 0.5
	_phone_panel.offset_left = -356.0
	_phone_panel.offset_top = -246.0
	_phone_panel.offset_right = -20.0
	_phone_panel.offset_bottom = 246.0
	_phone_panel.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(PIXEL_THEME.INK, PIXEL_THEME.COPPER, 2))
	_overlay.add_child(_phone_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	_phone_panel.add_child(margin)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	margin.add_child(outer)

	# 顶部听筒与返回/关闭像素图标栏（零“猫猫通讯”冗余字）
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	outer.add_child(top)

	var back_button := Button.new()
	back_button.custom_minimum_size = Vector2(34, 28)
	PIXEL_THEME.style_button(back_button, PIXEL_THEME.COPPER)
	var b_center := CenterContainer.new()
	b_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b_center.add_child(PixelIcons.rect(PixelIcons.Id.BACK, 16))
	back_button.add_child(b_center)
	back_button.pressed.connect(back)
	top.add_child(back_button)

	# 像素手机顶部听筒格栅装饰
	var speaker_wrap := CenterContainer.new()
	speaker_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speaker_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var speaker := ColorRect.new()
	speaker.custom_minimum_size = Vector2(56, 4)
	speaker.color = Color("3a456e")
	speaker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speaker_wrap.add_child(speaker)
	top.add_child(speaker_wrap)

	var close_button := Button.new()
	close_button.custom_minimum_size = Vector2(34, 28)
	PIXEL_THEME.style_button(close_button, PIXEL_THEME.DANGER)
	var c_center := CenterContainer.new()
	c_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c_center.add_child(PixelIcons.rect(PixelIcons.Id.CLOSE, 16))
	close_button.add_child(c_center)
	close_button.pressed.connect(close_requested.emit)
	top.add_child(close_button)

	_home = VBoxContainer.new()
	_home.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_home.add_theme_constant_override("separation", 10)
	outer.add_child(_home)

	var postcard_frame := PanelContainer.new()
	postcard_frame.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(PIXEL_THEME.PANEL, PIXEL_THEME.COPPER, 1))
	postcard_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var postcard := TextureRect.new()
	postcard.texture = preload("res://assets/cat_bar/ui/station_postcard.png")
	postcard.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	postcard.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	postcard.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	postcard.custom_minimum_size.y = 118
	postcard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	postcard_frame.add_child(postcard)
	_home.add_child(postcard_frame)

	var app_grid := GridContainer.new()
	app_grid.columns = 2
	app_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	app_grid.add_theme_constant_override("h_separation", 10)
	app_grid.add_theme_constant_override("v_separation", 10)
	_home.add_child(app_grid)

	_add_app_tile(app_grid, "微信", PixelIcons.Id.WECHAT, true, open_wechat)
	_add_app_tile(app_grid, "打车", PixelIcons.Id.TAXI, false, press_unavailable_app.bind("打车"))
	_add_app_tile(app_grid, "小红书", PixelIcons.Id.NOTEBOOK_APP, false, press_unavailable_app.bind("小红书"))
	_add_app_tile(app_grid, "拍照", PixelIcons.Id.CAMERA, false, press_unavailable_app.bind("拍照"))

	_lock_toast = HBoxContainer.new()
	_lock_toast.alignment = BoxContainer.ALIGNMENT_CENTER
	_lock_toast.custom_minimum_size.y = 18
	_lock_toast.modulate.a = 0.0
	_lock_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lock_toast.add_child(PixelIcons.rect(PixelIcons.Id.LOCK, 14))
	_home.add_child(_lock_toast)

	_page_host = MarginContainer.new()
	_page_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(_page_host)
	_wechat_view = WechatView.new()
	_wechat_view.visible = false
	_page_host.add_child(_wechat_view)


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
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	pill.add_theme_stylebox_override("panel", style)
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", TavernTheme.pixel_font())
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	pill.add_child(lbl)
	return pill


func _add_app_tile(parent: GridContainer, app_key: String, icon_id: PixelIcons.Id, available: bool, callback: Callable) -> void:
	var button := Button.new()
	button.name = "App_" + app_key
	button.text = ""
	button.custom_minimum_size = Vector2(140, 112)
	button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	PIXEL_THEME.style_button(button, PIXEL_THEME.WECHAT_GREEN if available else PIXEL_THEME.WOOD, not available)
	button.pressed.connect(callback)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var app_icon := PixelIcons.rect(icon_id, 38 if available else 32, Color.WHITE if available else Color(0.72, 0.76, 0.88, 0.55))
	center.add_child(app_icon)
	button.add_child(center)

	if available:
		_home_unread_pill = _make_badge_pill(Vector2(98, 12))
		_home_unread_label = _home_unread_pill.get_child(0) as Label
		button.add_child(_home_unread_pill)
	else:
		var lock_icon := PixelIcons.rect(PixelIcons.Id.LOCK, 18)
		lock_icon.anchor_left = 1.0
		lock_icon.anchor_top = 1.0
		lock_icon.anchor_right = 1.0
		lock_icon.anchor_bottom = 1.0
		lock_icon.offset_left = -28.0
		lock_icon.offset_top = -28.0
		lock_icon.offset_right = -10.0
		lock_icon.offset_bottom = -10.0
		button.add_child(lock_icon)
		_lock_locks[app_key] = lock_icon
	parent.add_child(button)


func _show_home() -> void:
	_page_stack = [&"home"]
	_home.visible = true
	_page_host.visible = false
	_wechat_view.visible = false
	_status_text = ""


func _update_badge() -> void:
	var unread := _service.state.unread_total() if _service != null else 0
	if _unread_pill != null and _unread_badge != null:
		_unread_pill.visible = unread > 0
		_unread_badge.text = str(unread) if unread > 0 else ""
	if _home_unread_pill != null and _home_unread_label != null:
		_home_unread_pill.visible = unread > 0
		_home_unread_label.text = str(unread) if unread > 0 else ""

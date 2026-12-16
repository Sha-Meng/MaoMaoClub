extends Control
class_name HudView

## 桌面酒馆外场界面：安静常驻资产条、无歧义场景指引、独立研发木招，以及五页清爽街铺账本。
## 采用“单行核心信息 + 选中行展开自然中文详情”的分层呈现，不使用工程简写、不堆同款方框、不依赖悬停弹窗。

signal minimize_requested
signal quit_requested
signal scale_requested(value: float)
signal layout_edited
signal interaction_changed
signal research_requested(target: String)
signal sfx_requested(cue: StringName)

const TABS: Array[String] = ["酒单", "研发", "猫猫", "建造", "经营"]
const TAB_ICONS: Array[PixelIcons.Id] = [
	PixelIcons.Id.MENU,
	PixelIcons.Id.RESEARCH,
	PixelIcons.Id.CAT,
	PixelIcons.Id.BUILD,
	PixelIcons.Id.BUSINESS,
]
const PANEL_SIZE := Vector2(448.0, 272.0)
const MIN_PANEL_HEIGHT: float = 138.0
const ULTRA_COMPACT_THRESHOLD: float = 204.0
const TEXT: Color = TavernTheme.TEXT
const DIM: Color = TavernTheme.MUTED
const GOOD: Color = TavernTheme.SAGE
const WARN: Color = TavernTheme.CORAL
const GOLD: Color = TavernTheme.GOLD
const CYAN: Color = TavernTheme.CYAN
const SCALES: Array[float] = [0.8, 1.0, 1.2]
const SHIFT_TOAST_SECONDS: float = 2.4


class PixelGauge:
	extends Control
	var ratio: float = 0.0
	var fill_color: Color = TavernTheme.GOLD
	var edge_color: Color = TavernTheme.BRASS

	func _init(w: float, h: float, fill: Color, edge: Color = TavernTheme.BRASS) -> void:
		custom_minimum_size = Vector2(w, h)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		fill_color = fill
		edge_color = edge

	func set_value(val: float, tint: Color = fill_color) -> void:
		ratio = clampf(val, 0.0, 1.0)
		fill_color = tint
		queue_redraw()

	func _draw() -> void:
		TavernTheme.draw_pixel_bar(self, Rect2(Vector2.ZERO, size), ratio, fill_color, TavernTheme.DEEP, edge_color)


class MenuSlotPegs:
	extends Control
	var used_count: int = 1
	var max_count: int = TavernCatalog.MENU_LIMIT

	func _init(used: int, cap: int = TavernCatalog.MENU_LIMIT) -> void:
		used_count = used
		max_count = cap
		custom_minimum_size = Vector2(float(cap) * 9.0, 10.0)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		for i: int in max_count:
			var r := Rect2(float(i) * 9.0, 1.0, 7.0, 8.0)
			if i < used_count:
				draw_rect(r, TavernTheme.OUTLINE)
				draw_rect(r.grow(-1.0), TavernTheme.GOLD)
				draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(3, 2)), Color.WHITE)
			else:
				draw_rect(r, TavernTheme.DEEP)
				draw_rect(r, TavernTheme.RIM, false, 1.0)


var simulation: TavernSimulation
var world: TavernWorldView
var selected_id: String = ""
var panel_open: bool = false
var peek_mode: bool = false
var _last_copied_card: String = ""
var _dock_right: bool = false
var _plate: PanelContainer
var _plate_coin: Label
var _plate_lv: Label
var _plate_xp: PixelGauge
var _plate_prosperity: Label
var _plate_lamps: Array[ColorRect] = []
var _plate_phase_icon: TextureRect
var _plate_clock: Label
var _banner: PanelContainer
var _banner_box: HBoxContainer
var _banner_key: String = ""
var _pointer_cue: TextureRect
var _toast: PanelContainer
var _toast_label: Label
var _panel: PanelContainer
var _header_lv: Label
var _header_xp: PixelGauge
var _header_alert: Label
var _wallet: Label
var _pinned: VBoxContainer
var _pinned_bottom: VBoxContainer
var _scroll: ScrollContainer
var _content: VBoxContainer
var _tab_buttons: Dictionary = {}
var _tab_alerts: Dictionary = {}
var _tab: String = "酒单"
var _signature: String = ""
var _updaters: Array[Callable] = []
var _elapsed: float = 0.0
var _anim_clock: float = 0.0
var _plate_hold: float = 0.0
var _toasts: Array[String] = []
var _toast_left: float = 0.0
var _toast_is_shift: bool = false
var _dirty: bool = true
var _bench: Button
var _peek_pill: Button
var _peek_label: Label
var _peek_start_coins: int = 0
var _peek_start_served: int = 0

var _was_hard_closed: bool = false
var _awaiting_reopen_sale: bool = false
var _reopen_wait_left: float = 0.0
var _sales_at_reopen: int = 0

var _focus_menu_drink: String = ""
var _focus_research_drink: String = ""
var _focus_cat_uid: int = 0
var _focus_decor_id: String = ""
var _stats_subview: int = 0
var _reset_scroll_next_build: bool = false
var _panel_column: VBoxContainer
var _header_row: HBoxContainer
var _tabs_row: HBoxContainer
var _compact_tail_box: HBoxContainer
var _compact_lv_box: HBoxContainer
var _compact_lv_lbl: Label
var _close_btn: Button
var _target_panel_height: float = PANEL_SIZE.y
var _compact_panel: bool = false
var _ultra_compact_panel: bool = false
var _placed_strip_rects: Array[Rect2] = []
var _last_win_size: Vector2i = Vector2i.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(TavernLayout.DEFAULT_WIDTH, TavernLayout.HEIGHT)
	TavernTheme.apply_pixel_theme(self, 12)


func configure(model: TavernSimulation, world_view: TavernWorldView) -> void:
	simulation = model
	world = world_view
	size = Vector2(simulation.layout.width, TavernLayout.HEIGHT)
	_was_hard_closed = _is_hard_closed()
	_build_plate()
	_build_banner()
	_build_toast()
	_build_bench()
	_build_peek_pill()
	_pointer_cue = PixelIcons.rect(PixelIcons.Id.HAND_HOLD, 22)
	_pointer_cue.visible = false
	add_child(_pointer_cue)
	_build_panel()
	simulation.progress.changed.connect(_mark_dirty)
	simulation.layout_changed.connect(_mark_dirty)
	simulation.notice.connect(show_toast)
	simulation.reward_earned.connect(_on_sale_reward)
	_select_tab(_default_tab())
	set_panel_open(false)
	refresh()


func _is_hard_closed() -> bool:
	return simulation != null and (simulation.open_bar_slots() == 0 or simulation.layout.sets.is_empty())


func _on_sale_reward(_coins: int, _xp: int, _point: Vector2) -> void:
	if _awaiting_reopen_sale and simulation.progress.served_total > _sales_at_reopen:
		_awaiting_reopen_sale = false
		_reopen_wait_left = 0.0
		if _toast_is_shift and not _toasts.is_empty():
			_toasts.pop_front()
			_toast_is_shift = false
			_toast_left = 3.2 if not _toasts.is_empty() else 0.0
	_dirty = true


func _sync_reopen_tracking() -> void:
	if simulation == null:
		return
	var closed_now: bool = _is_hard_closed()
	if closed_now:
		if not _was_hard_closed and _toast_is_shift and not _toasts.is_empty():
			_toasts.pop_front()
			_toast_is_shift = false
			_toast_left = 3.2 if not _toasts.is_empty() else 0.0
		_was_hard_closed = true
		_awaiting_reopen_sale = false
		_reopen_wait_left = 0.0
	elif _was_hard_closed:
		_was_hard_closed = false
		_awaiting_reopen_sale = true
		_reopen_wait_left = 20.0
		_sales_at_reopen = simulation.progress.served_total
	elif _awaiting_reopen_sale and simulation.progress.served_total > _sales_at_reopen:
		_awaiting_reopen_sale = false
		_reopen_wait_left = 0.0


func _mark_dirty() -> void:
	_sync_reopen_tracking()
	_dirty = true


func _physical_scale() -> Vector2:
	if DisplayServer.get_name() != "headless" and is_inside_tree():
		var win := get_window()
		if win != null and win.size.x > 0 and win.size.y > 0 and size.x > 0.0 and size.y > 0.0:
			return Vector2(float(win.size.x) / size.x, float(win.size.y) / size.y)
	return Vector2.ONE


func _compute_ui_scale(px: Vector2) -> Vector2:
	if px.x < 0.99 or px.y < 0.99:
		var max_z: float = (size.y - 4.0) / MIN_PANEL_HEIGHT
		return Vector2(
			clampf(1.0 / maxf(0.1, px.x), 1.0, max_z),
			clampf(1.0 / maxf(0.1, px.y), 1.0, max_z)
		)
	return Vector2.ONE


func _snap_ui_pos(p: Vector2, px: Vector2) -> Vector2:
	var sx: float = maxf(0.1, px.x)
	var sy: float = maxf(0.1, px.y)
	return Vector2(roundf(p.x * sx) / sx, roundf(p.y * sy) / sy)


func _canvas_rect(ctrl: Control) -> Rect2:
	return Rect2(ctrl.position, ctrl.size * ctrl.scale)


func _apply_panel_density() -> void:
	if _panel_column == null:
		return
	_panel_column.add_theme_constant_override("separation", 1 if _ultra_compact_panel else (2 if _compact_panel else 3))
	if _pinned != null:
		_pinned.add_theme_constant_override("separation", 1 if _compact_panel else 2)
	if _content != null:
		_content.add_theme_constant_override("separation", 1 if _compact_panel else 2)
	if _header_row != null and _tabs_row != null and _compact_tail_box != null:
		if _ultra_compact_panel:
			_header_row.visible = false
			if _compact_lv_box != null:
				_compact_lv_box.visible = true
			if _compact_tail_box.get_parent() != _tabs_row:
				_compact_tail_box.get_parent().remove_child(_compact_tail_box)
				_tabs_row.add_child(_compact_tail_box)
		else:
			_header_row.visible = true
			if _compact_lv_box != null:
				_compact_lv_box.visible = false
			if _compact_tail_box.get_parent() != _header_row:
				_compact_tail_box.get_parent().remove_child(_compact_tail_box)
				_header_row.add_child(_compact_tail_box)
	var panel_sb := _panel.get_theme_stylebox("panel") as StyleBox
	if panel_sb != null:
		panel_sb.content_margin_top = 2 if _ultra_compact_panel else 4
		panel_sb.content_margin_bottom = 2 if _ultra_compact_panel else 4
	if _close_btn != null:
		_close_btn.custom_minimum_size = Vector2(21, 18) if _ultra_compact_panel else Vector2(24, 20)
	for key: String in _tab_buttons:
		var btn := _tab_buttons[key] as Button
		if btn != null:
			btn.custom_minimum_size.y = 18.0 if _ultra_compact_panel else (22.0 if _compact_panel else 24.0)
	_signature = ""


func set_canvas_width(width: float) -> void:
	size = Vector2(width, TavernLayout.HEIGHT)
	refresh()


func _process(delta: float) -> void:
	if simulation == null:
		return
	if DisplayServer.get_name() != "headless" and is_inside_tree():
		var win_sz: Vector2i = get_window().size
		if win_sz != _last_win_size:
			_last_win_size = win_sz
			_dirty = true
	_anim_clock += delta
	_plate_hold = maxf(0.0, _plate_hold - delta)
	if _reopen_wait_left > 0.0:
		_reopen_wait_left = maxf(0.0, _reopen_wait_left - delta)
		if _reopen_wait_left == 0.0:
			_awaiting_reopen_sale = false
			_dirty = true
	if _toast_left > 0.0:
		_toast_left -= delta
		if _toast_left <= 0.0:
			_toasts.pop_front()
			_toast_is_shift = false
			_toast_left = 3.2 if not _toasts.is_empty() else 0.0
			interaction_changed.emit()
	_panel.modulate.a = 0.3 if _carrying_cat() else 1.0
	if _pointer_cue != null and _pointer_cue.visible:
		_update_pointer_cue()
	_elapsed += delta
	if _dirty or _elapsed >= 0.15:
		_elapsed = 0.0
		refresh()


# --- 图标资产牌、场景指引与通知 -----------------------------------------------

func _build_plate() -> void:
	_plate = PanelContainer.new()
	_plate.name = "AssetPlate"
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(TavernTheme.DEEP, TavernTheme.BRASS, 1))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(row)
	row.add_child(PixelIcons.rect(PixelIcons.Id.COIN, 14))
	_plate_coin = _inline_label(row, GOLD)
	row.add_child(PixelIcons.rect(PixelIcons.Id.STAR, 14))
	_plate_lv = _inline_label(row, TEXT)
	_plate_xp = PixelGauge.new(28.0, 8.0, GOOD, TavernTheme.RIM)
	row.add_child(_plate_xp)
	row.add_child(PixelIcons.rect(PixelIcons.Id.SPARKLE, 14))
	_plate_prosperity = _inline_label(row, CYAN)
	var lamp_row := HBoxContainer.new()
	lamp_row.add_theme_constant_override("separation", 2)
	lamp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lamp_row)
	for _i: int in TavernSimulation.STAMPS_PER_BONUS:
		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(5, 8)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lamp_row.add_child(dot)
		_plate_lamps.append(dot)
	_plate_phase_icon = PixelIcons.rect(PixelIcons.Id.MOON, 14)
	row.add_child(_plate_phase_icon)
	_plate_clock = _inline_label(row, DIM)
	add_child(_plate)


func _build_banner() -> void:
	_banner = PanelContainer.new()
	_banner.name = "TutorialBanner"
	_banner.mouse_filter = Control.MOUSE_FILTER_STOP
	_banner.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_banner.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(TavernTheme.PANEL_RAISED, GOLD, 1))
	_banner.gui_input.connect(_on_banner_input)
	_banner_box = HBoxContainer.new()
	_banner_box.add_theme_constant_override("separation", 4)
	_banner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_child(_banner_box)
	add_child(_banner)


func _on_banner_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_LEFT or not mb.pressed:
		return
	var state := _tutorial_state()
	if state in ["closed_both", "staff_bar"]:
		show_tab("猫猫")
	elif state in ["place_table", "step_3"]:
		show_tab("建造")
	elif state == "step_1":
		research_requested.emit("pine_lager" if simulation.progress.can_research("pine_lager") else "")
	elif state == "step_2":
		show_tab("酒单")
	elif state == "step_0" or state.begins_with("step_4"):
		show_tab("经营")
	accept_event()


func _build_toast() -> void:
	_toast = PanelContainer.new()
	_toast.name = "Toast"
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(TavernTheme.PANEL, CYAN, 1))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.add_child(row)
	row.add_child(PixelIcons.rect(PixelIcons.Id.SPARKLE, 14))
	_toast_label = _inline_label(row, TEXT)
	add_child(_toast)


func _build_bench() -> void:
	_bench = Button.new()
	_bench.name = "OpenWorkshop"
	_bench.size = Vector2(68, 30)
	TavernTheme.style_button(_bench, false, GOLD)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bench.add_child(row)
	row.add_child(PixelIcons.rect(PixelIcons.Id.RESEARCH, 16))
	_inline_label(row, GOLD).text = "研发"
	_bench.pressed.connect(research_requested.emit.bind(""))
	add_child(_bench)


func _build_peek_pill() -> void:
	_peek_pill = Button.new()
	_peek_pill.name = "PeekRestorePill"
	_peek_pill.visible = false
	_peek_pill.custom_minimum_size = Vector2(158, 26)
	TavernTheme.style_button(_peek_pill, true, GOLD)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_peek_pill.add_child(row)
	row.add_child(PixelIcons.rect(PixelIcons.Id.CAT, 14))
	_peek_label = _inline_label(row, TavernTheme.DEEP)
	_peek_label.text = "窥屏+0金·0杯 ▸展开"
	_peek_pill.pressed.connect(func() -> void: set_peek_mode(false))
	add_child(_peek_pill)


func set_peek_mode(enabled: bool) -> void:
	if peek_mode == enabled:
		return
	peek_mode = enabled
	if enabled:
		_peek_start_coins = simulation.progress.coins if (simulation != null and simulation.progress != null) else 0
		_peek_start_served = simulation.progress.served_total if (simulation != null and simulation.progress != null) else 0
		panel_open = false
		if _panel != null:
			_panel.visible = false
		if world != null:
			world.edit_mode = false
			world.set_peek_hidden(true)
		sfx_requested.emit(&"ui_tab")
	else:
		if world != null:
			world.set_peek_hidden(false)
		sfx_requested.emit(&"door_chime")
		if simulation != null and simulation.progress != null:
			var dc: int = maxi(0, simulation.progress.coins - _peek_start_coins)
			var ds: int = maxi(0, simulation.progress.served_total - _peek_start_served)
			if dc > 0 or ds > 0:
				_show_shift_toast("窥屏期间售出 %d 杯，进账 +%d 金币！" % [ds, dc])
			else:
				_show_shift_toast("已恢复街面酒馆视图")
	_signature = ""
	refresh()
	interaction_changed.emit()


func show_toast(message: String) -> void:
	if message.is_empty():
		return
	if not panel_open and _is_hard_closed() and ExteriorHudPresenter.is_synonymous_closed_notice(message, simulation):
		return
	if not _toasts.is_empty() and _toasts.back() == message:
		return
	_toasts.append(message)
	if _toasts.size() > 3:
		_toasts.pop_front()
	if _toast_left <= 0.0:
		_toast_left = 3.2
		_toast_is_shift = false
	_dirty = true
	interaction_changed.emit()


## 换岗反馈直接替换上一条排班短提示，只停留 2.4 秒，避免连续点选排班在屋顶排队挂留太久。
func _show_shift_toast(message: String) -> void:
	if message.is_empty():
		return
	if _toast_is_shift and not _toasts.is_empty():
		_toasts[0] = message
	else:
		_toasts.push_front(message)
		if _toasts.size() > 3:
			_toasts.pop_back()
	_toast_is_shift = true
	_toast_left = SHIFT_TOAST_SECONDS
	_dirty = true
	interaction_changed.emit()


func pulse_assets() -> void:
	_plate_hold = 2.5


func clock_short() -> String:
	var left: int = int(ceil(simulation.phase_left()))
	return "%d:%02d" % [left / 60, left % 60]


func _tutorial_state() -> String:
	var progress: TavernProgress = simulation.progress
	var no_bar: bool = simulation.open_bar_slots() == 0
	var no_table: bool = simulation.layout.sets.is_empty()
	if no_bar and no_table:
		return "closed_both"
	if no_bar:
		return "staff_bar"
	if no_table:
		return "place_table"
	if not progress.tutorial_active():
		return ""
	if progress.tutorial_step == 4:
		return "step_4_%d" % simulation.lit_lamps()
	return "step_%d" % progress.tutorial_step


func _rebuild_tutorial_icons(state: String) -> void:
	_clear_children(_banner_box)
	var is_stop: bool = state in ["closed_both", "staff_bar", "place_table"]
	_banner.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(
		TavernTheme.WOOD_DARK if is_stop else TavernTheme.PANEL_RAISED,
		WARN if is_stop else GOLD,
		1
	))
	if state == "closed_both":
		_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.ALERT, 15))
		_inline_label(_banner_box, WARN).text = "暂停迎客：调酒窗无人且未摆餐桌"
		_inline_label(_banner_box, GOLD).text = "▸点此安排"
	elif state == "staff_bar":
		_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.SHAKER, 15))
		_inline_label(_banner_box, WARN).text = "暂停迎客：调酒窗无人"
		_inline_label(_banner_box, GOLD).text = "▸拖猫入窗或点此排班"
	elif state == "place_table":
		_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.CHAIR, 15))
		_inline_label(_banner_box, WARN).text = "暂停迎客：外场未摆餐桌"
		_inline_label(_banner_box, GOLD).text = "▸点此摆出桌椅"
	elif state == "step_0":
		_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.MENU, 15))
		_inline_label(_banner_box, TEXT).text = "已开张自动出杯 · 首杯售出赠"
		_banner_box.add_child(TavernIcon.make("material", "pine_bark", 15.0))
		_inline_label(_banner_box, GOLD).text = "松木皮×2"
	elif state == "step_1":
		_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.RESEARCH, 15))
		_inline_label(_banner_box, TEXT).text = "首杯赠料已到"
		_inline_label(_banner_box, GOLD).text = "▸点右侧「研发」试调新品"
	elif state == "step_2":
		_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.MENU, 15))
		_inline_label(_banner_box, TEXT).text = "新品已定稿"
		_inline_label(_banner_box, GOLD).text = "▸点吧台在「酒单」上架"
	elif state == "step_3":
		_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.SPARKLE, 15))
		_inline_label(_banner_box, TEXT).text = "点吧台去「建造」添置一件陈设，提高街景繁荣"
	elif state.begins_with("step_4"):
		var lit: int = simulation.lit_lamps()
		_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.LANTERN_LIT, 15))
		_inline_label(_banner_box, GOLD).text = "满堂彩 %d/5 杯" % lit
		_inline_label(_banner_box, TEXT).text = "· 满 5 杯当单双倍金币并赠原料"


func _update_pointer_cue() -> void:
	if _carrying_cat() or simulation == null:
		_pointer_cue.visible = false
		return
	var px := _physical_scale()
	var ui_s := _compute_ui_scale(px)
	_pointer_cue.scale = ui_s
	var state := _tutorial_state()
	var bob := roundf(sin(_anim_clock * 6.0) * 2.0)
	var shop: Rect2 = simulation.layout.shop_bounds()
	if state == "step_1" and _bench.visible and not panel_open:
		var bench_r := _canvas_rect(_bench)
		_pointer_cue.visible = true
		_pointer_cue.position = _snap_ui_pos(Vector2(bench_r.get_center().x - 11.0 * ui_s.x, maxf(2.0, bench_r.position.y - 23.0 * ui_s.y + bob)), px)
	elif state in ["closed_both", "staff_bar", "place_table", "step_2", "step_3"] and not panel_open:
		_pointer_cue.visible = true
		var cue_center_x: float = shop.position.x + (270.0 if state == "place_table" else 225.0)
		var sign_bottom_y: float = shop.position.y + 85.0 + (10.0 if state == "place_table" else 11.0) * ui_s.y + 2.0
		var cue_y: float = maxf(shop.position.y + 102.0, sign_bottom_y + 4.0) + bob
		_pointer_cue.position = _snap_ui_pos(Vector2(cue_center_x - 11.0 * ui_s.x, minf(size.y - 24.0 * ui_s.y, cue_y)), px)
	else:
		_pointer_cue.visible = false
	_sync_world_hud_occlusion()


func _sync_world_hud_occlusion() -> void:
	if world == null or _panel == null:
		return
	var hud_blocks: Array[Rect2] = []
	if panel_open:
		hud_blocks.append(_canvas_rect(_panel))
	if _bench != null and _bench.visible:
		hud_blocks.append(_canvas_rect(_bench))
	for strip_ctrl: PanelContainer in [_plate, _banner, _toast]:
		if strip_ctrl != null and strip_ctrl.visible:
			hud_blocks.append(_canvas_rect(strip_ctrl))
	if _pointer_cue != null and _pointer_cue.visible:
		hud_blocks.append(_canvas_rect(_pointer_cue))
	world.set_hud_occlusion_rects(hud_blocks)


func _place_strip(strip: PanelContainer, center_x: float, bottom: float) -> float:
	var px := _physical_scale()
	strip.reset_size()
	var strip_size: Vector2 = strip.get_combined_minimum_size()
	strip.size = strip_size
	var scaled_strip: Vector2 = strip_size * strip.scale
	var panel_r: Rect2 = _canvas_rect(_panel)
	var bench_r: Rect2 = _canvas_rect(_bench) if _bench != null else Rect2()
	var min_left := (panel_r.end.x + 8.0) if (panel_open and not _dock_right) else 4.0
	var right_bound := size.x - scaled_strip.x - 4.0
	if panel_open and _dock_right:
		right_bound = minf(right_bound, panel_r.position.x - scaled_strip.x - 8.0)
	if strip != _plate and _bench != null and _bench.visible and bottom > bench_r.position.y:
		right_bound = minf(right_bound, bench_r.position.x - scaled_strip.x - 8.0)
	var max_left := maxf(min_left, right_bound)
	var cand_x := clampf(center_x - scaled_strip.x * 0.5, min_left, max_left)
	var cand_y := maxf(2.0, bottom - scaled_strip.y)
	if strip != _plate and _bench != null and _bench.visible:
		if Rect2(Vector2(cand_x, cand_y), scaled_strip).intersects(bench_r.grow(2.0)):
			cand_y = maxf(2.0, bench_r.position.y - scaled_strip.y - 3.0)
	for prev_r: Rect2 in _placed_strip_rects:
		if Rect2(Vector2(cand_x, cand_y), scaled_strip).intersects(prev_r.grow(1.0)):
			var left_alt: float = prev_r.position.x - scaled_strip.x - 6.0
			if left_alt >= min_left:
				cand_x = left_alt
	strip.position = _snap_ui_pos(Vector2(cand_x, cand_y), px)
	_placed_strip_rects.append(Rect2(strip.position, scaled_strip))
	return strip.position.y - 2.0


func _carrying_cat() -> bool:
	return (world.is_dragging() or not simulation.dragged_object.is_empty()) and simulation.people.has(simulation.dragged_object)


func _refresh_plate_values() -> void:
	var progress: TavernProgress = simulation.progress
	var lv := progress.level()
	var rep := progress.reputation_rank()
	_plate_coin.text = str(progress.coins)
	_plate_lv.text = ("5级★%d" % rep) if rep > 0 else ("%d级" % lv)
	var ceiling := progress.xp_ceiling()
	if ceiling < 0:
		_plate_xp.set_value(maxf(0.08, progress.reputation_progress_ratio()), GOLD)
	else:
		var floor_xp: int = TavernCatalog.LEVEL_XP[clampi(lv - 1, 0, TavernCatalog.LEVEL_XP.size() - 1)]
		var span := maxi(1, ceiling - floor_xp)
		_plate_xp.set_value(float(progress.business_xp - floor_xp) / float(span), GOOD)
	_plate_prosperity.text = str(progress.prosperity)
	var lit := simulation.lit_lamps()
	for i: int in _plate_lamps.size():
		_plate_lamps[i].color = (TavernTheme.NEON_PINK if lit >= 5 else CYAN) if i < lit else Color("303a63")
	var cur_w := simulation.current_weather()
	var plate_icon_id := PixelIcons.Id.RAIN if cur_w == "rain" else (
		PixelIcons.Id.SPARKLE if (cur_w == "firefly" and simulation.is_night()) else (
			PixelIcons.Id.MOON if simulation.is_night() else PixelIcons.Id.SUN
		)
	)
	_plate_phase_icon.texture = PixelIcons.tex(plate_icon_id)
	var f_clock := progress.focus_clock_text()
	_plate_clock.text = (clock_short() + " · 专注" + f_clock) if not f_clock.is_empty() else clock_short()


func refresh() -> void:
	if _panel == null:
		return
	_dirty = false
	if texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var px := _physical_scale()
	var ui_s := _compute_ui_scale(px)
	if DisplayServer.get_name() != "headless" and is_inside_tree():
		var win := get_window()
		_last_win_size = win.size
		var use_logical_snap: bool = (px.x >= 0.99 and px.y >= 0.99)
		if win.snap_2d_transforms_to_pixel != use_logical_snap:
			win.snap_2d_transforms_to_pixel = use_logical_snap
		if win.snap_2d_vertices_to_pixel != use_logical_snap:
			win.snap_2d_vertices_to_pixel = use_logical_snap
	for ctrl: Control in [_panel, _plate, _banner, _toast, _bench, _peek_pill]:
		if ctrl != null and ctrl.scale != ui_s:
			ctrl.scale = ui_s
	if peek_mode:
		_panel.visible = false
		_plate.visible = false
		_bench.visible = false
		_banner.visible = false
		_toast.visible = false
		if _pointer_cue != null:
			_pointer_cue.visible = false
		if _peek_pill != null:
			_peek_pill.visible = true
			var dc: int = maxi(0, simulation.progress.coins - _peek_start_coins)
			var ds: int = maxi(0, simulation.progress.served_total - _peek_start_served)
			if simulation.progress.is_focus_active():
				_peek_label.text = "专注%s · +%d金 ▸展开" % [simulation.progress.focus_clock_text(), dc]
			else:
				_peek_label.text = ("猫馆歇业 · ▸展开" if (_is_hard_closed() and ds == 0) else ("窥屏+%d金·%d杯 ▸展开" % [dc, ds]))
			var text_w := TavernTheme.pixel_font().get_string_size(_peek_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			var pill_sz := Vector2(maxf(158.0, roundf(text_w + 38.0)), 26.0)
			_peek_pill.custom_minimum_size = pill_sz
			_peek_pill.size = pill_sz
			var scaled_pill := pill_sz * ui_s
			_peek_pill.position = _snap_ui_pos(Vector2(maxf(6.0, size.x - scaled_pill.x - 12.0), maxf(4.0, size.y - scaled_pill.y - 6.0)), px)
		if world != null:
			world.set_panel_occlusion_rect(Rect2())
			world.set_hud_occlusion_rects([])
		return
	elif _peek_pill != null:
		_peek_pill.visible = false
	var avail_unscaled_h: float = floorf((size.y - 1.0) / ui_s.y)
	_target_panel_height = clampf(minf(PANEL_SIZE.y, avail_unscaled_h), MIN_PANEL_HEIGHT, PANEL_SIZE.y)
	var want_compact: bool = _target_panel_height < 245.0
	var want_ultra: bool = _target_panel_height < ULTRA_COMPACT_THRESHOLD
	if want_compact != _compact_panel or want_ultra != _ultra_compact_panel:
		_compact_panel = want_compact
		_ultra_compact_panel = want_ultra
		_apply_panel_density()
	_panel.custom_minimum_size = Vector2(PANEL_SIZE.x, _target_panel_height)
	_panel.size = Vector2(PANEL_SIZE.x, _target_panel_height)

	_placed_strip_rects.clear()
	_sync_reopen_tracking()
	var shop: Rect2 = simulation.layout.shop_bounds()
	var stack_bottom: float = shop.position.y - 4.0
	var clear_view: bool = _carrying_cat()
	var panel_w: float = maxf(PANEL_SIZE.x, _panel.size.x) * ui_s.x
	var panel_h_scaled: float = _panel.size.y * ui_s.y
	var panel_y: float = _snap_ui_pos(Vector2(0.0, maxf(1.0, (size.y - panel_h_scaled) * 0.5)), px).y
	var clean_left: float = world.object_bounds(TavernWorldView.CLEANING).position.x
	_dock_right = clean_left < panel_w + 14.0
	if not _dock_right:
		_panel.position = _snap_ui_pos(Vector2(clampf(clean_left - panel_w - 10.0, 6.0, maxf(6.0, size.x - panel_w - 6.0)), panel_y), px)
	_plate.visible = not clear_view and (panel_open or world.shop_hovered or _plate_hold > 0.0)
	if _plate.visible:
		_refresh_plate_values()
		stack_bottom = _place_strip(_plate, shop.get_center().x, stack_bottom)
	_bench.visible = not clear_view
	var bench_x := maxf(shop.end.x + 14.0, (_plate.position.x + _plate.size.x + 8.0) if _plate.visible else 0.0)
	_bench.position = Vector2(roundf(clampf(bench_x, 4.0, size.x - _bench.size.x - 4.0)), roundf(maxf(4.0, shop.position.y - 34.0)))
	if ui_s != Vector2.ONE:
		var plate_r := _canvas_rect(_plate)
		var bench_sz := _bench.size * ui_s
		var scaled_bx := maxf(shop.end.x + 14.0, (plate_r.end.x + 8.0) if _plate.visible else 0.0)
		var scaled_by := maxf(2.0, shop.position.y - bench_sz.y - 4.0)
		if _dock_right and panel_open and (scaled_bx + bench_sz.x + 8.0 + panel_w > size.x - 6.0):
			scaled_bx = maxf(4.0, shop.end.x - bench_sz.x)
			_bench.position = _snap_ui_pos(Vector2(scaled_bx, scaled_by), px)
			if _plate.visible and _canvas_rect(_plate).intersects(_canvas_rect(_bench).grow(4.0)):
				_plate.position = _snap_ui_pos(Vector2(maxf(4.0, _bench.position.x - plate_r.size.x - 8.0), _plate.position.y), px)
		else:
			_bench.position = _snap_ui_pos(Vector2(clampf(scaled_bx, 4.0, maxf(4.0, size.x - bench_sz.x - 4.0)), scaled_by), px)
	if _dock_right:
		var bench_r := _canvas_rect(_bench)
		var bench_clear_x: float = (bench_r.end.x + 8.0) if (_bench.visible and bench_r.end.x > shop.end.x + 2.0) else 0.0
		var right_x := maxf(shop.end.x + 14.0, bench_clear_x)
		_panel.position = _snap_ui_pos(Vector2(clampf(right_x, 6.0, maxf(6.0, size.x - panel_w - 6.0)), panel_y), px)
	world.set_panel_occlusion_rect(_canvas_rect(_panel) if panel_open else Rect2())

	var tut_state: String = _tutorial_state()
	# 展开面板时隐去屋顶横幅，消除画面内外两处同时重复“停业”
	_banner.visible = not clear_view and not panel_open and not tut_state.is_empty()
	if _banner.visible:
		if tut_state != _banner_key:
			_banner_key = tut_state
			_rebuild_tutorial_icons(tut_state)
		stack_bottom = _place_strip(_banner, shop.get_center().x, stack_bottom)
		if _is_hard_closed():
			while not _toasts.is_empty() and ExteriorHudPresenter.is_synonymous_closed_notice(_toasts[0], simulation):
				_toasts.pop_front()
				_toast_is_shift = false
				_toast_left = 3.2 if not _toasts.is_empty() else 0.0
	_toast.visible = not clear_view and not _toasts.is_empty()
	if _toast.visible:
		_toast_label.text = _toasts[0]
		_place_strip(_toast, shop.get_center().x, stack_bottom)
	_update_pointer_cue()
	_sync_world_hud_occlusion()
	_refresh_tab_badges()
	if not panel_open:
		return
	_refresh_panel_header()
	var signature: String = _tab + "|" + _tab_signature()
	if signature != _signature:
		_signature = signature
		_rebuild_tab()
	for updater: Callable in _updaters:
		updater.call()


func _refresh_panel_header() -> void:
	var progress: TavernProgress = simulation.progress
	var lv: int = progress.level()
	var rep: int = progress.reputation_rank()
	_header_lv.text = ("5级·声望★%d" % rep) if rep > 0 else ("%d级" % lv)
	if _compact_lv_lbl != null:
		_compact_lv_lbl.text = ("★%d" % rep) if rep > 0 else ("%d级" % lv)
	var ceiling: int = progress.xp_ceiling()
	if ceiling < 0:
		_header_xp.set_value(maxf(0.08, progress.reputation_progress_ratio()), GOLD)
	else:
		var floor_xp: int = TavernCatalog.LEVEL_XP[clampi(lv - 1, 0, TavernCatalog.LEVEL_XP.size() - 1)]
		_header_xp.set_value(float(progress.business_xp - floor_xp) / float(maxi(1, ceiling - floor_xp)), GOOD)
	_wallet.text = str(progress.coins)
	var diag: Dictionary = ExteriorHudPresenter.diagnose_business(simulation, _awaiting_reopen_sale)
	var alert_txt: String = str(diag["header_alert"])
	# 经营页自身已在首屏完整写出停业/异常原因，抬头不重复挂同一警告
	_header_alert.visible = not alert_txt.is_empty() and _tab != "经营"
	if _header_alert.visible:
		_header_alert.text = alert_txt
		_header_alert.add_theme_color_override("font_color", WARN if str(diag["severity"]) == "stop" else GOLD)


func _refresh_tab_badges() -> void:
	if _tab_alerts.is_empty():
		return
	# 同一时刻至多在最直接的单一目标页签亮起提醒点，绝不同时点亮多个三角造成误导
	var target_tab := ""
	var badge_color := WARN
	if simulation.open_bar_slots() == 0:
		target_tab = "猫猫"
	elif simulation.layout.sets.is_empty():
		target_tab = "建造"
	elif simulation.station_cat("clean_0") == null and int(ExteriorHudPresenter.live_seat_counts(simulation)["dirty"]) >= 2:
		target_tab = "猫猫"
	elif int(simulation.progress.unclaimed_honor_summary()["count"]) > 0:
		target_tab = "经营"
		badge_color = GOLD
	for tab_name: String in _tab_alerts:
		var badge := _tab_alerts[tab_name] as ColorRect
		badge.visible = (tab_name == target_tab and _tab != target_tab)
		if badge.visible:
			badge.color = badge_color


func interaction_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if _panel == null:
		return rects
	if peek_mode:
		if _peek_pill != null and _peek_pill.visible:
			rects.append(_canvas_rect(_peek_pill).grow(2.0))
		return rects
	if panel_open:
		rects.append(_canvas_rect(_panel).grow(2.0))
	if _bench.visible:
		rects.append(_canvas_rect(_bench).grow(2.0))
	if _pointer_cue != null and _pointer_cue.visible:
		rects.append(_canvas_rect(_pointer_cue).grow(4.0))
	for strip: PanelContainer in [_plate, _banner, _toast]:
		if strip.visible:
			rects.append(_canvas_rect(strip).grow(2.0))
	return rects


# --- 街铺五页木账本框架 -------------------------------------------------------

func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.name = "TavernPanel"
	_panel.custom_minimum_size = PANEL_SIZE
	_panel.size = PANEL_SIZE
	_panel.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(TavernTheme.PANEL, TavernTheme.BRASS, 2))
	add_child(_panel)
	var column := VBoxContainer.new()
	_panel_column = column
	column.add_theme_constant_override("separation", 3)
	_panel.add_child(column)

	var header := HBoxContainer.new()
	_header_row = header
	header.add_theme_constant_override("separation", 5)
	column.add_child(header)
	header.add_child(PixelIcons.rect(PixelIcons.Id.STAR, 14))
	_header_lv = _inline_label(header, GOLD)
	_header_xp = PixelGauge.new(36.0, 8.0, GOOD, TavernTheme.RIM)
	header.add_child(_header_xp)
	_header_alert = _inline_label(header, WARN)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)

	_compact_tail_box = HBoxContainer.new()
	_compact_tail_box.add_theme_constant_override("separation", 3)
	header.add_child(_compact_tail_box)
	_compact_lv_box = HBoxContainer.new()
	_compact_lv_box.add_theme_constant_override("separation", 2)
	_compact_lv_box.visible = false
	_compact_tail_box.add_child(_compact_lv_box)
	_compact_lv_box.add_child(PixelIcons.rect(PixelIcons.Id.STAR, 13))
	_compact_lv_lbl = _inline_label(_compact_lv_box, GOLD)
	_compact_tail_box.add_child(PixelIcons.rect(PixelIcons.Id.COIN, 14))
	_wallet = _inline_label(_compact_tail_box, GOLD)
	var close_btn := _icon_button("PanelClose", PixelIcons.Id.CLOSE, _compact_tail_box, Vector2(24, 20), 14)
	_close_btn = close_btn
	close_btn.pressed.connect(func() -> void: set_panel_open(false))

	var tabs := HBoxContainer.new()
	_tabs_row = tabs
	tabs.add_theme_constant_override("separation", 3)
	column.add_child(tabs)
	for idx: int in TABS.size():
		var title_text: String = TABS[idx]
		var tab_button := _button("Tab" + title_text, "", tabs)
		tab_button.custom_minimum_size = Vector2(0, 24)
		tab_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var box := _overlay_hbox(tab_button, 2)
		box.add_child(PixelIcons.rect(TAB_ICONS[idx], 14))
		var lbl := _inline_label(box, TEXT)
		lbl.name = "TabLabel"
		lbl.text = title_text
		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(5, 5)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = WARN
		dot.visible = false
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(dot)
		_tab_alerts[title_text] = dot
		tab_button.pressed.connect(_select_tab.bind(title_text))
		_tab_buttons[title_text] = tab_button

	_add_hairline(column, TavernTheme.BRASS)

	_pinned = VBoxContainer.new()
	_pinned.name = "PinnedTop"
	_pinned.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pinned.add_theme_constant_override("separation", 2)
	column.add_child(_pinned)

	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	TavernTheme.style_scroll(_scroll)
	_scroll.clip_contents = true
	_scroll.custom_minimum_size.x = 0.0
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	_content = VBoxContainer.new()
	_content.name = "Content"
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 2)
	_scroll.add_child(_content)

	_pinned_bottom = VBoxContainer.new()
	_pinned_bottom.name = "PinnedBottom"
	_pinned_bottom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pinned_bottom.add_theme_constant_override("separation", 1)
	_pinned_bottom.visible = false
	column.add_child(_pinned_bottom)


func _default_tab() -> String:
	if simulation.open_bar_slots() == 0:
		return "猫猫"
	if simulation.layout.sets.is_empty():
		return "建造"
	match simulation.progress.tutorial_step:
		1: return "研发"
		3: return "建造"
	return "酒单"


func _select_tab(title_text: String) -> void:
	var changed_tab: bool = _tab != title_text
	_tab = title_text
	if changed_tab:
		_reset_scroll_next_build = true
		if _scroll != null:
			_scroll.scroll_vertical = 0
		if panel_open:
			sfx_requested.emit(&"ui_tab")
	world.edit_mode = title_text == "建造" and panel_open
	for key: String in _tab_buttons:
		var button: Button = _tab_buttons[key] as Button
		var active: bool = key == _tab
		TavernTheme.style_button(button, active, GOLD if active else TavernTheme.RIM)
		var lbl := button.find_child("TabLabel", true, false) as Label
		if lbl != null:
			lbl.text = ("▸" + key) if active else key
			lbl.add_theme_color_override("font_color", TavernTheme.DEEP if active else TEXT)
	_signature = ""
	refresh()
	interaction_changed.emit()


func set_panel_open(value: bool) -> void:
	panel_open = value
	_panel.visible = value
	world.edit_mode = value and _tab == "建造"
	if not world.edit_mode:
		world.cancel_pointer()
	_signature = ""
	refresh()
	interaction_changed.emit()


func show_tab(title_text: String) -> void:
	if title_text == "经营":
		_stats_subview = 0
	if not panel_open:
		panel_open = true
		_panel.visible = true
	_select_tab(title_text)


func show_status(message: String) -> void:
	if not message.is_empty():
		show_toast(message)


func object_activated(id: String) -> void:
	selected_id = id
	if simulation.layout.decor.has(id):
		_focus_decor_id = id
	if simulation.people.has(id):
		simulation.click_person(id)
	elif id == TavernWorldView.SHOP:
		if panel_open and not _is_hard_closed():
			set_panel_open(false)
		else:
			show_tab(_default_tab())
	elif id == TavernWorldView.CLEANING:
		show_tab("猫猫")
	elif simulation.layout.sets.has(id) or simulation.layout.decor.has(id):
		show_tab("建造")
	_dirty = true


func set_selection(id: String) -> void:
	selected_id = id
	if simulation != null and simulation.layout.decor.has(id):
		_focus_decor_id = id
	_dirty = true


func _has_open_workshop_window() -> bool:
	var parent_node := get_parent()
	if parent_node == null:
		return false
	var ws := parent_node.get_node_or_null("DrinkWorkshopWindow") as Window
	return ws != null and not ws.is_queued_for_deletion() and ws.visible


func _unhandled_key_input(event: InputEvent) -> void:
	if _has_open_workshop_window():
		return
	if event.is_action_pressed("ui_cancel"):
		if peek_mode:
			set_peek_mode(false)
			get_viewport().set_input_as_handled()
			return
		set_panel_open(false)
		world.cancel_pointer()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		var key_ev := event as InputEventKey
		if not key_ev.pressed or key_ev.echo or key_ev.ctrl_pressed or key_ev.alt_pressed or key_ev.meta_pressed:
			return
		var focus_owner := get_viewport().gui_get_focus_owner()
		if focus_owner is LineEdit or focus_owner is TextEdit:
			return
		if handle_hotkey(key_ev.keycode):
			get_viewport().set_input_as_handled()


func handle_hotkey(keycode: Key) -> bool:
	if simulation == null or simulation.progress == null:
		return false
	match keycode:
		KEY_F1:
			if not simulation.progress.is_audio_muted():
				sfx_requested.emit(&"ui_click")
			show_toast("快捷键：1-5切页 · R研发 · J切歌 · W天气 · F7轮班 · F8窥屏 · F9伴工钟 · M静音")
			return true
		KEY_R:
			if not peek_mode:
				if not simulation.progress.is_audio_muted():
					sfx_requested.emit(&"ui_click")
				research_requested.emit("")
				return true
		KEY_J:
			var prog_j := simulation.progress
			if prog_j.is_audio_muted():
				prog_j.set_sfx_mode(TavernProgress.SFX_SOFT)
				prog_j.set_bgm_enabled(true)
			elif not prog_j.bgm_enabled:
				prog_j.set_bgm_enabled(true)
			else:
				prog_j.cycle_bgm_track()
			if not prog_j.is_audio_muted():
				sfx_requested.emit(&"ui_click")
			show_toast(prog_j.bgm_track_mood_line())
			_edited()
			return true
		KEY_W:
			var prog_w := simulation.progress
			prog_w.set_weather_mode((prog_w.weather_mode + 1) % TavernProgress.WEATHER_MODE_NAMES.size())
			if not prog_w.is_audio_muted():
				sfx_requested.emit(&"ui_click")
			show_toast("街区天气切至「%s」（偏好：%s）" % [
				simulation.weather_display_name(),
				TavernProgress.WEATHER_MODE_NAMES[prog_w.weather_mode]
			])
			_edited()
			return true
		KEY_F7:
			var do_rotate := simulation.progress.cats.size() > simulation.unlocked_station_count()
			_trigger_smart_roster(do_rotate)
			return true
		KEY_F8:
			set_peek_mode(not peek_mode)
			if not simulation.progress.is_audio_muted():
				sfx_requested.emit(&"ui_tab")
			return true
		KEY_F9:
			var next_m := simulation.progress.cycle_focus_timer()
			if not simulation.progress.is_audio_muted():
				sfx_requested.emit(&"ui_click")
			show_toast(("已开启 %d 分钟伴工专注钟（F8 可切窥屏陪伴）" % next_m) if next_m > 0 else "已停止伴工专注钟")
			_edited()
			return true
		KEY_M:
			var now_muted := simulation.progress.toggle_quick_mute()
			if not now_muted:
				sfx_requested.emit(&"ui_click")
			show_toast("桌面酒馆已静音（按 M 恢复音效）" if now_muted else ("已恢复酒馆音效（%s）" % simulation.progress.audio_preset_label()))
			_edited()
			return true
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
			if panel_open and not peek_mode:
				var idx := int(keycode) - int(KEY_1)
				if idx >= 0 and idx < TABS.size():
					show_tab(TABS[idx])
					return true
	return false


func _tab_signature() -> String:
	var progress: TavernProgress = simulation.progress
	var density_tag := "|c%d_u%d" % [int(_compact_panel), int(_ultra_compact_panel)]
	match _tab:
		"酒单":
			return "%s|%s|%s|%s|%s|%d%s" % [progress.recipes, progress.menu, progress.formulas, progress.infusions, progress.auto_infuse, progress.prosperity_level(), density_tag]
		"研发":
			return "%s|%d|%d%s" % [progress.recipes, progress.level(), progress.prosperity, density_tag]
		"猫猫":
			var parts: Array[String] = [str(progress.level())]
			for cat: TavernCat in progress.cats:
				parts.append("%d:%s:%d" % [cat.uid, cat.station, cat.level()])
			return ",".join(parts) + density_tag
		"建造":
			var looks: Array[String] = []
			for id: String in simulation.layout.sets:
				looks.append("%s:%d" % [id, int(simulation.layout.sets[id]["look"])])
			return "%s|%s|%s|%d|%d|%d|%d|%s%s" % [looks, progress.decor_owned, simulation.layout.decor.keys(), progress.level(),
				progress.prosperity, progress.max_table_look(), progress.table_sets_owned, selected_id, density_tag]
		"经营":
			var sub_tag := ("sub1_%d_%d" % [progress.served_total, int(progress.has_offline_report())]) if _stats_subview == 1 else ("sub0_%d" % int(progress.has_offline_report()))
			return "%s|%s|%d|%d|%s|m%d_v%d_r%d_%d%s" % [
				simulation.is_night(), simulation.display_scale, simulation.open_bar_slots(), simulation.layout.sets.size(),
				sub_tag, progress.claimed_medals.size(), progress.claimed_vip_gifts.size(),
				progress.reputation_rank(), progress.claimed_reputation_rank, density_tag
			]
	return density_tag


func _restore_scroll_deferred(target_scroll: int) -> void:
	if _scroll != null and is_inside_tree():
		_scroll.scroll_vertical = maxi(0, target_scroll)


func _rebuild_tab() -> void:
	var saved_scroll: int = 0 if (_scroll == null or _reset_scroll_next_build) else _scroll.scroll_vertical
	_reset_scroll_next_build = false
	_clear_children(_pinned)
	_clear_children(_content)
	if _pinned_bottom != null:
		_clear_children(_pinned_bottom)
		_pinned_bottom.visible = _tab == "经营"
	_updaters.clear()
	_pinned.visible = _tab != "经营"
	if _content != null:
		_content.add_theme_constant_override("separation", 0 if (_ultra_compact_panel and _tab == "经营") else (1 if _compact_panel else 2))
	match _tab:
		"酒单": _build_menu_tab()
		"研发": _build_research_tab()
		"猫猫": _build_cats_tab()
		"建造": _build_build_tab()
		"经营": _build_stats_tab()
	_panel.custom_minimum_size = Vector2(PANEL_SIZE.x, _target_panel_height)
	_panel.size = Vector2(PANEL_SIZE.x, _target_panel_height)
	if saved_scroll > 0 and _scroll != null:
		_scroll.scroll_vertical = saved_scroll
		_restore_scroll_deferred.call_deferred(saved_scroll)


func _edited() -> void:
	_sync_reopen_tracking()
	_dirty = true
	layout_edited.emit()
	interaction_changed.emit()


# --- 1. 酒单（无框清爽单行列表 + 选中行展开自然中文偏好/吸引/客群进店率） ------

func _ensure_menu_focus(progress: TavernProgress) -> void:
	if not _focus_menu_drink.is_empty() and _focus_menu_drink in progress.recipes:
		return
	if not progress.menu.is_empty():
		_focus_menu_drink = progress.menu[0]
	elif not progress.recipes.is_empty():
		_focus_menu_drink = progress.recipes[0]


func _build_menu_tab() -> void:
	var progress: TavernProgress = simulation.progress
	_ensure_menu_focus(progress)

	if not _ultra_compact_panel:
		var top := _hbox(_pinned, 4)
		top.add_child(PixelIcons.rect(PixelIcons.Id.MENU, 14))
		_inline_label(top, GOLD).text = "在售 %d/%d 款" % [progress.menu.size(), TavernCatalog.MENU_LIMIT]
		top.add_child(MenuSlotPegs.new(progress.menu.size(), TavernCatalog.MENU_LIMIT))
		var top_sp := Control.new()
		top_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(top_sp)
		var auto_btn := _button("AutoInfuseToggle", "", top)
		auto_btn.custom_minimum_size = Vector2(92, 19)
		auto_btn.pressed.connect(func() -> void:
			simulation.set_auto_infuse(not progress.auto_infuse)
			show_toast("已开启余料自动精酿（预留未研发原料后自动升星）" if progress.auto_infuse else "已关闭余料自动精酿")
			_edited())
		var infuse_btn := _button("InfuseFocused", "", top)
		infuse_btn.custom_minimum_size = Vector2(126, 19)
		infuse_btn.pressed.connect(func() -> void:
			if not _focus_menu_drink.is_empty() and simulation.infuse_drink(_focus_menu_drink):
				_edited())
		_updaters.append(func() -> void:
			_ensure_menu_focus(progress)
			auto_btn.text = "余料精酿:开" if progress.auto_infuse else "余料精酿:关"
			TavernTheme.style_button(auto_btn, progress.auto_infuse, CYAN if progress.auto_infuse else TavernTheme.RIM)
			var spec: Dictionary = ExteriorHudPresenter.infusion_button_spec(progress, _focus_menu_drink, false)
			infuse_btn.text = str(spec["text"])
			var ok_inf: bool = bool(spec["ready"])
			infuse_btn.disabled = not ok_inf
			TavernTheme.style_button(infuse_btn, ok_inf, GOLD if ok_inf else (CYAN if bool(spec["maxed"]) else TavernTheme.RIM)))

	if not _focus_menu_drink.is_empty():
		var detail_box := _detail_strip(_pinned)
		var d_l1: Label
		if _ultra_compact_panel:
			var u_head := _hbox(detail_box, 4)
			d_l1 = _inline_label(u_head, GOLD)
			d_l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var u_auto := _button("AutoInfuseToggle", "", u_head)
			u_auto.custom_minimum_size = Vector2(58, 17)
			u_auto.pressed.connect(func() -> void:
				simulation.set_auto_infuse(not progress.auto_infuse)
				_edited())
			var u_inf := _button("InfuseFocused", "", u_head)
			u_inf.custom_minimum_size = Vector2(60, 17)
			u_inf.pressed.connect(func() -> void:
				if not _focus_menu_drink.is_empty() and simulation.infuse_drink(_focus_menu_drink):
					_edited())
			_updaters.append(func() -> void:
				u_auto.text = "余料:开" if progress.auto_infuse else "余料:关"
				TavernTheme.style_button(u_auto, progress.auto_infuse, CYAN if progress.auto_infuse else TavernTheme.RIM)
				var u_spec: Dictionary = ExteriorHudPresenter.infusion_button_spec(progress, _focus_menu_drink, true)
				u_inf.text = str(u_spec["text"])
				u_inf.disabled = not bool(u_spec["ready"])
				TavernTheme.style_button(u_inf, bool(u_spec["ready"]), GOLD if bool(u_spec["ready"]) else TavernTheme.RIM))
		else:
			d_l1 = _inline_label(detail_box, GOLD)
		var d_l2 := _inline_label(detail_box, CYAN if _ultra_compact_panel else TEXT)
		d_l1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var d_l3: Label = null
		if not _ultra_compact_panel:
			d_l3 = _inline_label(detail_box, CYAN)
			d_l3.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_updaters.append(func() -> void:
			_ensure_menu_focus(progress)
			if _focus_menu_drink.is_empty():
				return
			var info: Dictionary = ExteriorHudPresenter.selected_menu_drink_detail(simulation, _focus_menu_drink)
			if _ultra_compact_panel:
				var m_head := "在售%d/%d · %s" % [progress.menu.size(), TavernCatalog.MENU_LIMIT, str(info["line1"]).replace("\n", " ")]
				d_l1.text = ExteriorHudPresenter.balance_clauses(m_head, 34.5, 5.0)
				d_l2.text = str(info["line3"])
			else:
				d_l1.text = str(info["line1"])
				d_l2.text = str(info["line2"])
				if d_l3 != null:
					d_l3.text = str(info["line3"]))

	_add_hairline(_pinned)

	for drink_id: String in TavernCatalog.DRINK_ORDER:
		if drink_id not in progress.recipes:
			continue
		var drink: Dictionary = TavernCatalog.drink(drink_id)
		var on_menu: bool = drink_id in progress.menu
		var row := _selectable_row_dynamic(
			func() -> bool: return drink_id == _focus_menu_drink,
			func() -> bool: return on_menu,
			func() -> void:
				_focus_menu_drink = drink_id
				_dirty = true
		)

		row.add_child(TavernIcon.make("drink", drink_id, 16.0))
		var name_lbl := _inline_label(row, TEXT)
		name_lbl.text = progress.drink_name(drink_id)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.clip_text = true

		var favorite: String = str(drink["favorite"])
		if not favorite.is_empty():
			row.add_child(TavernIcon.make("species", favorite, 14.0))

		var is_last_one: bool = on_menu and progress.menu.size() <= 1
		var is_menu_full: bool = (not on_menu) and progress.menu.size() >= TavernCatalog.MENU_LIMIT
		var state_lbl := _inline_label(row, GOLD if is_last_one else (GOOD if on_menu else DIM))
		state_lbl.text = "唯一在售" if is_last_one else ("在售" if on_menu else "未上架")

		row.add_child(PixelIcons.rect(PixelIcons.Id.COIN, 12))
		var price_lbl := _inline_label(row, GOLD)
		var sec_lbl := _inline_label(row, DIM)
		_updaters.append(func() -> void:
			var stars_n: int = progress.infusion_stars(drink_id)
			name_lbl.text = progress.drink_name(drink_id) + ((" " + "★".repeat(stars_n)) if stars_n > 0 else "")
			price_lbl.text = str(progress.list_price(drink_id))
			sec_lbl.text = "基准%.1f秒" % progress.mix_seconds(drink_id)
			name_lbl.add_theme_color_override("font_color", GOLD if drink_id == _focus_menu_drink else (TEXT if on_menu else DIM)))

		var btn_txt := "不可下架" if is_last_one else ("下架" if on_menu else ("酒单已满" if is_menu_full else "上架"))
		var toggle := _button("Menu_" + drink_id, btn_txt, row)
		toggle.custom_minimum_size = Vector2(64, 20)
		TavernTheme.style_button(toggle, not on_menu and not is_menu_full, TavernTheme.BRASS if on_menu else GOLD)
		toggle.disabled = is_last_one or is_menu_full
		toggle.pressed.connect(func() -> void:
			_focus_menu_drink = drink_id
			progress.set_on_menu(drink_id, not on_menu)
			_edited())

	_add_hairline(_content)
	var smart_row := _hbox(_content, 4)
	smart_row.name = "SmartMenuBar"
	smart_row.add_child(PixelIcons.rect(PixelIcons.Id.SPARKLE, 13))
	var smart_lbl := _inline_label(smart_row, CYAN)
	smart_lbl.name = "SmartMenuLabel"
	smart_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	smart_lbl.clip_text = true
	smart_lbl.text = "分层精选配单（覆盖偏好·剔除低价稀释）"
	var smart_btn := _button("SmartMenuOptimize", "智能配单", smart_row)
	smart_btn.custom_minimum_size = Vector2(68, 18 if _ultra_compact_panel else 19)
	TavernTheme.style_button(smart_btn, progress.recipes.size() > 1, GOLD if progress.recipes.size() > 1 else TavernTheme.RIM)
	smart_btn.disabled = progress.recipes.size() <= 1
	smart_btn.pressed.connect(func() -> void:
		var res: Dictionary = progress.smart_optimize_menu()
		var cov_n: int = int(res.get("species_covered", 0))
		var cnt_n: int = int(res.get("count", progress.menu.size()))
		if bool(res.get("changed", false)):
			if not progress.menu.is_empty():
				_focus_menu_drink = progress.menu[0]
			sfx_requested.emit(&"fanfare")
			show_toast("已完成智能配单：精选 %d 款在售 · 覆盖 %d/6 物种偏好（员工均单 %.0f金）" % [
				cnt_n, cov_n, float(res.get("avg_tier0", 0.0))
			])
			_edited()
		else:
			sfx_requested.emit(&"ui_click")
			show_toast("当前酒单已是分层最优配置（在售 %d 款 · 覆盖 %d/6 物种偏好）" % [cnt_n, cov_n]))


# --- 2. 研发（紧凑6料库存条 + 选中配方展开自然中文缺口溯源 + 清爽单行列表） ---

func _ensure_research_focus(progress: TavernProgress) -> Array[String]:
	var pending: Array[String] = []
	for drink_id: String in TavernCatalog.DRINK_ORDER:
		if drink_id not in progress.recipes and drink_id not in DrinkTrial.HOUSE:
			pending.append(drink_id)
	if _focus_research_drink in pending:
		return pending
	_focus_research_drink = pending[0] if not pending.is_empty() else ""
	return pending


func _build_research_tab() -> void:
	var progress: TavernProgress = simulation.progress
	var pending: Array[String] = _ensure_research_focus(progress)

	# 顶部单行 6 种原料库存 + 自由试调按钮（无多层嵌套方框）
	var stock_bar := _hbox(_pinned, 5)
	for mat_id: String in TavernCatalog.MATERIAL_ORDER:
		stock_bar.add_child(TavernIcon.make("material", mat_id, 14.0))
		var cnt_lbl := _inline_label(stock_bar, TEXT)
		_updaters.append(func() -> void:
			var val: int = int(progress.materials.get(mat_id, 0))
			cnt_lbl.text = str(val)
			cnt_lbl.add_theme_color_override("font_color", TEXT if val > 0 else DIM))
	var s_sp := Control.new()
	s_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stock_bar.add_child(s_sp)
	var pros_notice: Dictionary = ExteriorHudPresenter.research_prosperity_notice(simulation)
	if _ultra_compact_panel and bool(pros_notice["show"]):
		var n_btn_inline := _button("ResearchLinkJump", str(pros_notice["jump_label"]), stock_bar)
		n_btn_inline.custom_minimum_size = Vector2(52, 18)
		TavernTheme.style_button(n_btn_inline, false, GOLD)
		n_btn_inline.pressed.connect(_select_tab.bind(str(pros_notice["jump_tab"])))
	var free_btn := _button("FreeMix", "自由试调", stock_bar)
	free_btn.custom_minimum_size = Vector2(66 if _ultra_compact_panel else 72, 18 if _ultra_compact_panel else 20)
	TavernTheme.style_button(free_btn, true, GOLD)
	free_btn.pressed.connect(research_requested.emit.bind(DrinkTrial.HOUSE[0]))

	# 当高阶原料因繁荣度未到门槛无法产出时，用一句自然中文说清“还差多少繁荣”与“去布置”
	if not _ultra_compact_panel and bool(pros_notice["show"]):
		var notice_row := _hbox(_pinned, 5)
		notice_row.add_child(PixelIcons.rect(PixelIcons.Id.SPARKLE, 13))
		var n_lbl := _inline_label(notice_row, WARN)
		n_lbl.text = str(pros_notice["text"])
		n_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n_lbl.clip_text = true
		var n_btn := _button("ResearchLinkJump", str(pros_notice["jump_label"]), notice_row)
		n_btn.custom_minimum_size = Vector2(58, 20)
		TavernTheme.style_button(n_btn, false, GOLD)
		n_btn.pressed.connect(_select_tab.bind(str(pros_notice["jump_tab"])))

	# 当前选中配方的完整自然中文详情（缺多少、哪类客群掉、还差多少繁荣）
	if not _focus_research_drink.is_empty():
		var detail_box := _detail_strip(_pinned)
		var r_l1 := _inline_label(detail_box, GOLD)
		r_l1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var r_row2 := _hbox(detail_box, 5)
		var r_l2 := _inline_label(r_row2, TEXT)
		r_l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r_l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var r_jump := _button("GapJump_focused", "", r_row2)
		r_jump.custom_minimum_size = Vector2(58, 20)
		var top_jump_tab: String = str(pros_notice["jump_tab"]) if bool(pros_notice["show"]) else ""
		_updaters.append(func() -> void:
			_ensure_research_focus(progress)
			if _focus_research_drink.is_empty():
				return
			var rep: Dictionary = ExteriorHudPresenter.selected_recipe_detail(simulation, _focus_research_drink)
			r_l1.text = str(rep["line1"]).replace("\n", " ") if _ultra_compact_panel else str(rep["line1"])
			r_l2.text = ExteriorHudPresenter.balance_clauses(str(rep["line2"]).replace("\n", " "), 34.0, 5.0) if _ultra_compact_panel else str(rep["line2"])
			r_l2.add_theme_color_override("font_color", GOOD if bool(rep["ready"]) else TEXT)
			var j_tab: String = str(rep["jump_tab"])
			r_jump.visible = not j_tab.is_empty() and j_tab != top_jump_tab
			if r_jump.visible:
				r_jump.text = str(rep["jump_label"])
				TavernTheme.style_button(r_jump, false, GOLD)
				for conn: Dictionary in r_jump.pressed.get_connections():
					r_jump.pressed.disconnect(conn["callable"] as Callable)
				r_jump.pressed.connect(_select_tab.bind(j_tab)))
	elif pending.is_empty():
		_inline_label(_pinned, GOOD).text = "全部特调配方已收录，可点右上「自由试调」继续改良品质或杯饰。"

	_add_hairline(_pinned)

	for drink_id: String in pending:
		var drink: Dictionary = TavernCatalog.drink(drink_id)
		var req_lv: int = int(drink["level"])
		var locked: bool = progress.level() < req_lv
		var row := _selectable_row_dynamic(
			func() -> bool: return drink_id == _focus_research_drink,
			func() -> bool: return false,
			func() -> void:
				_focus_research_drink = drink_id
				_dirty = true
		)

		row.add_child(TavernIcon.make("drink", drink_id, 16.0))
		var name_lbl := _inline_label(row, TEXT)
		name_lbl.text = str(drink["name"])
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.clip_text = true

		if locked:
			_inline_label(row, WARN).text = "%d级解锁" % req_lv

		var mat_labels: Dictionary = {}
		for material: String in drink["cost"]:
			row.add_child(TavernIcon.make("material", material, 13.0))
			mat_labels[material] = _inline_label(row, DIM)

		row.add_child(PixelIcons.rect(PixelIcons.Id.COIN, 12))
		_inline_label(row, GOLD).text = str(int(drink["price"]))

		var research := _button("Research_" + drink_id, "", row)
		research.custom_minimum_size = Vector2(58, 20)
		research.pressed.connect(func() -> void:
			_focus_research_drink = drink_id
			research_requested.emit(drink_id))

		_updaters.append(func() -> void:
			name_lbl.add_theme_color_override("font_color", GOLD if drink_id == _focus_research_drink else (DIM if locked else TEXT))
			var ready: bool = progress.can_research(drink_id)
			research.text = "去研发" if ready else "先试调"
			TavernTheme.style_button(research, ready, GOLD if ready else TavernTheme.RIM)
			for material: String in drink["cost"]:
				var have := int(progress.materials.get(material, 0))
				var need := int(drink["cost"][material])
				var lbl: Label = mat_labels[material] as Label
				lbl.text = "%d/%d" % [have, need]
				lbl.add_theme_color_override("font_color", GOOD if have >= need else WARN))

	if not pending.is_empty():
		_add_hairline(_content)
	var mastery_row := _hbox(_content, 4)
	mastery_row.name = "ResearchMasteryBar"
	mastery_row.add_child(PixelIcons.rect(PixelIcons.Id.SPARKLE, 13))
	var mastery_lbl := _inline_label(mastery_row, CYAN)
	mastery_lbl.name = "ResearchMasteryLabel"
	mastery_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mastery_lbl.clip_text = true
	var mastery_btn := _button("NextMasteryJump", "冲刺宗师", mastery_row)
	mastery_btn.custom_minimum_size = Vector2(68, 18 if _ultra_compact_panel else 19)
	mastery_btn.pressed.connect(func() -> void:
		var next_id: String = progress.next_unmastered_drink_id(_focus_research_drink)
		if not next_id.is_empty():
			research_requested.emit(next_id))
	_updaters.append(func() -> void:
		var crafted_cnt: int = maxi(0, progress.recipes.size() - 1)
		var master_cnt: int = progress.mastered_recipe_count()
		var next_id: String = progress.next_unmastered_drink_id(_focus_research_drink)
		mastery_lbl.text = "图鉴 %d/20 · 宗师印 %d/20" % [crafted_cnt, master_cnt]
		var has_next: bool = not next_id.is_empty()
		mastery_btn.disabled = not has_next
		mastery_btn.text = "冲刺宗师" if has_next else "宗师满贯"
		TavernTheme.style_button(mastery_btn, has_next, GOLD if has_next else TavernTheme.RIM))


# --- 3. 猫猫（三工位席去重推荐 + 选中猫单处展示换岗后果 + 清爽单行名册） ------

func _ensure_cat_focus(progress: TavernProgress) -> void:
	for cat: TavernCat in progress.cats:
		if cat.uid == _focus_cat_uid:
			return
	# 默认优先聚焦唯一调酒猫或首只猫，让玩家一打开就能看到关键换岗后果
	for cat: TavernCat in progress.cats:
		if cat.station.begins_with("bar"):
			_focus_cat_uid = cat.uid
			return
	_focus_cat_uid = progress.cats[0].uid if not progress.cats.is_empty() else 0


func _assign_with_feedback(cat: TavernCat, target_station: String) -> void:
	var prev_station: String = cat.station
	var was_closed: bool = simulation.open_bar_slots() == 0
	var displaced_name := ""
	var displaced_speed := 0.0
	if not target_station.is_empty():
		var prev_holder: TavernPerson = simulation.station_cat(target_station)
		if prev_holder != null and prev_holder.cat.uid != cat.uid:
			displaced_name = prev_holder.cat.name
			var sk: String = str(TavernCatalog.STATIONS[target_station]["skill"])
			displaced_speed = prev_holder.cat.work_speed(sk)
	var changed_ok := false
	if target_station.is_empty():
		changed_ok = simulation.unassign_cat(cat.uid)
	else:
		changed_ok = simulation.assign_cat(cat.uid, target_station)
	if changed_ok:
		_focus_cat_uid = cat.uid
		var msg := ExteriorHudPresenter.format_shift_outcome(
			simulation, cat, prev_station, target_station, was_closed, displaced_name, displaced_speed
		)
		_show_shift_toast(msg)
		_edited()


func _build_cats_tab() -> void:
	var progress: TavernProgress = simulation.progress
	_ensure_cat_focus(progress)

	# 顶部三工位实况席：双窗同空时分别推荐不同候选猫，不出现两个重复按钮
	var slots_row := _hbox(_pinned, 4)
	var slot_defs := [
		{"id": "bar_0", "title": "1号调酒窗", "icon": PixelIcons.Id.SHAKER, "skill": "craft"},
		{"id": "bar_1", "title": "2号调酒窗", "icon": PixelIcons.Id.SHAKER, "skill": "craft"},
		{"id": "clean_0", "title": "保洁位", "icon": PixelIcons.Id.BROOM, "skill": "tidy"},
	]
	var reserved_candidate_uid: int = -1
	for s_def: Dictionary in slot_defs:
		var st_id: String = str(s_def["id"])
		var unlocked: bool = simulation.station_unlocked(st_id)
		var occupant: TavernPerson = simulation.station_cat(st_id)
		var slot_card := PanelContainer.new()
		slot_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var empty_bar_stop: bool = unlocked and occupant == null and st_id.begins_with("bar") and simulation.open_bar_slots() == 0
		var st_style := TavernTheme.pixel_frame(
			TavernTheme.WOOD_DARK if empty_bar_stop else TavernTheme.DEEP,
			WARN if empty_bar_stop else (GOLD if occupant != null else TavernTheme.RIM),
			1
		)
		st_style.content_margin_top = 1 if _ultra_compact_panel else 2
		st_style.content_margin_bottom = 1 if _ultra_compact_panel else 2
		st_style.content_margin_left = 4
		st_style.content_margin_right = 4
		slot_card.add_theme_stylebox_override("panel", st_style)
		slots_row.add_child(slot_card)
		var is_empty_unlocked: bool = unlocked and occupant == null
		var short_slot := "1号窗" if st_id == "bar_0" else ("2号窗" if st_id == "bar_1" else "保洁位")
		var ultra_slot := "1号" if st_id == "bar_0" else ("2号" if st_id == "bar_1" else "保洁")
		if _ultra_compact_panel:
			var s_inline := _hbox(slot_card, 3)
			s_inline.add_child(PixelIcons.rect(PixelIcons.Id.LOCK if not unlocked else (s_def["icon"] as PixelIcons.Id), 12))
			if not unlocked:
				_inline_label(s_inline, WARN).text = "%s·%d级开" % [short_slot, int(TavernCatalog.STATIONS[st_id]["level"])]
			elif occupant != null:
				var occ_inline := _inline_label(s_inline, GOLD)
				occ_inline.text = "%s %s" % [ultra_slot, occupant.cat.name]
				occ_inline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			else:
				var cand_u: TavernCat = ExteriorHudPresenter.pick_candidate_for_station(simulation, st_id, reserved_candidate_uid)
				if cand_u != null:
					if st_id == "bar_0":
						reserved_candidate_uid = cand_u.uid
					var q_u := _button("QuickAssign_" + st_id, "%s·派%s" % [ultra_slot, cand_u.name], s_inline)
					q_u.custom_minimum_size = Vector2(0, 17)
					q_u.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					q_u.clip_text = true
					TavernTheme.style_button(q_u, empty_bar_stop, GOLD)
					q_u.pressed.connect(_assign_with_feedback.bind(cand_u, st_id))
				else:
					_inline_label(s_inline, WARN if st_id.begins_with("bar") else DIM).text = "%s·空缺" % short_slot
		else:
			var s_col := VBoxContainer.new()
			s_col.add_theme_constant_override("separation", 1)
			slot_card.add_child(s_col)
			var s_head := _hbox(s_col, 3)
			s_head.add_child(PixelIcons.rect(PixelIcons.Id.LOCK if not unlocked else (s_def["icon"] as PixelIcons.Id), 12))
			if occupant != null:
				_inline_label(s_head, TEXT).text = "%s ×%.2f" % [short_slot, occupant.cat.work_speed(str(s_def["skill"]))]
			else:
				_inline_label(s_head, TEXT if unlocked else DIM).text = (str(s_def["title"]) + "·空缺") if is_empty_unlocked else str(s_def["title"])
			var s_body := _hbox(s_col, 3)
			if not unlocked:
				_inline_label(s_body, WARN).text = "%d级开放" % int(TavernCatalog.STATIONS[st_id]["level"])
			elif occupant != null:
				var ava := TavernIcon.make("cat", occupant.cat.body, 14.0)
				ava.self_modulate = occupant.cat.tint_color()
				s_body.add_child(ava)
				var occ_lbl := _inline_label(s_body, GOLD)
				occ_lbl.text = occupant.cat.name
				occ_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				occ_lbl.clip_text = true
			else:
				var candidate: TavernCat = ExteriorHudPresenter.pick_candidate_for_station(simulation, st_id, reserved_candidate_uid)
				if candidate != null:
					if st_id == "bar_0":
						reserved_candidate_uid = candidate.uid
					var q_btn := _button("QuickAssign_" + st_id, "派" + candidate.name, s_body)
					q_btn.custom_minimum_size = Vector2(0, 19)
					q_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					q_btn.clip_text = true
					TavernTheme.style_button(q_btn, empty_bar_stop, GOLD)
					q_btn.pressed.connect(_assign_with_feedback.bind(candidate, st_id))
				else:
					_inline_label(s_body, WARN if st_id.begins_with("bar") else DIM).text = "暂无空闲猫"

	# 名册规模、待机揽客/伴坐小费与招募新猫准确费用说明
	var rec_row := _hbox(_pinned, 4)
	rec_row.add_child(PixelIcons.rect(PixelIcons.Id.CAT, 14))
	var roster_lbl := _inline_label(rec_row, TEXT)
	rec_row.add_child(PixelIcons.rect(PixelIcons.Id.HEART, 13))
	var charm_lbl := _inline_label(rec_row, GOOD)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rec_row.add_child(spacer)
	var next_cost_lbl := _inline_label(rec_row, DIM)
	var recruit := _button("Recruit", "", rec_row)
	recruit.custom_minimum_size = Vector2(96, 20)
	recruit.pressed.connect(func() -> void:
		var cat: TavernCat = simulation.recruit()
		if cat != null:
			_focus_cat_uid = cat.uid
			show_toast("新猫「%s」（%s）已入店待机揽客" % [cat.name, TavernCatalog.RARITY_NAMES[cat.rarity]])
			_edited())
	_updaters.append(func() -> void:
		var cnt: int = progress.cats.size()
		var cost: int = progress.gacha_cost()
		var next_cost: int = TavernCatalog.gacha_cost(progress.gacha_pulls + 1)
		var hosp_tip: int = roundi(simulation.hospitality_tip_rate() * 100.0)
		roster_lbl.text = "名册%d/%d" % [cnt, TavernCatalog.MAX_CATS]
		charm_lbl.text = ("揽客+%d%%·伴坐小费+%d%%" % [roundi(simulation.charm_bonus() * 100.0), hosp_tip]) if hosp_tip > 0 else ("待机揽客+%d%%" % roundi(simulation.charm_bonus() * 100.0))
		if cnt >= TavernCatalog.MAX_CATS:
			next_cost_lbl.visible = false
			next_cost_lbl.text = ""
			recruit.text = "名册已满"
			recruit.disabled = true
			TavernTheme.style_button(recruit, false, TavernTheme.RIM)
		elif progress.coins < cost:
			next_cost_lbl.visible = true
			next_cost_lbl.text = "招募%d金(下次%d)" % [cost, next_cost]
			recruit.text = "还差 %d金" % (cost - progress.coins)
			recruit.disabled = true
			TavernTheme.style_button(recruit, false, WARN)
		else:
			next_cost_lbl.visible = true
			next_cost_lbl.text = "下次%d金" % next_cost
			recruit.text = "招募新猫 %d金" % cost
			recruit.disabled = false
			TavernTheme.style_button(recruit, true, GOLD))

	# 顶部固定详情条：第一行直接解释调酒/保洁/魅力岗位作用，第二行展示选中猫换岗后果（标准高度下附第三行猫咪生涯履历）
	if not progress.cats.is_empty():
		var cat_detail := _detail_strip(_pinned)
		var cd_l1 := _inline_label(cat_detail, GOLD)
		var cd_l2 := _inline_label(cat_detail, TEXT)
		cd_l1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cd_l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var cd_l3: Label = null
		var keepsake_btn: Button = null
		if not _compact_panel and not _ultra_compact_panel:
			var career_row := _hbox(cat_detail, 4)
			cd_l3 = _inline_label(career_row, CYAN)
			cd_l3.name = "CatCareerLine"
			cd_l3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cd_l3.clip_text = true
			keepsake_btn = _button("CatKeepsakeCycle", "", career_row)
			keepsake_btn.custom_minimum_size = Vector2(84, 18)
			keepsake_btn.pressed.connect(func() -> void:
				_ensure_cat_focus(progress)
				var target_cat := progress.cat_by_uid(_focus_cat_uid)
				if target_cat == null:
					return
				progress.cycle_cat_keepsake(target_cat.uid)
				var unlocked_cnt := progress.unlocked_keepsake_ids().size()
				show_toast("已为「%s」换上「%s」（已解锁 %d/%d 款荣誉佩饰）" % [
					target_cat.name, target_cat.keepsake_title(), unlocked_cnt, TavernCatalog.CAT_KEEPSAKE_ORDER.size()
				])
				_edited())
		_updaters.append(func() -> void:
			_ensure_cat_focus(progress)
			var f_cat: TavernCat = progress.cat_by_uid(_focus_cat_uid)
			if f_cat == null:
				return
			var info: Dictionary = ExteriorHudPresenter.selected_cat_detail(simulation, f_cat)
			cd_l1.text = str(info["line1"])
			cd_l2.text = str(info["line2"])
			cd_l2.add_theme_color_override("font_color", WARN if bool(info["warn"]) else (GOLD if simulation.open_bar_slots() == 0 else TEXT))
			if cd_l3 != null:
				cd_l3.text = str(info.get("career_line", ""))
				cd_l3.add_theme_color_override("font_color", TavernTheme.NEON_PINK if f_cat.is_purring() else CYAN)
			if keepsake_btn != null:
				keepsake_btn.text = "佩饰:" + f_cat.keepsake_short()
				var wearing := f_cat.keepsake != "none"
				TavernTheme.style_button(keepsake_btn, wearing, GOLD if wearing else TavernTheme.BRASS))

	_add_hairline(_pinned)

	for cat: TavernCat in progress.cats:
		var row := _selectable_row_dynamic(
			func() -> bool: return cat.uid == _focus_cat_uid,
			func() -> bool: return not cat.station.is_empty(),
			func() -> void:
				_focus_cat_uid = cat.uid
				_dirty = true
		)

		var portrait := TavernIcon.make("cat", cat.body, 18.0)
		portrait.self_modulate = cat.tint_color()
		row.add_child(portrait)

		var name_lbl: Label
		var lv_lbl: Label
		var craft_lbl: Label
		var tidy_lbl: Label
		var charm_val_lbl: Label
		var two_line_row: bool = cat.name.length() > 4
		if two_line_row:
			var left_col := VBoxContainer.new()
			left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			left_col.add_theme_constant_override("separation", 0)
			row.add_child(left_col)
			var title_row := _hbox(left_col, 4)
			name_lbl = _inline_label(title_row, TEXT)
			name_lbl.text = cat.name
			lv_lbl = _inline_label(title_row, DIM)
			var skill_row := _hbox(left_col, 5)
			craft_lbl = _inline_label(skill_row, CYAN)
			tidy_lbl = _inline_label(skill_row, GOOD)
			charm_val_lbl = _inline_label(skill_row, TavernTheme.NEON_PINK)
		else:
			name_lbl = _inline_label(row, TEXT)
			name_lbl.text = cat.name
			lv_lbl = _inline_label(row, DIM)
			var r_sp := Control.new()
			r_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(r_sp)
			craft_lbl = _inline_label(row, CYAN)
			tidy_lbl = _inline_label(row, GOOD)
			charm_val_lbl = _inline_label(row, TavernTheme.NEON_PINK)
		craft_lbl.text = "调酒%.2f" % cat.work_speed("craft")
		tidy_lbl.text = "保洁%.2f" % cat.work_speed("tidy")
		charm_val_lbl.text = "魅力%.2f" % cat.work_speed("charm")

		var station_defs: Array = [
			["bar_0", "1号"],
			["bar_1", "2号"],
			["clean_0", "保洁"],
			["", "待机"],
		]
		for opt: Array in station_defs:
			var station: String = str(opt[0])
			var unlocked := station.is_empty() or simulation.station_unlocked(station)
			var active: bool = cat.station == station
			var req_lv: int = int(TavernCatalog.STATIONS[station]["level"]) if not station.is_empty() else 1
			var label_txt := ("%d级开" % req_lv) if not unlocked else (("▸" + str(opt[1])) if active else str(opt[1]))
			var btn := _button("Cat%d_%s" % [cat.uid, station if not station.is_empty() else "idle"], label_txt, row)
			btn.custom_minimum_size = Vector2(40 if not unlocked else 34, 20)
			TavernTheme.style_button(btn, active, GOLD if active else TavernTheme.RIM)
			btn.disabled = not unlocked
			btn.pressed.connect(func() -> void:
				_focus_cat_uid = cat.uid
				if cat.station == station:
					_dirty = true
					return
				_assign_with_feedback(cat, station))

		_updaters.append(func() -> void:
			var purr_on: bool = cat.is_purring()
			if two_line_row:
				lv_lbl.text = "%d级·%s%s" % [cat.level(), cat.personality_short(), "♥" if purr_on else ""]
			else:
				lv_lbl.text = ("%d级♥" % cat.level()) if purr_on else ("%d级" % cat.level())
			lv_lbl.add_theme_color_override("font_color", TavernTheme.NEON_PINK if purr_on else DIM)
			craft_lbl.text = "调酒%.2f" % cat.work_speed("craft")
			tidy_lbl.text = "保洁%.2f" % cat.work_speed("tidy")
			charm_val_lbl.text = "魅力%.2f" % cat.work_speed("charm")
			name_lbl.add_theme_color_override("font_color", GOLD if cat.uid == _focus_cat_uid else TEXT))

	_add_hairline(_content)
	var auto_row := _hbox(_content, 4)
	auto_row.name = "AutoRosterBar"
	auto_row.add_child(PixelIcons.rect(PixelIcons.Id.SHAKER, 13))
	var auto_lbl := _inline_label(auto_row, CYAN)
	auto_lbl.name = "AutoRosterLabel"
	auto_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	auto_lbl.clip_text = true
	auto_lbl.text = "智能排班（F7快捷轮换）"
	var best_btn := _button("AutoBestRoster", "最优排班", auto_row)
	best_btn.custom_minimum_size = Vector2(68, 18 if _ultra_compact_panel else 19)
	TavernTheme.style_button(best_btn, false, GOLD)
	best_btn.pressed.connect(func() -> void: _trigger_smart_roster(false))
	var rot_btn := _button("RotateShiftRoster", "两班轮换", auto_row)
	rot_btn.custom_minimum_size = Vector2(68, 18 if _ultra_compact_panel else 19)
	TavernTheme.style_button(rot_btn, false, CYAN)
	rot_btn.disabled = progress.cats.size() < 2
	rot_btn.pressed.connect(func() -> void: _trigger_smart_roster(true))


# --- 4. 建造（自然中文繁荣进度 + 餐桌操作预判 + 选中陈设单处展开跨门槛后果） ---

func _ensure_decor_focus(progress: TavernProgress) -> void:
	if not _focus_decor_id.is_empty() and TavernCatalog.DECOR.has(_focus_decor_id):
		return
	for d_id: String in TavernCatalog.DECOR_ORDER:
		if d_id not in progress.decor_owned and progress.level() >= int(TavernCatalog.DECOR[d_id]["level"]):
			_focus_decor_id = d_id
			return
	_focus_decor_id = TavernCatalog.DECOR_ORDER[0]


func _build_build_tab() -> void:
	var progress: TavernProgress = simulation.progress
	var layout: TavernLayout = simulation.layout
	_ensure_decor_focus(progress)

	# 1. 街景繁荣进度与下一客群门槛自然中文结果
	var p_line1 := _hbox(_pinned, 4)
	p_line1.add_child(PixelIcons.rect(PixelIcons.Id.SPARKLE, 14))
	var pros_prog_lbl := _inline_label(p_line1, GOLD)
	pros_prog_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pros_prog_lbl.clip_text = true
	var pros_bar := PixelGauge.new(44.0, 8.0, CYAN, TavernTheme.BRASS)
	p_line1.add_child(pros_bar)
	p_line1.add_child(PixelIcons.rect(PixelIcons.Id.DRAG_LR, 13))
	_inline_label(p_line1, DIM).text = "可拖动"

	var pros_res_lbl: Label = null
	if not _ultra_compact_panel:
		pros_res_lbl = _inline_label(_pinned, CYAN)
		pros_res_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_updaters.append(func() -> void:
		var rep: Dictionary = ExteriorHudPresenter.prosperity_milestone_report(progress)
		pros_prog_lbl.text = str(rep["progress_text"])
		pros_bar.set_value(float(rep["ratio"]), GOLD if int(rep["next"]) < 0 else CYAN)
		if pros_res_lbl != null:
			pros_res_lbl.text = str(rep["result_text"])
			pros_res_lbl.add_theme_color_override("font_color", GOLD if int(rep["next"]) < 0 else CYAN))

	if not _ultra_compact_panel:
		_add_hairline(_pinned)

	# 2. 露台餐桌行（买桌、摆出库存、换外观、占座禁收一目了然）
	var set_ids: Array[String] = layout.set_ids()
	var active_set_id: String = selected_id if layout.sets.has(selected_id) else (set_ids[0] if not set_ids.is_empty() else "")
	var active_look: int = int(layout.sets[active_set_id]["look"]) if not active_set_id.is_empty() else 0

	var t_line1 := _hbox(_pinned, 3 if _ultra_compact_panel else 4)
	t_line1.add_child(TavernIcon.make("table", str(active_look), 16.0 if _ultra_compact_panel else 18.0))
	var table_count := _inline_label(t_line1, TEXT)
	for idx: int in set_ids.size():
		var sid: String = set_ids[idx]
		var pick_lbl := ("%d号" % (idx + 1)) if _ultra_compact_panel else ("%d号桌" % (idx + 1))
		var pick_btn := _button("Pick_" + sid, pick_lbl, t_line1)
		pick_btn.custom_minimum_size = Vector2(34, 18) if _ultra_compact_panel else Vector2(44, 19)
		TavernTheme.style_button(pick_btn, sid == active_set_id, GOLD if sid == active_set_id else TavernTheme.RIM)
		pick_btn.pressed.connect(func() -> void:
			selected_id = sid
			world.selected_id = sid
			_dirty = true)
	var t_sp := Control.new()
	t_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_line1.add_child(t_sp)

	var place := _button("PlaceTableSet", "", t_line1)
	place.custom_minimum_size = Vector2(76, 18) if _ultra_compact_panel else Vector2(88, 20)
	place.pressed.connect(func() -> void:
		selected_id = simulation.place_table_set()
		world.selected_id = selected_id
		_edited())

	var buy := _button("BuyTableSet", "", t_line1)
	buy.custom_minimum_size = Vector2(84, 18) if _ultra_compact_panel else Vector2(96, 20)
	buy.pressed.connect(func() -> void:
		selected_id = simulation.buy_table_set()
		world.selected_id = selected_id
		_edited())

	var cap_note := _inline_label(t_line1, DIM)

	if not active_set_id.is_empty():
		var t_line2: HBoxContainer = t_line1 if _ultra_compact_panel else _hbox(_pinned, 5)
		if not _ultra_compact_panel:
			var look_info: Dictionary = TavernCatalog.TABLE_LOOKS[active_look]
			var pros_tip_pct := roundi(float(TavernCatalog.TABLE_LOOKS[progress.max_table_look()]["tip"]) * 100.0)
			var look_lbl := _inline_label(t_line2, DIM)
			look_lbl.text = "桌椅外观：%s%s" % [
				str(look_info["name"]),
				("（全桌+%d%%小费）" % pros_tip_pct) if pros_tip_pct > 0 else "（基础款）"
			]
			look_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			look_lbl.clip_text = true

		var max_look: int = progress.max_table_look()
		var cyc_txt := ("换外观" if max_look > 0 else "25繁换装") if _ultra_compact_panel else ("切换外观" if max_look > 0 else "满25繁荣换装")
		var cycle := _button("CycleLook", cyc_txt, t_line2)
		cycle.custom_minimum_size = (Vector2(50, 18) if max_look > 0 else Vector2(64, 18)) if _ultra_compact_panel else Vector2(64 if max_look > 0 else 86, 19)
		cycle.disabled = max_look == 0
		cycle.pressed.connect(func() -> void:
			simulation.set_table_look(active_set_id, (active_look + 1) % (progress.max_table_look() + 1))
			_edited())

		var store := _button("StoreTableSet", "", t_line2)
		store.custom_minimum_size = Vector2(74, 18) if _ultra_compact_panel else Vector2(82, 19)
		store.pressed.connect(func() -> void:
			if simulation.store_table_set(active_set_id):
				selected_id = ""
				world.selected_id = ""
			_edited())
		_updaters.append(func() -> void:
			var in_use: bool = layout.set_in_use(active_set_id)
			store.disabled = in_use
			if in_use:
				store.text = "客人就座中"
				TavernTheme.style_button(store, false, WARN)
			elif layout.sets.size() <= 1:
				store.text = "收起将停业"
				TavernTheme.style_button(store, false, WARN)
			else:
				store.text = "收起餐桌"
				TavernTheme.style_button(store, false, TavernTheme.RIM))

	_updaters.append(func() -> void:
		var cap: int = progress.max_table_sets()
		var stored: int = simulation.stored_table_sets()
		table_count.text = ("餐桌%d/%d套" % [layout.sets.size(), cap]) if _ultra_compact_panel else ("餐桌 %d/%d套（%d座）" % [layout.sets.size(), cap, layout.sets.size() * 2])
		table_count.add_theme_color_override("font_color", WARN if layout.sets.is_empty() else TEXT)
		place.visible = stored > 0
		if place.visible:
			place.text = "摆出库存桌"
			TavernTheme.style_button(place, true, GOLD)
		buy.visible = stored == 0 and progress.table_sets_owned < cap
		if buy.visible:
			var cost: int = progress.next_table_set_cost()
			var ok_buy: bool = progress.can_buy_table_set()
			buy.disabled = not ok_buy
			buy.text = ("买新桌 %d金" % cost) if ok_buy else ("还差 %d金" % (cost - progress.coins))
			TavernTheme.style_button(buy, ok_buy, GOLD if ok_buy else WARN)
		cap_note.visible = (not _ultra_compact_panel) and not place.visible and not buy.visible
		if cap_note.visible:
			cap_note.text = "3级开放第3桌" if cap < 3 else ("5级开放第4桌" if cap < 4 else "已摆满4桌"))

	# 3. 选中陈设自然中文后果说明 + 无框清爽陈设列表（去除行内与按钮双写价格）
	if not _focus_decor_id.is_empty():
		var dec_detail := _detail_strip(_pinned)
		var dec_lbl := _inline_label(dec_detail, TEXT)
		dec_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_updaters.append(func() -> void:
			_ensure_decor_focus(progress)
			dec_lbl.text = ExteriorHudPresenter.selected_decor_detail(progress, layout, _focus_decor_id))

	_add_hairline(_pinned)

	for decor_id: String in TavernCatalog.DECOR_ORDER:
		var entry: Dictionary = TavernCatalog.DECOR[decor_id]
		var owned: bool = decor_id in progress.decor_owned
		var placed: bool = layout.decor.has(decor_id)
		var req_lv: int = int(entry["level"])
		var locked: bool = progress.level() < req_lv and not owned
		var pros_gain: int = int(entry["prosperity"])
		var cost_val: int = int(entry["cost"])
		var row := _selectable_row_dynamic(
			func() -> bool: return decor_id == _focus_decor_id,
			func() -> bool: return placed,
			func() -> void:
				_focus_decor_id = decor_id
				selected_id = decor_id
				world.selected_id = decor_id
				_dirty = true
		)

		row.add_child(TavernIcon.make("decor", decor_id, 18.0))
		var name_lbl := _inline_label(row, TEXT)
		name_lbl.text = str(entry["name"])
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.clip_text = true

		var meta_lbl := _inline_label(row, DIM)

		row.add_child(PixelIcons.rect(PixelIcons.Id.SPARKLE, 12))
		_inline_label(row, CYAN).text = "繁荣+%d" % pros_gain

		var action := _button("Decor_" + decor_id, "", row)
		action.custom_minimum_size = Vector2(78, 20)
		action.pressed.connect(func() -> void:
			_focus_decor_id = decor_id
			if placed:
				simulation.store_decor(decor_id)
			elif owned:
				simulation.place_decor(decor_id)
			elif simulation.buy_decor(decor_id):
				selected_id = decor_id
				world.selected_id = decor_id
			_edited())

		_updaters.append(func() -> void:
			name_lbl.add_theme_color_override("font_color", GOLD if decor_id == _focus_decor_id else (TEXT if not locked else DIM))
			if placed:
				meta_lbl.visible = true
				meta_lbl.text = "已摆放"
				meta_lbl.add_theme_color_override("font_color", GOOD)
				action.disabled = false
				action.text = "收起"
				TavernTheme.style_button(action, false, TavernTheme.BRASS)
			elif owned:
				meta_lbl.visible = true
				meta_lbl.text = "库存中"
				meta_lbl.add_theme_color_override("font_color", GOLD)
				action.disabled = false
				action.text = "摆出"
				TavernTheme.style_button(action, true, GOLD)
			elif locked:
				meta_lbl.visible = true
				meta_lbl.text = "%d金" % cost_val
				meta_lbl.add_theme_color_override("font_color", DIM)
				action.disabled = true
				action.text = "%d级开放" % req_lv
				TavernTheme.style_button(action, false, TavernTheme.RIM)
			else:
				var can_afford: bool = progress.can_buy_decor(decor_id)
				# 可买时按钮直接写「购买 X金」，行内不再重复写一次「X金」；仅差钱时在行内保留标价便于心算
				meta_lbl.visible = not can_afford
				if meta_lbl.visible:
					meta_lbl.text = "%d金" % cost_val
					meta_lbl.add_theme_color_override("font_color", DIM)
				action.disabled = not can_afford
				action.text = ("购买 %d金" % cost_val) if can_afford else ("还差 %d金" % (cost_val - progress.coins))
				TavernTheme.style_button(action, can_afford, GOLD if can_afford else WARN))

	_add_hairline(_content)
	var expand_row := _hbox(_content, 4)
	expand_row.name = "SmartBuildBar"
	expand_row.add_child(PixelIcons.rect(PixelIcons.Id.SPARKLE, 13))
	var expand_lbl := _inline_label(expand_row, CYAN)
	expand_lbl.name = "SmartBuildLabel"
	expand_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	expand_lbl.clip_text = true
	expand_lbl.text = "快捷扩建（自动购摆可负担餐桌与陈设）"
	var expand_btn := _button("AutoExpandBuild", "一键置办", expand_row)
	expand_btn.custom_minimum_size = Vector2(68, 18 if _ultra_compact_panel else 19)
	expand_btn.pressed.connect(func() -> void:
		var res: Dictionary = simulation.auto_expand_affordable_street()
		var t_add: int = int(res.get("tables_added", 0))
		var d_add: int = int(res.get("decor_added", 0))
		var p_gain: int = int(res.get("prosperity_gain", 0))
		if t_add > 0 or d_add > 0:
			sfx_requested.emit(&"fanfare")
			show_toast("已完成一键置办：新增餐桌 %d 套 · 陈设 %d 件（繁荣 +%d，现 %d）" % [
				t_add, d_add, p_gain, progress.prosperity
			])
			_edited()
		else:
			sfx_requested.emit(&"ui_click")
			show_toast("当前暂无可继续购置或摆出的餐桌与街景陈设"))
	_updaters.append(func() -> void:
		var can_exp: bool = simulation.has_expandable_street_items()
		expand_btn.disabled = not can_exp
		TavernTheme.style_button(expand_btn, can_exp, GOLD if can_exp else TavernTheme.RIM))


# --- 5. 经营（单一行动入口 + 统一分子分母口径 + 真实昼夜收益与保存退出） ------

func _build_stats_tab() -> void:
	var progress: TavernProgress = simulation.progress
	if _stats_subview == 1:
		_build_honors_subview(progress)
		_build_stats_bottom_controls()
		return

	# 1. 顶部实况诊断区（全页唯一一处跳转行动按钮，不与下方木板重复放两组“派猫”按钮）
	var diag_box := _detail_strip()
	var d_head := _hbox(diag_box, 5)
	var d_icon := PixelIcons.rect(PixelIcons.Id.ALERT, 15)
	d_head.add_child(d_icon)
	var d_title := _inline_label(d_head, GOLD)
	d_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_title.clip_text = true
	var d_jump := _button("DiagAction", "", d_head)
	d_jump.custom_minimum_size = Vector2(92, 20)
	var d_detail := _inline_label(diag_box, TEXT)
	d_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	# 2. 满堂彩集章与近 2 分钟结账账目
	var lamp_row := _hbox(_content, 4)
	var lamps: Array[TextureRect] = []
	for _i: int in TavernSimulation.STAMPS_PER_BONUS:
		var l_icon := PixelIcons.rect(PixelIcons.Id.LANTERN_DIM, 14)
		lamp_row.add_child(l_icon)
		lamps.append(l_icon)
	var stamp_lbl := _inline_label(lamp_row, GOLD)
	var top_sp := Control.new()
	top_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lamp_row.add_child(top_sp)
	lamp_row.add_child(PixelIcons.rect(PixelIcons.Id.COIN, 13))
	var rev_lbl := _inline_label(lamp_row, TEXT)

	if not _ultra_compact_panel:
		_add_hairline(_content)

	# 3. 三块木板纯状态行（客流 / 出杯 / 座位，清爽无嵌套方框、无重复按钮）
	var planks := [
		{"key": "traffic", "title": "客流", "icon": PixelIcons.Id.FOOTSTEPS},
		{"key": "efficiency", "title": "出杯", "icon": PixelIcons.Id.SHAKER},
		{"key": "seat", "title": "座位", "icon": PixelIcons.Id.CHAIR},
	]
	var plank_gauges: Array[PixelGauge] = []
	var plank_vals: Array[Label] = []
	for p_info: Dictionary in planks:
		var p_row := _hbox(_content, 6)
		p_row.add_child(PixelIcons.rect(p_info["icon"] as PixelIcons.Id, 14))
		_inline_label(p_row, GOLD).text = str(p_info["title"])
		var gauge := PixelGauge.new(108.0, 8.0, GOOD, TavernTheme.RIM)
		p_row.add_child(gauge)
		plank_gauges.append(gauge)
		var val_lbl := _inline_label(p_row, TEXT)
		val_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		val_lbl.clip_text = true
		plank_vals.append(val_lbl)

	_updaters.append(func() -> void:
		var diag: Dictionary = ExteriorHudPresenter.diagnose_business(simulation, _awaiting_reopen_sale)
		var sev: String = str(diag["severity"])
		d_icon.texture = PixelIcons.tex(
			PixelIcons.Id.ALERT if sev in ["stop", "warn"] else (PixelIcons.Id.CLOCK if sev == "info" else PixelIcons.Id.CHECK)
		)
		d_title.text = str(diag["title"])
		d_title.add_theme_color_override("font_color", WARN if sev == "stop" else (GOLD if sev == "warn" else (CYAN if sev == "info" else GOOD)))
		d_detail.text = str(diag["detail"])
		var act_tab: String = str(diag["action_tab"])
		d_jump.visible = not act_tab.is_empty()
		if d_jump.visible:
			d_jump.text = str(diag["action_label"])
			TavernTheme.style_button(d_jump, true, GOLD)
			for conn: Dictionary in d_jump.pressed.get_connections():
				d_jump.pressed.disconnect(conn["callable"] as Callable)
			d_jump.pressed.connect(_select_tab.bind(act_tab))

		var lit := simulation.lit_lamps()
		for i: int in lamps.size():
			lamps[i].texture = PixelIcons.tex(PixelIcons.Id.LANTERN_LIT if i < lit else PixelIcons.Id.LANTERN_DIM)
		stamp_lbl.text = "满堂彩 %d/5 杯" % lit

		var summary: Dictionary = progress.summary()
		var sales_cnt: int = roundi(float(summary["sales"]))
		if sales_cnt > 0:
			rev_lbl.text = "近2分 %d金/分 · 均价 %.1f" % [roundi(float(summary["coins_per_minute"])), float(summary["ticket"])]
			rev_lbl.add_theme_color_override("font_color", GOLD)
		elif progress.served_total == 0:
			rev_lbl.text = "等待首单成交"
			rev_lbl.add_theme_color_override("font_color", DIM)
		else:
			rev_lbl.text = "近2分暂无结账"
			rev_lbl.add_theme_color_override("font_color", DIM)

		var plank_data: Dictionary = ExteriorHudPresenter.business_planks(simulation)
		var hl: String = str(diag["highlight_plank"])
		var t_info: Dictionary = plank_data["traffic"]
		var e_info: Dictionary = plank_data["efficiency"]
		var s_info: Dictionary = plank_data["seat"]

		plank_gauges[0].set_value(float(t_info["ratio"]), WARN if hl == "traffic" else GOOD)
		plank_vals[0].text = str(t_info["text"])
		plank_vals[0].add_theme_color_override("font_color", WARN if hl == "traffic" else (TEXT if bool(t_info["formed"]) else DIM))

		plank_gauges[1].set_value(float(e_info["ratio"]), WARN if (hl == "efficiency" or simulation.open_bar_slots() == 0) else CYAN)
		plank_vals[1].text = str(e_info["text"])
		plank_vals[1].add_theme_color_override("font_color", WARN if (hl == "efficiency" or simulation.open_bar_slots() == 0) else (TEXT if bool(e_info["formed"]) else DIM))

		plank_gauges[2].set_value(float(s_info["ratio"]), WARN if (hl == "seat" or not bool(s_info["formed"])) else GOLD)
		plank_vals[2].text = str(s_info["text"])
		plank_vals[2].add_theme_color_override("font_color", WARN if (hl == "seat" or not bool(s_info["formed"])) else TEXT))

	if not _ultra_compact_panel:
		_add_hairline(_content)

	# 4. 昼夜状态（如实展示白天掉率与出杯加成）与窗口缩放/最小化/保存退出
	var day_row := _hbox(_content, 5)
	var phase_icon := PixelIcons.rect(PixelIcons.Id.MOON, 14)
	day_row.add_child(phase_icon)
	var time_lbl := _inline_label(day_row, TEXT)
	time_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	time_lbl.clip_text = true
	var skip := _button("SkipDay", "跳到夜晚", day_row)
	skip.custom_minimum_size = Vector2(62, 19 if _compact_panel else 20)
	TavernTheme.style_button(skip, true, GOLD)
	skip.pressed.connect(func() -> void:
		simulation.skip_day()
		_edited())
	_updaters.append(func() -> void:
		var night_now: bool = simulation.is_night()
		phase_icon.texture = PixelIcons.tex(PixelIcons.Id.MOON if night_now else PixelIcons.Id.SUN)
		if night_now:
			time_lbl.text = "夜晚 %s（客流旺季 · 单客掉率%d%%）" % [clock_short(), roundi(progress.drop_chance(false) * 100.0)]
		else:
			time_lbl.text = "白天 %s（%s）" % [clock_short(), ExteriorHudPresenter.daytime_rule_summary(progress)]
		skip.visible = not night_now)

	if not _ultra_compact_panel:
		_add_hairline(_content)

	# 5. 桌面陪伴声音与背景乐设置（置于滚动内容区，不挤压固定底栏，兼容全部比例）
	var audio_row := _hbox(_content, 4)
	var audio_icon := PixelIcons.rect(PixelIcons.Id.SOUND_ON, 14)
	audio_row.add_child(audio_icon)
	_inline_label(audio_row, DIM).text = "音效"
	var sfx_modes: Array[Dictionary] = [
		{"mode": TavernProgress.SFX_NORMAL, "label": "标准"},
		{"mode": TavernProgress.SFX_SOFT, "label": "轻柔"},
		{"mode": TavernProgress.SFX_MUTE, "label": "静音"},
	]
	var sfx_btns: Array[Button] = []
	for entry: Dictionary in sfx_modes:
		var m_val: int = int(entry["mode"])
		var m_btn := _button("SfxMode_%d" % m_val, str(entry["label"]), audio_row)
		m_btn.custom_minimum_size = Vector2(40, 18 if _ultra_compact_panel else 19)
		m_btn.pressed.connect(func() -> void:
			progress.set_sfx_mode(m_val)
			if m_val > TavernProgress.SFX_MUTE:
				sfx_requested.emit(&"ui_click")
			_edited())
		sfx_btns.append(m_btn)
	var a_sp := Control.new()
	a_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	audio_row.add_child(a_sp)
	_inline_label(audio_row, DIM).text = "背景乐"
	var bgm_btn := _button("BgmToggle", "", audio_row)
	bgm_btn.custom_minimum_size = Vector2(46, 18 if _ultra_compact_panel else 19)
	bgm_btn.pressed.connect(func() -> void:
		progress.set_bgm_enabled(not progress.bgm_enabled)
		sfx_requested.emit(&"ui_click")
		_edited())
	var track_btn := _button("BgmTrackCycle", "", audio_row)
	track_btn.custom_minimum_size = Vector2(68, 18 if _ultra_compact_panel else 19)
	track_btn.pressed.connect(func() -> void:
		progress.cycle_bgm_track()
		sfx_requested.emit(&"ui_click")
		_edited())
	_updaters.append(func() -> void:
		var muted := progress.is_audio_muted()
		audio_icon.texture = PixelIcons.tex(PixelIcons.Id.SOUND_OFF if muted else PixelIcons.Id.SOUND_ON)
		for idx: int in sfx_modes.size():
			var m_val: int = int(sfx_modes[idx]["mode"])
			var active_m: bool = progress.sfx_mode == m_val
			TavernTheme.style_button(sfx_btns[idx], active_m, GOLD if active_m else TavernTheme.RIM)
		var bgm_on: bool = progress.bgm_enabled and not muted
		bgm_btn.disabled = muted
		bgm_btn.text = "已静音" if muted else ("开启" if bgm_on else "关闭")
		TavernTheme.style_button(bgm_btn, bgm_on, CYAN if bgm_on else TavernTheme.RIM)
		track_btn.disabled = not bgm_on
		track_btn.text = "♪" + progress.bgm_track_name()
		TavernTheme.style_button(track_btn, false, GOLD if bgm_on else TavernTheme.RIM))

	# 6. 街区动态天气偏好（自动流转 / 晴朗 / 微雨 / 萤火，零穿透污染）
	var weather_row := _hbox(_content, 4)
	var weather_icon := PixelIcons.rect(PixelIcons.Id.MOON, 14)
	weather_row.add_child(weather_icon)
	_inline_label(weather_row, DIM).text = "天气"
	var w_modes: Array[Dictionary] = [
		{"mode": TavernProgress.WEATHER_AUTO, "label": "自动"},
		{"mode": TavernProgress.WEATHER_CLEAR, "label": "晴朗"},
		{"mode": TavernProgress.WEATHER_RAIN, "label": "微雨"},
		{"mode": TavernProgress.WEATHER_FIREFLY, "label": "萤火"},
	]
	var w_btns: Array[Button] = []
	for entry: Dictionary in w_modes:
		var wm: int = int(entry["mode"])
		var wb := _button("WeatherMode_%d" % wm, str(entry["label"]), weather_row)
		wb.custom_minimum_size = Vector2(38, 18 if _ultra_compact_panel else 19)
		wb.pressed.connect(func() -> void:
			progress.set_weather_mode(wm)
			sfx_requested.emit(&"ui_click")
			_edited())
		w_btns.append(wb)
	var w_sp2 := Control.new()
	w_sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	weather_row.add_child(w_sp2)
	var weather_live_lbl := _inline_label(weather_row, CYAN)
	_updaters.append(func() -> void:
		var cw := simulation.current_weather()
		weather_icon.texture = PixelIcons.tex(
			PixelIcons.Id.RAIN if cw == "rain" else (
				PixelIcons.Id.SPARKLE if cw == "firefly" else (PixelIcons.Id.MOON if simulation.is_night() else PixelIcons.Id.SUN)
			)
		)
		weather_live_lbl.text = simulation.weather_display_name()
		weather_live_lbl.add_theme_color_override("font_color", CYAN if cw == "rain" else (GOLD if cw == "firefly" else TEXT))
		for idx: int in w_modes.size():
			var wm: int = int(w_modes[idx]["mode"])
			var active_w: bool = progress.weather_mode == wm
			TavernTheme.style_button(w_btns[idx], active_w, GOLD if active_w else TavernTheme.RIM))

	# 7. 街区名片熟客与酒馆荣誉勋章画册入口
	var honor_row := _hbox(_content, 5)
	honor_row.add_child(PixelIcons.rect(PixelIcons.Id.GIFT, 14))
	var honor_lbl := _inline_label(honor_row, GOLD)
	honor_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	honor_lbl.clip_text = true
	var open_honors_btn := _button("OpenHonorsView", "", honor_row)
	open_honors_btn.custom_minimum_size = Vector2(96, 18 if _ultra_compact_panel else 19)
	open_honors_btn.pressed.connect(func() -> void:
		_stats_subview = 1
		_reset_scroll_next_build = true
		sfx_requested.emit(&"ui_tab")
		_signature = ""
		refresh())
	_updaters.append(func() -> void:
		var h_sum: Dictionary = progress.unclaimed_honor_summary()
		var u_cnt: int = int(h_sum["unlocked_total"])
		var t_cnt: int = int(h_sum["total_entries"])
		var c_cnt: int = int(h_sum["count"])
		var rep_r: int = progress.reputation_rank()
		var rep_tag := (" · 声望★%d" % rep_r) if rep_r > 0 else ""
		honor_lbl.text = "熟客图鉴与荣誉勋章（已点亮 %d/%d%s）" % [u_cnt, t_cnt, rep_tag]
		if c_cnt > 0:
			open_honors_btn.text = "领谢礼 +%d金" % int(h_sum["coins"])
			TavernTheme.style_button(open_honors_btn, true, GOLD)
		else:
			open_honors_btn.text = "查看荣誉册"
			TavernTheme.style_button(open_honors_btn, false, CYAN))

	_build_stats_bottom_controls()


func _build_honors_subview(progress: TavernProgress) -> void:
	var head_strip := _detail_strip()
	var h_top := _hbox(head_strip, 5)
	var back_btn := _button("StatsBackOverview", "← 经营实况", h_top)
	back_btn.custom_minimum_size = Vector2(78, 18 if _ultra_compact_panel else 20)
	TavernTheme.style_button(back_btn, false, CYAN)
	back_btn.pressed.connect(func() -> void:
		_stats_subview = 0
		_reset_scroll_next_build = true
		sfx_requested.emit(&"ui_tab")
		_signature = ""
		refresh())
	var sum_lbl := _inline_label(h_top, GOLD)
	sum_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sum_lbl.clip_text = true
	var claim_btn := _button("ClaimAllHonors", "", h_top)
	claim_btn.custom_minimum_size = Vector2(104, 18 if _ultra_compact_panel else 20)
	claim_btn.pressed.connect(func() -> void:
		var res: Dictionary = progress.claim_all_honors()
		if int(res["claimed"]) > 0:
			sfx_requested.emit(&"level_up")
			if world != null:
				world.spawn_celebration_burst(simulation.layout.shop_bounds().get_center(), 14, GOLD, CYAN)
			var mat_n: int = int(res["materials"])
			var mat_clause := ("、稀有原料 ×%d" % mat_n) if mat_n > 0 else ""
			show_toast("已领取 %d 项酒馆荣誉谢礼：+%d 金币%s" % [int(res["claimed"]), int(res["coins"]), mat_clause])
			_edited())
	_updaters.append(func() -> void:
		var hs: Dictionary = progress.unclaimed_honor_summary()
		var c_cnt: int = int(hs["count"])
		sum_lbl.text = "已达成 %d/%d 项荣誉" % [int(hs["unlocked_total"]), int(hs["total_entries"])]
		claim_btn.disabled = c_cnt <= 0
		if c_cnt > 0:
			claim_btn.text = "一键领奖 +%d金" % int(hs["coins"])
			TavernTheme.style_button(claim_btn, true, GOLD)
		else:
			claim_btn.text = "谢礼已领完"
			TavernTheme.style_button(claim_btn, false, TavernTheme.RIM))

	# 0. 元宝店长离线交班账单（仅在有待领离线收益时置顶显示）
	if progress.has_offline_report():
		var off_d: Dictionary = progress.pending_offline_report
		var off_row := _hbox(_content, 5)
		off_row.name = "OfflineReportRow"
		off_row.add_child(PixelIcons.rect(PixelIcons.Id.COIN, 14))
		var off_dur := TavernProgress.format_offline_duration(int(off_d.get("seconds", 180)))
		var off_mat := TavernCatalog.material_name(str(off_d.get("material", "pine_bark")))
		var off_lbl := _inline_label(off_row, GOLD)
		off_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		off_lbl.clip_text = true
		off_lbl.text = "离线交班（%s·售%d杯）：+%d金 · %s×%d" % [
			off_dur, int(off_d.get("cups", 1)), int(off_d.get("coins", 0)), off_mat, int(off_d.get("qty", 0))
		]
		var claim_off_btn := _button("ClaimOfflineReport", "领交班", off_row)
		claim_off_btn.custom_minimum_size = Vector2(64, 18 if _ultra_compact_panel else 19)
		TavernTheme.style_button(claim_off_btn, true, GOLD)
		claim_off_btn.pressed.connect(func() -> void:
			var got: Dictionary = progress.claim_offline_report()
			if bool(got.get("claimed", false)):
				sfx_requested.emit(&"level_up")
				if world != null:
					world.spawn_celebration_burst(simulation.layout.shop_bounds().get_center(), 12, GOLD, CYAN)
				show_toast("已收下元宝离线交班：+%d 金币、+%d 经营值、原料 ×%d" % [
					int(got["coins"]), int(got["xp"]), int(got["materials"])
				])
				_edited())
		_add_hairline(_content)

	# 0a. 星级名店无限声望阶梯（5级满级后每 +500 经营值晋升 1 星并赠送补给礼盒）
	var focus_row := _hbox(_content, 4)
	focus_row.name = "FocusCompanionRow"
	focus_row.add_child(PixelIcons.rect(PixelIcons.Id.SUN, 13))
	var focus_lbl := _inline_label(focus_row, CYAN)
	focus_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	focus_lbl.clip_text = true
	var f_btns: Dictionary = {}
	for f_min: int in [25, 45, 5]:
		var fb := _button("FocusBtn_%d" % f_min, "%d分" % f_min, focus_row)
		fb.custom_minimum_size = Vector2(38, 18 if _ultra_compact_panel else 19)
		fb.pressed.connect(func() -> void:
			progress.start_focus_timer(f_min)
			sfx_requested.emit(&"ui_click")
			show_toast("已开启 %d 分钟伴工专注钟（满钟赠茶歇礼与全员呼噜）" % f_min)
			_edited())
		f_btns[f_min] = fb
	var f_stop := _button("FocusBtn_0", "停", focus_row)
	f_stop.custom_minimum_size = Vector2(30, 18 if _ultra_compact_panel else 19)
	f_stop.pressed.connect(func() -> void:
		progress.stop_focus_timer()
		sfx_requested.emit(&"ui_click")
		_edited())
	_updaters.append(func() -> void:
		if progress.is_focus_active():
			focus_lbl.text = "伴工专注 %s（已满%d场）" % [progress.focus_clock_text(), progress.focus_sessions_completed]
			focus_lbl.add_theme_color_override("font_color", GOLD)
		else:
			focus_lbl.text = "伴工专注钟（已满%d场·F9切换）" % progress.focus_sessions_completed
			focus_lbl.add_theme_color_override("font_color", CYAN)
		for f_min: int in [25, 45, 5]:
			var act_f: bool = progress.is_focus_active() and progress.focus_target_minutes == f_min
			TavernTheme.style_button(f_btns[f_min] as Button, act_f, GOLD if act_f else TavernTheme.RIM)
		f_stop.disabled = not progress.is_focus_active()
		TavernTheme.style_button(f_stop, false, WARN if progress.is_focus_active() else TavernTheme.RIM))
	_add_hairline(_content)
	var rep_row := _hbox(_content, 5)
	rep_row.add_child(PixelIcons.rect(PixelIcons.Id.GIFT, 13))
	var rep_lbl := _inline_label(rep_row, GOLD)
	rep_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rep_lbl.clip_text = true
	_updaters.append(func() -> void:
		if progress.level() < TavernCatalog.MAX_LEVEL:
			rep_lbl.text = "名店声望：升至 5 级（1000 经营值）后开启无限星级与补给礼盒"
			rep_lbl.add_theme_color_override("font_color", DIM)
		else:
			var r_now: int = progress.reputation_rank()
			var r_in: int = progress.reputation_xp_in_tier()
			var r_pend: int = progress.unclaimed_reputation_chests()
			var pend_str := (" · 待领礼盒×%d" % r_pend) if r_pend > 0 else " · 每+500值赠礼盒"
			rep_lbl.text = "名店声望 ★%d（下一星 %d/%d 经营值%s）" % [r_now, r_in, TavernCatalog.REPUTATION_XP_STEP, pend_str]
			rep_lbl.add_theme_color_override("font_color", GOLD if r_pend > 0 else CYAN))
	_add_hairline(_content)

	# 0b. 全店畅销招牌榜 Top 3（汇总历史出杯、宗师金印与精酿星级）+ 一键复制酒馆名片
	var top_head := _hbox(_content, 4)
	top_head.add_child(PixelIcons.rect(PixelIcons.Id.MENU, 13))
	var top_head_lbl := _inline_label(top_head, GOLD)
	top_head_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_head_lbl.clip_text = true
	top_head_lbl.text = "畅销招牌榜（共%d杯·宗师%d印）" % [
		progress.served_total, progress.mastered_recipe_count()
	]
	var copy_card_btn := _button("CopyTavernCard", "复制名片", top_head)
	copy_card_btn.custom_minimum_size = Vector2(72, 18 if _ultra_compact_panel else 19)
	TavernTheme.style_button(copy_card_btn, false, CYAN)
	copy_card_btn.pressed.connect(func() -> void: copy_business_card())
	var top_drinks: Array[Dictionary] = progress.top_selling_drinks(3)
	if top_drinks.is_empty():
		var empty_top := _inline_label(_content, DIM)
		empty_top.name = "TopDrinksEmpty"
		empty_top.text = "暂未售出酒水，开张出杯后自动统计畅销前三名"
	else:
		for r_i: int in top_drinks.size():
			var td: Dictionary = top_drinks[r_i]
			var t_row := _hbox(_content, 4)
			t_row.name = "TopDrinkRow_%d" % (r_i + 1)
			t_row.add_child(TavernIcon.make("drink", str(td["id"]), 15.0))
			var seal_s := "·宗师" if bool(td["mastered"]) else ""
			var star_n: int = int(td["stars"])
			var star_s := ("·" + "★".repeat(star_n)) if star_n > 0 else ""
			var left_l := _inline_label(t_row, GOLD if r_i == 0 else TEXT)
			left_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			left_l.clip_text = true
			left_l.text = "第%d名 %s%s%s" % [r_i + 1, str(td["name"]), seal_s, star_s]
			var right_l := _inline_label(t_row, GOLD if r_i == 0 else CYAN)
			right_l.text = "已售%d杯 · %d金" % [int(td["cups"]), int(td["price"])]
	_add_hairline(_content)

	# 1. 六大街区名片熟客
	var vip_head := _hbox(_content, 4)
	vip_head.add_child(PixelIcons.rect(PixelIcons.Id.STAR, 13))
	_inline_label(vip_head, CYAN).text = "街区名片熟客（喝到心愿酒或星级精酿酒赠谢礼）"
	var vip_guide_row := _hbox(_content, 4)
	vip_guide_row.name = "VipDossierGuideRow"
	vip_guide_row.add_child(PixelIcons.rect(PixelIcons.Id.SPARKLE, 13))
	var vip_guide_lbl := _inline_label(vip_guide_row, GOLD)
	vip_guide_lbl.name = "VipDossierGuideLabel"
	vip_guide_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vip_guide_lbl.clip_text = true
	var vip_jump_btn := _button("VipGuideJump", "", vip_guide_row)
	vip_jump_btn.custom_minimum_size = Vector2(56, 18 if _ultra_compact_panel else 19)
	_updaters.append(func() -> void:
		var g_info: Dictionary = progress.next_vip_collection_guide()
		vip_guide_lbl.text = str(g_info.get("text", ""))
		vip_guide_lbl.add_theme_color_override("font_color", GOOD if bool(g_info.get("all_done", false)) else GOLD)
		var j_tab: String = str(g_info.get("jump_tab", ""))
		vip_jump_btn.visible = not j_tab.is_empty()
		if vip_jump_btn.visible:
			vip_jump_btn.text = str(g_info.get("jump_label", "前往"))
			TavernTheme.style_button(vip_jump_btn, false, CYAN)
			for conn: Dictionary in vip_jump_btn.pressed.get_connections():
				vip_jump_btn.pressed.disconnect(conn["callable"] as Callable)
			vip_jump_btn.pressed.connect(_select_tab.bind(j_tab)))
	for vid: String in TavernCatalog.VIP_ORDER:
		var ve: Dictionary = TavernCatalog.VIP_REGULARS[vid]
		var sp_id: String = str(ve["species"])
		var wishes: Array = ve["wishes"]
		var w1: String = TavernCatalog.drink_name(str(wishes[0])) if not wishes.is_empty() else ""
		var v_row := _hbox(_content, 4)
		v_row.add_child(TavernIcon.make("customer", sp_id, 16.0))
		var v_info := _inline_label(v_row, TEXT)
		v_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v_info.clip_text = true
		var v_state := _inline_label(v_row, DIM)
		_updaters.append(func() -> void:
			var visits: int = int(progress.vip_visits.get(vid, 0))
			var wished: bool = bool(progress.vip_wishes.get(vid, false))
			var claimed: bool = vid in progress.claimed_vip_gifts
			v_info.text = "%s·%s（到访%d次·心愿%s）" % [str(ve["name"]), str(ve["role"]), visits, w1]
			if claimed:
				v_state.text = "已收谢礼"
				v_state.add_theme_color_override("font_color", GOOD)
			elif wished:
				v_state.text = "可领+%d金" % int(ve["reward_coins"])
				v_state.add_theme_color_override("font_color", GOLD)
			else:
				v_state.text = "待招待" if visits == 0 else "待点亮心愿"
				v_state.add_theme_color_override("font_color", DIM))

	_add_hairline(_content)

	# 2. 十二枚酒馆荣誉勋章
	var medal_head := _hbox(_content, 4)
	medal_head.add_child(PixelIcons.rect(PixelIcons.Id.SPARKLE, 13))
	_inline_label(medal_head, GOLD).text = "酒馆荣誉勋章"
	for m: Dictionary in TavernCatalog.HONOR_MEDALS:
		var mid: String = str(m["id"])
		var m_title: String = str(m["title"])
		var m_desc: String = str(m["desc"])
		var m_rew: int = int(m["reward"])
		var m_row := _hbox(_content, 4)
		var m_icon := PixelIcons.rect(PixelIcons.Id.STAR, 13)
		m_row.add_child(m_icon)
		var m_lbl := _inline_label(m_row, TEXT)
		m_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		m_lbl.clip_text = true
		var m_status := _inline_label(m_row, DIM)
		_updaters.append(func() -> void:
			var prog: Vector2i = progress.medal_progress(mid)
			var unlocked: bool = prog.x >= prog.y
			var claimed: bool = mid in progress.claimed_medals
			m_icon.texture = PixelIcons.tex(PixelIcons.Id.CHECK if claimed else (PixelIcons.Id.STAR if unlocked else PixelIcons.Id.LOCK))
			m_lbl.text = "%s：%s（%d/%d）" % [m_title, m_desc, prog.x, prog.y]
			m_lbl.add_theme_color_override("font_color", GOLD if (unlocked and not claimed) else (TEXT if unlocked else DIM))
			if claimed:
				m_status.text = "已领"
				m_status.add_theme_color_override("font_color", GOOD)
			elif unlocked:
				m_status.text = "可领+%d金" % m_rew
				m_status.add_theme_color_override("font_color", GOLD)
			else:
				m_status.text = "+%d金" % m_rew
				m_status.add_theme_color_override("font_color", DIM))

	_add_hairline(_content)
	var hk_row := _hbox(_content, 4)
	hk_row.name = "DesktopShortcutHintRow"
	hk_row.add_child(PixelIcons.rect(PixelIcons.Id.CLOCK, 13))
	var hk_lbl := _inline_label(hk_row, DIM)
	hk_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hk_lbl.clip_text = true
	hk_lbl.text = "热键：1-5切页 · F7轮班 · F8窥屏 · F9伴工 · M静音"


func _build_stats_bottom_controls() -> void:
	_add_hairline(_pinned_bottom)
	var win_btn_h: float = 17.0 if _ultra_compact_panel else 20.0
	var win_row := _hbox(_pinned_bottom, 4)
	_inline_label(win_row, DIM).text = "画面比例"
	for index: int in range(SCALES.size()):
		var active_s := is_equal_approx(simulation.display_scale, SCALES[index])
		var choice: Button = _button("Scale%d" % index, "%d%%" % roundi(SCALES[index] * 100.0), win_row)
		choice.custom_minimum_size = Vector2(40, win_btn_h)
		TavernTheme.style_button(choice, active_s, GOLD if active_s else TavernTheme.RIM)
		choice.pressed.connect(func() -> void:
			simulation.display_scale = SCALES[index]
			scale_requested.emit(simulation.display_scale)
			_edited())
	var w_sp := Control.new()
	w_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	win_row.add_child(w_sp)

	var peek_btn := _button("PeekMode", "窥屏", win_row)
	peek_btn.tooltip_text = "一键桌面窥屏免打扰收纳（快捷键 F8 或 Esc 恢复）"
	peek_btn.custom_minimum_size = Vector2(46, win_btn_h)
	TavernTheme.style_button(peek_btn, false, CYAN)
	peek_btn.pressed.connect(func() -> void: set_peek_mode(true))

	var min_btn := _button("Minimize", "最小化", win_row)
	min_btn.custom_minimum_size = Vector2(52, win_btn_h)
	min_btn.pressed.connect(func() -> void: minimize_requested.emit())

	var quit_btn := _button("Quit", "保存退出", win_row)
	quit_btn.custom_minimum_size = Vector2(64, win_btn_h)
	TavernTheme.style_button(quit_btn, false, WARN)
	quit_btn.pressed.connect(func() -> void: quit_requested.emit())


# --- 像素控件工具（去同款厚框化：细分割线 + 单处详情底衬 + 可点选账本行） --------

func _add_hairline(parent: Node, tint: Color = Color("313d66")) -> void:
	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(0, 1)
	line.color = tint
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)


func _detail_strip(parent: Node = null) -> VBoxContainer:
	var host: Node = parent if parent != null else _content
	var wrap := PanelContainer.new()
	var flat := StyleBoxFlat.new()
	flat.bg_color = Color("181e38")
	flat.border_color = TavernTheme.BRASS
	flat.border_width_left = 2
	flat.anti_aliasing = false
	flat.content_margin_left = 6
	flat.content_margin_right = 5
	flat.content_margin_top = 1 if _ultra_compact_panel else (2 if _compact_panel else 3)
	flat.content_margin_bottom = 1 if _ultra_compact_panel else (2 if _compact_panel else 3)
	wrap.add_theme_stylebox_override("panel", flat)
	host.add_child(wrap)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	wrap.add_child(col)
	return col


func _selectable_row_dynamic(is_focused: Callable, is_active: Callable, on_pick: Callable) -> HBoxContainer:
	var wrap := PanelContainer.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_PASS
	wrap.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var flat := StyleBoxFlat.new()
	flat.anti_aliasing = false
	flat.border_width_bottom = 1
	flat.content_margin_left = 5
	flat.content_margin_right = 10
	flat.content_margin_top = 1 if _ultra_compact_panel else 2
	flat.content_margin_bottom = 1 if _ultra_compact_panel else 2
	wrap.add_theme_stylebox_override("panel", flat)
	var sync_style := func() -> void:
		var f: bool = bool(is_focused.call())
		var a: bool = bool(is_active.call())
		flat.bg_color = Color("2b3563") if f else (Color("1e2545") if a else Color(0, 0, 0, 0))
		flat.border_color = GOLD if f else Color("2a3357")
		flat.border_width_left = 2 if f else 0
	sync_style.call()
	_updaters.append(sync_style)
	wrap.gui_input.connect(func(ev: InputEvent) -> void:
		var mb := ev as InputEventMouseButton
		if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			on_pick.call())
	_content.add_child(wrap)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	wrap.add_child(row)
	return row


func _hbox(parent: Node, sep: int = 4) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", sep)
	parent.add_child(row)
	return row


func _overlay_hbox(parent: Control, sep: int = 3) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", sep)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	return box


func _button(id: String, text: String, parent: Node) -> Button:
	var result := Button.new()
	result.name = id
	result.text = text
	result.custom_minimum_size.y = 18.0 if _ultra_compact_panel else (19.0 if _compact_panel else 20.0)
	result.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	result.add_theme_font_size_override("font_size", 12)
	TavernTheme.style_button(result, false, TavernTheme.RIM)
	parent.add_child(result)
	return result


func _icon_button(id: String, icon_id: PixelIcons.Id, parent: Node, min_sz: Vector2, icon_px: int = 16) -> Button:
	var btn := _button(id, "", parent)
	btn.custom_minimum_size = min_sz
	var holder := _overlay_hbox(btn, 0)
	holder.add_child(PixelIcons.rect(icon_id, icon_px))
	return btn


func _inline_label(parent: Node, color: Color = TEXT) -> Label:
	var result := Label.new()
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result.add_theme_color_override("font_color", color)
	result.add_theme_font_size_override("font_size", 12)
	result.add_theme_constant_override("line_spacing", 1 if _compact_panel else 2)
	parent.add_child(result)
	return result


func _clear_children(node: Node) -> void:
	for child: Node in node.get_children():
		node.remove_child(child)
		child.queue_free()


func last_copied_business_card() -> String:
	return _last_copied_card


func copy_business_card() -> String:
	if simulation == null:
		return ""
	_last_copied_card = simulation.build_shareable_business_card()
	if DisplayServer.get_name() != "headless":
		DisplayServer.clipboard_set(_last_copied_card)
	sfx_requested.emit(&"level_up")
	show_toast("已复制【猫猫酒馆名片】，可粘贴分享给好友！")
	return _last_copied_card


func _trigger_smart_roster(rotate_shift: bool) -> void:
	if simulation == null:
		return
	var res: Dictionary = simulation.auto_assign_best_roster(rotate_shift)
	if not simulation.progress.is_audio_muted():
		sfx_requested.emit(&"ui_tab")
	var prefix := "两班轮换完成" if rotate_shift else "已按能力最优排班"
	show_toast("%s：%s" % [prefix, str(res.get("summary", ""))])
	_edited()

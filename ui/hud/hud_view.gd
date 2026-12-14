extends Control
class_name HudView

## 桌面酒馆像素界面：纯图标资产牌、手势动作引导、像素摇壶入口，以及五页去文字化图标经营面板。
## 面板不使用独立弹窗（下拉框/原生 Tooltip），避免被透明穿透天际线裁剪。

signal minimize_requested
signal quit_requested
signal scale_requested(value: float)
signal layout_edited
signal interaction_changed
signal research_requested(target: String)

const TABS: Array[String] = ["酒单", "研发", "猫猫", "建造", "经营"]
const TAB_ICONS: Array[PixelIcons.Id] = [
	PixelIcons.Id.MENU,
	PixelIcons.Id.RESEARCH,
	PixelIcons.Id.CAT,
	PixelIcons.Id.BUILD,
	PixelIcons.Id.BUSINESS,
]
const PANEL_SIZE := Vector2(404.0, 268.0)
const TEXT: Color = TavernTheme.TEXT
const DIM: Color = TavernTheme.MUTED
const GOOD: Color = TavernTheme.SAGE
const WARN: Color = TavernTheme.CORAL
const GOLD: Color = TavernTheme.GOLD
const CYAN: Color = TavernTheme.CYAN
const SCALES: Array[float] = [0.8, 1.0, 1.2]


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


class AppealPips:
	extends Control
	var values: Array[float] = [0.0, 0.0, 0.0]

	func _init(a0: float, a1: float, a2: float) -> void:
		values = [clampf(a0, 0.0, 1.0), clampf(a1, 0.0, 1.0), clampf(a2, 0.0, 1.0)]
		custom_minimum_size = Vector2(18, 14)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		var cols: Array[Color] = [TavernTheme.SAGE, TavernTheme.CYAN, TavernTheme.GOLD]
		for i: int in 3:
			var bx := i * 6.0
			draw_rect(Rect2(bx, 0, 4, 14), TavernTheme.DEEP)
			var bh := maxf(2.0, roundf(values[i] * 14.0))
			draw_rect(Rect2(bx, 14.0 - bh, 4, bh), cols[i])


var simulation: TavernSimulation
var world: TavernWorldView
var selected_id: String = ""
var panel_open: bool = false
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
var _wallet: Label
var _content: VBoxContainer
var _tab_buttons: Dictionary = {}
var _tab: String = "酒单"
var _signature: String = ""
var _updaters: Array[Callable] = []
var _elapsed: float = 0.0
var _anim_clock: float = 0.0
var _plate_hold: float = 0.0
var _toasts: Array[String] = []
var _toast_left: float = 0.0
var _dirty: bool = true
var _bench: Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(TavernLayout.DEFAULT_WIDTH, TavernLayout.HEIGHT)
	TavernTheme.apply_pixel_theme(self, 12)


func configure(model: TavernSimulation, world_view: TavernWorldView) -> void:
	simulation = model
	world = world_view
	size = Vector2(simulation.layout.width, TavernLayout.HEIGHT)
	_build_plate()
	_build_banner()
	_build_toast()
	_build_bench()
	_pointer_cue = PixelIcons.rect(PixelIcons.Id.HAND_HOLD, 22)
	_pointer_cue.visible = false
	add_child(_pointer_cue)
	_build_panel()
	simulation.progress.changed.connect(_mark_dirty)
	simulation.layout_changed.connect(_mark_dirty)
	simulation.notice.connect(show_toast)
	_select_tab(_default_tab())
	set_panel_open(false)
	refresh()


func _mark_dirty() -> void:
	_dirty = true


func set_canvas_width(width: float) -> void:
	size = Vector2(width, TavernLayout.HEIGHT)
	refresh()


func _process(delta: float) -> void:
	if simulation == null:
		return
	_anim_clock += delta
	_plate_hold = maxf(0.0, _plate_hold - delta)
	if _toast_left > 0.0:
		_toast_left -= delta
		if _toast_left <= 0.0:
			_toasts.pop_front()
			_toast_left = 4.0 if not _toasts.is_empty() else 0.0
			interaction_changed.emit()
	_panel.modulate.a = 0.3 if _carrying_cat() else 1.0
	if _pointer_cue != null and _pointer_cue.visible:
		_update_pointer_cue()
	_elapsed += delta
	if _dirty or _elapsed >= 0.15:
		_elapsed = 0.0
		refresh()


# --- 图标资产牌、图形引导与通知 -----------------------------------------------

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
	_plate_xp = PixelGauge.new(30.0, 8.0, GOOD, TavernTheme.RIM)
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
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(TavernTheme.PANEL_RAISED, GOLD, 1))
	_banner_box = HBoxContainer.new()
	_banner_box.add_theme_constant_override("separation", 4)
	_banner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_child(_banner_box)
	add_child(_banner)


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
	_bench.size = Vector2(56, 32)
	TavernTheme.style_button(_bench, false, GOLD)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bench.add_child(row)
	row.add_child(PixelIcons.rect(PixelIcons.Id.RESEARCH, 18))
	row.add_child(PixelIcons.rect(PixelIcons.Id.SPARKLE, 13))
	_bench.pressed.connect(research_requested.emit.bind(""))
	add_child(_bench)


func show_toast(message: String) -> void:
	if message.is_empty():
		return
	_toasts.append(message)
	if _toasts.size() > 4:
		_toasts.pop_front()
	if _toast_left <= 0.0:
		_toast_left = 4.0
	_dirty = true
	interaction_changed.emit()


func pulse_assets() -> void:
	_plate_hold = 2.5


func clock_short() -> String:
	var left: int = int(ceil(simulation.phase_left()))
	return "%d:%02d" % [left / 60, left % 60]


func _tutorial_state() -> String:
	var progress: TavernProgress = simulation.progress
	if simulation.open_bar_slots() == 0:
		return "staff_bar"
	if simulation.layout.sets.is_empty():
		return "place_table"
	if not progress.tutorial_active():
		return ""
	return "step_%d" % progress.tutorial_step


func _rebuild_tutorial_icons(state: String) -> void:
	_clear_children(_banner_box)
	match state:
		"staff_bar":
			_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.CAT, 16))
			_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.ARROW_RIGHT, 14))
			_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.SHAKER, 16))
		"place_table":
			_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.BUILD, 16))
			_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.ARROW_RIGHT, 14))
			_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.CHAIR, 16))
			_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.PLUS, 12))
		"step_0":
			_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.MENU, 16))
			_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.ARROW_RIGHT, 14))
			_banner_box.add_child(TavernIcon.make("material", "pine_bark", 16.0))
			_inline_label(_banner_box, GOLD).text = "×2"
		"step_1":
			_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.HAND_HOLD, 16))
			_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.ARROW_RIGHT, 14))
			_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.RESEARCH, 16))
			_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.SPARKLE, 14))
		"step_2":
			_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.MENU, 16))
			_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.ARROW_RIGHT, 14))
			_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.CHECK, 16))
		"step_3":
			_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.BUILD, 16))
			_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.ARROW_RIGHT, 14))
			_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.SPARKLE, 16))
			_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.PLUS, 12))
		"step_4":
			_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.LANTERN_LIT, 16))
			_inline_label(_banner_box, GOLD).text = "×5"
			_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.ARROW_RIGHT, 14))
			_banner_box.add_child(PixelIcons.rect(PixelIcons.Id.COIN, 16))
			_inline_label(_banner_box, GOLD).text = "×2"


func _update_pointer_cue() -> void:
	if _carrying_cat() or simulation == null:
		_pointer_cue.visible = false
		return
	var state := _tutorial_state()
	var bob := roundf(sin(_anim_clock * 6.0) * 3.0)
	var shop: Rect2 = simulation.layout.shop_bounds()
	if state == "step_1" and _bench.visible:
		_pointer_cue.visible = true
		_pointer_cue.position = Vector2(_bench.position.x + 17.0, maxf(2.0, _bench.position.y - 22.0 + bob)).round()
	elif state in ["place_table", "step_2", "step_3"] and not panel_open:
		_pointer_cue.visible = true
		_pointer_cue.position = Vector2(shop.position.x + 206.0, shop.position.y + 88.0 + bob).round()
	else:
		_pointer_cue.visible = false


func _place_strip(strip: PanelContainer, center_x: float, bottom: float) -> float:
	strip.reset_size()
	var strip_size: Vector2 = strip.get_combined_minimum_size()
	strip.size = strip_size
	var min_left := (_panel.position.x + PANEL_SIZE.x + 8.0) if panel_open else 4.0
	var max_left := maxf(min_left, size.x - strip_size.x - 4.0)
	strip.position = Vector2(
		roundf(clampf(center_x - strip_size.x * 0.5, min_left, max_left)),
		roundf(maxf(2.0, bottom - strip_size.y))
	)
	return strip.position.y - 3.0


func _carrying_cat() -> bool:
	return world.is_dragging() and simulation.people.has(simulation.dragged_object)


func _refresh_plate_values() -> void:
	var progress: TavernProgress = simulation.progress
	var lv := progress.level()
	_plate_coin.text = str(progress.coins)
	_plate_lv.text = "Lv.%d" % lv
	var ceiling := progress.xp_ceiling()
	if ceiling < 0:
		_plate_xp.set_value(1.0, GOLD)
	else:
		var floor_xp: int = TavernCatalog.LEVEL_XP[clampi(lv - 1, 0, TavernCatalog.LEVEL_XP.size() - 1)]
		var span := maxi(1, ceiling - floor_xp)
		_plate_xp.set_value(float(progress.business_xp - floor_xp) / float(span), GOOD)
	_plate_prosperity.text = str(progress.prosperity)
	var lit := simulation.lit_lamps()
	for i: int in _plate_lamps.size():
		_plate_lamps[i].color = (TavernTheme.NEON_PINK if lit >= 5 else CYAN) if i < lit else Color("303a63")
	_plate_phase_icon.texture = PixelIcons.tex(PixelIcons.Id.MOON if simulation.is_night() else PixelIcons.Id.SUN)
	_plate_clock.text = clock_short()


func refresh() -> void:
	if _panel == null:
		return
	_dirty = false
	var shop: Rect2 = simulation.layout.shop_bounds()
	var stack_bottom: float = shop.position.y - 4.0
	var clear_view: bool = _carrying_cat()
	_panel.position = Vector2(roundf(clampf(shop.position.x - PANEL_SIZE.x - 10.0, 6.0, maxf(6.0, size.x - PANEL_SIZE.x - 6.0))), 6.0)
	_bench.visible = not clear_view
	_bench.position = Vector2(roundf(clampf(shop.end.x + 14.0, 4.0, size.x - _bench.size.x - 4.0)), roundf(maxf(4.0, shop.position.y - 34.0)))
	_plate.visible = not clear_view and (panel_open or world.shop_hovered or _plate_hold > 0.0)
	if _plate.visible:
		_refresh_plate_values()
		stack_bottom = _place_strip(_plate, shop.get_center().x, stack_bottom)
	var tut_state: String = _tutorial_state()
	_banner.visible = not clear_view and not tut_state.is_empty()
	if _banner.visible:
		if tut_state != _banner_key:
			_banner_key = tut_state
			_rebuild_tutorial_icons(tut_state)
		stack_bottom = _place_strip(_banner, shop.get_center().x, stack_bottom)
	_toast.visible = not clear_view and not _toasts.is_empty()
	if _toast.visible:
		_toast_label.text = _toasts[0]
		_place_strip(_toast, shop.get_center().x, stack_bottom)
	_update_pointer_cue()
	if not panel_open:
		return
	_header_lv.text = "Lv.%d" % simulation.progress.level()
	_wallet.text = str(simulation.progress.coins)
	var signature: String = _tab + "|" + _tab_signature()
	if signature != _signature:
		_signature = signature
		_rebuild_tab()
	for updater: Callable in _updaters:
		updater.call()


func interaction_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if _panel == null:
		return rects
	if panel_open:
		rects.append(Rect2(_panel.position, _panel.size).grow(2.0))
	if _bench.visible:
		rects.append(_bench.get_rect().grow(2.0))
	if _pointer_cue != null and _pointer_cue.visible:
		rects.append(Rect2(_pointer_cue.position, _pointer_cue.size).grow(4.0))
	for strip: PanelContainer in [_plate, _banner, _toast]:
		if strip.visible:
			rects.append(Rect2(strip.position, strip.size).grow(2.0))
	return rects


# --- 像素面板框架 -------------------------------------------------------------

func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.name = "TavernPanel"
	_panel.custom_minimum_size = PANEL_SIZE
	_panel.size = PANEL_SIZE
	_panel.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(TavernTheme.PANEL, TavernTheme.BRASS, 2))
	add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	_panel.add_child(column)

	# 顶部精简图标抬头：[★ Lv.x]  ...  [🪙 金币]  [×]
	var header_plate := PanelContainer.new()
	header_plate.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(TavernTheme.DEEP, TavernTheme.BRASS, 1))
	column.add_child(header_plate)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 5)
	header_plate.add_child(header)
	header.add_child(PixelIcons.rect(PixelIcons.Id.STAR, 16))
	_header_lv = _inline_label(header, GOLD)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	header.add_child(PixelIcons.rect(PixelIcons.Id.COIN, 16))
	_wallet = _inline_label(header, GOLD)
	var close_btn := _icon_button("PanelClose", PixelIcons.Id.CLOSE, header, Vector2(24, 22))
	close_btn.pressed.connect(func() -> void: set_panel_open(false))

	# 五个纯像素大图标页签
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	column.add_child(tabs)
	for idx: int in TABS.size():
		var title_text: String = TABS[idx]
		var tab_button := _icon_button("Tab" + title_text, TAB_ICONS[idx], tabs, Vector2(0, 26), 18)
		tab_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab_button.pressed.connect(_select_tab.bind(title_text))
		_tab_buttons[title_text] = tab_button

	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	TavernTheme.style_scroll(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_content = VBoxContainer.new()
	_content.name = "Content"
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 4)
	scroll.add_child(_content)


func _default_tab() -> String:
	match simulation.progress.tutorial_step:
		1: return "研发"
		3: return "建造"
	return "酒单"


func _select_tab(title_text: String) -> void:
	_tab = title_text
	world.edit_mode = title_text == "建造" and panel_open
	for key: String in _tab_buttons:
		var button: Button = _tab_buttons[key] as Button
		TavernTheme.style_button(button, key == _tab, GOLD if key == _tab else TavernTheme.RIM)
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
	if not panel_open:
		panel_open = true
		_panel.visible = true
	_select_tab(title_text)


func show_status(message: String) -> void:
	if not message.is_empty():
		show_toast(message)


func object_activated(id: String) -> void:
	selected_id = id
	if simulation.people.has(id):
		simulation.click_person(id)
	elif id == TavernWorldView.SHOP:
		if panel_open:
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
	_dirty = true


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		set_panel_open(false)
		world.cancel_pointer()
		get_viewport().set_input_as_handled()


func _tab_signature() -> String:
	var progress: TavernProgress = simulation.progress
	match _tab:
		"酒单": return "%s|%s|%s" % [progress.recipes, progress.menu, progress.formulas]
		"研发": return "%s|%d" % [progress.recipes, progress.level()]
		"猫猫":
			var parts: Array[String] = [str(progress.level())]
			for cat: TavernCat in progress.cats:
				parts.append("%d:%s:%d" % [cat.uid, cat.station, cat.level()])
			return ",".join(parts)
		"建造":
			var looks: Array[String] = []
			for id: String in simulation.layout.sets:
				looks.append("%s:%d" % [id, int(simulation.layout.sets[id]["look"])])
			return "%s|%s|%s|%d|%d|%d|%s" % [looks, progress.decor_owned, simulation.layout.decor.keys(), progress.level(),
				progress.max_table_look(), progress.table_sets_owned, selected_id]
		"经营": return "%s|%s" % [simulation.is_night(), simulation.display_scale]
	return ""


func _rebuild_tab() -> void:
	_clear_children(_content)
	_updaters.clear()
	match _tab:
		"酒单": _build_menu_tab()
		"研发": _build_research_tab()
		"猫猫": _build_cats_tab()
		"建造": _build_build_tab()
		"经营": _build_stats_tab()


func _edited() -> void:
	_dirty = true
	layout_edited.emit()
	interaction_changed.emit()


# --- 1. 酒单（纯图标槽位点阵 + 酒杯 + 偏好顾客头像 + 三档吸引力竖条 + 开关） -----

func _build_menu_tab() -> void:
	var progress: TavernProgress = simulation.progress
	var top := _card_row(TavernTheme.DEEP)
	top.add_child(PixelIcons.rect(PixelIcons.Id.MENU, 16))
	for i: int in TavernCatalog.MENU_LIMIT:
		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(9, 9)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = GOLD if i < progress.menu.size() else Color("333d66")
		top.add_child(dot)
	_inline_label(top, GOLD).text = "%d/%d" % [progress.menu.size(), TavernCatalog.MENU_LIMIT]

	for drink_id: String in TavernCatalog.DRINK_ORDER:
		if drink_id not in progress.recipes:
			continue
		var drink: Dictionary = TavernCatalog.drink(drink_id)
		var on_menu: bool = drink_id in progress.menu
		var row := _card_row(TavernTheme.PANEL_RAISED if on_menu else TavernTheme.DEEP, GOLD if on_menu else TavernTheme.RIM)
		row.add_child(TavernIcon.make("drink", drink_id, 22.0))
		var name_lbl := _inline_label(row, TEXT if on_menu else DIM)
		name_lbl.text = progress.drink_name(drink_id)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.clip_text = true

		row.add_child(PixelIcons.rect(PixelIcons.Id.COIN, 14))
		var price_lbl := _inline_label(row, GOLD)
		row.add_child(PixelIcons.rect(PixelIcons.Id.CLOCK, 14))
		_inline_label(row, DIM).text = "%.1fs" % progress.mix_seconds(drink_id)

		var favorite: String = str(drink["favorite"])
		if not favorite.is_empty():
			row.add_child(TavernIcon.make("species", favorite, 18.0))
		row.add_child(AppealPips.new(progress.attraction(drink_id, 0), progress.attraction(drink_id, 1), progress.attraction(drink_id, 2)))

		var sold_lbl := _inline_label(row, DIM)
		sold_lbl.custom_minimum_size.x = 26.0
		_updaters.append(func() -> void:
			price_lbl.text = str(progress.list_price(drink_id))
			sold_lbl.text = "×%d" % int(progress.drink_sales.get(drink_id, 0)))

		var toggle := _icon_button("Menu_" + drink_id, PixelIcons.Id.CHECK if on_menu else PixelIcons.Id.PLUS, row, Vector2(30, 24), 16)
		TavernTheme.style_button(toggle, on_menu, GOLD if on_menu else TavernTheme.RIM)
		toggle.disabled = (on_menu and progress.menu.size() <= 1) or (not on_menu and progress.menu.size() >= TavernCatalog.MENU_LIMIT)
		toggle.pressed.connect(func() -> void:
			progress.set_on_menu(drink_id, not on_menu)
			_edited())


# --- 2. 研发（6种材料库存格 + 自由研发金卡 + 特调材料图标进度） ---------------

func _build_research_tab() -> void:
	var progress: TavernProgress = simulation.progress
	var top := _card_row(TavernTheme.DEEP)
	for material: String in TavernCatalog.MATERIAL_ORDER:
		top.add_child(TavernIcon.make("material", material, 16.0))
		var count := _inline_label(top, TEXT)
		count.custom_minimum_size.x = 18.0
		_updaters.append(func() -> void: count.text = str(int(progress.materials.get(material, 0))))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	var free_btn := _button("FreeMix", "", top)
	free_btn.custom_minimum_size = Vector2(68, 24)
	TavernTheme.style_button(free_btn, true, GOLD)
	var free_icons := _overlay_hbox(free_btn)
	free_icons.add_child(PixelIcons.rect(PixelIcons.Id.RESEARCH, 16))
	free_icons.add_child(PixelIcons.rect(PixelIcons.Id.SPARKLE, 14))
	free_btn.pressed.connect(research_requested.emit.bind(DrinkTrial.HOUSE[0]))

	for drink_id: String in TavernCatalog.DRINK_ORDER:
		if drink_id in progress.recipes or drink_id in DrinkTrial.HOUSE:
			continue
		var drink: Dictionary = TavernCatalog.drink(drink_id)
		var locked: bool = progress.level() < int(drink["level"])
		var row := _card_row(TavernTheme.DEEP)
		row.add_child(TavernIcon.make("drink", drink_id, 22.0))
		var name_lbl := _inline_label(row, DIM if locked else TEXT)
		name_lbl.text = str(drink["name"])
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.clip_text = true

		row.add_child(PixelIcons.rect(PixelIcons.Id.COIN, 14))
		_inline_label(row, GOLD).text = str(int(drink["price"]))
		var favorite := str(drink["favorite"])
		if not favorite.is_empty():
			row.add_child(TavernIcon.make("species", favorite, 18.0))

		var req_box := HBoxContainer.new()
		req_box.add_theme_constant_override("separation", 3)
		row.add_child(req_box)
		if locked:
			req_box.add_child(PixelIcons.rect(PixelIcons.Id.LOCK, 14))
			_inline_label(req_box, WARN).text = "Lv.%d" % int(drink["level"])
		var mat_labels: Dictionary = {}
		for material: String in drink["cost"]:
			req_box.add_child(TavernIcon.make("material", material, 15.0))
			var ml := _inline_label(req_box, DIM)
			mat_labels[material] = ml

		var research := _icon_button("Research_" + drink_id, PixelIcons.Id.RESEARCH, row, Vector2(32, 24), 16)
		research.pressed.connect(research_requested.emit.bind(drink_id))
		_updaters.append(func() -> void:
			var ready := progress.can_research(drink_id)
			TavernTheme.style_button(research, ready, GOLD if ready else TavernTheme.RIM)
			for material: String in drink["cost"]:
				var have := int(progress.materials.get(material, 0))
				var need := int(drink["cost"][material])
				var lbl: Label = mat_labels[material] as Label
				lbl.text = "%d/%d" % [have, need]
				lbl.add_theme_color_override("font_color", GOOD if have >= need else WARN))


# --- 3. 猫猫（招募图标卡 + 角色头像 + 三色迷你能力条 + 四个纯图标岗位键） ------

func _build_cats_tab() -> void:
	var progress: TavernProgress = simulation.progress
	var top := _card_row(TavernTheme.DEEP)
	top.add_child(PixelIcons.rect(PixelIcons.Id.CAT, 16))
	var roster_lbl := _inline_label(top, TEXT)
	top.add_child(PixelIcons.rect(PixelIcons.Id.HEART, 14))
	var charm_lbl := _inline_label(top, GOOD)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)

	var recruit := _button("Recruit", "", top)
	recruit.custom_minimum_size = Vector2(88, 24)
	var rec_box := _overlay_hbox(recruit)
	rec_box.add_child(PixelIcons.rect(PixelIcons.Id.CAT_ADD, 16))
	rec_box.add_child(PixelIcons.rect(PixelIcons.Id.COIN, 14))
	var rec_cost := _inline_label(rec_box, GOLD)
	recruit.pressed.connect(func() -> void:
		var cat: TavernCat = simulation.recruit()
		if cat != null:
			show_toast("%s +%s" % [cat.name, "★".repeat(cat.rarity + 1)])
			_edited())
	_updaters.append(func() -> void:
		roster_lbl.text = "%d/%d" % [progress.cats.size(), TavernCatalog.MAX_CATS]
		charm_lbl.text = "+%d%%" % roundi(simulation.charm_bonus() * 100.0)
		rec_cost.text = str(progress.gacha_cost())
		recruit.disabled = not progress.can_recruit())

	for cat: TavernCat in progress.cats:
		var row := _card_row(TavernTheme.DEEP)
		var portrait := TavernIcon.make("cat", cat.body, 26.0)
		portrait.self_modulate = cat.tint_color()
		row.add_child(portrait)

		var info := VBoxContainer.new()
		info.add_theme_constant_override("separation", 2)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var name_row := HBoxContainer.new()
		name_row.add_theme_constant_override("separation", 4)
		info.add_child(name_row)
		_inline_label(name_row, TEXT).text = cat.name
		_inline_label(name_row, TavernCatalog.RARITY_COLORS[cat.rarity] as Color).text = "★".repeat(cat.rarity + 1)
		var lv_lbl := _inline_label(name_row, DIM)
		_updaters.append(func() -> void: lv_lbl.text = "Lv.%d" % cat.level())

		var stat_row := HBoxContainer.new()
		stat_row.add_theme_constant_override("separation", 3)
		info.add_child(stat_row)
		for pair: Array in [
			[PixelIcons.Id.SHAKER, cat.craft, CYAN],
			[PixelIcons.Id.BROOM, cat.tidy, GOOD],
			[PixelIcons.Id.HEART, cat.charm, TavernTheme.NEON_PINK],
		]:
			stat_row.add_child(PixelIcons.rect(pair[0] as PixelIcons.Id, 11))
			var g := PixelGauge.new(26.0, 6.0, pair[2] as Color, TavernTheme.RIM)
			g.set_value(float(pair[1]) / 1.8, pair[2] as Color)
			stat_row.add_child(g)

		var station_defs: Array = [
			["bar_0", PixelIcons.Id.SHAKER, "1"],
			["bar_1", PixelIcons.Id.SHAKER, "2"],
			["clean_0", PixelIcons.Id.BROOM, ""],
			["", PixelIcons.Id.SLEEP, ""],
		]
		for opt: Array in station_defs:
			var station: String = str(opt[0])
			var unlocked := station.is_empty() or simulation.station_unlocked(station)
			var active: bool = cat.station == station
			var btn := _button("Cat%d_%s" % [cat.uid, station if not station.is_empty() else "idle"], "", row)
			btn.custom_minimum_size = Vector2(30 if str(opt[2]).is_empty() else 36, 24)
			TavernTheme.style_button(btn, active, GOLD if active else TavernTheme.RIM)
			btn.disabled = not unlocked
			var b_row := _overlay_hbox(btn, 1)
			b_row.add_child(PixelIcons.rect(PixelIcons.Id.LOCK if not unlocked else (opt[1] as PixelIcons.Id), 14))
			if unlocked and not str(opt[2]).is_empty():
				_inline_label(b_row, TavernTheme.DEEP if active else TEXT).text = str(opt[2])
			btn.pressed.connect(func() -> void:
				if station.is_empty():
					simulation.unassign_cat(cat.uid)
				else:
					simulation.assign_cat(cat.uid, station)
				_edited())


# --- 4. 建造（繁荣度进度条 + 桌椅套数图形卡 + 装饰原画购买摆放卡） ------------

func _build_build_tab() -> void:
	var progress: TavernProgress = simulation.progress
	var layout: TavernLayout = simulation.layout

	var top := _card_row(TavernTheme.DEEP)
	top.add_child(PixelIcons.rect(PixelIcons.Id.SPARKLE, 16))
	var pros_val := _inline_label(top, GOLD)
	var pros_bar := PixelGauge.new(120.0, 10.0, CYAN, TavernTheme.BRASS)
	top.add_child(pros_bar)
	top.add_child(PixelIcons.rect(PixelIcons.Id.FOOTSTEPS, 14))
	var pros_bonus := _inline_label(top, GOOD)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	top.add_child(PixelIcons.rect(PixelIcons.Id.DRAG_LR, 16))
	_updaters.append(func() -> void:
		pros_val.text = str(progress.prosperity)
		var lv := progress.prosperity_level()
		var cap_step: int = TavernCatalog.PROSPERITY_STEPS.back() if lv >= TavernCatalog.PROSPERITY_STEPS.size() else TavernCatalog.PROSPERITY_STEPS[lv]
		var prev_step: int = 0 if lv == 0 else TavernCatalog.PROSPERITY_STEPS[mini(lv - 1, TavernCatalog.PROSPERITY_STEPS.size() - 1)]
		var ratio := 1.0 if lv >= TavernCatalog.PROSPERITY_STEPS.size() else float(progress.prosperity - prev_step) / float(maxi(1, cap_step - prev_step))
		pros_bar.set_value(ratio, GOLD if lv >= TavernCatalog.PROSPERITY_STEPS.size() else CYAN)
		pros_bonus.text = "+%d%%" % roundi(progress.prosperity_bonus() * 100.0))

	# 桌椅套数与选中外观/收起操作合为一张直观图形卡
	var table_card := _card_row(TavernTheme.PANEL_RAISED, GOLD if layout.sets.has(selected_id) else TavernTheme.BRASS)
	var active_look := int(layout.sets[selected_id]["look"]) if layout.sets.has(selected_id) else 0
	table_card.add_child(TavernIcon.make("table", str(active_look), 26.0))
	var slot_box := HBoxContainer.new()
	slot_box.add_theme_constant_override("separation", 3)
	table_card.add_child(slot_box)
	var slot_rects: Array[ColorRect] = []
	for i: int in TavernLayout.MAX_SETS:
		var sq := ColorRect.new()
		sq.custom_minimum_size = Vector2(10, 10)
		sq.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slot_box.add_child(sq)
		slot_rects.append(sq)
	var table_count := _inline_label(table_card, TEXT)
	var t_spacer := Control.new()
	t_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table_card.add_child(t_spacer)

	if layout.sets.has(selected_id):
		var look: int = int(layout.sets[selected_id]["look"])
		var tip_pct := roundi(float(TavernCatalog.TABLE_LOOKS[look]["tip"]) * 100.0)
		table_card.add_child(PixelIcons.rect(PixelIcons.Id.COIN, 13))
		_inline_label(table_card, GOLD).text = "+%d%%" % tip_pct
		var cycle := _icon_button("CycleLook", PixelIcons.Id.PALETTE, table_card, Vector2(28, 24), 16)
		cycle.disabled = progress.max_table_look() == 0
		cycle.pressed.connect(func() -> void:
			simulation.set_table_look(selected_id, (look + 1) % (progress.max_table_look() + 1))
			_edited())
		var store := _icon_button("StoreTableSet", PixelIcons.Id.STORE_BOX, table_card, Vector2(28, 24), 16)
		store.pressed.connect(func() -> void:
			if simulation.store_table_set(selected_id):
				selected_id = ""
				world.selected_id = ""
			_edited())
		_updaters.append(func() -> void: store.disabled = layout.set_in_use(selected_id))

	var place := _icon_button("PlaceTableSet", PixelIcons.Id.PLACE_OUT, table_card, Vector2(32, 24), 16)
	place.pressed.connect(func() -> void:
		selected_id = simulation.place_table_set()
		world.selected_id = selected_id
		_edited())

	var buy := _button("BuyTableSet", "", table_card)
	buy.custom_minimum_size = Vector2(76, 24)
	var buy_box := _overlay_hbox(buy)
	buy_box.add_child(PixelIcons.rect(PixelIcons.Id.PLUS, 12))
	buy_box.add_child(PixelIcons.rect(PixelIcons.Id.COIN, 14))
	var buy_cost := _inline_label(buy_box, GOLD)
	buy.pressed.connect(func() -> void:
		selected_id = simulation.buy_table_set()
		world.selected_id = selected_id
		_edited())

	_updaters.append(func() -> void:
		var cap: int = progress.max_table_sets()
		for i: int in TavernLayout.MAX_SETS:
			slot_rects[i].color = GOLD if i < layout.sets.size() else (CYAN if i < progress.table_sets_owned else (Color("3a4570") if i < cap else Color("1d2138")))
		table_count.text = "%d/%d" % [layout.sets.size(), cap]
		place.visible = simulation.stored_table_sets() > 0
		buy.visible = simulation.stored_table_sets() == 0 and progress.table_sets_owned < cap
		buy_cost.text = str(progress.next_table_set_cost())
		buy.disabled = not progress.can_buy_table_set())

	# 10 种街边装饰卡片
	for decor_id: String in TavernCatalog.DECOR_ORDER:
		var entry: Dictionary = TavernCatalog.DECOR[decor_id]
		var owned: bool = decor_id in progress.decor_owned
		var placed: bool = layout.decor.has(decor_id)
		var locked: bool = progress.level() < int(entry["level"]) and not owned
		var row := _card_row(TavernTheme.DEEP, GOLD if decor_id == selected_id else TavernTheme.RIM)
		row.add_child(TavernIcon.make("decor", decor_id, 24.0))
		var name_lbl := _inline_label(row, GOLD if decor_id == selected_id else (DIM if locked else TEXT))
		name_lbl.text = str(entry["name"])
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.clip_text = true

		row.add_child(PixelIcons.rect(PixelIcons.Id.SPARKLE, 14))
		_inline_label(row, CYAN).text = "+%d" % int(entry["prosperity"])

		var action := _button("Decor_" + decor_id, "", row)
		action.custom_minimum_size = Vector2(68, 24)
		var a_box := _overlay_hbox(action)
		if placed:
			TavernTheme.style_button(action, true, GOLD)
			a_box.add_child(PixelIcons.rect(PixelIcons.Id.STORE_BOX, 16))
		elif owned:
			a_box.add_child(PixelIcons.rect(PixelIcons.Id.PLACE_OUT, 16))
		elif locked:
			action.disabled = true
			a_box.add_child(PixelIcons.rect(PixelIcons.Id.LOCK, 14))
			_inline_label(a_box, WARN).text = "Lv.%d" % int(entry["level"])
		else:
			a_box.add_child(PixelIcons.rect(PixelIcons.Id.COIN, 14))
			_inline_label(a_box, GOLD).text = str(int(entry["cost"]))
			_updaters.append(func() -> void: action.disabled = not progress.can_buy_decor(decor_id))
		action.pressed.connect(func() -> void:
			if placed:
				simulation.store_decor(decor_id)
			elif owned:
				simulation.place_decor(decor_id)
			elif simulation.buy_decor(decor_id):
				selected_id = decor_id
				world.selected_id = decor_id
			_edited())


# --- 5. 经营与系统（五灯集章 + 三木板负载槽 + 瓶颈一键修复跳转 + 昼夜与缩放） ---

func _build_stats_tab() -> void:
	var progress: TavernProgress = simulation.progress

	# 满堂彩五灯条 + 收益流指标
	var top := _card_row(TavernTheme.DEEP)
	var lamps: Array[TextureRect] = []
	for _i: int in TavernSimulation.STAMPS_PER_BONUS:
		var l_icon := PixelIcons.rect(PixelIcons.Id.LANTERN_DIM, 16)
		top.add_child(l_icon)
		lamps.append(l_icon)
	top.add_child(PixelIcons.rect(PixelIcons.Id.ARROW_RIGHT, 13))
	top.add_child(PixelIcons.rect(PixelIcons.Id.COIN, 15))
	_inline_label(top, GOLD).text = "×2"
	top.add_child(PixelIcons.rect(PixelIcons.Id.GIFT, 15))
	var top_sp := Control.new()
	top_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(top_sp)
	top.add_child(PixelIcons.rect(PixelIcons.Id.COIN, 14))
	var cpm_lbl := _inline_label(top, GOLD)
	top.add_child(PixelIcons.rect(PixelIcons.Id.MENU, 14))
	var ticket_lbl := _inline_label(top, TEXT)

	# 三块木板可视化仪表（客流 / 吧台效率 / 座位容量），瓶颈项亮起 [!] + 一键跳转修复键！
	var planks := [
		{"key": "traffic", "icon": PixelIcons.Id.FOOTSTEPS, "tab": "研发", "fix_icon": PixelIcons.Id.RESEARCH},
		{"key": "efficiency", "icon": PixelIcons.Id.SHAKER, "tab": "猫猫", "fix_icon": PixelIcons.Id.CAT},
		{"key": "seat", "icon": PixelIcons.Id.CHAIR, "tab": "建造", "fix_icon": PixelIcons.Id.BUILD},
	]
	var plank_gauges: Array[PixelGauge] = []
	var plank_vals: Array[Label] = []
	var plank_alerts: Array[TextureRect] = []
	var plank_jumps: Array[Button] = []
	for p_info: Dictionary in planks:
		var p_row := _card_row(TavernTheme.DEEP)
		p_row.add_child(PixelIcons.rect(p_info["icon"] as PixelIcons.Id, 16))
		var gauge := PixelGauge.new(172.0, 10.0, GOOD, TavernTheme.RIM)
		p_row.add_child(gauge)
		plank_gauges.append(gauge)
		var val_lbl := _inline_label(p_row, TEXT)
		val_lbl.custom_minimum_size.x = 42.0
		plank_vals.append(val_lbl)
		var p_sp := Control.new()
		p_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p_row.add_child(p_sp)
		var alert := PixelIcons.rect(PixelIcons.Id.ALERT, 16)
		alert.visible = false
		p_row.add_child(alert)
		plank_alerts.append(alert)
		var target_tab := str(p_info["tab"])
		var jump := _button("Fix_" + str(p_info["key"]), "", p_row)
		jump.custom_minimum_size = Vector2(46, 22)
		TavernTheme.style_button(jump, true, GOLD)
		var j_box := _overlay_hbox(jump, 2)
		j_box.add_child(PixelIcons.rect(PixelIcons.Id.ARROW_RIGHT, 12))
		j_box.add_child(PixelIcons.rect(p_info["fix_icon"] as PixelIcons.Id, 14))
		jump.pressed.connect(func() -> void:
			if str(p_info["key"]) == "seat" and float(progress.summary()["dirty_share"]) >= 0.2:
				_select_tab("猫猫")
			else:
				_select_tab(target_tab))
		plank_jumps.append(jump)

	_updaters.append(func() -> void:
		var lit := simulation.lit_lamps()
		for i: int in lamps.size():
			lamps[i].texture = PixelIcons.tex(PixelIcons.Id.LANTERN_LIT if i < lit else PixelIcons.Id.LANTERN_DIM)
		var summary: Dictionary = progress.summary()
		cpm_lbl.text = "%d/m" % roundi(float(summary["coins_per_minute"]))
		ticket_lbl.text = "%.1f" % float(summary["ticket"])
		var entry_r := float(summary["entry_rate"])
		var bar_r := float(summary["bar_load"])
		var seat_r := float(summary["seat_load"])
		var bottleneck := str(summary["bottleneck"])
		plank_gauges[0].set_value(entry_r, WARN if bottleneck == "traffic" else GOOD)
		plank_vals[0].text = "%d%%" % roundi(entry_r * 100.0)
		plank_gauges[1].set_value(bar_r, WARN if bottleneck in ["efficiency", "closed"] else CYAN)
		plank_vals[1].text = "0!" if bottleneck == "closed" else "%d%%" % roundi(bar_r * 100.0)
		plank_gauges[2].set_value(seat_r, WARN if bottleneck == "seat" else GOLD)
		plank_vals[2].text = "%d%%" % roundi(seat_r * 100.0)
		plank_alerts[0].visible = bottleneck == "traffic"
		plank_jumps[0].visible = bottleneck == "traffic"
		plank_alerts[1].visible = bottleneck in ["efficiency", "closed"]
		plank_jumps[1].visible = bottleneck in ["efficiency", "closed"]
		plank_alerts[2].visible = bottleneck == "seat"
		plank_jumps[2].visible = bottleneck == "seat")

	# 昼夜时间与系统缩放/最小化/保存退出行
	var sys := _card_row(TavernTheme.DEEP)
	var phase_icon := PixelIcons.rect(PixelIcons.Id.MOON, 16)
	sys.add_child(phase_icon)
	var time_lbl := _inline_label(sys, TEXT)
	var skip := _icon_button("SkipDay", PixelIcons.Id.FAST_NIGHT, sys, Vector2(32, 22), 16)
	TavernTheme.style_button(skip, true, GOLD)
	skip.pressed.connect(func() -> void:
		simulation.skip_day()
		_edited())
	_updaters.append(func() -> void:
		phase_icon.texture = PixelIcons.tex(PixelIcons.Id.MOON if simulation.is_night() else PixelIcons.Id.SUN)
		time_lbl.text = clock_short()
		skip.visible = not simulation.is_night())

	var s_spacer := Control.new()
	s_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sys.add_child(s_spacer)

	for index: int in range(SCALES.size()):
		var active_s := is_equal_approx(simulation.display_scale, SCALES[index])
		var choice: Button = _button("Scale%d" % index, "%d%%" % roundi(SCALES[index] * 100.0), sys)
		TavernTheme.style_button(choice, active_s, GOLD if active_s else TavernTheme.RIM)
		choice.pressed.connect(func() -> void:
			simulation.display_scale = SCALES[index]
			scale_requested.emit(simulation.display_scale)
			_edited())

	_icon_button("Minimize", PixelIcons.Id.MINIMIZE, sys, Vector2(26, 22), 14).pressed.connect(minimize_requested.emit)
	var quit_btn := _icon_button("Quit", PixelIcons.Id.POWER, sys, Vector2(26, 22), 14)
	TavernTheme.style_button(quit_btn, false, WARN)
	quit_btn.pressed.connect(quit_requested.emit)


# --- 像素控件工具 -------------------------------------------------------------

func _card_row(fill: Color = TavernTheme.DEEP, edge: Color = TavernTheme.RIM) -> HBoxContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(fill, edge, 1))
	_content.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	card.add_child(row)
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
	result.custom_minimum_size.y = 22.0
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
	parent.add_child(result)
	return result


func _clear_children(node: Node) -> void:
	for child: Node in node.get_children():
		node.remove_child(child)
		child.queue_free()

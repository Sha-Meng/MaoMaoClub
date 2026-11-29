extends Control
class_name HudView

## 桌面酒馆的界面：悬停资产牌、新手引导、通知，以及点击吧台打开的经营面板。
## 面板不使用下拉框和工具提示：它们是独立弹窗，会被窗口的穿透区域裁掉。

signal minimize_requested
signal quit_requested
signal scale_requested(value: float)
signal layout_edited
signal interaction_changed

const TABS: Array[String] = ["酒单", "研发", "猫猫", "建造", "经营"]
const PANEL_SIZE := Vector2(436.0, 268.0)
const TEXT: Color = TavernTheme.TEXT
const DIM: Color = TavernTheme.MUTED
const GOOD: Color = TavernTheme.SAGE
const WARN: Color = TavernTheme.CORAL
const GOLD: Color = TavernTheme.GOLD
const SCALES: Array[float] = [0.8, 1.0, 1.2]
const BOTTLENECK_NAMES: Dictionary = {"none": "数据还不够", "closed": "没有开张", "traffic": "客流吸引", "efficiency": "调酒效率", "seat": "座位"}

var simulation: TavernSimulation
var world: TavernWorldView
var selected_id: String = ""
var panel_open: bool = false
var _plate: PanelContainer
var _plate_label: Label
var _banner: PanelContainer
var _banner_label: Label
var _toast: PanelContainer
var _toast_label: Label
var _panel: PanelContainer
var _title: Label
var _wallet: Label
var _content: VBoxContainer
var _status: Label
var _tab_buttons: Dictionary = {}
var _tab: String = "酒单"
var _signature: String = ""
var _updaters: Array[Callable] = []
var _elapsed: float = 0.0
var _plate_hold: float = 0.0
var _toasts: Array[String] = []
var _toast_left: float = 0.0
var _dirty: bool = true
var _theme_font: SystemFont


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(TavernLayout.DEFAULT_WIDTH, TavernLayout.HEIGHT)
	_theme_font = SystemFont.new()
	_theme_font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "SimHei"])
	var ui_theme: Theme = Theme.new()
	ui_theme.default_font = _theme_font
	ui_theme.default_font_size = 12
	theme = ui_theme


func configure(model: TavernSimulation, world_view: TavernWorldView) -> void:
	simulation = model
	world = world_view
	size = Vector2(simulation.layout.width, TavernLayout.HEIGHT)
	_plate = _make_strip("AssetPlate", TavernTheme.INK)
	_plate_label = _plate.get_child(0) as Label
	_banner = _make_strip("TutorialBanner", TavernTheme.PANEL_RAISED)
	_banner_label = _banner.get_child(0) as Label
	_banner_label.add_theme_color_override("font_color", TavernTheme.TEXT)
	_toast = _make_strip("Toast", TavernTheme.PANEL)
	_toast_label = _toast.get_child(0) as Label
	_build_panel()
	simulation.progress.changed.connect(func() -> void: _dirty = true)
	simulation.layout_changed.connect(func() -> void: _dirty = true)
	simulation.notice.connect(show_toast)
	_select_tab(_default_tab())
	set_panel_open(false)
	refresh()


func set_canvas_width(width: float) -> void:
	size = Vector2(width, TavernLayout.HEIGHT)
	refresh()


func _process(delta: float) -> void:
	if simulation == null:
		return
	_plate_hold = maxf(0.0, _plate_hold - delta)
	if _toast_left > 0.0:
		_toast_left -= delta
		if _toast_left <= 0.0:
			_toasts.pop_front()
			_toast_left = 5.0 if not _toasts.is_empty() else 0.0
			interaction_changed.emit()
	# 拎着猫找工位时，面板让开视线。
	_panel.modulate.a = 0.3 if _carrying_cat() else 1.0
	_elapsed += delta
	if _dirty or _elapsed >= 0.15:
		_elapsed = 0.0
		refresh()


# --- 悬停资产牌、引导与通知 ---------------------------------------------------

func _make_strip(id: String, fill: Color) -> PanelContainer:
	var strip := PanelContainer.new()
	strip.name = id
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_theme_stylebox_override("panel", TavernTheme.frame(fill, TavernTheme.BRASS))
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", TavernTheme.TEXT)
	strip.add_child(label)
	add_child(strip)
	return strip


func show_toast(message: String) -> void:
	if message.is_empty():
		return
	_toasts.append(message)
	if _toasts.size() > 4:
		_toasts.pop_front()
	if _toast_left <= 0.0:
		_toast_left = 5.0
	_dirty = true
	interaction_changed.emit()


## 有收入时让资产牌短暂出现，不必把鼠标移到店铺上。
func pulse_assets() -> void:
	_plate_hold = 2.5


func assets_text() -> String:
	var progress: TavernProgress = simulation.progress
	var level: int = progress.level()
	var xp_text: String = "已满级" if progress.xp_ceiling() < 0 else "%d/%d" % [progress.business_xp, progress.xp_ceiling()]
	return "金币 %d  ·  Lv.%d 经营值 %s  ·  繁荣 %d  ·  %s" % [progress.coins, level, xp_text, progress.prosperity, clock_text()]


func clock_text() -> String:
	var left: int = int(ceil(simulation.phase_left()))
	return "%s 还剩 %d:%02d" % ["夜晚" if simulation.is_night() else "白天", left / 60, left % 60]


func tutorial_text() -> String:
	var progress: TavernProgress = simulation.progress
	if not progress.tutorial_active():
		return ""
	return "引导 %d/%d · %s" % [progress.tutorial_step + 1, TavernCatalog.TUTORIAL.size(), TavernCatalog.TUTORIAL[progress.tutorial_step]]


func _place_strip(strip: PanelContainer, center_x: float, bottom: float) -> float:
	strip.reset_size()
	var strip_size: Vector2 = strip.get_combined_minimum_size()
	strip.size = strip_size
	strip.position = Vector2(clampf(center_x - strip_size.x * 0.5, 4.0, maxf(4.0, size.x - strip_size.x - 4.0)), maxf(2.0, bottom - strip_size.y))
	return strip.position.y - 3.0


func _carrying_cat() -> bool:
	return world.is_dragging() and simulation.people.has(simulation.dragged_object)


func refresh() -> void:
	if _panel == null:
		return
	_dirty = false
	var shop: Rect2 = simulation.layout.shop_bounds()
	var stack_bottom: float = shop.position.y - 4.0
	# 拎着猫时店铺上方要显示工位提示，这些条幅先收起。
	var clear_view: bool = _carrying_cat()
	_plate.visible = not clear_view and (panel_open or world.shop_hovered or _plate_hold > 0.0)
	if _plate.visible:
		_plate_label.text = assets_text()
		stack_bottom = _place_strip(_plate, shop.get_center().x, stack_bottom)
	var tutorial: String = tutorial_text()
	_banner.visible = not clear_view and not tutorial.is_empty()
	if _banner.visible:
		_banner_label.text = tutorial
		stack_bottom = _place_strip(_banner, shop.get_center().x, stack_bottom)
	_toast.visible = not clear_view and not _toasts.is_empty()
	if _toast.visible:
		_toast_label.text = _toasts[0]
		_place_strip(_toast, shop.get_center().x, stack_bottom)
	_panel.position = Vector2(clampf(shop.position.x - PANEL_SIZE.x - 10.0, 6.0, maxf(6.0, size.x - PANEL_SIZE.x - 6.0)), 6.0)
	if not panel_open:
		return
	_title.text = "猫猫酒馆 · %d 级" % simulation.progress.level()
	_wallet.text = "金币 %d" % simulation.progress.coins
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
	for strip: PanelContainer in [_plate, _banner, _toast]:
		if strip.visible:
			rects.append(Rect2(strip.position, strip.size).grow(2.0))
	return rects


# --- 面板框架 -----------------------------------------------------------------

func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.name = "TavernPanel"
	_panel.custom_minimum_size = PANEL_SIZE
	_panel.size = PANEL_SIZE
	_panel.add_theme_stylebox_override("panel", TavernTheme.frame(TavernTheme.PANEL, TavernTheme.BRASS, 2, 3))
	add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	_panel.add_child(column)
	var header_plate := PanelContainer.new()
	header_plate.add_theme_stylebox_override("panel", TavernTheme.frame(TavernTheme.PAPER, TavernTheme.BRASS))
	column.add_child(header_plate)
	var header := HBoxContainer.new()
	header_plate.add_child(header)
	_title = _label("", header, TavernTheme.INK, 14)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wallet = _label("", header, TavernTheme.INK)
	_button("PanelClose", "×", header).pressed.connect(func() -> void: set_panel_open(false))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 3)
	column.add_child(tabs)
	for title_text: String in TABS:
		var tab_button: Button = _button("Tab" + title_text, title_text, tabs)
		tab_button.icon = TavernTheme.icon(TABS.find(title_text) as TavernTheme.Symbol)
		tab_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
	_content.add_theme_constant_override("separation", 3)
	scroll.add_child(_content)
	_status = _label("点吧台开关面板 · 拖猫到工位上岗 · Esc 收起", column, DIM, 10)


func _default_tab() -> String:
	match simulation.progress.tutorial_step:
		1, 2, 3: return "建造"
		4: return "研发"
	return "酒单"


func _select_tab(title_text: String) -> void:
	_tab = title_text
	world.edit_mode = title_text == "建造" and panel_open
	for key: String in _tab_buttons:
		var button: Button = _tab_buttons[key] as Button
		var active := key == _tab
		button.add_theme_stylebox_override("normal", TavernTheme.button_face(TavernTheme.INK if active else TavernTheme.PANEL_RAISED, TavernTheme.BRASS if active else TavernTheme.RIM))
		button.add_theme_color_override("font_color", GOLD if active else TEXT)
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
	if _status != null:
		_status.text = message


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
		"酒单": return "%s|%s" % [progress.recipes, progress.menu]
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
	for child: Node in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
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


# --- 酒单 ---------------------------------------------------------------------

func _appeal_text(drink: Dictionary) -> String:
	var appeal: Array = drink["appeal"]
	return "吸引 员%d 组%d 总%d" % [roundi(float(appeal[0]) * 100.0), roundi(float(appeal[1]) * 100.0), roundi(float(appeal[2]) * 100.0)]


func _favorite_text(drink: Dictionary) -> String:
	var favorite: String = str(drink["favorite"])
	return "" if favorite.is_empty() else " · %s偏爱" % str(TavernCatalog.SPECIES[favorite]["title"])


func _build_menu_tab() -> void:
	var progress: TavernProgress = simulation.progress
	_label("今日菜单 %d/%d。顾客按吸引力选酒，下架便宜的酒能抬高客单价，但别让某一级客人没酒可点。" % [progress.menu.size(), TavernCatalog.MENU_LIMIT], _content, DIM, 10)
	for drink_id: String in TavernCatalog.DRINK_ORDER:
		if drink_id not in progress.recipes:
			continue
		var drink: Dictionary = TavernCatalog.drink(drink_id)
		var on_menu: bool = drink_id in progress.menu
		var row: HBoxContainer = _row()
		row.add_child(TavernIcon.make("drink", drink_id))
		var text: VBoxContainer = _column(row)
		_label("%s  %d 金币" % [str(drink["name"]), int(drink["price"])], text, TEXT if on_menu else DIM)
		_label("%s · 制作 %.0f 秒%s" % [_appeal_text(drink), float(drink["mix"]), _favorite_text(drink)], text, DIM, 10)
		var toggle: Button = _button("Menu_" + drink_id, "下架" if on_menu else "上架", row)
		toggle.disabled = (on_menu and progress.menu.size() <= 1) or (not on_menu and progress.menu.size() >= TavernCatalog.MENU_LIMIT)
		toggle.pressed.connect(func() -> void:
			progress.set_on_menu(drink_id, not on_menu)
			_edited())


# --- 研发 ---------------------------------------------------------------------

func _build_research_tab() -> void:
	var progress: TavernProgress = simulation.progress
	var stock: HBoxContainer = _row()
	stock.add_theme_constant_override("separation", 2)
	for material: String in TavernCatalog.MATERIAL_ORDER:
		stock.add_child(TavernIcon.make("material", material, 16.0))
		var count: Label = _label("", stock, TEXT, 11)
		count.custom_minimum_size.x = 24.0
		_updaters.append(func() -> void: count.text = str(int(progress.materials.get(material, 0))))
	_label("客人喝完离店会掉材料：松鼠掉松木皮，狗掉枸杞，水豚掉黑胡椒。繁荣度越高，带稀有材料的客人越多。", _content, DIM, 10)
	var pending: int = 0
	for drink_id: String in TavernCatalog.DRINK_ORDER:
		if drink_id in progress.recipes:
			continue
		pending += 1
		var drink: Dictionary = TavernCatalog.drink(drink_id)
		var locked: bool = progress.level() < int(drink["level"])
		var row: HBoxContainer = _row()
		row.add_child(TavernIcon.make("drink", drink_id))
		var text: VBoxContainer = _column(row)
		_label("%s  %d 金币" % [str(drink["name"]), int(drink["price"])], text, DIM if locked else TEXT)
		_label(_appeal_text(drink) + _favorite_text(drink), text, DIM, 10)
		var cost: Label = _label("", text, DIM, 10)
		var research: Button = _button("Research_" + drink_id, "研发", row)
		research.pressed.connect(func() -> void:
			if progress.research(drink_id):
				show_toast("研发成功：%s 已加入今日菜单" % str(drink["name"]))
				_edited())
		_updaters.append(func() -> void:
			var parts: Array[String] = []
			for material: String in drink["cost"]:
				parts.append("%s %d/%d" % [TavernCatalog.material_name(material), int(progress.materials.get(material, 0)), int(drink["cost"][material])])
			cost.text = ("酒馆 %d 级开放 · " % int(drink["level"]) if locked else "") + "材料 " + "  ".join(parts)
			cost.add_theme_color_override("font_color", GOOD if progress.can_research(drink_id) else DIM)
			research.disabled = not progress.can_research(drink_id))
	if pending == 0:
		_label("所有配方都已研发。", _content, GOOD)


# --- 猫猫 ---------------------------------------------------------------------

func _build_cats_tab() -> void:
	var progress: TavernProgress = simulation.progress
	var top: HBoxContainer = _row()
	var summary: Label = _label("", top, TEXT)
	summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var recruit: Button = _button("Recruit", "招募", top)
	recruit.pressed.connect(func() -> void:
		var cat: TavernCat = simulation.recruit()
		if cat != null:
			show_toast("%s的%s「%s」加入了营地" % [TavernCatalog.RARITY_NAMES[cat.rarity], str(TavernCatalog.CAT_BODY_NAMES[cat.body]), cat.name])
			_edited())
	_updaters.append(func() -> void:
		summary.text = "名册 %d/%d · 待机的猫按魅力揽客（+%d%%）" % [progress.cats.size(), TavernCatalog.MAX_CATS, roundi(simulation.charm_bonus() * 100.0)]
		recruit.text = "招募 %d 金币" % progress.gacha_cost()
		recruit.disabled = not progress.can_recruit())
	_label("把猫拖到吧台或保洁区也能上岗。调酒越高出杯越快，保洁越高收杯越快。", _content, DIM, 10)
	for cat: TavernCat in progress.cats:
		var row: HBoxContainer = _row()
		var portrait := TavernIcon.make("cat", cat.body, 26.0)
		portrait.self_modulate = cat.tint_color()
		row.add_child(portrait)
		var text: VBoxContainer = _column(row)
		var name_row: HBoxContainer = HBoxContainer.new()
		name_row.add_theme_constant_override("separation", 5)
		text.add_child(name_row)
		_label(cat.name, name_row, TEXT)
		_label(TavernCatalog.RARITY_NAMES[cat.rarity], name_row, TavernCatalog.RARITY_COLORS[cat.rarity], 10)
		var growth: Label = _label("", name_row, DIM, 10)
		_label("调酒 %.2f · 保洁 %.2f · 魅力 %.2f" % [cat.craft, cat.tidy, cat.charm], text, DIM, 10)
		_updaters.append(func() -> void:
			var next: int = cat.works_for_next_level()
			growth.text = "Lv.%d 熟练 %s" % [cat.level(), "已满" if next < 0 else "%d/%d" % [cat.works, next]])
		for option: Array in [["bar_0", "吧A"], ["bar_1", "吧B"], ["clean_0", "保洁"], ["", "待机"]]:
			var station: String = str(option[0])
			var choice: Button = _button("Cat%d_%s" % [cat.uid, station if not station.is_empty() else "idle"], str(option[1]), row)
			choice.custom_minimum_size.x = 34.0
			var active: bool = cat.station == station
			choice.add_theme_color_override("font_color", GOLD if active else TEXT)
			choice.disabled = not station.is_empty() and not simulation.station_unlocked(station)
			choice.pressed.connect(func() -> void:
				if station.is_empty():
					simulation.unassign_cat(cat.uid)
				else:
					simulation.assign_cat(cat.uid, station)
				_edited())


# --- 建造 ---------------------------------------------------------------------

func _build_build_tab() -> void:
	var progress: TavernProgress = simulation.progress
	var layout: TavernLayout = simulation.layout
	var prosperity: Label = _label("", _content, TEXT)
	_updaters.append(func() -> void:
		var level: int = progress.prosperity_level()
		var next: String = "已达最高档" if level >= TavernCatalog.PROSPERITY_STEPS.size() else "下一档 %d" % TavernCatalog.PROSPERITY_STEPS[level]
		prosperity.text = "繁荣度 %d（%d 档，%s）· 进店 +%d%%" % [progress.prosperity, level, next, roundi(progress.prosperity_bonus() * 100.0)])
	_label("建造模式已开启：场上的桌椅和装饰可以横向拖动。", _content, DIM, 10)
	var tables: HBoxContainer = _row()
	var table_text: Label = _label("", tables, TEXT)
	table_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var place: Button = _button("PlaceTableSet", "摆放一套", tables)
	place.pressed.connect(func() -> void:
		selected_id = simulation.place_table_set()
		world.selected_id = selected_id
		if selected_id.is_empty():
			show_status("没有空位了，先挪开一些家具。")
		_edited())
	var buy: Button = _button("BuyTableSet", "购买", tables)
	buy.pressed.connect(func() -> void:
		selected_id = simulation.buy_table_set()
		world.selected_id = selected_id
		_edited())
	_updaters.append(func() -> void:
		var cap: int = progress.max_table_sets()
		var hint: String = ""
		if cap < TavernLayout.MAX_SETS:
			hint = " · %d 级解锁下一套" % (3 if cap < 3 else 5)
		table_text.text = "桌椅 已摆 %d / 拥有 %d / 上限 %d%s" % [layout.sets.size(), progress.table_sets_owned, cap, hint]
		place.visible = simulation.stored_table_sets() > 0
		buy.visible = simulation.stored_table_sets() == 0 and progress.table_sets_owned < cap
		buy.text = "购买 %d 金币" % progress.next_table_set_cost()
		buy.disabled = not progress.can_buy_table_set())
	if layout.sets.has(selected_id):
		var selected: HBoxContainer = _row()
		var look: int = int(layout.sets[selected_id]["look"])
		var look_entry: Dictionary = TavernCatalog.TABLE_LOOKS[look]
		var look_text: Label = _label("选中桌椅：%s（小费 +%d%%）" % [str(look_entry["name"]), roundi(float(look_entry["tip"]) * 100.0)], selected, GOLD)
		look_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cycle: Button = _button("CycleLook", "换外观", selected)
		cycle.disabled = progress.max_table_look() == 0
		cycle.pressed.connect(func() -> void:
			simulation.set_table_look(selected_id, (look + 1) % (progress.max_table_look() + 1))
			_edited())
		var store: Button = _button("StoreTableSet", "收起", selected)
		store.pressed.connect(func() -> void:
			if simulation.store_table_set(selected_id):
				selected_id = ""
				world.selected_id = ""
			else:
				show_status("这套桌椅有客人在用，等他们离开再收。")
			_edited())
		_updaters.append(func() -> void: store.disabled = layout.set_in_use(selected_id))
	else:
		_label("繁荣度每升一档解锁一种桌椅外观；点场上的桌椅可以换外观或收起。", _content, DIM, 10)
	for decor_id: String in TavernCatalog.DECOR_ORDER:
		var entry: Dictionary = TavernCatalog.DECOR[decor_id]
		var owned: bool = decor_id in progress.decor_owned
		var placed: bool = layout.decor.has(decor_id)
		var locked: bool = progress.level() < int(entry["level"])
		var row: HBoxContainer = _row()
		row.add_child(TavernIcon.make("decor", decor_id, 26.0))
		var text: VBoxContainer = _column(row)
		_label(str(entry["name"]), text, GOLD if decor_id == selected_id else (DIM if locked and not owned else TEXT))
		var state: String = "已摆放" if placed else ("已收起" if owned else ("酒馆 %d 级开放" % int(entry["level"]) if locked else "%d 金币" % int(entry["cost"])))
		_label("繁荣 +%d · %s" % [int(entry["prosperity"]), state], text, DIM, 10)
		var action: Button = _button("Decor_" + decor_id, "收起" if placed else ("摆放" if owned else "购买"), row)
		action.pressed.connect(func() -> void:
			if placed:
				simulation.store_decor(decor_id)
			elif owned:
				simulation.place_decor(decor_id)
			elif simulation.buy_decor(decor_id):
				selected_id = decor_id
				world.selected_id = decor_id
			_edited())
		if not owned:
			_updaters.append(func() -> void: action.disabled = not progress.can_buy_decor(decor_id))


# --- 经营 ---------------------------------------------------------------------

func advice_text(summary: Dictionary) -> String:
	var progress: TavernProgress = simulation.progress
	match str(summary["bottleneck"]):
		"closed":
			return "吧台没有猫在岗，路人直接走过去了。拖一只猫到调酒位。"
		"traffic":
			return "路人大多没兴趣进店。研发吸引力更高的酒、买装饰提高繁荣度，或让魅力高的猫待机揽客。"
		"efficiency":
			return "座位被等酒的客人占着。换调酒更强的猫上岗，%s。" % ("让第二个调酒位也有猫" if simulation.station_unlocked("bar_1") else "酒馆 2 级会开放第二个调酒位")
		"seat":
			if float(summary["dirty_share"]) >= 0.2:
				return "不少座位在等人收杯。给保洁位安排一只保洁高的猫。"
			if progress.can_buy_table_set() or simulation.stored_table_sets() > 0:
				return "座位坐满了。去「建造」再摆一套桌椅。"
			return "座位坐满了，暂时加不了桌椅。这时抬高客单价最划算：研发更贵的酒、下架便宜的酒、换更好的桌椅外观。"
	return "再营业一会儿就能看出短板。"


func _build_stats_tab() -> void:
	var progress: TavernProgress = simulation.progress
	var flow: Label = _label("", _content, TEXT)
	var planks: Label = _label("", _content, TEXT)
	var advice: Label = _label("", _content, GOLD)
	var totals: Label = _label("", _content, DIM, 10)
	_updaters.append(func() -> void:
		var summary: Dictionary = progress.summary()
		flow.text = "最近 %d 秒：路过 %d 位，进店 %d%%，卖出 %d 杯，收入 %d 金币/分钟" % [int(summary["seconds"]), int(summary["seen"]),
			roundi(float(summary["entry_rate"]) * 100.0), int(summary["sales"]), roundi(float(summary["coins_per_minute"]))]
		planks.text = "客流 进店率 %d%%  ·  客单价 %.1f  ·  效率 吧台忙碌 %d%%  ·  座位占用 %d%%" % [roundi(float(summary["entry_rate"]) * 100.0),
			float(summary["ticket"]), roundi(float(summary["bar_load"]) * 100.0), roundi(float(summary["seat_load"]) * 100.0)]
		advice.text = "短板：%s。%s" % [str(BOTTLENECK_NAMES[str(summary["bottleneck"])]), advice_text(summary)]
		totals.text = "累计接待 %d 位 · 材料掉落率 %d%% · 配方 %d/%d · 装饰 %d/%d%s" % [progress.served_total, roundi(progress.drop_chance() * 100.0),
			progress.recipes.size(), TavernCatalog.DRINK_ORDER.size(), progress.decor_owned.size(), TavernCatalog.DECOR_ORDER.size(),
			" · demo 目标已达成" if progress.demo_cleared else ""])
	var time_row: HBoxContainer = _row()
	var time_text: Label = _label("", time_row, TEXT)
	time_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var skip: Button = _button("SkipDay", "跳过白天", time_row)
	skip.pressed.connect(func() -> void:
		simulation.skip_day()
		_edited())
	_updaters.append(func() -> void:
		time_text.text = clock_text() + ("" if simulation.is_night() else "（白天路人只有三成）")
		skip.visible = not simulation.is_night())
	var system: HBoxContainer = _row()
	_label("显示比例", system, DIM)
	for index: int in range(SCALES.size()):
		var choice: Button = _button("Scale%d" % index, "%d%%" % roundi(SCALES[index] * 100.0), system)
		choice.add_theme_color_override("font_color", GOLD if is_equal_approx(simulation.display_scale, SCALES[index]) else TEXT)
		choice.pressed.connect(func() -> void:
			simulation.display_scale = SCALES[index]
			scale_requested.emit(simulation.display_scale)
			_edited())
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	system.add_child(spacer)
	_button("Minimize", "最小化", system).pressed.connect(minimize_requested.emit)
	_button("Quit", "保存退出", system).pressed.connect(quit_requested.emit)


# --- 控件工具 -----------------------------------------------------------------

func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_content.add_child(row)
	return row


func _column(parent: Node) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 0)
	parent.add_child(column)
	return column


func _button(id: String, text: String, parent: Node) -> Button:
	var result: Button = Button.new()
	result.name = id
	result.text = text
	result.focus_mode = Control.FOCUS_NONE
	result.custom_minimum_size.y = 22.0
	result.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	result.add_theme_font_size_override("font_size", 11)
	result.add_theme_color_override("font_color", TEXT)
	result.add_theme_color_override("font_disabled_color", Color("a2afa3"))
	for state_name: String in ["normal", "hover", "pressed", "disabled"]:
		var fill: Color = {"normal": TavernTheme.PANEL_RAISED, "hover": Color("496b66"), "pressed": TavernTheme.INK, "disabled": TavernTheme.PANEL}[state_name]
		var edge := TavernTheme.BRASS if state_name in ["hover", "pressed"] else TavernTheme.RIM
		result.add_theme_stylebox_override(state_name, TavernTheme.button_face(fill, edge))
	result.add_theme_color_override("font_hover_color", TEXT)
	result.add_theme_color_override("font_pressed_color", GOLD)
	parent.add_child(result)
	return result


func _label(text: String, parent: Node, color: Color = TEXT, font_size: int = 12) -> Label:
	var result: Label = Label.new()
	result.text = text
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if parent == _content:
		result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		result.custom_minimum_size.x = PANEL_SIZE.x - 36.0
	result.add_theme_color_override("font_color", color)
	result.add_theme_font_size_override("font_size", font_size)
	parent.add_child(result)
	return result

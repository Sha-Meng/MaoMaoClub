extends CanvasLayer

## CatBar 大厅去文字化像素 HUD：纯图标资产木牌、五连红灯笼集章牌、吧台摇壶热点、出门箭头挂牌与图标成交浮牌。
const GOLD := TavernTheme.GOLD
const CREAM := TavernTheme.TEXT
const MINT := TavernTheme.SAGE
const CYAN := TavernTheme.CYAN

@onready var _wallet: Label = $Wallet
@onready var _menu: Label = $Menu
@onready var _sales: VBoxContainer = $Sales
@onready var _stamp_card: PanelContainer = $StampCard
@onready var _stamps: HBoxContainer = $StampCard/Stamps
@onready var _research: Button = $BarHotspot
@onready var _door_sign: Label = $ExteriorDoor/DoorSign

var _tavern: TavernSimulation
var _lanterns: Array[TextureRect] = []
var _lv_label: Label
var _coin_label: Label
var _cup_label: Label
var _menu_plate: PanelContainer
var _menu_glass_holder: Control
var _menu_price_label: Label
var _drink_index: int = 0


func _ready() -> void:
	# 隐藏旧纯文本承载框，改用像素图标木牌（保留 $Wallet 与 $Menu 节点供外部和测试读取）
	_wallet.visible = false
	_build_wallet_plate()
	_build_stamp_plate()
	_build_research_hotspot()
	_build_door_icon()
	_build_menu_plate()


func _build_wallet_plate() -> void:
	var plate := PanelContainer.new()
	plate.name = "WalletPlate"
	plate.position = Vector2(16, 12)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	TavernTheme.apply_pixel_theme(plate, 12)
	plate.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(TavernTheme.DEEP, TavernTheme.BRASS, 1))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(row)
	row.add_child(PixelIcons.rect(PixelIcons.Id.STAR, 16))
	_lv_label = _make_pixel_label(row, GOLD)
	row.add_child(PixelIcons.rect(PixelIcons.Id.COIN, 16))
	_coin_label = _make_pixel_label(row, GOLD)
	row.add_child(PixelIcons.rect(PixelIcons.Id.MENU, 16))
	_cup_label = _make_pixel_label(row, CREAM)
	add_child(plate)


func _build_stamp_plate() -> void:
	TavernTheme.apply_pixel_theme(_stamp_card, 12)
	_stamp_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamp_card.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(TavernTheme.DEEP, TavernTheme.BRASS, 1))
	_stamps.add_theme_constant_override("separation", 4)
	for _index: int in TavernSimulation.STAMPS_PER_BONUS:
		var lantern := PixelIcons.rect(PixelIcons.Id.LANTERN_DIM, 16)
		_stamps.add_child(lantern)
		_lanterns.append(lantern)
	_stamps.add_child(PixelIcons.rect(PixelIcons.Id.ARROW_RIGHT, 13))
	_stamps.add_child(PixelIcons.rect(PixelIcons.Id.COIN, 15))
	_make_pixel_label(_stamps, GOLD).text = "×2"
	_stamps.add_child(PixelIcons.rect(PixelIcons.Id.GIFT, 15))


func _build_research_hotspot() -> void:
	TavernTheme.apply_pixel_theme(_research, 12)
	_research.text = ""
	TavernTheme.style_button(_research, false, GOLD)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_research.add_child(row)
	row.add_child(PixelIcons.rect(PixelIcons.Id.RESEARCH, 22))
	row.add_child(PixelIcons.rect(PixelIcons.Id.SPARKLE, 16))


func _build_door_icon() -> void:
	_door_sign.text = ""
	_door_sign.add_theme_stylebox_override("normal", TavernTheme.pixel_frame(TavernTheme.DEEP, TavernTheme.BRASS, 1))
	var icon := PixelIcons.rect(PixelIcons.Id.DOOR_OUT, 16)
	icon.position = Vector2(8, 2)
	_door_sign.add_child(icon)


func _build_menu_plate() -> void:
	TavernTheme.apply_pixel_theme(_menu, 12)
	_menu.visible = false
	_menu_plate = PanelContainer.new()
	_menu_plate.name = "MenuPlate"
	_menu_plate.position = Vector2(16, 488)
	_menu_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	TavernTheme.apply_pixel_theme(_menu_plate, 12)
	_menu_plate.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(TavernTheme.DEEP, TavernTheme.BRASS, 1))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_plate.add_child(row)
	_menu_glass_holder = Control.new()
	_menu_glass_holder.custom_minimum_size = Vector2(20, 20)
	_menu_glass_holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_menu_glass_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_menu_glass_holder)
	# 将 $Menu 的镜像标签放入木牌，同时同步 $Menu.text 保持自动化测试兼容
	var title_mirror := _make_pixel_label(row, CREAM)
	title_mirror.name = "TitleMirror"
	row.add_child(PixelIcons.rect(PixelIcons.Id.COIN, 15))
	_menu_price_label = _make_pixel_label(row, GOLD)
	add_child(_menu_plate)
	TavernTheme.apply_pixel_theme(_sales, 12)


func _make_pixel_label(parent: Node, tint: Color) -> Label:
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", TavernTheme.pixel_font())
	lbl.add_theme_color_override("font_color", tint)
	lbl.add_theme_font_size_override("font_size", 12)
	parent.add_child(lbl)
	return lbl


func bind_tavern(tavern: TavernSimulation) -> void:
	_tavern = tavern
	_tavern.progress.changed.connect(_refresh)
	_tavern.reward_earned.connect(_on_sale)
	_tavern.bonus_earned.connect(_on_bonus)
	var carousel := Timer.new()
	carousel.wait_time = 5.0
	carousel.timeout.connect(_next_drink)
	add_child(carousel)
	carousel.start()
	_refresh()


func _refresh() -> void:
	var ledger := _tavern.progress
	_lv_label.text = "Lv.%d" % ledger.level()
	_coin_label.text = str(ledger.coins)
	_cup_label.text = str(ledger.served_total)
	_wallet.text = "Lv.%d %d %d" % [ledger.level(), ledger.coins, ledger.served_total]
	var lit := _tavern.lit_lamps()
	for index: int in _lanterns.size():
		_lanterns[index].texture = PixelIcons.tex(PixelIcons.Id.LANTERN_LIT if index < lit else PixelIcons.Id.LANTERN_DIM)

	for child: Node in _menu_glass_holder.get_children():
		_menu_glass_holder.remove_child(child)
		child.queue_free()
	var mirror := _menu_plate.find_child("TitleMirror", true, false) as Label
	if ledger.menu.is_empty():
		_menu.text = "-"
		if mirror != null:
			mirror.text = "-"
		_menu_price_label.text = "0"
		return
	_drink_index %= ledger.menu.size()
	var id := ledger.menu[_drink_index]
	var d_icon := TavernIcon.make("drink", id, 20.0)
	d_icon.size = Vector2(20, 20)
	_menu_glass_holder.add_child(d_icon)
	var d_name := ledger.drink_name(id)
	var d_price := ledger.list_price(id)
	_menu.text = "%s %d" % [d_name, d_price]
	if mirror != null:
		mirror.text = d_name
	_menu_price_label.text = str(d_price)


func _next_drink() -> void:
	_drink_index += 1
	_refresh()


func _on_sale(coins: int, xp: int, _position: Vector2) -> void:
	var card := _spawn_toast_card(CYAN)
	var row := card.get_child(0) as HBoxContainer
	row.add_child(TavernIcon.make("drink", _tavern.last_sold_drink, 18.0))
	row.add_child(PixelIcons.rect(PixelIcons.Id.COIN, 15))
	_make_pixel_label(row, GOLD).text = "+%d" % coins
	row.add_child(PixelIcons.rect(PixelIcons.Id.STAR, 15))
	_make_pixel_label(row, CREAM).text = "+%d" % xp


func _on_bonus(extra: int, material: String, count: int, _position: Vector2) -> void:
	if extra > 0:
		var reset := Timer.new()
		reset.one_shot = true
		add_child(reset)
		reset.timeout.connect(_refresh)
		reset.timeout.connect(reset.queue_free)
		reset.start(TavernSimulation.RECEIPT_DURATION + 0.1)
	var card := _spawn_toast_card(TavernTheme.NEON_PINK if extra > 0 else GOLD)
	var row := card.get_child(0) as HBoxContainer
	row.add_child(PixelIcons.rect(PixelIcons.Id.GIFT, 16))
	if extra > 0:
		row.add_child(PixelIcons.rect(PixelIcons.Id.COIN, 15))
		_make_pixel_label(row, GOLD).text = "+%d" % extra
	row.add_child(TavernIcon.make("material", material, 16.0))
	_make_pixel_label(row, GOLD).text = "×%d" % count


func _spawn_toast_card(edge: Color) -> PanelContainer:
	if _sales.get_child_count() >= 2:
		var oldest := _sales.get_child(0)
		_sales.remove_child(oldest)
		oldest.queue_free()
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(TavernTheme.DEEP, edge, 1))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	_sales.add_child(card)
	var anim := card.create_tween()
	anim.tween_interval(2.2)
	anim.tween_property(card, "modulate:a", 0.0, 0.45)
	anim.tween_callback(card.queue_free)
	return card

extends Control
class_name DrinkWorkshop

## 内外场共用的实体 Q 弹调酒工作台宿主：静息零常驻面板，所有详情、品鉴、图鉴与酒单均按需 Q 弹弹出。
const DESIGN_SIZE := Vector2i(1080, 660)
const INK := Color("17272e")
const DEEP := Color("101d24")
const JADE := Color("264148")
const GOLD := Color("ffca74")
const PALE := Color("fff1d6")
const MUTED := Color("adc8c4")
const MINT := Color("87e6c3")
const EDGE := Color("5c776e")
const BRASS := Color("d4a15a")

enum Overlay { NONE, INSPECT, TICKET, TASTING, BOOK, MENU }


class MiniDrinkIcon extends Control:
	var drink_id: String = "camp_ale"

	static func make(id: String, side: float = 32.0) -> MiniDrinkIcon:
		var node := MiniDrinkIcon.new()
		node.drink_id = id
		node.size = Vector2(side, side)
		node.custom_minimum_size = Vector2(side, side)
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		return node

	func _draw() -> void:
		WorkbenchArt.draw_mini_drink(self, drink_id, size * 0.5, minf(size.x, size.y) / 22.0)


class ItemBadge extends Control:
	var item_id: StringName = &""
	var host_trial: DrinkTrial

	func _draw() -> void:
		var center := size * 0.5
		draw_rect(Rect2(Vector2.ZERO, size), Color("111e25"))
		draw_rect(Rect2(Vector2.ZERO, size), Color("c99958"), false, 2.0)
		draw_circle(center, 31.0, Color(1.0, 0.82, 0.44, 0.12))
		draw_set_transform(center)
		if item_id.begins_with("spirit_"):
			var idx := int(str(item_id).trim_prefix("spirit_"))
			draw_texture_rect(WorkbenchArt.BOTTLES[idx], Rect2(-20.0, -38.0, 40.0, 76.0), false)
		elif item_id == &"lemon_juice":
			draw_set_transform(center, 0.0, Vector2(0.72, 0.72))
			WorkbenchArt.draw_lemon_pitcher(self)
		elif item_id == &"simple_syrup":
			draw_set_transform(center, 0.0, Vector2(0.72, 0.72))
			WorkbenchArt.draw_syrup_bottle(self)
		elif item_id == &"ice_bucket":
			draw_texture_rect(WorkbenchArt.ICE_BUCKET, Rect2(-28.0, -30.0, 56.0, 60.0), false)
		elif item_id == &"specialty_dish":
			var pid := host_trial.project if (host_trial != null and not host_trial.project.is_empty()) else "pine_lager"
			WorkbenchArt.draw_specialty_dish(self, pid)
		elif item_id == &"jigger":
			draw_texture_rect(WorkbenchArt.JIGGER, Rect2(-22.0, -33.0, 44.0, 66.0), false)
		elif item_id == &"shaker":
			draw_texture_rect(WorkbenchArt.SHAKER, Rect2(-24.0, -36.0, 48.0, 72.0), false)
		elif item_id == &"shaker_lid":
			draw_texture_rect(WorkbenchArt.LID, Rect2(-32.0, -22.0, 64.0, 44.0), false)
		elif item_id == &"bar_spoon":
			draw_texture_rect(WorkbenchArt.SPOON, Rect2(-32.0, -28.0, 64.0, 56.0), false)
		elif item_id == &"coupe_glass":
			draw_texture_rect(WorkbenchArt.GLASS, Rect2(-30.0, -32.0, 60.0, 64.0), false)
		elif item_id.begins_with("garnish_"):
			var g := int(str(item_id).trim_prefix("garnish_"))
			WorkbenchArt.draw_garnish_item(self, g, 1.15)
		elif item_id == &"service_bell":
			WorkbenchArt.draw_service_bell(self, true, 0.0, 0.0)
		elif item_id == &"bar_sink":
			WorkbenchArt.draw_bar_sink(self, true)
		elif item_id == &"recipe_book":
			WorkbenchArt.draw_recipe_book(self, 2)
		elif item_id == &"menu_board":
			WorkbenchArt.draw_menu_board(self, get_theme_default_font(), 1)
		elif item_id == &"recipe_ticket":
			var did := host_trial.drink_id() if host_trial != null else "moonlit_meow"
			WorkbenchArt.draw_recipe_ticket(self, did, host_trial != null and not host_trial.project.is_empty())
		elif item_id == &"exit_sign":
			WorkbenchArt.draw_exit_sign(self)
		elif item_id == &"calico_cat":
			draw_circle(Vector2(0, 4), 20.0, Color("fff0d4"))
			draw_colored_polygon(PackedVector2Array([Vector2(-18, -6), Vector2(-12, -24), Vector2(-2, -14)]), Color("e28a3b"))
			draw_colored_polygon(PackedVector2Array([Vector2(18, -6), Vector2(12, -24), Vector2(2, -14)]), Color("5a3b32"))
			draw_circle(Vector2(-7, 2), 2.6, Color("24151c"))
			draw_circle(Vector2(7, 2), 2.6, Color("24151c"))
			draw_circle(Vector2(0, 7), 2.2, Color("ef6f6c"))
		draw_set_transform(Vector2.ZERO)


var progress: TavernProgress
var save_now: Callable
var project_id: String = ""
var trial := DrinkTrial.new()
var stage := WorkshopStage.new()
var sfx := WorkbenchSfx.new()

var _overlay: Overlay = Overlay.NONE
var _inspected_id: StringName = &""
var _backdrop: ColorRect
var _active_card: Control
var _card_home: Vector2 = Vector2.ZERO
var _card_pos := WorkbenchSpring.Vec2.new(Vector2.ZERO, 30.0, 0.50)
var _card_scale := WorkbenchSpring.Vec2.new(Vector2.ONE, 34.0, 0.41)
var _card_rot := WorkbenchSpring.Scalar.new(0.0, 28.0, 0.45)
var _backdrop_alpha := WorkbenchSpring.Scalar.new(0.0, 26.0, 0.75)

var _inspect_card: Panel
var _inspect_badge: ItemBadge
var _inspect_title: Label
var _inspect_tag: Label
var _inspect_desc: Label
var _inspect_live: Label

var _ticket_card: Panel
var _ticket_title: Label
var _ticket_meta: Label
var _ticket_desc: Label
var _ticket_load_btn: Button
var _ticket_free_btn: Button

var _tasting_card: Panel
var _taste_icon_holder: Control
var _taste_title: Label
var _taste_recipe_line: Label
var _taste_score: Label
var _taste_compare: Label
var _taste_feedback: Label
var _taste_best: Label
var _taste_garnishes: Array[Button] = []
var _taste_garnish_desc: Label
var _taste_economy: Label
var _nickname: LineEdit
var _record_btn: Button
var _publish_btn: Button
var _taste_notice: Label

var _book_card: Panel
var _book_summary: Label
var _book_scroll: ScrollContainer
var _book_rows: VBoxContainer

var _menu_card: Panel
var _menu_summary: Label
var _menu_scroll: ScrollContainer
var _menu_rows: VBoxContainer

var _samples: Dictionary = {}
var _last_score: int = -1
var _now_score: int = -1
var _scored_signature: String = ""
var _selected_drink_id: String = ""
var _notice_hold: float = 0.0
var _button_springs: Dictionary[Button, WorkbenchSpring.Vec2] = {}


static func open(host: Node, ledger: TavernProgress, save: Callable, target: String = "") -> Window:
	var existing := host.get_node_or_null("DrinkWorkshopWindow") as Window
	if existing != null:
		existing.grab_focus()
		return existing
	var window := Window.new()
	window.name = "DrinkWorkshopWindow"
	window.visible = false
	window.title = "猫猫酒馆 · 调酒工作台"
	window.transient = true
	window.exclusive = true
	window.force_native = true
	window.content_scale_size = DESIGN_SIZE
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	window.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	window.min_size = Vector2i(648, 396)
	var bench := DrinkWorkshop.new()
	bench.name = "Workbench"
	bench.progress = ledger
	bench.save_now = save
	bench.project_id = target
	bench.size = Vector2(DESIGN_SIZE)
	window.add_child(bench)
	window.close_requested.connect(window.queue_free)
	host.add_child(window)
	if DisplayServer.get_name() != "headless":
		var area := DisplayServer.screen_get_usable_rect(host.get_window().current_screen)
		var ratio := minf(1.0, minf(float(area.size.x - 48) / DESIGN_SIZE.x, float(area.size.y - 72) / DESIGN_SIZE.y))
		var extent := Vector2i(Vector2(DESIGN_SIZE) * ratio)
		window.popup(Rect2i(area.position + (area.size - extent) / 2, extent))
	else:
		window.size = DESIGN_SIZE
		window.show()
	return window


func _ready() -> void:
	var face := SystemFont.new()
	face.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "SimHei"])
	theme = Theme.new()
	theme.default_font = face
	theme.default_font_size = 15

	sfx.name = "Sfx"
	add_child(sfx)

	stage.name = "Counter"
	stage.trial = trial
	stage.progress = progress
	stage.sfx = sfx
	add_child(stage)
	stage.inspect_requested.connect(_on_inspect_requested)
	stage.ticket_requested.connect(open_ticket)
	stage.book_requested.connect(open_book)
	stage.menu_requested.connect(open_menu)
	stage.tasting_requested.connect(_on_tasting_requested)
	stage.exit_requested.connect(_request_leave)
	stage.state_changed.connect(_on_stage_state_changed)
	stage.garnish_changed.connect(_on_stage_garnish_changed)

	_build_backdrop()
	_build_inspect_card()
	_build_ticket_card()
	_build_tasting_card()
	_build_book_card()
	_build_menu_card()

	if project_id.is_empty() and progress != null and progress.tutorial_step == 1 and progress.can_research("pine_lager"):
		project_id = "pine_lager"
	select_project(project_id)
	if progress != null:
		progress.changed.connect(_on_progress_changed)
	get_window().focus_exited.connect(_on_window_focus_exited)


func active_overlay_name() -> StringName:
	match _overlay:
		Overlay.INSPECT:
			return &"inspect"
		Overlay.TICKET:
			return &"ticket"
		Overlay.TASTING:
			return &"tasting"
		Overlay.BOOK:
			return &"book"
		Overlay.MENU:
			return &"menu"
	return &"none"


func inspected_item_id() -> StringName:
	return _inspected_id if _overlay == Overlay.INSPECT else &""


func select_project(id: String) -> void:
	trial.choose(id, progress.formulas.get(id, {}) if progress != null else {})
	trial.clear_cup()
	_selected_drink_id = ""
	_scored_signature = ""
	_last_score = -1
	_now_score = -1
	stage.reset_workbench(false)


func open_book() -> void:
	_rebuild_book_rows()
	_present_card(Overlay.BOOK, _book_card, Vector2(230.0, 68.0), stage.item_center(&"recipe_book"))


func open_menu() -> void:
	_rebuild_menu_rows()
	_present_card(Overlay.MENU, _menu_card, Vector2(250.0, 76.0), stage.item_center(&"menu_board"))


func open_ticket() -> void:
	_refresh_ticket_card()
	_present_card(Overlay.TICKET, _ticket_card, Vector2(310.0, 142.0), stage.item_center(&"recipe_ticket"))


func open_tasting() -> void:
	_evaluate_current_cup()
	_refresh_tasting_card()
	_present_card(Overlay.TASTING, _tasting_card, Vector2(28.0, 66.0), stage.item_center(&"coupe_glass"))


func close_overlay() -> void:
	if _overlay == Overlay.NONE:
		return
	if _nickname != null:
		_nickname.release_focus()
	_overlay = Overlay.NONE
	_inspected_id = &""
	for card: Panel in [_inspect_card, _ticket_card, _tasting_card, _book_card, _menu_card]:
		card.visible = false
	_active_card = null
	_backdrop.visible = false
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop_alpha.snap(0.0)
	stage.set_overlay_blocked(false)
	sfx.play(&"hover", 0.82, -19.0)


func _present_card(kind: Overlay, card: Panel, rest_pos: Vector2, launch_from: Vector2) -> void:
	for c: Panel in [_inspect_card, _ticket_card, _tasting_card, _book_card, _menu_card]:
		c.visible = (c == card)
	_overlay = kind
	_active_card = card
	_card_home = rest_pos
	card.pivot_offset = card.size * 0.5
	var start_pos := rest_pos.lerp(launch_from - card.size * 0.5, 0.34)
	_card_pos.snap(start_pos)
	_card_pos.target = rest_pos
	_card_scale.snap(Vector2(0.32, 0.32))
	_card_scale.target = Vector2.ONE
	_card_scale.squash(-3.6)
	_card_rot.snap(-0.065 if launch_from.x < 540.0 else 0.065)
	_card_rot.target = 0.0
	card.position = start_pos
	card.scale = _card_scale.value
	card.rotation = _card_rot.value
	_backdrop.visible = true
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop_alpha.target = 0.44
	stage.set_overlay_blocked(true)


func _build_backdrop() -> void:
	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.position = Vector2.ZERO
	_backdrop.size = Vector2(DESIGN_SIZE)
	_backdrop.color = Color(0.04, 0.07, 0.09, 0.0)
	_backdrop.visible = false
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.gui_input.connect(func(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			close_overlay()
	)
	add_child(_backdrop)


func _make_card(card_name: String, card_size: Vector2) -> Panel:
	var card := Panel.new()
	card.name = card_name
	card.size = card_size
	card.visible = false
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_theme_stylebox_override("panel", TavernTheme.frame(INK, BRASS, 3, 10))
	add_child(card)
	var inner := Panel.new()
	inner.position = Vector2(6.0, 6.0)
	inner.size = card_size - Vector2(12.0, 12.0)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_stylebox_override("panel", TavernTheme.frame(Color(0, 0, 0, 0), Color("405a5e"), 1, 7))
	card.add_child(inner)
	return card


func _label(parent: Node, box: Rect2, caption: String, pixels: int, color: Color, center: bool = false) -> Label:
	var label := Label.new()
	label.text = caption
	label.position = box.position
	label.size = box.size
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _bouncy_button(parent: Node, box: Rect2, id: String, caption: String, action: Callable, primary: bool = false) -> Button:
	var b := Button.new()
	b.name = id
	b.position = box.position
	b.size = box.size
	b.pivot_offset = box.size * 0.5
	b.text = caption
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_stylebox_override("hover", TavernTheme.button_face(Color("3f6865"), MINT))
	b.add_theme_stylebox_override("pressed", TavernTheme.button_face(DEEP, GOLD))
	b.add_theme_stylebox_override("disabled", TavernTheme.button_face(Color("27363c"), Color("415358")))
	b.add_theme_color_override("font_hover_color", PALE)
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_color_override("font_disabled_color", Color("859a97"))
	_set_button_active(b, primary)
	var sp := WorkbenchSpring.Vec2.new(Vector2.ONE, 36.0, 0.42)
	_button_springs[b] = sp
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			sp.target = Vector2(1.04, 1.04)
			sp.squash(-1.4)
			sfx.play(&"hover", 1.08, -24.0)
	)
	b.mouse_exited.connect(func() -> void:
		sp.target = Vector2.ONE
	)
	b.button_down.connect(func() -> void:
		if not b.disabled:
			sp.target = Vector2(1.09, 0.89)
			sp.squash(2.2)
	)
	b.button_up.connect(func() -> void:
		sp.target = Vector2(1.03, 1.03) if b.is_hovered() else Vector2.ONE
		sp.squash(-2.2)
	)
	b.tree_exited.connect(func() -> void:
		_button_springs.erase(b)
	)
	if action.is_valid():
		b.pressed.connect(action)
	parent.add_child(b)
	return b


func _set_button_active(b: Button, yes: bool) -> void:
	b.add_theme_stylebox_override("normal", TavernTheme.button_face(GOLD if yes else JADE, PALE if yes else EDGE))
	b.add_theme_color_override("font_color", DEEP if yes else PALE)


func _build_inspect_card() -> void:
	_inspect_card = _make_card("InspectCard", Vector2(452.0, 286.0))
	_inspect_badge = ItemBadge.new()
	_inspect_badge.host_trial = trial
	_inspect_badge.position = Vector2(22.0, 22.0)
	_inspect_badge.size = Vector2(84.0, 84.0)
	_inspect_badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_inspect_card.add_child(_inspect_badge)
	_inspect_title = _label(_inspect_card, Rect2(120.0, 22.0, 272.0, 34.0), "", 23, GOLD)
	_inspect_tag = _label(_inspect_card, Rect2(120.0, 58.0, 280.0, 24.0), "", 14, MINT)
	_bouncy_button(_inspect_card, Rect2(400.0, 18.0, 34.0, 32.0), "CloseInspect", "×", close_overlay)
	_inspect_desc = _label(_inspect_card, Rect2(24.0, 116.0, 404.0, 58.0), "", 15, PALE)
	_inspect_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var live_box := Panel.new()
	live_box.position = Vector2(22.0, 180.0)
	live_box.size = Vector2(408.0, 84.0)
	live_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_box.add_theme_stylebox_override("panel", TavernTheme.frame(DEEP, Color("3e5a5f"), 2, 6))
	_inspect_card.add_child(live_box)
	_inspect_live = _label(live_box, Rect2(14.0, 8.0, 380.0, 68.0), "", 14, MUTED)
	_inspect_live.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _build_ticket_card() -> void:
	_ticket_card = _make_card("TicketCard", Vector2(460.0, 294.0))
	_ticket_title = _label(_ticket_card, Rect2(24.0, 20.0, 360.0, 36.0), "", 23, GOLD)
	_bouncy_button(_ticket_card, Rect2(406.0, 18.0, 34.0, 32.0), "CloseTicket", "×", close_overlay)
	_ticket_meta = _label(_ticket_card, Rect2(24.0, 58.0, 410.0, 26.0), "", 14, MINT)
	var box := Panel.new()
	box.position = Vector2(22.0, 92.0)
	box.size = Vector2(416.0, 122.0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", TavernTheme.frame(DEEP, Color("3e5a5f"), 2, 6))
	_ticket_card.add_child(box)
	_ticket_desc = _label(box, Rect2(14.0, 10.0, 388.0, 102.0), "", 14, PALE)
	_ticket_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ticket_load_btn = _bouncy_button(_ticket_card, Rect2(22.0, 232.0, 198.0, 40.0), "RecoverBest", "按最佳记录备料", _recover_best_formula, true)
	_ticket_free_btn = _bouncy_button(_ticket_card, Rect2(232.0, 232.0, 206.0, 40.0), "SwitchBook", "翻阅研发图鉴", open_book)


func _build_tasting_card() -> void:
	_tasting_card = _make_card("TastingCard", Vector2(436.0, 526.0))
	_taste_icon_holder = Control.new()
	_taste_icon_holder.position = Vector2(22.0, 22.0)
	_taste_icon_holder.size = Vector2(36.0, 36.0)
	_tasting_card.add_child(_taste_icon_holder)
	_taste_title = _label(_tasting_card, Rect2(64.0, 18.0, 314.0, 34.0), "", 24, GOLD)
	_taste_recipe_line = _label(_tasting_card, Rect2(22.0, 56.0, 392.0, 24.0), "", 14, MUTED)
	_bouncy_button(_tasting_card, Rect2(384.0, 18.0, 34.0, 32.0), "CloseTasting", "×", close_overlay)

	var score_box := Panel.new()
	score_box.position = Vector2(20.0, 88.0)
	score_box.size = Vector2(396.0, 132.0)
	score_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_box.add_theme_stylebox_override("panel", TavernTheme.frame(DEEP, Color("466166"), 2, 6))
	_tasting_card.add_child(score_box)
	_taste_score = _label(score_box, Rect2(14.0, 10.0, 218.0, 34.0), "", 22, GOLD)
	_taste_compare = _label(score_box, Rect2(236.0, 12.0, 146.0, 30.0), "", 14, MINT, true)
	_taste_feedback = _label(score_box, Rect2(14.0, 48.0, 368.0, 48.0), "", 15, PALE)
	_taste_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_taste_best = _label(score_box, Rect2(14.0, 98.0, 368.0, 24.0), "", 13, MUTED)

	for i: int in 3:
		var caption: String = ["橙片 · 均衡", "薄荷束 · 揽客", "樱桃签 · 快调"][i]
		_taste_garnishes.append(_bouncy_button(_tasting_card, Rect2(20.0 + float(i) * 134.0, 234.0, 128.0, 34.0), "Garnish%d" % i, caption, _select_garnish.bind(i)))
	_taste_garnish_desc = _label(_tasting_card, Rect2(22.0, 272.0, 392.0, 24.0), "", 13, MUTED)
	_taste_economy = _label(_tasting_card, Rect2(22.0, 302.0, 392.0, 28.0), "", 15, MINT)

	_label(_tasting_card, Rect2(22.0, 342.0, 78.0, 38.0), "自定酒名", 15, PALE)
	_nickname = LineEdit.new()
	_nickname.name = "DrinkName"
	_nickname.max_length = 8
	_nickname.position = Vector2(102.0, 342.0)
	_nickname.size = Vector2(314.0, 38.0)
	_nickname.add_theme_stylebox_override("normal", TavernTheme.frame(DEEP, EDGE, 2, 5))
	_nickname.add_theme_stylebox_override("focus", TavernTheme.frame(DEEP, GOLD, 2, 5))
	_nickname.add_theme_color_override("font_color", PALE)
	_tasting_card.add_child(_nickname)

	_bouncy_button(_tasting_card, Rect2(20.0, 396.0, 100.0, 44.0), "Remake", "再来一杯", _remake_cup)
	_record_btn = _bouncy_button(_tasting_card, Rect2(128.0, 396.0, 114.0, 44.0), "Record", "只存配方", _publish.bind(false))
	_publish_btn = _bouncy_button(_tasting_card, Rect2(250.0, 396.0, 166.0, 44.0), "Publish", "定稿并上架", _publish.bind(true), true)

	_taste_notice = _label(_tasting_card, Rect2(22.0, 450.0, 392.0, 56.0), "", 13, MUTED)
	_taste_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _build_book_card() -> void:
	_book_card = _make_card("RecipeBookCard", Vector2(620.0, 524.0))
	_label(_book_card, Rect2(24.0, 18.0, 240.0, 34.0), "研发图鉴手账", 23, GOLD)
	_book_summary = _label(_book_card, Rect2(210.0, 22.0, 340.0, 28.0), "", 14, MINT)
	_bouncy_button(_book_card, Rect2(566.0, 18.0, 34.0, 32.0), "CloseBook", "×", close_overlay)
	_bouncy_button(_book_card, Rect2(24.0, 62.0, 572.0, 36.0), "Free", "自由试调 · 任选基酒、配比与手法探索店创酒", func() -> void:
		select_project("")
		close_overlay()
	, true)
	_book_scroll = ScrollContainer.new()
	_book_scroll.name = "BookScroll"
	_book_scroll.position = Vector2(24.0, 108.0)
	_book_scroll.size = Vector2(572.0, 392.0)
	_book_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	TavernTheme.style_scroll(_book_scroll)
	_book_card.add_child(_book_scroll)
	_book_rows = VBoxContainer.new()
	_book_rows.add_theme_constant_override("separation", 8)
	_book_scroll.add_child(_book_rows)


func _build_menu_card() -> void:
	_menu_card = _make_card("MenuBoardCard", Vector2(580.0, 508.0))
	_label(_menu_card, Rect2(24.0, 18.0, 220.0, 34.0), "今日在售酒单", 23, GOLD)
	_menu_summary = _label(_menu_card, Rect2(204.0, 22.0, 316.0, 28.0), "", 14, MINT)
	_bouncy_button(_menu_card, Rect2(526.0, 18.0, 34.0, 32.0), "CloseMenu", "×", close_overlay)
	_menu_scroll = ScrollContainer.new()
	_menu_scroll.name = "MenuScroll"
	_menu_scroll.position = Vector2(24.0, 66.0)
	_menu_scroll.size = Vector2(532.0, 418.0)
	_menu_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	TavernTheme.style_scroll(_menu_scroll)
	_menu_card.add_child(_menu_scroll)
	_menu_rows = VBoxContainer.new()
	_menu_rows.add_theme_constant_override("separation", 8)
	_menu_scroll.add_child(_menu_rows)


func _on_inspect_requested(item_id: StringName, anchor: Vector2) -> void:
	_inspected_id = item_id
	_populate_inspect_card(item_id)
	var card_size := _inspect_card.size
	var target_pos := Vector2(
		clampf(anchor.x - card_size.x * 0.5, 28.0, float(DESIGN_SIZE.x) - card_size.x - 28.0),
		clampf(anchor.y - card_size.y - 36.0 if anchor.y > 330.0 else anchor.y + 42.0, 28.0, float(DESIGN_SIZE.y) - card_size.y - 28.0)
	)
	_present_card(Overlay.INSPECT, _inspect_card, target_pos, anchor)


func _populate_inspect_card(item_id: StringName) -> void:
	_inspect_badge.item_id = item_id
	_inspect_badge.queue_redraw()
	var info := _describe_item(item_id)
	_inspect_title.text = str(info["title"])
	_inspect_tag.text = str(info["tag"])
	_inspect_desc.text = str(info["desc"])
	_inspect_live.text = str(info["live"])


func _describe_item(id: StringName) -> Dictionary:
	if id.begins_with("spirit_"):
		var idx := int(str(id).trim_prefix("spirit_"))
		var notes: Array[String] = [
			"清冽杜松子与夜露草本香气，适合清爽酸酒或清透搅拌。",
			"莓果与紫罗兰花蜜浸润的甜利口酒，色彩绮丽、入口柔和。",
			"橡木桶陈酿的暖琥珀麦芽威士忌，尾韵带有烟熏焦糖感。",
			"纯净凛冽的雪水伏特加，能干净托起辛香与酸甜气泡。",
			"热带甘蔗蒸馏的轻快白朗姆，充满海风与阳光果香。",
		]
		var stir_name := TavernCatalog.drink_name(DrinkTrial.HOUSE[idx * 2])
		var shake_name := TavernCatalog.drink_name(DrinkTrial.HOUSE[idx * 2 + 1])
		return {
			"title": DrinkTrial.SPIRITS[idx],
			"tag": "基酒 · 每份 15 ml（上限 60 ml）",
			"desc": notes[idx],
			"live": "店创代表：搅拌「%s」 · 摇和「%s」\n拖至调酒壶或量酒器倾倒；悬停壶口可连续加量。" % [stir_name, shake_name],
		}
	match id:
		&"lemon_juice":
			return {
				"title": "鲜榨柠檬汁",
				"tag": "鲜榨辅料 · 每份 5 ml（上限 20 ml）",
				"desc": "新鲜压榨的黄柠檬原汁，为鸡尾酒注入明亮酸度与清爽骨架。",
				"live": "当前壶内柠檬汁：%d ml\n用法：拖至开口调酒壶或双头量酒器倾倒。" % (trial.doses[1] * 5),
			}
		&"simple_syrup":
			return {
				"title": "琥珀糖浆",
				"tag": "调和辅料 · 每份 5 ml（上限 20 ml）",
				"desc": "慢火熬煮的黄金蔗糖浆，柔化烈酒锋芒并与柠檬酸度达成平衡。",
				"live": "当前壶内糖浆：%d ml\n用法：拖至开口调酒壶或双头量酒器倾倒。" % (trial.doses[2] * 5),
			}
		&"ice_bucket":
			return {
				"title": "老冰冰桶",
				"tag": "控温稀释 · 每次夹取 1 块（上限 3 块）",
				"desc": "高密度澄澈方块老冰，决定搅拌与摇和时的降温速度与融水窗口。",
				"live": "当前壶内老冰：%d 块\n用法：从冰桶拖出冰块投入开口调酒壶。" % trial.doses[3],
			}
		&"specialty_dish":
			var pid := trial.project if not trial.project.is_empty() else "pine_lager"
			return {
				"title": stage.item_title(&"specialty_dish"),
				"tag": "特调风味秘料 · Lv.%d 配方" % int(TavernCatalog.drink(pid)["level"]),
				"desc": str(TavernCatalog.drink(pid)["note"]),
				"live": "库存状况：%s\n练习试调不扣料；首次满 60 分定稿时一次性消耗材料。" % _cost_text(pid),
			}
		&"jigger":
			return {
				"title": "双头量酒器",
				"tag": "精准量酒器具",
				"desc": "调酒师常用的黄铜边双头盎司杯，方便一份一份精准控量。",
				"live": stage.jigger_summary(),
			}
		&"shaker":
			return {
				"title": "雪克调酒壶",
				"tag": "核心混合容器 · 容量 100 ml",
				"desc": "不锈钢调酒主壶，可直接观察酒液色泽、刻度、浮冰翻涌与外壁凝霜。",
				"live": trial.contents_summary(stage.is_sealed(), trial.strength >= 0),
			}
		&"shaker_lid":
			return {
				"title": "摇杯盖",
				"tag": "摇和封盖器具",
				"desc": "带内置滤冰网的金属顶盖。扣紧后才能放心大幅度摇晃混合。",
				"live": "当前状态：%s\n拖到调酒壶口封盖；封盖后点击顶钮或右键可重新取下。" % ("已扣紧在调酒壶上" if stage.is_sealed() else "置于调酒垫上"),
			}
		&"bar_spoon":
			return {
				"title": "猫爪长柄吧勺",
				"tag": "搅拌工序器具",
				"desc": "顶端饰有黄铜猫爪的螺旋长柄吧勺，适合调配口感清透顺滑的搅拌型鸡尾酒。",
				"live": "用法：壶内有基酒且未封盖时，将吧勺拖入壶中左右搅动至银霜与金星亮起。",
			}
		&"coupe_glass":
			var status := "已盛放「%s」，点击可查看品鉴定稿卡。" % progress.drink_name(trial.drink_id()) if (stage.cup_poured and progress != null) else "当前空杯 · 将搅拌或摇匀后的调酒壶拖至此杯（或直接点击闪光空杯）滤冰出酒。"
			return {
				"title": "月牙高脚品鉴杯",
				"tag": "出品与品鉴酒杯",
				"desc": "纤薄通透的浅碟高脚杯，聚拢酒液表层香气，亦可挂载各式杯沿点缀。",
				"live": status,
			}
		&"garnish_0":
			return {
				"title": "鲜切橙片",
				"tag": "杯饰点缀 · 均衡定位",
				"desc": "金黄饱满的鲜橙圆片，柑橘精油轻盈百搭。",
				"live": "经营效果：沿用标准顾客吸引力与标准出杯制作时间。\n用法：拖到品鉴酒杯上即可更换点缀。",
			}
		&"garnish_1":
			return {
				"title": "鲜摘薄荷束",
				"tag": "杯饰点缀 · 揽客定位",
				"desc": "轻拍唤醒香气的翠绿薄荷叶束，远远就能吸引路过客人驻足。",
				"live": "经营效果：顾客吸引力 +8 个百分点 · 出杯制作时间 +25%。\n用法：拖到品鉴酒杯上即可更换点缀。",
			}
		&"garnish_2":
			return {
				"title": "酒渍樱桃签",
				"tag": "杯饰点缀 · 快调定位",
				"desc": "竹签串起的红宝石酒渍樱桃，利落省时，适合客流高峰期快速出杯。",
				"live": "经营效果：出杯制作时间 -15% · 顾客吸引力 -5 个百分点。\n用法：拖到品鉴酒杯上即可更换点缀。",
			}
		&"service_bell":
			return {
				"title": "出品品鉴铃",
				"tag": "吧台呼叫铜铃",
				"desc": "擦得锃亮的黄铜按铃，叮咚一声即可唤来试饮官三花打分与定稿上架。",
				"live": "酒液混合完成后轻按铜铃，即可出杯并弹出品鉴与定稿印章卡。",
			}
		&"bar_sink":
			return {
				"title": "倒酒重调水槽",
				"tag": "吧台清洁设施",
				"desc": "内嵌黄铜格栅的沥水冲洗槽，随时清空失误配比。",
				"live": "用法：将调酒壶或量酒器拖到此处，或直接轻点水槽即可冲洗重来。",
			}
		&"recipe_ticket":
			var did := trial.drink_id()
			return {
				"title": stage.item_title(&"recipe_ticket"),
				"tag": "当前工作台目标",
				"desc": str(TavernCatalog.drink(did)["note"]),
				"live": "轻点便签可查看目标提示或一键载入上次最佳配比。",
			}
		&"recipe_book":
			var count := progress.recipes.size() if progress != null else 1
			return {
				"title": "研发图鉴手账",
				"tag": "配方手账 · 已收录 %d / %d" % [count, TavernCatalog.DRINK_ORDER.size()],
				"desc": "记录全部 10 款店创自由酒与 10 款材料特调的皮革装帧笔记。",
				"live": "轻点翻开手账，可切换特调练习目标或随时回到自由试调。",
			}
		&"menu_board":
			var on_menu := progress.menu.size() if progress != null else 1
			return {
				"title": "今日菜单立牌",
				"tag": "营业酒单 · 在售 %d / %d" % [on_menu, TavernCatalog.MENU_LIMIT],
				"desc": "决定外场与大厅猫咪自动售卖的今日酒水组合（至少保留 1 款）。",
				"live": "轻点立牌可随时上下架已收录的酒款，更改即时生效。",
			}
		&"calico_cat":
			var coins := progress.coins if progress != null else 0
			var sold := progress.served_total if progress != null else 0
			var lv := progress.level() if progress != null else 1
			return {
				"title": "试饮官三花",
				"tag": "酒馆 Lv.%d · 金币 %d · 已售 %d 杯" % [lv, coins, sold],
				"desc": "趴在吧台窗边监工的首席试饮官。你在调酒时，外场与大厅仍在持续自动营业。",
				"live": "调出 60 分以上即可定稿；满分 100 分可让该款酒标价上浮 20%！",
			}
	return {
		"title": "返回酒馆木牌",
		"tag": "离开工作台（快捷键 Esc）",
		"desc": "结束本轮研发返回酒馆视角；尚未点击定稿的杯中试验不会扣除任何材料。",
		"live": "轻点木牌或在无弹窗时按 Esc 即可返回。",
	}


func _refresh_ticket_card() -> void:
	var id := trial.drink_id()
	var drink := TavernCatalog.drink(id)
	var ideal := trial.target()
	_ticket_title.text = "自由试调便签" if trial.project.is_empty() else "特调课题：%s" % str(drink["name"])
	_ticket_meta.text = "自由探索 · 零材料消耗" if trial.project.is_empty() else ("Lv.%d 特调 · %s" % [int(drink["level"]), _cost_text(id)])
	var hint := "基酒方向：%s · 推荐工序：%s · 参考冰量：%s\n%s" % [
		DrinkTrial.SPIRITS[int(ideal[0])],
		DrinkTrial.METHODS[int(ideal[5])],
		["无冰", "少冰（1 块）", "常冰（2 块）", "多冰（3 块）"][int(ideal[4])],
		str(drink["note"]),
	]
	var best: Dictionary = _best_record_for(id)
	if not best.is_empty():
		var amounts: Array = best["doses"]
		hint += "\n上次最佳：%d 分（基酒 %d ml · 柠檬 %d ml · 糖浆 %d ml · 冰 %d 块）" % [
			int(best["quality"]), int(amounts[0]) * 15, int(amounts[1]) * 5, int(amounts[2]) * 5, int(amounts[3])
		]
	_ticket_desc.text = hint
	_ticket_load_btn.disabled = best.is_empty()
	_ticket_free_btn.text = "回到自由试调" if not trial.project.is_empty() else "翻阅研发图鉴"
	for conn: Dictionary in _ticket_free_btn.pressed.get_connections():
		_ticket_free_btn.pressed.disconnect(conn["callable"])
	if not trial.project.is_empty():
		_ticket_free_btn.pressed.connect(func() -> void:
			select_project("")
			close_overlay()
		)
	else:
		_ticket_free_btn.pressed.connect(open_book)


func _best_record_for(id: String) -> Dictionary:
	if _samples.has(id):
		return _samples[id]
	if progress != null and progress.formulas.has(id):
		return progress.formulas[id]
	return {}


func _recover_best_formula() -> void:
	var id := trial.drink_id()
	var best := _best_record_for(id)
	if best.is_empty():
		return
	var ideal := DrinkTrial.TARGETS.get(id, [0, 3, 1, 1, 2, 0]) as Array
	stage.load_formula_to_workbench(best["doses"], int(ideal[0]), int(ideal[5]), int(best.get("garnish", 0)))
	close_overlay()


func _on_tasting_requested(_auto_triggered: bool) -> void:
	open_tasting()


func _evaluate_current_cup() -> void:
	var id := trial.drink_id()
	if _selected_drink_id != id:
		_selected_drink_id = id
		_nickname.text = ""
		_last_score = -1
		_now_score = -1
		_scored_signature = ""
	var sig := "%s:%d:%s:%d" % [id, trial.spirit, str(trial.doses), trial.strength]
	if trial.strength >= 0 and sig != _scored_signature:
		_scored_signature = sig
		_last_score = _now_score
		_now_score = trial.quality()
		var prev_best := maxi(progress.rating(id) if progress != null else 0, int(_samples.get(id, {}).get("quality", 0)))
		if _now_score > prev_best:
			_samples[id] = trial.sample()


func _refresh_tasting_card() -> void:
	var id := trial.drink_id()
	var drink := TavernCatalog.drink(id)
	for child: Node in _taste_icon_holder.get_children():
		_taste_icon_holder.remove_child(child)
		child.queue_free()
	var icon := MiniDrinkIcon.make(id, 34.0)
	_taste_icon_holder.add_child(icon)

	_taste_title.text = str(drink["name"])
	_taste_recipe_line.text = "%s %d ml · 柠檬 %d ml · 糖浆 %d ml · 老冰 %d 块 · %s" % [
		DrinkTrial.SPIRITS[trial.spirit], trial.doses[0] * 15, trial.doses[1] * 5,
		trial.doses[2] * 5, trial.doses[3], DrinkTrial.METHODS[trial.method]
	]
	var tested := trial.strength >= 0
	var score := trial.quality()
	_taste_score.text = ("品鉴评分  %d / 100" % score) if tested else "尚未完成混合"
	_taste_compare.text = ("比上杯 %+d 分" % (score - _last_score)) if (tested and _last_score >= 0) else "定稿线 60 分"
	_taste_feedback.text = trial.feedback()

	var best := _best_record_for(id)
	if best.is_empty():
		_taste_best.text = "换基酒或工序可探索新酒型；可关闭此卡继续把杯饰拖到杯沿。"
	else:
		var amounts: Array = best["doses"]
		_taste_best.text = "最佳 %d 分 · 基酒 %d / 柠檬 %d / 糖浆 %d ml / 冰 %d 块" % [
			int(best["quality"]), int(amounts[0]) * 15, int(amounts[1]) * 5, int(amounts[2]) * 5, int(amounts[3])
		]

	for i: int in 3:
		_set_button_active(_taste_garnishes[i], i == trial.garnish)
	_taste_garnish_desc.text = [
		"鲜切橙片：沿用标准顾客吸引力和制作时间",
		"薄荷叶束：顾客吸引力 +8 个百分点 · 制作时间 +25%",
		"樱桃竹签：制作时间 -15% · 顾客吸引力 -5 个百分点",
	][trial.garnish]

	var est_price := DrinkTrial.price(id, score)
	var fav := str(drink["favorite"])
	var crowd := "%s偏爱" % str(TavernCatalog.SPECIES[fav]["title"]) if not fav.is_empty() else "全客群招牌款"
	_taste_economy.text = "%s %d 金币 · %.1f 秒出杯 · %s" % [
		"预计售价" if tested else "基础售价", est_price, DrinkTrial.duration(id, trial.garnish), crowd
	]
	_nickname.placeholder_text = progress.drink_name(id) if progress != null else str(drink["name"])
	_update_publish_buttons()


func _update_publish_buttons() -> void:
	if progress == null or _record_btn == null:
		return
	var id := trial.drink_id()
	var drink := TavernCatalog.drink(id)
	var known := progress.is_unlocked(id)
	var listed := id in progress.menu
	var full := progress.menu.size() >= TavernCatalog.MENU_LIMIT
	var better := progress.improves(trial)
	var can_save := better and (known or progress.can_research(id))
	_record_btn.disabled = not can_save or listed
	_publish_btn.disabled = not can_save or (full and not listed)
	_publish_btn.text = "更新在售配方" if listed else "定稿并上架"

	if _notice_hold > 0.0:
		return
	if not known and progress.level() < int(drink["level"]):
		_taste_notice.text = "酒馆达到 Lv.%d 可正式定稿，当前可免费试调练习。" % int(drink["level"])
	elif not known and not progress.can_research(id):
		_taste_notice.text = "特调材料不足（%s），猫咪后台营业收集齐后即可直接点击定稿。" % _cost_text(id)
	elif known and not better and trial.strength >= 0:
		_taste_notice.text = "已保留更高或同款最佳配方；同分可切换杯饰后更新定稿。"
	elif full and not listed:
		_taste_notice.text = "今日菜单已满 10 款，可先「只存配方」，再去台面「今日菜单」腾出空位。"
	else:
		_taste_notice.text = "自由酒型无需材料；材料特调仅首次定稿扣料。满分可加价 20%。"


func _select_garnish(index: int) -> void:
	trial.garnish = clampi(index, 0, 2)
	sfx.play(&"pop", 1.18)
	_refresh_tasting_card()


func _on_stage_garnish_changed(_index: int) -> void:
	if _overlay == Overlay.TASTING:
		_refresh_tasting_card()


func _on_stage_state_changed() -> void:
	if _overlay == Overlay.TASTING:
		_refresh_tasting_card()
	elif _overlay == Overlay.INSPECT and not _inspected_id.is_empty():
		_populate_inspect_card(_inspected_id)


func _on_progress_changed() -> void:
	if _overlay == Overlay.TASTING:
		_update_publish_buttons()
	elif _overlay == Overlay.BOOK:
		_rebuild_book_rows()
	elif _overlay == Overlay.MENU:
		_rebuild_menu_rows()
	elif _overlay == Overlay.TICKET:
		_refresh_ticket_card()
	elif _overlay == Overlay.INSPECT and not _inspected_id.is_empty():
		_populate_inspect_card(_inspected_id)


func _remake_cup() -> void:
	close_overlay()
	stage.reset_workbench(true)


func _publish(list_now: bool) -> void:
	if progress == null:
		return
	var id := trial.drink_id()
	var title := _nickname.text if not _nickname.text.strip_edges().is_empty() else progress.drink_name(id)
	if not progress.publish(trial, title, list_now):
		_refresh_tasting_card()
		return
	sfx.play(&"fanfare")
	stage.show_cat_reaction("★")
	_card_scale.squash(3.0)
	_persist("「%s」%s，标价 %d 金币！" % [
		progress.drink_name(id),
		"已定稿上架" if id in progress.menu else "已收录入图鉴",
		progress.list_price(id),
	])
	_refresh_tasting_card()


func _persist(message: String) -> void:
	var err: Variant = save_now.call() if save_now.is_valid() else OK
	_taste_notice.text = message if err == OK else "写盘暂未完成，本次修改已保留在内存中。"
	_notice_hold = 4.0


func _cost_text(id: String) -> String:
	if id in DrinkTrial.HOUSE:
		return "自由配方 · 无需材料"
	var parts := PackedStringArray()
	var costs: Dictionary = TavernCatalog.drink(id)["cost"]
	for key: String in costs:
		var owned := int(progress.materials.get(key, 0)) if progress != null else 0
		parts.append("%s %d/%d" % [TavernCatalog.material_name(key), owned, int(costs[key])])
	return "  ".join(parts)


func _rebuild_book_rows() -> void:
	for item: Node in _book_rows.get_children():
		_book_rows.remove_child(item)
		item.queue_free()
	var unlocked_total := progress.recipes.size() if progress != null else 1
	_book_summary.text = "已收录 %d / %d · 材料特调可提前免费练习" % [unlocked_total, TavernCatalog.DRINK_ORDER.size()]
	for id: String in TavernCatalog.DRINK_ORDER:
		if id == TavernCatalog.BASE_DRINK:
			continue
		var known := progress.is_unlocked(id) if progress != null else false
		var drink := TavernCatalog.drink(id)
		var row := Panel.new()
		row.custom_minimum_size = Vector2(548.0, 74.0)
		row.add_theme_stylebox_override("panel", TavernTheme.frame(DEEP, GOLD if id == trial.project else JADE, 2, 6))
		_book_rows.add_child(row)
		var icon := MiniDrinkIcon.make(id, 32.0)
		icon.position = Vector2(12.0, 10.0)
		row.add_child(icon)
		var title_str := progress.drink_name(id) if progress != null else str(drink["name"])
		_label(row, Rect2(54.0, 8.0, 340.0, 28.0), title_str, 17, PALE)
		var ideal: Array = DrinkTrial.TARGETS.get(id, [0, 3, 1, 1, 2, 0])
		var sub := "%s · %s · " % [DrinkTrial.SPIRITS[int(ideal[0])], DrinkTrial.METHODS[int(ideal[5])]]
		if known and progress != null:
			sub += "%d 金币 · 最佳 %d 分 · %s" % [progress.list_price(id), progress.rating(id), DrinkTrial.GARNISHES[progress.garnish(id)]]
		else:
			sub += _cost_text(id)
		_label(row, Rect2(14.0, 40.0, 404.0, 26.0), sub, 13, MINT if known else MUTED)

		var can_res := progress.can_research(id) if progress != null else false
		var lv := progress.level() if progress != null else 1
		var caption := "改良" if known else ("试调" if can_res else "练习")
		if not known and lv < int(drink["level"]):
			caption = "Lv.%d 预习" % int(drink["level"])
		_bouncy_button(row, Rect2(432.0, 18.0, 102.0, 36.0), "Trial_" + id, caption, func() -> void:
			if id in DrinkTrial.HOUSE:
				select_project("")
				trial.spirit = int(ideal[0])
				trial.method = int(ideal[5])
			else:
				select_project(id)
			close_overlay()
		, can_res)


func _rebuild_menu_rows() -> void:
	for item: Node in _menu_rows.get_children():
		_menu_rows.remove_child(item)
		item.queue_free()
	if progress == null:
		return
	_menu_summary.text = "在售 %d / %d · 上下架即时同步外场与大厅" % [progress.menu.size(), TavernCatalog.MENU_LIMIT]
	for id: String in TavernCatalog.DRINK_ORDER:
		if not progress.is_unlocked(id):
			continue
		var drink := TavernCatalog.drink(id)
		var listed := id in progress.menu
		var row := Panel.new()
		row.custom_minimum_size = Vector2(508.0, 74.0)
		row.add_theme_stylebox_override("panel", TavernTheme.frame(DEEP, MINT if listed else JADE, 2, 6))
		_menu_rows.add_child(row)
		var icon := MiniDrinkIcon.make(id, 32.0)
		icon.position = Vector2(12.0, 10.0)
		row.add_child(icon)
		_label(row, Rect2(54.0, 8.0, 310.0, 28.0), progress.drink_name(id), 17, PALE)
		var sub := "%d 金币 · %.1f 秒 · 已售 %d 杯" % [
			progress.list_price(id), progress.mix_seconds(id), int(progress.drink_sales.get(id, 0))
		]
		var fav := str(drink["favorite"])
		if not fav.is_empty():
			sub += " · %s偏爱" % str(TavernCatalog.SPECIES[fav]["title"])
		_label(row, Rect2(14.0, 40.0, 372.0, 26.0), sub, 13, MINT if listed else MUTED)
		var btn := _bouncy_button(row, Rect2(396.0, 18.0, 98.0, 36.0), "Menu_" + id, "下架" if listed else "上架", _toggle_menu_item.bind(id, not listed), listed)
		btn.disabled = (progress.menu.size() <= 1) if listed else (progress.menu.size() >= TavernCatalog.MENU_LIMIT)


func _toggle_menu_item(id: String, enabled: bool) -> void:
	if progress != null and progress.set_on_menu(id, enabled):
		sfx.play(&"pop", 1.15 if enabled else 0.9)
		if save_now.is_valid():
			save_now.call()
		_rebuild_menu_rows()


func _on_window_focus_exited() -> void:
	stage.cancel_interactions()


func _request_leave() -> void:
	get_window().queue_free()


func _process(delta: float) -> void:
	if _notice_hold > 0.0:
		_notice_hold = maxf(0.0, _notice_hold - delta)
		if _notice_hold <= 0.0 and _overlay == Overlay.TASTING:
			_update_publish_buttons()

	if _backdrop != null and _backdrop.visible:
		_backdrop_alpha.step(delta)
		_backdrop.color.a = _backdrop_alpha.value

	if _active_card != null and is_instance_valid(_active_card) and _active_card.visible:
		_active_card.position = _card_pos.step(delta)
		_active_card.scale = _card_scale.step(delta)
		_active_card.rotation = _card_rot.step(delta)

	for btn: Button in _button_springs.keys():
		if is_instance_valid(btn):
			btn.scale = _button_springs[btn].step(delta)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _overlay != Overlay.NONE:
			close_overlay()
		else:
			get_window().queue_free()

extends Control
class_name DrinkWorkshop

## 内外场共用的像素实体调酒工作台宿主：静息零常驻表单，按需展开异质器物文书（铭牌、铁夹便签、印章品鉴笺、皮革图鉴、粉笔黑板）。
const DESIGN_SIZE := Vector2i(1080, 660)
const GOLD := Color("ffd46b")
const PALE := Color("fff3db")
const MUTED := Color("b8c6de")
const MINT := Color("8be6b8")
const CORAL := Color("ff8578")
const BRASS := Color("d69e56")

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
		var center := (size * 0.5).round()
		WorkbenchArt.draw_pixel_plaque(self, Rect2(Vector2.ZERO, size), Color("14182a"), BRASS, WorkbenchArt.OUTLINE)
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
		elif item_id == &"undo_scoop":
			WorkbenchArt.draw_undo_token(self, true, false)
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
			WorkbenchArt.draw_bar_sink(self, true, true)
		elif item_id == &"recipe_book":
			WorkbenchArt.draw_recipe_book(self, 2)
		elif item_id == &"menu_board":
			WorkbenchArt.draw_menu_board(self, TavernTheme.pixel_font(), 1)
		elif item_id == &"recipe_ticket":
			var did := host_trial.drink_id() if host_trial != null else "moonlit_meow"
			WorkbenchArt.draw_recipe_ticket(self, did, host_trial != null and host_trial.has_explicit_target())
		elif item_id == &"exit_sign":
			WorkbenchArt.draw_exit_sign(self)
		elif item_id == &"calico_cat":
			draw_texture_rect(PixelIcons.tex(PixelIcons.Id.CAT), Rect2(-24.0, -24.0, 48.0, 48.0), false)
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

var _inspect_card: WorkbenchOverlays.DiegeticSurface
var _inspect_badge: ItemBadge
var _inspect_title: Label
var _inspect_tag: Label
var _inspect_desc: Label
var _inspect_live: Label

var _ticket_card: WorkbenchOverlays.DiegeticSurface
var _ticket_title: Label
var _ticket_meta: Label
var _ticket_body_holder: Control
var _ticket_load_btn: Button
var _ticket_free_mode_btn: Button
var _ticket_book_btn: Button

var _tasting_card: WorkbenchOverlays.DiegeticSurface
var _taste_icon_holder: Control
var _taste_title: Label
var _taste_recipe_line: Label
var _taste_compare: Label
var _taste_stamp: WorkbenchOverlays.SommelierStamp
var _taste_diag_box: VBoxContainer
var _taste_tweak_btn: Button
var _taste_recover_btn: Button
var _taste_actual_house_btn: Button
var _taste_garnishes: Array[Button] = []
var _taste_garnish_desc: Label
var _taste_price_val: Label
var _taste_time_val: Label
var _taste_appeal_val: Label
var _nickname: LineEdit
var _taste_gate_label: Label
var _taste_next_drink_btn: Button
var _open_menu_shortcut_btn: Button
var _record_btn: Button
var _publish_btn: Button
var _taste_exit_note: Label

var _book_card: WorkbenchOverlays.DiegeticSurface
var _book_summary: Label
var _book_filter: int = 0
var _book_focus_id: String = "pine_lager"
var _book_tab_btns: Array[Button] = []
var _book_scroll: ScrollContainer
var _book_rows: VBoxContainer
var _book_detail_holder: Control

var _menu_card: WorkbenchOverlays.DiegeticSurface
var _menu_summary: Label
var _menu_cap_bar: WorkbenchOverlays.ChalkCapacityBar
var _menu_smart_btn: Button
var _menu_back_taste_btn: Button
var _menu_ticket_strip: Label
var _menu_species_strip: Label
var _menu_rule_hint: Label
var _menu_active_header: Label
var _menu_active_grid: GridContainer
var _menu_standby_header: Label
var _menu_scroll: ScrollContainer
var _menu_rows: VBoxContainer

var _samples: Dictionary = {}
var _last_score: int = -1
var _now_score: int = -1
var _scored_signature: String = ""
var _selected_drink_id: String = ""
var _notice_hold: float = 0.0
var _backdrop_dismiss_guard: float = 0.0
var _last_preview_metrics: Dictionary = {}
var _button_springs: Dictionary[Button, WorkbenchSpring.Vec2] = {}


static func open(host: Node, ledger: TavernProgress, save: Callable, target: String = "") -> Window:
	var existing := host.get_node_or_null("DrinkWorkshopWindow") as Window
	if existing != null:
		if DisplayServer.get_name() != "headless":
			existing.grab_focus()
		return existing
	var host_win: Window = host.get_window() if (host != null and host.is_inside_tree()) else null
	var window := Window.new()
	window.name = "DrinkWorkshopWindow"
	window.visible = false
	window.title = "猫猫酒馆 · 调酒工作台"
	window.mode = Window.MODE_WINDOWED
	window.borderless = false
	window.transparent = false
	window.transparent_bg = false
	window.unresizable = false
	# Godot 4.7.2 Windows 下 transient 子窗口通过 Win32 owner 自动继承宿主置顶层并位于宿主之上，不可同时设 always_on_top。
	window.always_on_top = false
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
	if host != null and host.get("simulation") is TavernSimulation:
		var host_sim := host.get("simulation") as TavernSimulation
		bench.stage.weather_source = host_sim.current_weather
	bench.size = Vector2(DESIGN_SIZE)
	window.add_child(bench)
	window.close_requested.connect(window.queue_free)
	host.add_child(window)
	if DisplayServer.get_name() != "headless":
		var screen_idx: int = DisplayServer.window_get_current_screen(host_win.get_window_id()) if host_win != null else DisplayServer.window_get_current_screen()
		var area: Rect2i = DisplayServer.screen_get_usable_rect(screen_idx)
		var ratio: float = minf(1.0, minf(float(area.size.x - 48) / float(DESIGN_SIZE.x), float(area.size.y - 72) / float(DESIGN_SIZE.y)))
		var extent := Vector2i(Vector2(DESIGN_SIZE) * ratio)
		window.popup(Rect2i(area.position + (area.size - extent) / 2, extent))
		window.grab_focus()
	else:
		window.size = DESIGN_SIZE
		window.show()
	return window


func _ready() -> void:
	TavernTheme.apply_pixel_theme(self, 12)

	sfx.name = "Sfx"
	sfx.progress = progress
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


func _exit_tree() -> void:
	if progress != null and progress.changed.is_connected(_on_progress_changed):
		progress.changed.disconnect(_on_progress_changed)
	var win := get_window()
	if win != null and win.focus_exited.is_connected(_on_window_focus_exited):
		win.focus_exited.disconnect(_on_window_focus_exited)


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


## 返回品鉴笺当前展示的真实账本预测指标（预计标价、出杯秒数、员工级吸引值、偏爱物种），供界面与验证核对。
func preview_business_metrics() -> Dictionary:
	return _last_preview_metrics.duplicate()


func _choose_and_close(id: String) -> void:
	select_project(id)
	close_overlay()


func select_project(id: String) -> void:
	_notice_hold = 0.0
	trial.choose(id, progress.formulas.get(id, {}) if progress != null else {})
	trial.clear_cup()
	_selected_drink_id = ""
	_scored_signature = ""
	_last_score = -1
	_now_score = -1
	stage.reset_workbench(false)


func open_book() -> void:
	_book_filter = 0
	if trial != null and trial.has_explicit_target():
		_book_focus_id = trial.explicit_target_id()
	elif _book_focus_id.is_empty() or _book_focus_id == TavernCatalog.BASE_DRINK:
		_book_focus_id = "pine_lager"
	_update_book_tab_styles()
	_rebuild_book_rows()
	_present_card(Overlay.BOOK, _book_card, Vector2(142.0, 56.0), stage.item_center(&"recipe_book"))


func open_menu() -> void:
	_rebuild_menu_rows()
	_present_card(Overlay.MENU, _menu_card, Vector2(138.0, 58.0), stage.item_center(&"menu_board"))


func open_ticket() -> void:
	_refresh_ticket_card()
	_present_card(Overlay.TICKET, _ticket_card, Vector2(266.0, 128.0), stage.item_center(&"recipe_ticket"))


func open_tasting() -> void:
	_notice_hold = 0.0
	_evaluate_current_cup()
	_refresh_tasting_card()
	if _taste_stamp != null and _taste_stamp.tested and _taste_stamp.score >= 100:
		_taste_stamp.trigger_master_burst()
	sfx.play(&"stamp", 1.06 if (_taste_stamp != null and _taste_stamp.score >= 100) else 1.0, -17.0)
	_present_card(Overlay.TASTING, _tasting_card, Vector2(48.0, 44.0), stage.item_center(&"coupe_glass"))


func close_overlay() -> void:
	if _overlay == Overlay.NONE:
		return
	_notice_hold = 0.0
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
	stage.clear_badges()
	stage.set_overlay_blocked(false)
	sfx.play(&"hover", 0.82, -19.0)


func _present_card(kind: Overlay, card: Panel, rest_pos: Vector2, launch_from: Vector2) -> void:
	stage.clear_badges()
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
	_card_rot.snap(-0.055 if launch_from.x < 540.0 else 0.055)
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
	_backdrop.color = Color(0.04, 0.05, 0.09, 0.0)
	_backdrop.visible = false
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.gui_input.connect(func(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and _backdrop_dismiss_guard <= 0.0:
			close_overlay()
	)
	add_child(_backdrop)


func _label(parent: Node, box: Rect2, caption: String, pixels: int, color: Color, center: bool = false, wrap: bool = false) -> Label:
	var label := Label.new()
	label.position = box.position.round()
	label.size = box.size.round()
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(box.size.x, 0.0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	var crisp_px := 24 if pixels >= 20 else 12
	label.add_theme_font_size_override("font_size", crisp_px)
	label.add_theme_color_override("font_color", color)
	label.text = caption
	parent.add_child(label)
	label.size = box.size.round()
	return label


func _bind_spring_button(b: Button, action: Callable) -> Button:
	b.pivot_offset = (b.size * 0.5).round()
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
			sp.target = Vector2(1.08, 0.90)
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
	return b


func _paper_button(parent: Node, box: Rect2, id: String, caption: String, action: Callable, primary: bool = false, accent_red: bool = false) -> Button:
	var b := Button.new()
	b.name = id
	b.position = box.position.round()
	b.size = box.size.round()
	b.text = caption
	WorkbenchOverlays.style_paper_button(b, primary, accent_red)
	_bind_spring_button(b, action)
	parent.add_child(b)
	return b


func _dark_button(parent: Node, box: Rect2, id: String, caption: String, action: Callable, primary: bool = false, chalk_mode: bool = false) -> Button:
	var b := Button.new()
	b.name = id
	b.position = box.position.round()
	b.size = box.size.round()
	b.text = caption
	WorkbenchOverlays.style_dark_button(b, primary, chalk_mode)
	_bind_spring_button(b, action)
	parent.add_child(b)
	return b


# --- 1. 黄铜铆钉器物铭牌（长按详情） -------------------------------------------

func _build_inspect_card() -> void:
	_inspect_card = WorkbenchOverlays.DiegeticSurface.new(WorkbenchOverlays.SurfaceKind.PLAQUE, Vector2(444.0, 274.0))
	_inspect_card.name = "InspectCard"
	_inspect_card.visible = false
	add_child(_inspect_card)

	_inspect_badge = ItemBadge.new()
	_inspect_badge.host_trial = trial
	_inspect_badge.position = Vector2(22.0, 22.0)
	_inspect_badge.size = Vector2(84.0, 84.0)
	_inspect_badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_inspect_card.add_child(_inspect_badge)

	_inspect_title = _label(_inspect_card, Rect2(118.0, 22.0, 272.0, 32.0), "", 24, GOLD)
	_inspect_tag = _label(_inspect_card, Rect2(118.0, 62.0, 278.0, 22.0), "", 12, MINT)
	_dark_button(_inspect_card, Rect2(392.0, 20.0, 30.0, 28.0), "CloseInspect", "×", close_overlay)
	_inspect_desc = _label(_inspect_card, Rect2(24.0, 114.0, 396.0, 48.0), "", 12, PALE, false, true)

	var live_box := Panel.new()
	live_box.position = Vector2(22.0, 168.0)
	live_box.size = Vector2(400.0, 84.0)
	live_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_box.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(Color("131726"), BRASS, 1))
	_inspect_card.add_child(live_box)
	_inspect_live = _label(live_box, Rect2(12.0, 8.0, 376.0, 68.0), "", 12, MUTED, false, true)


# --- 2. 吧台铁夹羊皮便签（顺时序四步剂量图谱 / 5×2 自由探索速查格） -----------

func _build_ticket_card() -> void:
	_ticket_card = WorkbenchOverlays.DiegeticSurface.new(WorkbenchOverlays.SurfaceKind.CLIPBOARD, Vector2(548.0, 384.0))
	_ticket_card.name = "TicketCard"
	_ticket_card.visible = false
	add_child(_ticket_card)

	_ticket_title = _label(_ticket_card, Rect2(30.0, 34.0, 456.0, 30.0), "", 24, WorkbenchOverlays.INK_DARK)
	_paper_button(_ticket_card, Rect2(492.0, 34.0, 30.0, 28.0), "CloseTicket", "×", close_overlay, false, true)
	_ticket_meta = _label(_ticket_card, Rect2(30.0, 66.0, 488.0, 20.0), "", 12, WorkbenchOverlays.INK_GREEN)

	_ticket_body_holder = Control.new()
	_ticket_body_holder.position = Vector2(26.0, 90.0)
	_ticket_body_holder.size = Vector2(496.0, 224.0)
	_ticket_body_holder.mouse_filter = Control.MOUSE_FILTER_PASS
	_ticket_card.add_child(_ticket_body_holder)

	_ticket_load_btn = _paper_button(_ticket_card, Rect2(26.0, 324.0, 164.0, 32.0), "RecoverBest", "按最佳记录备料", _recover_best_formula, true)
	_ticket_free_mode_btn = _paper_button(_ticket_card, Rect2(198.0, 324.0, 156.0, 32.0), "FreeModeTicket", "切回自由试调", _choose_and_close.bind(""))
	_ticket_book_btn = _paper_button(_ticket_card, Rect2(362.0, 324.0, 160.0, 32.0), "SwitchBook", "翻阅研发图鉴", open_book)


# --- 3. 首席试饮官印章品鉴笺（打孔品鉴单 + 猫爪印章 + 胡桃木账本票根） ----------

func _build_tasting_card() -> void:
	_tasting_card = WorkbenchOverlays.DiegeticSurface.new(WorkbenchOverlays.SurfaceKind.DOCKET, Vector2(496.0, 572.0))
	_tasting_card.docket_split_y = 338.0
	_tasting_card.name = "TastingCard"
	_tasting_card.visible = false
	add_child(_tasting_card)

	_taste_icon_holder = Control.new()
	_taste_icon_holder.position = Vector2(20.0, 18.0)
	_taste_icon_holder.size = Vector2(36.0, 36.0)
	_tasting_card.add_child(_taste_icon_holder)

	_taste_title = _label(_tasting_card, Rect2(60.0, 16.0, 266.0, 30.0), "", 24, WorkbenchOverlays.INK_DARK)
	_taste_compare = _label(_tasting_card, Rect2(60.0, 46.0, 266.0, 18.0), "", 12, WorkbenchOverlays.INK_GREEN)
	_taste_stamp = WorkbenchOverlays.SommelierStamp.new()
	_taste_stamp.position = Vector2(334.0, 16.0)
	_taste_stamp.rotation = -0.045
	_tasting_card.add_child(_taste_stamp)
	_paper_button(_tasting_card, Rect2(452.0, 16.0, 28.0, 26.0), "CloseTasting", "×", close_overlay, false, true)

	_taste_recipe_line = _label(_tasting_card, Rect2(22.0, 74.0, 310.0, 20.0), "", 12, WorkbenchOverlays.INK_MID)

	# 可执行分项调整建议列表（羊皮纸浅色内框）
	var diag_panel := Panel.new()
	diag_panel.position = Vector2(20.0, 98.0)
	diag_panel.size = Vector2(456.0, 82.0)
	diag_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	diag_panel.add_theme_stylebox_override("panel", WorkbenchOverlays.paper_slot_style(Color("f7e7cb"), Color("c6a97e")))
	_tasting_card.add_child(diag_panel)

	_taste_diag_box = VBoxContainer.new()
	_taste_diag_box.position = Vector2(10.0, 6.0)
	_taste_diag_box.size = Vector2(436.0, 70.0)
	_taste_diag_box.add_theme_constant_override("separation", 3)
	diag_panel.add_child(_taste_diag_box)

	# 一键微调与补救条
	_taste_tweak_btn = _paper_button(_tasting_card, Rect2(20.0, 184.0, 144.0, 26.0), "KeepAndTweak", "留底继续微调", _keep_and_tweak_cup, true)
	_taste_recover_btn = _paper_button(_tasting_card, Rect2(170.0, 184.0, 144.0, 26.0), "TasteRecoverBest", "按最佳记录备料", _recover_best_formula)
	_taste_actual_house_btn = _paper_button(_tasting_card, Rect2(320.0, 184.0, 156.0, 26.0), "SwitchToActualHouse", "改按实际成酒品鉴", _switch_to_actual_house)

	# 三款木质杯饰切换键 + 真实客群账本收益预览
	var g_icons: Array[PixelIcons.Id] = [PixelIcons.Id.GARNISH_ORANGE, PixelIcons.Id.GARNISH_MINT, PixelIcons.Id.GARNISH_CHERRY]
	for i: int in 3:
		var gb := _paper_button(_tasting_card, Rect2(20.0 + float(i) * 154.0, 216.0, 148.0, 30.0), "Garnish%d" % i, "  " + DrinkTrial.GARNISHES[i], _select_garnish.bind(i))
		gb.icon = PixelIcons.tex(g_icons[i])
		_taste_garnishes.append(gb)

	_taste_garnish_desc = _label(_tasting_card, Rect2(22.0, 248.0, 452.0, 20.0), "", 12, WorkbenchOverlays.INK_MID)

	var preview_strip := Panel.new()
	preview_strip.position = Vector2(20.0, 270.0)
	preview_strip.size = Vector2(456.0, 58.0)
	preview_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_strip.add_theme_stylebox_override("panel", WorkbenchOverlays.paper_slot_style(Color("efe0c2"), Color("b39268")))
	_tasting_card.add_child(preview_strip)

	var coin_ic := PixelIcons.rect(PixelIcons.Id.COIN, 16)
	coin_ic.position = Vector2(10.0, 8.0)
	preview_strip.add_child(coin_ic)
	_taste_price_val = _label(preview_strip, Rect2(30.0, 6.0, 266.0, 20.0), "", 12, WorkbenchOverlays.INK_DARK)

	var clock_ic := PixelIcons.rect(PixelIcons.Id.CLOCK, 16)
	clock_ic.position = Vector2(300.0, 8.0)
	preview_strip.add_child(clock_ic)
	_taste_time_val = _label(preview_strip, Rect2(320.0, 6.0, 130.0, 20.0), "", 12, WorkbenchOverlays.INK_DARK)

	var heart_ic := PixelIcons.rect(PixelIcons.Id.HEART, 16)
	heart_ic.position = Vector2(10.0, 32.0)
	preview_strip.add_child(heart_ic)
	_taste_appeal_val = _label(preview_strip, Rect2(30.0, 30.0, 418.0, 20.0), "", 12, WorkbenchOverlays.INK_GREEN)

	# 下半深胡桃木定稿账本票根：命名、门槛/扣费说明、收录/上架、退出后果
	_label(_tasting_card, Rect2(24.0, 348.0, 74.0, 30.0), "自定酒名", 12, PALE)
	_nickname = LineEdit.new()
	_nickname.name = "DrinkName"
	_nickname.max_length = 8
	_nickname.position = Vector2(98.0, 348.0)
	_nickname.size = Vector2(376.0, 30.0)
	_nickname.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_nickname.add_theme_font_size_override("font_size", 12)
	_nickname.add_theme_stylebox_override("normal", TavernTheme.pixel_frame(Color("141728"), BRASS, 1))
	_nickname.add_theme_stylebox_override("focus", TavernTheme.pixel_frame(Color("141728"), GOLD, 1))
	_nickname.add_theme_color_override("font_color", PALE)
	_nickname.add_theme_color_override("font_placeholder_color", Color("7d8aa8"))
	_tasting_card.add_child(_nickname)

	var gate_box := Panel.new()
	gate_box.position = Vector2(22.0, 384.0)
	gate_box.size = Vector2(452.0, 82.0)
	gate_box.mouse_filter = Control.MOUSE_FILTER_PASS
	gate_box.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(Color("15192b"), Color("536185"), 1))
	_tasting_card.add_child(gate_box)

	_taste_gate_label = _label(gate_box, Rect2(10.0, 6.0, 432.0, 44.0), "", 12, MINT, false, true)
	_taste_gate_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_taste_next_drink_btn = _dark_button(gate_box, Rect2(10.0, 52.0, 216.0, 24.0), "TasteNextDrink", "下一杯 →", _jump_next_drink_from_tasting, true)
	_taste_next_drink_btn.visible = false
	_open_menu_shortcut_btn = _dark_button(gate_box, Rect2(292.0, 52.0, 150.0, 24.0), "OpenMenuFromTaste", "先去酒单腾空位", open_menu, false)
	_open_menu_shortcut_btn.visible = false

	_dark_button(_tasting_card, Rect2(22.0, 474.0, 112.0, 36.0), "Remake", "清空重调", _remake_cup)
	_record_btn = _dark_button(_tasting_card, Rect2(142.0, 474.0, 136.0, 36.0), "Record", "只存配方", _publish.bind(false))
	_publish_btn = _dark_button(_tasting_card, Rect2(286.0, 474.0, 188.0, 36.0), "Publish", "定稿并上架", _publish.bind(true), true)

	_taste_exit_note = _label(
		_tasting_card,
		Rect2(24.0, 518.0, 448.0, 36.0),
		"未点定稿前重调、关闭或按 Esc 返回，均不扣金币与材料，原酒单照常营业。",
		12,
		MUTED,
		false,
		true
	)


# --- 4. 烫金皮革研发图鉴双页对开手账（左紧凑目录 + 右单品插画手记） ----------

func _build_book_card() -> void:
	_book_card = WorkbenchOverlays.DiegeticSurface.new(WorkbenchOverlays.SurfaceKind.COMPENDIUM, Vector2(796.0, 548.0))
	_book_card.name = "RecipeBookCard"
	_book_card.visible = false
	add_child(_book_card)

	# 左页：紧凑书目索引（清晰交代 20 款可调配方 + 1 款开张自带营地麦酒 = 21 款总图鉴）
	var book_ic := PixelIcons.rect(PixelIcons.Id.BOOK, 18)
	book_ic.position = Vector2(26.0, 22.0)
	_book_card.add_child(book_ic)
	_label(_book_card, Rect2(50.0, 18.0, 180.0, 28.0), "研发图鉴手账", 24, WorkbenchOverlays.INK_DARK)
	_book_summary = _label(_book_card, Rect2(26.0, 46.0, 358.0, 18.0), "", 12, WorkbenchOverlays.INK_GREEN)

	var tab_titles: Array[String] = ["全部 0/20", "免料 0/10", "特调 0/10"]
	var tab_xs: Array[float] = [26.0, 114.0, 206.0]
	var tab_ws: Array[float] = [84.0, 88.0, 88.0]
	for i: int in 3:
		var tb := _paper_button(_book_card, Rect2(tab_xs[i], 72.0, tab_ws[i], 26.0), "BookTab_%d" % i, tab_titles[i], _set_book_filter.bind(i), i == 0)
		_book_tab_btns.append(tb)

	_paper_button(_book_card, Rect2(296.0, 72.0, 88.0, 26.0), "Free", "自由试调", _choose_and_close.bind(""), true)

	_book_scroll = ScrollContainer.new()
	_book_scroll.name = "BookScroll"
	_book_scroll.position = Vector2(26.0, 104.0)
	_book_scroll.size = Vector2(358.0, 390.0)
	_book_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	TavernTheme.style_scroll(_book_scroll)
	_book_card.add_child(_book_scroll)
	_book_rows = VBoxContainer.new()
	_book_rows.add_theme_constant_override("separation", 4)
	_book_scroll.add_child(_book_rows)

	var base_ale_note := _label(
		_book_card,
		Rect2(26.0, 498.0, 358.0, 22.0),
		"开张自带：营地麦酒（8金·7.0秒·无需调配，在今日酒单上下架）",
		12,
		WorkbenchOverlays.INK_MID
	)
	base_ale_note.clip_text = true

	# 右页：当前聚焦配方单品插画手记页
	_paper_button(_book_card, Rect2(740.0, 20.0, 28.0, 26.0), "CloseBook", "×", close_overlay, false, true)
	_book_detail_holder = Control.new()
	_book_detail_holder.name = "BookDetailPage"
	_book_detail_holder.position = Vector2(414.0, 20.0)
	_book_detail_holder.size = Vector2(356.0, 504.0)
	_book_detail_holder.mouse_filter = Control.MOUSE_FILTER_PASS
	_book_card.add_child(_book_detail_holder)


func _set_book_filter(idx: int) -> void:
	_book_filter = clampi(idx, 0, 2)
	sfx.play(&"page", 1.05)
	_update_book_tab_styles()
	_rebuild_book_rows()


func _set_book_focus(id: String) -> void:
	if id.is_empty() or _book_focus_id == id or not TavernCatalog.DRINKS.has(id):
		return
	_book_focus_id = id
	_refresh_book_detail_page()


func _update_book_tab_styles() -> void:
	for i: int in _book_tab_btns.size():
		WorkbenchOverlays.style_paper_button(_book_tab_btns[i], i == _book_filter)


# --- 5. 胡桃木框粉笔今日酒单（顶栏客群覆盖 + 左 2×5 营业席位 + 右候补酒窖） ----

func _build_menu_card() -> void:
	_menu_card = WorkbenchOverlays.DiegeticSurface.new(WorkbenchOverlays.SurfaceKind.CHALKBOARD, Vector2(804.0, 544.0))
	_menu_card.name = "MenuBoardCard"
	_menu_card.visible = false
	add_child(_menu_card)

	var menu_ic := PixelIcons.rect(PixelIcons.Id.MENU, 20)
	menu_ic.position = Vector2(26.0, 24.0)
	_menu_card.add_child(menu_ic)
	_label(_menu_card, Rect2(52.0, 19.0, 172.0, 28.0), "今日营业酒单", 24, WorkbenchOverlays.CHALK_YELLOW)

	_menu_cap_bar = WorkbenchOverlays.ChalkCapacityBar.new()
	_menu_cap_bar.position = Vector2(226.0, 24.0)
	_menu_card.add_child(_menu_cap_bar)

	_menu_summary = _label(_menu_card, Rect2(394.0, 22.0, 98.0, 24.0), "", 12, WorkbenchOverlays.CHALK_MINT)
	_menu_smart_btn = _dark_button(_menu_card, Rect2(498.0, 20.0, 98.0, 26.0), "WorkshopSmartMenu", "智能配单", _apply_smart_menu_in_workshop, false)
	_menu_back_taste_btn = _dark_button(_menu_card, Rect2(604.0, 20.0, 134.0, 26.0), "BackToTasting", "← 回品鉴笺", open_tasting, true)
	_menu_back_taste_btn.visible = false
	_dark_button(_menu_card, Rect2(746.0, 20.0, 30.0, 26.0), "CloseMenu", "×", close_overlay, false, true)

	# 顶部实时客群期望均单与六类动物偏好覆盖条
	var cov_strip := Panel.new()
	cov_strip.position = Vector2(24.0, 56.0)
	cov_strip.size = Vector2(756.0, 26.0)
	cov_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cov_strip.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(Color("15211d"), Color("456157"), 1))
	_menu_card.add_child(cov_strip)

	_menu_ticket_strip = _label(cov_strip, Rect2(10.0, 3.0, 356.0, 20.0), "", 12, WorkbenchOverlays.CHALK_WHITE)
	_menu_species_strip = _label(cov_strip, Rect2(372.0, 3.0, 376.0, 20.0), "", 12, WorkbenchOverlays.CHALK_MINT)
	_menu_species_strip.clip_text = true

	_menu_rule_hint = _label(_menu_card, Rect2(26.0, 86.0, 752.0, 22.0), "", 12, WorkbenchOverlays.CHALK_DIM)

	# 左区：10 席营业槽位板（2列 × 5席，一屏全览无需滚动）
	_menu_active_header = _label(_menu_card, Rect2(24.0, 112.0, 504.0, 20.0), "", 12, WorkbenchOverlays.CHALK_YELLOW)
	_menu_active_grid = GridContainer.new()
	_menu_active_grid.name = "MenuActiveGrid"
	_menu_active_grid.columns = 2
	_menu_active_grid.position = Vector2(24.0, 134.0)
	_menu_active_grid.size = Vector2(506.0, 376.0)
	_menu_active_grid.add_theme_constant_override("h_separation", 6)
	_menu_active_grid.add_theme_constant_override("v_separation", 6)
	_menu_card.add_child(_menu_active_grid)

	# 右区：已收录未上架候补酒窖架
	_menu_standby_header = _label(_menu_card, Rect2(546.0, 112.0, 232.0, 20.0), "", 12, WorkbenchOverlays.CHALK_MINT)
	_menu_scroll = ScrollContainer.new()
	_menu_scroll.name = "MenuScroll"
	_menu_scroll.position = Vector2(546.0, 134.0)
	_menu_scroll.size = Vector2(234.0, 376.0)
	_menu_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	TavernTheme.style_scroll(_menu_scroll)
	_menu_card.add_child(_menu_scroll)
	_menu_rows = VBoxContainer.new()
	_menu_rows.add_theme_constant_override("separation", 6)
	_menu_scroll.add_child(_menu_rows)


# --- 长按详情铭牌填充（全部数值从实时规则读取） ------------------------------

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
			"清冽杜松子与草本香气，适合清爽酸酒或清透搅拌。",
			"莓果与紫罗兰花蜜浸润的甜利口酒，色泽柔美、入口顺滑。",
			"橡木桶陈酿的暖琥珀麦芽威士忌，尾韵醇厚温暖。",
			"纯净凛冽的雪水伏特加，能干净托起果酸与气泡。",
			"热带甘蔗蒸馏的白朗姆，充满海风与阳光果香。",
		]
		var stir_id := DrinkTrial.HOUSE[idx * 2]
		var shake_id := DrinkTrial.HOUSE[idx * 2 + 1]
		var unit_ml := DrinkTrial.PORTIONS[0]
		var cap_ml := DrinkTrial.MAX_DOSES[0] * unit_ml
		return {
			"title": DrinkTrial.SPIRITS[idx],
			"tag": "打底基酒 · 每份 %d ml（单壶上限 %d ml）" % [unit_ml, cap_ml],
			"desc": notes[idx],
			"live": "对应免料配方：搅拌「%s」 · 摇和「%s」\n每次拖入调酒壶松手倒入 1 份（%d ml），也可单击瓶身先量入量酒器。" % [
				TavernCatalog.drink_name(stir_id), TavernCatalog.drink_name(shake_id), unit_ml
			],
		}
	match id:
		&"lemon_juice":
			var l_unit := DrinkTrial.PORTIONS[1]
			var l_cap := DrinkTrial.MAX_DOSES[1] * l_unit
			return {
				"title": "鲜榨柠檬汁",
				"tag": "酸度辅料 · 每份 %d ml（上限 %d ml）" % [l_unit, l_cap],
				"desc": "新鲜压榨的黄柠檬原汁，为酒液提供明亮清爽的酸度。",
				"live": "壶内当前柠檬汁：%d ml\n每次拖入调酒壶松手倒入 1 份，也可单击先量入量酒器；多倒可点「退1份」。" % (trial.doses[1] * l_unit),
			}
		&"simple_syrup":
			var s_unit := DrinkTrial.PORTIONS[2]
			var s_cap := DrinkTrial.MAX_DOSES[2] * s_unit
			return {
				"title": "琥珀糖浆",
				"tag": "甜度辅料 · 每份 %d ml（上限 %d ml）" % [s_unit, s_cap],
				"desc": "慢火熬煮的蔗糖浆，柔化烈酒辛辣并与柠檬酸度平衡。",
				"live": "壶内当前糖浆：%d ml\n每次拖入调酒壶松手倒入 1 份，也可单击先量入量酒器；多倒可点「退1份」。" % (trial.doses[2] * s_unit),
			}
		&"ice_bucket":
			return {
				"title": "老冰冰桶",
				"tag": "控温稀释 · 每次投入 1 块（上限 %d 块）" % DrinkTrial.MAX_DOSES[3],
				"desc": "高密度透明老冰，影响搅拌与摇和时的最佳停手区间。",
				"live": "壶内当前老冰：%d 块\n单击冰桶或从冰桶拖至开口调酒壶即可投入 1 块，多投可点「退1份」。" % trial.doses[3],
			}
		&"specialty_dish":
			var pid := trial.project if not trial.project.is_empty() else "pine_lager"
			return {
				"title": stage.item_title(&"specialty_dish"),
				"tag": "特调风味秘料 · Lv.%d 开放定稿" % int(TavernCatalog.drink(pid)["level"]),
				"desc": str(TavernCatalog.drink(pid)["note"]),
				"live": "材料库存：%s\n试调练习免费；仅首次满 %d 分定稿时扣除一次材料。" % [_cost_text(pid), DrinkTrial.MIN_QUALITY],
			}
		&"undo_scoop":
			return {
				"title": "退料小勺",
				"tag": "单步纠错器具（快捷键 Ctrl+Z / 右键开壶）",
				"desc": "还没开始混合前如果不小心多倒了一份酒液或冰块，点一下就能退回最近一份。",
				"live": "当前状态：%s" % ("可撤回上一份投料" if stage.can_undo() else "空壶或已混合（整壶重来请点冲洗水槽）"),
			}
		&"jigger":
			return {
				"title": "双头量酒器",
				"tag": "单份精准量酒器",
				"desc": "每次固定只承接 1 份液体，转倒入壶绝不会手滑倒过头。",
				"live": stage.jigger_summary(),
			}
		&"shaker":
			return {
				"title": "雪克调酒壶",
				"tag": "核心混合容器 · 带观液刻度窗与份数格",
				"desc": "左侧四排色格带酒/柠/糖/冰图标与目标份数金框；右侧温度计指示最佳停手区间。",
				"live": trial.contents_summary(stage.is_sealed(), trial.strength >= 0),
			}
		&"shaker_lid":
			return {
				"title": "摇杯盖",
				"tag": "摇和工序器具（微泡 · 深摇乳化）",
				"desc": "单击或拖上摇杯盖封口后，按住摇壶往复晃动（或单击摇壶开启摇晃并在金星★点停手）执行「摇和」。",
				"live": "当前状态：%s\n扣盖后点击顶盖、向外拖顶盖或右键可重新开壶。" % ("已扣紧在调酒壶上" if stage.is_sealed() else "放在调酒垫上"),
			}
		&"bar_spoon":
			return {
				"title": "猫爪长柄吧勺",
				"tag": "搅拌工序器具（清透 · 柔和降温）",
				"desc": "不盖摇杯盖时，拖入壶口左右旋搅（或单击吧勺开启旋搅）即可执行「搅拌」工序，酒体清亮无沫。",
				"live": "用法：观察壶右进度计，升至金色星标区间时松手或点击停手即可。",
			}
		&"coupe_glass":
			var status := "杯中已盛放「%s」，点击查看品鉴笺。" % (
				progress.drink_name(trial.drink_id()) if progress != null else TavernCatalog.drink_name(trial.drink_id())
			) if stage.cup_poured else "当前空杯 · 酒液混合好后把调酒壶拖来（或直接点此杯）滤冰出酒。"
			return {
				"title": "月牙高脚品鉴杯",
				"tag": "滤冰出杯与品鉴容器",
				"desc": "盛放混合完成的成品鸡尾酒，可在杯沿挂载三种不同经营定位的杯饰。",
				"live": status,
			}
		&"garnish_0", &"garnish_1", &"garnish_2":
			var g_idx := int(str(id).trim_prefix("garnish_"))
			var names: Array[String] = ["鲜切橙片", "鲜摘薄荷束", "酒渍樱桃签"]
			var descs: Array[String] = [
				"金黄鲜橙圆片，百搭稳妥的经典点缀。",
				"清香醒神的翠绿薄荷叶束，更容易吸引路人进店。",
				"利落讨喜的酒渍红樱桃竹签，出杯快且卖相精巧。",
			]
			return {
				"title": names[g_idx],
				"tag": "杯饰点缀 · " + DrinkTrial.describe_garnish_short(g_idx),
				"desc": descs[g_idx],
				"live": "%s\n用法：点击或拖到品鉴杯沿更换；已收录酒款同分换杯饰免费更新。" % DrinkTrial.describe_garnish_detail(g_idx),
			}
		&"service_bell":
			return {
				"title": "出品品鉴铃",
				"tag": "呼叫试饮官打分与定稿",
				"desc": "酒液混合完成后轻按铜铃，自动滤酒入杯并展开试饮官印章品鉴笺。",
				"live": "若空壶或未混合时误按，铜铃会指出当前还缺哪一步。",
			}
		&"bar_sink":
			return {
				"title": "倒酒重调水槽",
				"tag": "整壶冲洗归零",
				"desc": "随时清空调酒壶、量酒器与品鉴杯中的未定稿试验，不会扣除任何材料。",
				"live": "用法：把调酒壶或量酒器拖进水槽，或直接轻点水槽冲洗。",
			}
		&"recipe_ticket":
			var did := trial.drink_id()
			return {
				"title": stage.item_title(&"recipe_ticket"),
				"tag": "吧台铁夹便签",
				"desc": "按基酒打底、柠檬糖浆、投入老冰、混合停手的真实顺序提示目标线索；自由试调下可速查 10 款免料配方。",
				"live": "当前对应：%s（轻点展开便签纸）" % TavernCatalog.drink_name(did),
			}
		&"recipe_book":
			var total_n := progress.recipes.size() if progress != null else 1
			var mix_n := maxi(0, total_n - (1 if (progress == null or progress.is_unlocked(TavernCatalog.BASE_DRINK)) else 0))
			return {
				"title": "研发图鉴手账",
				"tag": "调酒已录 %d/20 款（总图鉴 %d/%d 款）" % [mix_n, total_n, TavernCatalog.DRINK_ORDER.size()],
				"desc": "双页对开配方手账：左页速查 10 款免料配方与 10 款材料特调，右页查阅单品配比线索与客群基础吸引。",
				"live": "另含开张自带免调配「营地麦酒」1 款；未解锁配方也可提前免费练习。",
			}
		&"menu_board":
			var on_menu := progress.menu.size() if progress != null else 1
			return {
				"title": "今日菜单立牌",
				"tag": "在售 %d / %d 款" % [on_menu, TavernCatalog.MENU_LIMIT],
				"desc": "管理外场与大厅猫咪自动售卖的酒单组合，至少保留 1 款在售。",
				"live": "上下架立即同步营业；满 %d 款时可在此下架旧酒腾出位置。" % TavernCatalog.MENU_LIMIT,
			}
		&"calico_cat":
			var coins := progress.coins if progress != null else 0
			var sold := progress.served_total if progress != null else 0
			var lv := progress.level() if progress != null else 1
			var rep := progress.reputation_rank() if progress != null else 0
			var lv_tag := ("Lv.5★%d" % rep) if rep > 0 else ("Lv.%d" % lv)
			var seals := progress.mastered_recipe_count() if progress != null else 0
			var seal_tag := (" · 宗师%d印" % seals) if seals > 0 else ""
			return {
				"title": "试饮官三花",
				"tag": "酒馆 %s · 金币 %d · 已售 %d 杯%s" % [lv_tag, coins, sold, seal_tag],
				"desc": "趴在窗台助威的首席试饮官。轻点它可听取当前工序贴士，调酒期间酒馆后台仍在照常接客收银。",
				"live": stage.calico_coach_tip(),
			}
	return {
		"title": "返回酒馆木牌",
		"tag": "离开工作台（快捷键 Esc）",
		"desc": "返回原酒馆视角；尚未点击定稿的杯中试验不会扣除金币或材料。",
		"live": "无展开文书与手势时按 Esc 也可直接返回。",
	}


# --- 便签纸刷新（顺时序四步台面剂量图谱 vs 5×2 店创自由探索格） -------------

func _refresh_ticket_card() -> void:
	for child: Node in _ticket_body_holder.get_children():
		_ticket_body_holder.remove_child(child)
		child.queue_free()

	if trial.has_explicit_target():
		var id := trial.explicit_target_id()
		var drink := TavernCatalog.drink(id)
		var ideal := DrinkTrial.TARGETS[id] as Array
		var is_house := id in DrinkTrial.HOUSE
		_ticket_title.text = "%s：%s" % ["目标配方" if is_house else "特调配方", str(drink["name"])]
		var target_caption := _target_customer_summary(id)
		_ticket_meta.text = "%s · 基础标价 %d 金 · %s" % [
			"免材料配方" if is_house else ("Lv.%d · %s" % [int(drink["level"]), _cost_text(id)]),
			int(drink["price"]),
			target_caption,
		]

		# 严格按真实调制时序排列四张配方卡：1.基酒打底 -> 2.柠檬与糖浆 -> 3.投入老冰 -> 4.混合与停手
		var steps := DrinkTrial.describe_target_steps(id)
		var icons: Array[PixelIcons.Id] = [
			PixelIcons.Id.SPIRIT,
			PixelIcons.Id.LEMON,
			PixelIcons.Id.ICE,
			PixelIcons.Id.SPOON if int(ideal[5]) == 0 else PixelIcons.Id.SHAKER,
		]
		for c_i: int in 4:
			var step_info: Dictionary = steps[c_i]
			var tile := Panel.new()
			tile.position = Vector2(float(c_i) * 126.0, 0.0)
			tile.size = Vector2(118.0, 98.0)
			tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tile.add_theme_stylebox_override("panel", WorkbenchOverlays.paper_slot_style())
			_ticket_body_holder.add_child(tile)
			var ic := PixelIcons.rect(icons[c_i], 16)
			ic.position = Vector2(7.0, 6.0)
			tile.add_child(ic)
			_label(tile, Rect2(26.0, 4.0, 88.0, 18.0), str(step_info["step"]), 12, WorkbenchOverlays.INK_MID)
			var m_lbl := _label(tile, Rect2(8.0, 27.0, 102.0, 20.0), str(step_info["main"]), 12, WorkbenchOverlays.INK_DARK)
			m_lbl.clip_text = true
			var d_lbl := _label(tile, Rect2(8.0, 51.0, 102.0, 18.0), str(step_info["dose"]), 12, WorkbenchOverlays.INK_GREEN)
			d_lbl.clip_text = true
			var h_lbl := _label(tile, Rect2(8.0, 72.0, 102.0, 18.0), str(step_info["hint"]), 12, WorkbenchOverlays.INK_MID)
			h_lbl.clip_text = true

		var ticket_flavor := WorkbenchOverlays.PixelFlavorStrip.new(DrinkTrial.flavor_profile(id), 496.0)
		ticket_flavor.name = "TicketFlavorStrip"
		ticket_flavor.position = Vector2(0.0, 102.0)
		_ticket_body_holder.add_child(ticket_flavor)

		var note_panel := Panel.new()
		note_panel.position = Vector2(0.0, 125.0)
		note_panel.size = Vector2(496.0, 96.0)
		note_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		note_panel.add_theme_stylebox_override("panel", WorkbenchOverlays.paper_slot_style(Color("efe0c2"), Color("c4a67a")))
		_ticket_body_holder.add_child(note_panel)

		var best := _best_record_for(id)
		var note_lines := "风味：%s\n顺序：按 1→3 投齐酒料与冰 → 按 4 %s至金星停手 → 入杯品鉴" % [
			str(drink["note"]),
			"开口搅拌" if int(ideal[5]) == 0 else "扣盖摇和",
		]
		if not best.is_empty():
			var amounts: Array = best["doses"]
			var t_stars := progress.infusion_stars(id) if progress != null else 0
			var t_sales := int(progress.drink_sales.get(id, 0)) if progress != null else 0
			var rec_tail := ("（★%d·售%d）" % [t_stars, t_sales]) if t_stars > 0 else (("（售%d杯）" % t_sales) if t_sales > 0 else "")
			note_lines += "\n最佳 %d 分%s：基酒%dml(%d份) · 柠%dml(%d份) · 糖%dml(%d份) · 冰%d块" % [
				int(best["quality"]),
				rec_tail,
				int(amounts[0]) * DrinkTrial.PORTIONS[0], int(amounts[0]),
				int(amounts[1]) * DrinkTrial.PORTIONS[1], int(amounts[1]),
				int(amounts[2]) * DrinkTrial.PORTIONS[2], int(amounts[2]),
				int(amounts[3]),
			]
		else:
			note_lines += "\n尚无定稿记录：可反复免费试调，未点定稿不会扣除任何材料。"
		_label(note_panel, Rect2(12.0, 4.0, 472.0, 88.0), note_lines, 12, WorkbenchOverlays.INK_DARK, false, true)

		_ticket_load_btn.visible = true
		_ticket_load_btn.disabled = best.is_empty()
		_ticket_free_mode_btn.visible = true
	else:
		_ticket_title.text = "自由试调便签"
		_ticket_meta.text = "任选基酒 + 搅拌或扣盖摇和 = 10 款免料配方（点格子即可设为目标）"
		var spirit_headers: Array[String] = ["月光金酒", "暮色甜酒", "落日威士忌", "破晓伏特加", "黎明朗姆"]
		for sp: int in 5:
			var col_x := float(sp) * 100.0
			_label(_ticket_body_holder, Rect2(col_x, 0.0, 96.0, 18.0), spirit_headers[sp], 12, WorkbenchOverlays.INK_DARK, true)
			for m_i: int in 2:
				var hid := DrinkTrial.HOUSE[sp * 2 + m_i]
				var known := progress != null and progress.is_unlocked(hid)
				var rating_val := progress.rating(hid) if (known and progress != null) else int(_samples.get(hid, {}).get("quality", 0))
				var h_stars := progress.infusion_stars(hid) if progress != null else 0
				var h_star_tag := ("★%d" % h_stars) if h_stars > 0 else ""
				var m_tag := "搅" if m_i == 0 else "摇"
				var d_short := (progress.drink_name(hid) if progress != null else TavernCatalog.drink_name(hid)).left(4)
				var cap := "%s·%s\n%s" % [m_tag, d_short, ("%d分%s" % [rating_val, h_star_tag]) if rating_val > 0 else ("已收录" + h_star_tag if known else "设为目标")]
				var cell_btn := _paper_button(
					_ticket_body_holder,
					Rect2(col_x, 22.0 + float(m_i) * 68.0, 96.0, 62.0),
					"PinHouse_" + hid,
					cap,
					_choose_and_close.bind(hid),
					known
				)
				cell_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER

		_label(
			_ticket_body_holder,
			Rect2(2.0, 160.0, 492.0, 56.0),
			"顺序：1.加基酒与柠糖入壶 → 2.加老冰入壶 → 3.搅拌或扣盖摇至金星停手\n4.滤入高脚杯自动品鉴（可换杯饰，免料配方全程不消耗材料）",
			12,
			WorkbenchOverlays.INK_MID,
			false,
			true
		)
		_ticket_load_btn.visible = false
		_ticket_free_mode_btn.visible = false


func _best_record_for(id: String) -> Dictionary:
	var saved: Dictionary = progress.formulas.get(id, {}) if progress != null else {}
	var local: Dictionary = _samples.get(id, {})
	if saved.is_empty():
		return local
	if local.is_empty():
		return saved
	return local if int(local.get("quality", 0)) >= int(saved.get("quality", 0)) else saved


func _recover_best_formula() -> void:
	var id := trial.drink_id()
	var best := _best_record_for(id)
	if best.is_empty():
		return
	var ideal := DrinkTrial.TARGETS.get(id, [0, 3, 1, 1, 2, 0]) as Array
	close_overlay()
	stage.load_formula_to_workbench(best["doses"], int(ideal[0]), int(ideal[5]), int(best.get("garnish", 0)), false, "已按最佳记录备好配料 · 可直接微调或混合")


func _load_best_from_book(id: String) -> void:
	var best := _best_record_for(id)
	if best.is_empty():
		return
	select_project(id)
	var ideal := DrinkTrial.TARGETS.get(id, [0, 3, 1, 1, 2, 0]) as Array
	close_overlay()
	stage.load_formula_to_workbench(best["doses"], int(ideal[0]), int(ideal[5]), int(best.get("garnish", 0)), false, "已按最佳记录备好配料 · 可直接微调或混合")


func _keep_and_tweak_cup() -> void:
	var ideal := trial.target()
	var use_sp := int(ideal[0]) if trial.has_explicit_target() else trial.spirit
	var keep_doses := trial.doses.duplicate()
	if keep_doses[0] == 0:
		keep_doses[0] = 1
	var cur_garnish := trial.garnish
	close_overlay()
	stage.load_formula_to_workbench(keep_doses, use_sp, int(ideal[5]) if trial.has_explicit_target() else trial.method, cur_garnish, false, "已留底开壶 · 可直接增减或点「退1份」")


func _switch_to_actual_house() -> void:
	var actual_id := trial.actual_house_id()
	trial.release_to_free_house()
	trial.pinned_house = actual_id
	_selected_drink_id = ""
	_scored_signature = ""
	_evaluate_current_cup()
	_refresh_tasting_card()
	sfx.play(&"stamp", 1.08, -16.0)


# --- 品鉴笺刷新（结构化可执行诊断 + 真实账本收益对比 + 门槛扣费说明） --------

func _on_tasting_requested(auto_triggered: bool) -> void:
	open_tasting()
	_backdrop_dismiss_guard = 0.42 if auto_triggered else 0.0


func _evaluate_current_cup() -> void:
	var id := trial.drink_id()
	if _selected_drink_id != id:
		_selected_drink_id = id
		_nickname.text = ""
		_last_score = -1
		_now_score = -1
		_scored_signature = ""
	var sig := "%s:%d:%d:%s:%d" % [id, trial.spirit, trial.method, str(trial.doses), trial.strength]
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
	_taste_icon_holder.add_child(MiniDrinkIcon.make(id, 34.0))

	_taste_title.text = str(drink["name"])
	_taste_recipe_line.text = "%s %dml · 柠 %dml · 糖 %dml · 冰 %d块 · %s" % [
		DrinkTrial.SPIRITS[trial.spirit],
		trial.doses[0] * DrinkTrial.PORTIONS[0],
		trial.doses[1] * DrinkTrial.PORTIONS[1],
		trial.doses[2] * DrinkTrial.PORTIONS[2],
		trial.doses[3],
		DrinkTrial.METHODS[trial.method],
	]

	var tested := trial.strength >= 0
	var score := trial.quality()
	_taste_stamp.tested = tested
	_taste_stamp.score = score
	_taste_stamp.min_pass = DrinkTrial.MIN_QUALITY
	_taste_stamp.queue_redraw()

	var best := _best_record_for(id)
	var cur_stars := progress.infusion_stars(id) if progress != null else 0
	var cmp_parts := PackedStringArray()
	if tested and _last_score >= 0:
		cmp_parts.append("比上杯 %+d 分" % (score - _last_score))
	else:
		cmp_parts.append("定稿门槛 %d 分" % DrinkTrial.MIN_QUALITY)
	if not best.is_empty():
		cmp_parts.append("历史最佳 %d 分" % int(best["quality"]))
	if cur_stars > 0:
		cmp_parts.append("精酿★%d" % cur_stars)
	_taste_compare.text = " · ".join(cmp_parts)

	# 填充可执行调整建议条
	for child: Node in _taste_diag_box.get_children():
		_taste_diag_box.remove_child(child)
		child.queue_free()
	var diags := trial.diagnostics()
	if diags.is_empty():
		var ok_row := HBoxContainer.new()
		ok_row.add_theme_constant_override("separation", 6)
		ok_row.add_child(PixelIcons.rect(PixelIcons.Id.CHECK, 16))
		var ok_lbl := Label.new()
		ok_lbl.text = "配比、酸甜平衡与冰镇停手时机全都恰到好处！"
		ok_lbl.add_theme_font_size_override("font_size", 12)
		ok_lbl.add_theme_color_override("font_color", WorkbenchOverlays.INK_GREEN)
		ok_row.add_child(ok_lbl)
		_taste_diag_box.add_child(ok_row)
	else:
		for idx: int in mini(3, diags.size()):
			var d: Dictionary = diags[idx]
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			var delta_val := int(d.get("delta", 0))
			var ic_id := PixelIcons.Id.ALERT if delta_val == 0 else (PixelIcons.Id.PLUS if delta_val > 0 else PixelIcons.Id.MINUS)
			row.add_child(PixelIcons.rect(ic_id, 14))
			var lbl := Label.new()
			lbl.text = str(d["text"])
			lbl.add_theme_font_size_override("font_size", 12)
			lbl.add_theme_color_override("font_color", WorkbenchOverlays.INK_RED if delta_val == 0 else WorkbenchOverlays.INK_DARK)
			row.add_child(lbl)
			_taste_diag_box.add_child(row)

	_taste_tweak_btn.disabled = (score == 100 and tested)
	_taste_recover_btn.disabled = best.is_empty()
	var can_switch_actual := not trial.pinned_house.is_empty() and trial.doses[0] > 0 and trial.actual_house_id() != id
	_taste_actual_house_btn.visible = can_switch_actual
	if can_switch_actual:
		_taste_actual_house_btn.text = "改按「%s」品鉴" % TavernCatalog.drink_name(trial.actual_house_id()).left(4)

	# 杯饰高亮与真实账本三栏预测（与 TavernProgress 100% 同源计算）
	for i: int in 3:
		WorkbenchOverlays.style_paper_button(_taste_garnishes[i], i == trial.garnish)
	_taste_garnish_desc.text = DrinkTrial.describe_garnish_detail(trial.garnish)

	var effective_score := score if (tested and score >= DrinkTrial.MIN_QUALITY) else (
		progress.rating(id) if (progress != null and progress.rating(id) >= DrinkTrial.MIN_QUALITY) else 0
	)
	var metrics := DrinkTrial.preview_with_ledger(id, effective_score, trial.garnish, 0, cur_stars)
	_last_preview_metrics = metrics

	var known := progress != null and progress.is_unlocked(id)
	var p_tier := int(metrics["primary_tier"])
	var tier_short_names: Array[String] = ["员工", "组长", "总监"]
	var p_tier_word := tier_short_names[clampi(p_tier, 0, 2)]
	var fav_title := str(metrics["favorite_title"])

	var cur_price := progress.list_price(id) if known else int(drink["price"])
	var cur_time := progress.mix_seconds(id) if known else float(drink["mix"])
	var cur_p_attr := progress.attraction(id, p_tier) if known else float(drink["appeal"][p_tier])

	var next_price := int(metrics["price"])
	var next_target_sale := int(metrics["target_sale_price"])
	var next_time := float(metrics["mix_seconds"])
	var next_p_attr := float(metrics["primary_attraction"])
	var next_fav_attr := float(metrics["favorite_attraction"])
	var tier_attrs: Array = metrics["tier_attractions"]

	# 未满 60 分的失败试调不展示顾客付款价，避免误读为失败品也能售卖
	if not tested or score < DrinkTrial.MIN_QUALITY:
		if known:
			_taste_price_val.text = "本杯未满60分 · 维持原标价 %d金" % cur_price
			_taste_time_val.text = "原耗时 %.1f秒" % cur_time
			_taste_appeal_val.text = "本杯暂不可定稿 · 点上方「留底继续微调」补足 60 分以上"
		else:
			_taste_price_val.text = "未满60分暂不可售（达标底价%d金）" % int(drink["price"])
			_taste_time_val.text = "基准 %.1f秒" % float(drink["mix"])
			var base_p_pct := roundi(float(drink["appeal"][p_tier]) * 100.0)
			if not fav_title.is_empty():
				var base_fav_pct := roundi(clampf(float(drink["appeal"][p_tier]) + TavernCatalog.FAVORITE_APPEAL_BONUS, 0.01, 0.95) * 100.0)
				_taste_appeal_val.text = "满60分定稿后：%s基础吸引%d%%（%s含偏好%d%%）" % [p_tier_word, base_p_pct, fav_title, base_fav_pct]
			else:
				_taste_appeal_val.text = "满60分定稿后：%s基础吸引%d%%（进店再叠繁荣与魅力）" % [p_tier_word, base_p_pct]
	else:
		var price_num := ("%d→%d金" % [cur_price, next_price]) if (known and next_price != cur_price) else ("%d金" % next_price)
		var buyer_part := ""
		if not fav_title.is_empty():
			buyer_part = " · %s付款%d金" % [fav_title, next_target_sale]
		elif p_tier > 0:
			buyer_part = " · %s客付款%d金" % [p_tier_word, next_target_sale]
		_taste_price_val.text = "标价 %s%s" % [price_num, buyer_part]

		if known and absf(next_time - cur_time) >= 0.05:
			_taste_time_val.text = "耗时 %.1f→%.1f秒" % [cur_time, next_time]
		else:
			_taste_time_val.text = "耗时 %.1f秒" % next_time

		var cur_p_pct := roundi(cur_p_attr * 100.0)
		var next_p_pct := roundi(next_p_attr * 100.0)
		var p_attr_str := ("%d%%→%d%%" % [cur_p_pct, next_p_pct]) if (known and next_p_pct != cur_p_pct) else ("%d%%" % next_p_pct)
		var other_parts := PackedStringArray()
		for t_i: int in 3:
			if t_i != p_tier:
				other_parts.append("%s%d%%" % [tier_short_names[t_i], roundi(float(tier_attrs[t_i]) * 100.0)])
		var other_tiers_str := "·".join(other_parts)
		if not fav_title.is_empty():
			var cur_fav_pct := roundi(clampf(cur_p_attr + TavernCatalog.FAVORITE_APPEAL_BONUS, 0.01, 0.95) * 100.0)
			var next_fav_pct := roundi(next_fav_attr * 100.0)
			var fav_attr_str := ("%d%%→%d%%" % [cur_fav_pct, next_fav_pct]) if (known and next_fav_pct != cur_fav_pct) else ("%d%%" % next_fav_pct)
			_taste_appeal_val.text = "%s基础吸引 %s（%s含偏好%s）· %s" % [p_tier_word, p_attr_str, fav_title, fav_attr_str, other_tiers_str]
		else:
			_taste_appeal_val.text = "%s基础吸引 %s · %s（进店再叠繁荣与魅力）" % [p_tier_word, p_attr_str, other_tiers_str]

	_nickname.placeholder_text = progress.drink_name(id) if progress != null else str(drink["name"])
	_update_publish_buttons()


func _target_customer_summary(id: String) -> String:
	var fav := str(TavernCatalog.drink(id).get("favorite", ""))
	var p_tier := DrinkTrial.primary_customer_tier(id)
	var tier_label := TavernCatalog.TIER_NAMES[p_tier]
	if fav.is_empty() or not TavernCatalog.SPECIES.has(fav):
		return "主客群：%s（全物种通用）" % tier_label
	var bonus_pct := roundi((TavernCatalog.FAVORITE_PRICE_BONUS - 1.0) * 100.0)
	return "主客群：%s·%s（售价+%d%%）" % [tier_label, str(TavernCatalog.SPECIES[fav]["title"]), bonus_pct]


func _cost_plain_need(id: String) -> String:
	if id in DrinkTrial.HOUSE:
		return "免材料"
	var parts := PackedStringArray()
	var costs: Dictionary = TavernCatalog.drink(id)["cost"]
	for key: String in costs:
		parts.append("%s×%d" % [TavernCatalog.material_name(key), int(costs[key])])
	return "·".join(parts)


func _update_publish_buttons() -> void:
	if progress == null or _record_btn == null:
		return
	var id := trial.drink_id()
	var drink := TavernCatalog.drink(id)
	var known := progress.is_unlocked(id)
	var listed := id in progress.menu
	var full := progress.menu.size() >= TavernCatalog.MENU_LIMIT
	var score := trial.quality()
	var saved_rating := progress.rating(id)
	var saved_garnish := progress.garnish(id)
	var better := progress.improves(trial)
	var can_save := better and (known or progress.can_research(id))

	_record_btn.disabled = not can_save or listed
	_record_btn.text = "已存图鉴" if (known and not can_save and not listed) else "只存配方"
	_publish_btn.disabled = not can_save or (full and not listed)
	_publish_btn.text = "更新在售配方" if listed else "定稿并上架"
	WorkbenchOverlays.style_dark_button(_record_btn, full and not listed and can_save)
	WorkbenchOverlays.style_dark_button(_publish_btn, not _publish_btn.disabled)

	var show_menu_jump := full and not listed and (known or can_save)
	_open_menu_shortcut_btn.visible = show_menu_jump
	if show_menu_jump:
		var jump_primary := known and not can_save
		_open_menu_shortcut_btn.text = "去今日酒单上架 →" if jump_primary else "先去酒单腾空位"
		WorkbenchOverlays.style_dark_button(_open_menu_shortcut_btn, jump_primary)

	var next_unm := progress.next_unmastered_drink_id(id)
	var show_next_chain := known and not can_save and not next_unm.is_empty()
	if _taste_next_drink_btn != null:
		_taste_next_drink_btn.visible = show_next_chain
		if show_next_chain:
			_taste_next_drink_btn.text = "下一杯：%s →" % progress.drink_name(next_unm)
			WorkbenchOverlays.style_dark_button(_taste_next_drink_btn, not show_menu_jump)

	if _notice_hold > 0.0:
		return

	var req_lv := int(drink["level"])
	if not known and progress.level() < req_lv:
		_taste_gate_label.add_theme_color_override("font_color", CORAL)
		_taste_gate_label.text = "等级未到：需酒馆 Lv.%d 才能定稿（当前 Lv.%d），现为免费练习。" % [req_lv, progress.level()]
	elif not known and not progress.can_research(id):
		_taste_gate_label.add_theme_color_override("font_color", CORAL)
		_taste_gate_label.text = "材料不足：%s。后台营业集齐后可直接定稿。" % _missing_cost_detail(id)
	elif trial.strength < 0 or score < DrinkTrial.MIN_QUALITY:
		_taste_gate_label.add_theme_color_override("font_color", GOLD)
		_taste_gate_label.text = "当前 %d 分（定稿需 %d 分）：点「留底继续微调」改进，失败不扣料。" % [score, DrinkTrial.MIN_QUALITY]
	elif full and not listed and can_save:
		_taste_gate_label.add_theme_color_override("font_color", GOLD)
		if not known and id not in DrinkTrial.HOUSE:
			_taste_gate_label.text = "菜单已满 %d/%d：点「只存配方」扣料(%s)收录；点「先去酒单腾空位」暂不扣料且保留本杯 %d 分。" % [
				progress.menu.size(), TavernCatalog.MENU_LIMIT, _cost_plain_need(id), score
			]
		else:
			_taste_gate_label.text = "菜单已满 %d/%d：点「只存配方」免费收录；或先去酒单腾空位（保留本杯 %d 分）。" % [
				progress.menu.size(), TavernCatalog.MENU_LIMIT, score
			]
	elif full and not listed and known:
		_taste_gate_label.add_theme_color_override("font_color", MINT)
		_taste_gate_label.text = "「%s」已存入图鉴！点右下「去今日酒单上架 →」腾出 1 款空位即可换上。" % progress.drink_name(id)
	elif known and score == saved_rating and trial.garnish != saved_garnish:
		_taste_gate_label.add_theme_color_override("font_color", MINT)
		_taste_gate_label.text = "同分更换杯饰（%s → %s）：免费更新属性，不消耗材料。" % [
			DrinkTrial.GARNISHES[saved_garnish], DrinkTrial.GARNISHES[trial.garnish]
		]
	elif known and not better:
		_taste_gate_label.add_theme_color_override("font_color", MUTED)
		_taste_gate_label.text = "已有 %d 分（%s）记录。提分或切换上方杯饰均可免费更新。" % [
			saved_rating, DrinkTrial.GARNISHES[saved_garnish]
		]
	elif known:
		_taste_gate_label.add_theme_color_override("font_color", MINT)
		_taste_gate_label.text = "已收录配方改良（%d → %d 分）：免费更新标价与吸引力，不重复扣料。" % [saved_rating, score]
	elif id in DrinkTrial.HOUSE:
		var max_p_pct := roundi(TavernCatalog.QUALITY_MAX_PRICE_BONUS * 100.0)
		_taste_gate_label.add_theme_color_override("font_color", MINT)
		_taste_gate_label.text = "免料配方无需材料！满 %d 分即可定稿，100 分最高加价 +%d%%。" % [DrinkTrial.MIN_QUALITY, max_p_pct]
	else:
		_taste_gate_label.add_theme_color_override("font_color", GOLD)
		_taste_gate_label.text = "首次定稿一次性扣除：%s（后续改良与换杯饰全部免费）。" % _cost_text(id)


func _select_garnish(index: int) -> void:
	_notice_hold = 0.0
	stage.clear_badges()
	trial.garnish = clampi(index, 0, 2)
	sfx.play(&"pop", 1.18)
	stage.queue_redraw()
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
		_refresh_tasting_card()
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


func _jump_next_drink_from_tasting() -> void:
	if progress == null:
		return
	var next_id := progress.next_unmastered_drink_id(trial.drink_id())
	if next_id.is_empty():
		return
	sfx.play(&"page", 1.06)
	_choose_and_close(next_id)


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
	var action_word := "已定稿上架" if id in progress.menu else "已存入图鉴"
	if not list_now and progress.menu.size() >= TavernCatalog.MENU_LIMIT and id not in progress.menu:
		action_word = "已存入图鉴（点右下「去今日酒单上架 →」腾出空位即可上架）"
	_persist("「%s」%s · 标价 %d 金 · %.1f 秒！" % [
		progress.drink_name(id),
		action_word,
		progress.list_price(id),
		progress.mix_seconds(id),
	])
	_refresh_tasting_card()


func _persist(message: String) -> void:
	var err: Variant = save_now.call() if save_now.is_valid() else OK
	_taste_gate_label.add_theme_color_override("font_color", MINT if err == OK else GOLD)
	_taste_gate_label.text = message if err == OK else "写盘暂未完成，本次修改已保留在内存中。"
	_notice_hold = 4.0


func _cost_text(id: String) -> String:
	if id in DrinkTrial.HOUSE:
		return "自由配方 · 免材料"
	var parts := PackedStringArray()
	var costs: Dictionary = TavernCatalog.drink(id)["cost"]
	for key: String in costs:
		var owned := int(progress.materials.get(key, 0)) if progress != null else 0
		parts.append("%s %d/%d" % [TavernCatalog.material_name(key), owned, int(costs[key])])
	return "  ".join(parts)


func _missing_cost_detail(id: String) -> String:
	var parts := PackedStringArray()
	var costs: Dictionary = TavernCatalog.drink(id)["cost"]
	for key: String in costs:
		var need := int(costs[key])
		var owned := int(progress.materials.get(key, 0)) if progress != null else 0
		if owned < need:
			parts.append("%s %d/%d(差%d)" % [TavernCatalog.material_name(key), owned, need, need - owned])
		else:
			parts.append("%s %d/%d✓" % [TavernCatalog.material_name(key), owned, need])
	return " · ".join(parts)


# --- 双页对开皮革研发图鉴（左紧凑书目索引 + 右单品插画手记） ----------------

func _rebuild_book_rows() -> void:
	for item: Node in _book_rows.get_children():
		_book_rows.remove_child(item)
		item.queue_free()
	var unlocked_total := progress.recipes.size() if progress != null else 1
	var has_base_ale := progress == null or progress.is_unlocked(TavernCatalog.BASE_DRINK)
	var mix_unlocked := maxi(0, unlocked_total - (1 if has_base_ale else 0))
	var total_stars := 0
	var master_seals := 0
	var house_unlocked := 0
	var spec_unlocked := 0
	if progress != null:
		master_seals = progress.mastered_recipe_count()
		for did: String in TavernCatalog.DRINK_ORDER:
			total_stars += progress.infusion_stars(did)
			if did != TavernCatalog.BASE_DRINK and progress.is_unlocked(did):
				if did in DrinkTrial.HOUSE:
					house_unlocked += 1
				else:
					spec_unlocked += 1
	if _book_tab_btns.size() >= 3:
		_book_tab_btns[0].text = "全部 %d/20" % (house_unlocked + spec_unlocked)
		_book_tab_btns[1].text = "免料 %d/10" % house_unlocked
		_book_tab_btns[2].text = "特调 %d/10" % spec_unlocked
	var master_summary := (" · 宗师%d印" % master_seals) if master_seals > 0 else ""
	var star_summary := (" · 精酿%d★" % total_stars) if total_stars > 0 else ""
	_book_summary.text = "已录 %d/20 · 总图鉴 %d/%d(含营地麦酒)%s%s" % [
		mix_unlocked, unlocked_total, TavernCatalog.DRINK_ORDER.size(), master_summary, star_summary
	]

	var current_target := trial.explicit_target_id()
	var visible_ids: Array[String] = []
	var house_list: Array[String] = []
	var spec_list: Array[String] = []
	for id: String in TavernCatalog.DRINK_ORDER:
		if id == TavernCatalog.BASE_DRINK:
			continue
		var is_house := id in DrinkTrial.HOUSE
		if _book_filter == 1 and not is_house:
			continue
		if _book_filter == 2 and is_house:
			continue
		if is_house:
			house_list.append(id)
		else:
			spec_list.append(id)

	if _book_filter == 0:
		_add_book_section_divider("── 材料特调配方（10款 · 按等级与材料解锁） ──")
		for sid: String in spec_list:
			_add_book_index_row(sid, current_target)
			visible_ids.append(sid)
		_add_book_section_divider("── 免料基础配方（10款 · 全程免材料） ──")
		for hid: String in house_list:
			_add_book_index_row(hid, current_target)
			visible_ids.append(hid)
	else:
		var list_to_show := house_list if _book_filter == 1 else spec_list
		for item_id: String in list_to_show:
			_add_book_index_row(item_id, current_target)
			visible_ids.append(item_id)

	if not visible_ids.is_empty() and _book_focus_id not in visible_ids:
		_book_focus_id = current_target if (current_target in visible_ids) else visible_ids[0]
	_refresh_book_detail_page()


func _add_book_section_divider(title: String) -> void:
	var hdr := _label(_book_rows, Rect2(0.0, 0.0, 340.0, 20.0), title, 12, WorkbenchOverlays.INK_MID, true)
	hdr.custom_minimum_size = Vector2(340.0, 20.0)


func _add_book_index_row(id: String, current_target: String) -> void:
	var is_house := id in DrinkTrial.HOUSE
	var known := progress != null and progress.is_unlocked(id)
	var listed := progress != null and id in progress.menu
	var drink := TavernCatalog.drink(id)
	var is_pinned := (id == current_target)
	var is_focused := (id == _book_focus_id)
	var can_res := progress.can_research(id) if progress != null else is_house
	var lv := progress.level() if progress != null else 1
	var req_lv := int(drink["level"])

	var row := Panel.new()
	row.custom_minimum_size = Vector2(340.0, 34.0)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var fill := Color("fff8e6") if (is_focused or is_pinned) else (Color("f6ebd5") if known else Color("ebdec4"))
	var edge := Color("c97b28") if is_pinned else (Color("8d5e2a") if is_focused else (Color("4e8c6f") if known else Color("bfa57e")))
	row.add_theme_stylebox_override("panel", WorkbenchOverlays.paper_slot_style(fill, edge))
	row.mouse_entered.connect(_set_book_focus.bind(id))
	row.gui_input.connect(func(ev: InputEvent) -> void:
		var mb := ev as InputEventMouseButton
		if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_set_book_focus(id)
	)
	_book_rows.add_child(row)

	var icon := MiniDrinkIcon.make(id, 22.0)
	icon.position = Vector2(6.0, 6.0)
	row.add_child(icon)

	var title_str := progress.drink_name(id) if progress != null else str(drink["name"])
	var is_trending := progress != null and id == progress.trending_drink_id()
	if is_trending:
		title_str = "[热]" + title_str
	var is_master_row := known and progress.rating(id) >= 100
	var name_w := 106.0 if is_master_row else 126.0
	var name_lbl := _label(row, Rect2(32.0, 5.0, name_w, 24.0), title_str, 12, WorkbenchOverlays.INK_DARK)
	name_lbl.clip_text = true
	if is_master_row:
		var mini_seal := WorkbenchOverlays.MasterMiniSeal.new(true)
		mini_seal.name = "RowMasterSeal_" + id
		mini_seal.position = Vector2(139.0, 8.0)
		row.add_child(mini_seal)

	var stars_row := progress.infusion_stars(id) if progress != null else 0
	var star_prefix := ("★%d·" % stars_row) if stars_row > 0 else ""
	var status_str := ""
	var status_col := WorkbenchOverlays.INK_MID
	if listed:
		status_str = star_prefix + ("在售·%d分" % progress.rating(id) if progress.rating(id) >= 60 else "在售")
		status_col = WorkbenchOverlays.INK_GREEN
	elif known:
		status_str = star_prefix + ("已录·%d分" % progress.rating(id) if progress.rating(id) >= 60 else "已收录")
		status_col = WorkbenchOverlays.INK_GREEN
	elif can_res and not is_house:
		status_str = "★料齐可研"
		status_col = Color("a85318")
	elif is_house:
		status_str = "免材料"
		status_col = WorkbenchOverlays.INK_GREEN
	elif lv < req_lv:
		status_str = "Lv.%d解锁" % req_lv
		status_col = WorkbenchOverlays.INK_RED
	else:
		status_str = "缺材料"
		status_col = WorkbenchOverlays.INK_MID
	var st_lbl := _label(row, Rect2(160.0, 5.0, 94.0, 24.0), status_str, 12, status_col)
	st_lbl.clip_text = true

	var btn_cap := "去改良" if known else ("去研发" if (can_res and not is_house) else ("去试调" if is_house else "先练习"))
	var act_btn := _paper_button(row, Rect2(258.0, 4.0, 76.0, 26.0), "Trial_" + id, btn_cap, _choose_and_close.bind(id), can_res and not known)
	act_btn.mouse_entered.connect(_set_book_focus.bind(id))


func _refresh_book_detail_page() -> void:
	if _book_detail_holder == null:
		return
	for child: Node in _book_detail_holder.get_children():
		_book_detail_holder.remove_child(child)
		child.queue_free()
	var fid := _book_focus_id if TavernCatalog.DRINKS.has(_book_focus_id) else "pine_lager"
	var drink := TavernCatalog.drink(fid)
	var is_house := fid in DrinkTrial.HOUSE
	var known := progress != null and progress.is_unlocked(fid)
	var listed := progress != null and fid in progress.menu
	var req_lv := int(drink["level"])

	var badge_frame := Panel.new()
	badge_frame.position = Vector2(0.0, 2.0)
	badge_frame.size = Vector2(44.0, 44.0)
	badge_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_frame.add_theme_stylebox_override("panel", WorkbenchOverlays.paper_slot_style(Color("efe0c2"), Color("b89668")))
	_book_detail_holder.add_child(badge_frame)
	var big_ic := MiniDrinkIcon.make(fid, 36.0)
	big_ic.position = Vector2(4.0, 4.0)
	badge_frame.add_child(big_ic)

	var d_title := progress.drink_name(fid) if progress != null else str(drink["name"])
	var rating_now := progress.rating(fid) if (known and progress != null) else 0
	var garnish_now := progress.garnish(fid) if (known and progress != null) else 0
	_label(_book_detail_holder, Rect2(52.0, 0.0, 220.0, 26.0), d_title, 24, WorkbenchOverlays.INK_DARK)
	if known and rating_now >= 100:
		var head_seal := WorkbenchOverlays.MasterMiniSeal.new(false)
		head_seal.name = "BookMasterSeal"
		head_seal.position = Vector2(276.0, 3.0)
		_book_detail_holder.add_child(head_seal)
	var cur_stars := progress.infusion_stars(fid) if progress != null else 0
	var is_trending_detail := progress != null and fid == progress.trending_drink_id()
	var f_prof := DrinkTrial.flavor_profile(fid)
	var kind_tag := "免料基础配方" if is_house else ("材料特调·Lv.%d" % req_lv)
	var state_tag := " · 在售中" if listed else (" · 已收录" if known else " · 可免费练习")
	var star_tag := (" · 精酿%s" % "★".repeat(cur_stars)) if cur_stars > 0 else ""
	var trend_tag := " · ◆街坊热搜" if is_trending_detail else ""
	var sub_lbl := _label(_book_detail_holder, Rect2(52.0, 26.0, 302.0, 18.0), "%s%s%s%s · %s" % [kind_tag, state_tag, star_tag, trend_tag, str(f_prof["tag"])], 12, WorkbenchOverlays.INK_GREEN if known else WorkbenchOverlays.INK_MID)
	sub_lbl.clip_text = true

	# 风味手记引语框 + 四维像素风味图谱条
	var quote_box := Panel.new()
	quote_box.position = Vector2(0.0, 50.0)
	quote_box.size = Vector2(354.0, 44.0)
	quote_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quote_box.add_theme_stylebox_override("panel", WorkbenchOverlays.paper_slot_style(Color("f5e7cb"), Color("c8ab80")))
	_book_detail_holder.add_child(quote_box)
	_label(quote_box, Rect2(10.0, 3.0, 334.0, 38.0), "“%s”" % str(drink["note"]), 12, WorkbenchOverlays.INK_DARK, false, true)

	var flavor_strip := WorkbenchOverlays.PixelFlavorStrip.new(f_prof, 354.0)
	flavor_strip.name = "BookFlavorStrip"
	flavor_strip.position = Vector2(0.0, 97.0)
	_book_detail_holder.add_child(flavor_strip)

	# 四步顺时序台面剂量线索（2×2 紧凑图谱）
	var steps := DrinkTrial.describe_target_steps(fid)
	for s_i: int in 4:
		var col := s_i % 2
		var r_idx := s_i / 2
		var cell := Panel.new()
		cell.position = Vector2(float(col) * 180.0, 121.0 + float(r_idx) * 62.0)
		cell.size = Vector2(174.0, 58.0)
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_theme_stylebox_override("panel", WorkbenchOverlays.paper_slot_style(Color("fff8ea"), Color("cbb089")))
		_book_detail_holder.add_child(cell)
		var info: Dictionary = steps[s_i]
		_label(cell, Rect2(8.0, 2.0, 158.0, 16.0), str(info["step"]), 12, WorkbenchOverlays.INK_MID)
		var cm := _label(cell, Rect2(8.0, 20.0, 158.0, 18.0), str(info["main"]), 12, WorkbenchOverlays.INK_DARK)
		cm.clip_text = true
		var cd := _label(cell, Rect2(8.0, 38.0, 158.0, 16.0), str(info["dose"]), 12, WorkbenchOverlays.INK_GREEN)
		cd.clip_text = true

	# 真实账本客群定价与三档吸引像素横条（完整同步外场精酿星级）
	var metrics := DrinkTrial.preview_with_ledger(fid, rating_now, garnish_now, -1, cur_stars)
	var p_tier := int(metrics["primary_tier"])
	var fav_title := str(metrics["favorite_title"])
	var fav_pp := int(metrics["favorite_appeal_pp"])
	var tier_attrs: Array = metrics["tier_attractions"]

	var market_box := Panel.new()
	market_box.position = Vector2(0.0, 247.0)
	market_box.size = Vector2(354.0, 162.0)
	market_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	market_box.add_theme_stylebox_override("panel", WorkbenchOverlays.paper_slot_style(Color("efe0c2"), Color("b7966b")))
	_book_detail_holder.add_child(market_box)

	var p_head := "当前标价" if known else "达标底价"
	var buyer_note := ("（偏爱客%s付%d金）" % [fav_title, int(metrics["target_sale_price"])]) if not fav_title.is_empty() else (
		"（%s付%d金）" % [TavernCatalog.TIER_NAMES[p_tier], int(metrics["target_sale_price"])] if p_tier > 0 else ""
	)
	var m_top := "%s %d金%s · %.1f秒" % [p_head, int(metrics["price"]), buyer_note, float(metrics["mix_seconds"])]
	var mt_lbl := _label(market_box, Rect2(10.0, 6.0, 334.0, 20.0), m_top, 12, WorkbenchOverlays.INK_DARK)
	mt_lbl.clip_text = true

	for t_i: int in 3:
		var ry := 32.0 + float(t_i) * 26.0
		var is_prim := (t_i == p_tier)
		_label(market_box, Rect2(10.0, ry, 52.0, 18.0), TavernCatalog.TIER_NAMES[t_i], 12, Color("a85318") if is_prim else WorkbenchOverlays.INK_MID)
		var bar := WorkbenchOverlays.PixelAppealBar.new(float(tier_attrs[t_i]), is_prim)
		bar.position = Vector2(64.0, ry + 2.0)
		market_box.add_child(bar)
		var base_pct := roundi(float(tier_attrs[t_i]) * 100.0)
		var pct_str := "基础%d%%" % base_pct
		if is_prim and not fav_title.is_empty():
			var fav_pct := roundi(float(metrics["favorite_attraction"]) * 100.0)
			pct_str += "（%s含偏好%d%%）" % [fav_title.right(2), fav_pct]
		elif is_prim:
			pct_str += " ★主力客群"
		var al := _label(market_box, Rect2(186.0, ry, 160.0, 18.0), pct_str, 12, Color("a85318") if is_prim else WorkbenchOverlays.INK_DARK)
		al.clip_text = true

	var stock_line := ""
	if known and progress != null:
		var star_note := (" · 精酿%d星" % cur_stars) if cur_stars > 0 else ""
		stock_line = "已录最佳 %d 分 · %s%s · 售 %d 杯（实际进店还会叠酒馆繁荣与魅力）" % [
			progress.rating(fid), DrinkTrial.GARNISHES[progress.garnish(fid)], star_note, int(progress.drink_sales.get(fid, 0))
		]
	elif is_house:
		stock_line = "免料配方无需材料，满 60 分可定稿（实际进店再叠繁荣与魅力）。"
	else:
		stock_line = "首次定稿材料：%s（实际进店还会叠酒馆繁荣与魅力）" % _missing_cost_detail(fid)
	_label(market_box, Rect2(10.0, 114.0, 334.0, 42.0), stock_line, 12, WorkbenchOverlays.INK_GREEN if known else WorkbenchOverlays.INK_MID, false, true)

	var pin_caption := "继续改良「%s」 →" % d_title if known else "开始试调「%s」 →" % d_title
	if known and progress != null:
		var best_rec := _best_record_for(fid)
		var has_best := not best_rec.is_empty()
		var pin_w := 134.0 if has_best else 224.0
		var pin_cap_short := ("重调「%s」" % d_title) if has_best else pin_caption
		var pin_btn := _paper_button(_book_detail_holder, Rect2(0.0, 418.0, pin_w, 34.0), "BookPinFocus", pin_cap_short, _choose_and_close.bind(fid), true)
		pin_btn.clip_text = true
		if has_best:
			var load_btn := _paper_button(_book_detail_holder, Rect2(138.0, 418.0, 92.0, 34.0), "BookLoadBest", "按记录备料", _load_best_from_book.bind(fid), false)
			load_btn.clip_text = true
		var menu_full := progress.menu.size() >= TavernCatalog.MENU_LIMIT
		var sole_menu := listed and progress.menu.size() <= 1
		var toggle_cap := "留1款保底" if sole_menu else (
			"从酒单下架" if listed else ("去酒单腾位 →" if menu_full else "一键上架")
		)
		var toggle_cb: Callable = open_menu if (not listed and menu_full) else _toggle_book_menu_item.bind(fid, not listed)
		var toggle_x := 234.0 if has_best else 230.0
		var toggle_w := 120.0 if has_best else 124.0
		var toggle_btn := _paper_button(_book_detail_holder, Rect2(toggle_x, 418.0, toggle_w, 34.0), "BookMenuToggle", toggle_cap, toggle_cb, not listed and not menu_full)
		toggle_btn.disabled = sole_menu
	else:
		_paper_button(_book_detail_holder, Rect2(0.0, 418.0, 354.0, 34.0), "BookPinFocus", pin_caption, _choose_and_close.bind(fid), true)

	var next_unmastered := progress.next_unmastered_drink_id(fid) if progress != null else ""
	var next_cap := "★ 二十款全图鉴宗师大满贯已达成 ★" if next_unmastered.is_empty() else (
		"下一杯冲宗师：%s →" % progress.drink_name(next_unmastered)
	)
	var next_btn := _paper_button(_book_detail_holder, Rect2(0.0, 455.0, 354.0, 28.0), "BookNextUnmastered", next_cap, _focus_next_unmastered, false)
	next_btn.disabled = next_unmastered.is_empty()

	var foot_tip := _label(
		_book_detail_holder,
		Rect2(2.0, 485.0, 350.0, 18.0),
		"悬停左页酒名看配比 · 点「下一杯冲宗师」巡检未满分酒款",
		12,
		WorkbenchOverlays.INK_MID
	)
	foot_tip.clip_text = true


func _focus_next_unmastered() -> void:
	if progress == null:
		return
	var nxt := progress.next_unmastered_drink_id(_book_focus_id)
	if nxt.is_empty():
		return
	var is_house := nxt in DrinkTrial.HOUSE
	if (_book_filter == 1 and not is_house) or (_book_filter == 2 and is_house):
		_book_filter = 0
		_update_book_tab_styles()
	_book_focus_id = nxt
	sfx.play(&"page", 1.06, -19.0)
	_rebuild_book_rows()


# --- 胡桃木粉笔今日酒单（顶栏客群覆盖 + 左 2×5 营业席位 + 右候补酒窖） --------

func _rebuild_menu_rows() -> void:
	for item: Node in _menu_active_grid.get_children():
		_menu_active_grid.remove_child(item)
		item.queue_free()
	for item: Node in _menu_rows.get_children():
		_menu_rows.remove_child(item)
		item.queue_free()
	if progress == null:
		return
	var cur_n := progress.menu.size()
	var lim_n := TavernCatalog.MENU_LIMIT
	_menu_cap_bar.active_count = cur_n
	_menu_cap_bar.max_count = lim_n
	_menu_cap_bar.queue_redraw()
	_menu_summary.text = "在售 %d / %d 款" % [cur_n, lim_n]
	_menu_summary.add_theme_color_override("font_color", WorkbenchOverlays.CHALK_CORAL if cur_n >= lim_n else WorkbenchOverlays.CHALK_MINT)

	var has_tasted_cup := stage != null and stage.cup_poured and trial != null and trial.strength >= 0
	_menu_back_taste_btn.visible = has_tasted_cup
	if _menu_smart_btn != null:
		_menu_smart_btn.disabled = progress.recipes.size() <= 1
	var trend_id := progress.trending_drink_id()

	# 顶部实时期望客单价（明确写出员工客/组长客/总监客）与六种顾客物种偏好覆盖灯
	_menu_ticket_strip.text = "预计均单：员工客 %.0f金 · 组长客 %.0f金 · 总监客 %.0f金" % [
		progress.expected_ticket(0), progress.expected_ticket(1), progress.expected_ticket(2)
	]
	var covered_species: Dictionary = {}
	for mid: String in progress.menu:
		var mfav := str(TavernCatalog.drink(mid).get("favorite", ""))
		if not mfav.is_empty():
			covered_species[mfav] = true
	var sp_tags := PackedStringArray()
	var short_sp: Dictionary = {
		"customer_squirrel": "松鼠",
		"customer_dog": "领带狗",
		"customer_capybara": "水豚",
		"customer_rabbit": "兔子",
		"customer_raccoon": "浣熊",
		"customer_fox": "狐狸",
	}
	for sp_id: String in TavernCatalog.SPECIES_ORDER:
		var mark := "✓" if covered_species.has(sp_id) else "○"
		sp_tags.append("%s%s" % [str(short_sp.get(sp_id, sp_id)), mark])
	_menu_species_strip.text = "偏好覆盖：" + " ".join(sp_tags)

	var focus_id := trial.drink_id() if trial != null else ""
	var has_unsaved_cup := has_tasted_cup and (not progress.is_unlocked(focus_id) or progress.improves(trial))
	if has_unsaved_cup and cur_n >= lim_n:
		_menu_rule_hint.text = "台面保留着「%s」(%d分·暂未扣料)：先点在售酒款「下架」腾出空位，再点右上「← 回品鉴笺」定稿上架。" % [
			TavernCatalog.drink_name(focus_id), trial.quality()
		]
		_menu_rule_hint.add_theme_color_override("font_color", WorkbenchOverlays.CHALK_YELLOW)
	elif has_unsaved_cup and cur_n < lim_n:
		_menu_rule_hint.text = "已有酒单空位（在售 %d/%d 款）：点右上「← 回品鉴笺」即可将台面「%s」定稿并上架！" % [
			cur_n, lim_n, TavernCatalog.drink_name(focus_id)
		]
		_menu_rule_hint.add_theme_color_override("font_color", WorkbenchOverlays.CHALK_MINT)
	elif cur_n >= lim_n:
		_menu_rule_hint.text = "今日酒单已满 %d/%d 款：先点任一在售酒款的「下架」腾出空位，再点右侧备选酒的「上架」即可替换。" % [cur_n, lim_n]
		_menu_rule_hint.add_theme_color_override("font_color", WorkbenchOverlays.CHALK_YELLOW)
	else:
		_menu_rule_hint.text = "还可添入 %d 款（在售 %d/%d 款）：点击备选酒的「上架」即可加入售卖；酒单至少保留 1 款在售。" % [
			lim_n - cur_n, cur_n, lim_n
		]
		_menu_rule_hint.add_theme_color_override("font_color", WorkbenchOverlays.CHALK_DIM)

	var active_masters: int = 0
	var flavor_kinds: Dictionary = {}
	for mid2: String in progress.menu:
		if progress.rating(mid2) >= 100:
			active_masters += 1
		var f_tag := str(DrinkTrial.flavor_profile(mid2).get("tag", "经典麦香")) if DrinkTrial.TARGETS.has(mid2) else "经典麦香"
		flavor_kinds[f_tag] = true
	var master_clause := (" · 宗师%d印" % active_masters) if active_masters > 0 else ""
	_menu_active_header.text = "■ 当前在售酒款（%d / %d 款%s · %d种风味）" % [
		cur_n, lim_n, master_clause, maxi(1, flavor_kinds.size())
	]

	# 左区 2×5 当前在售酒款栏（#01 ~ #10，与外场顾客座位严格区分名称）
	for slot_idx: int in lim_n:
		var cell := Panel.new()
		cell.custom_minimum_size = Vector2(250.0, 70.0)
		if slot_idx < cur_n:
			var id: String = progress.menu[slot_idx]
			var drink := TavernCatalog.drink(id)
			cell.add_theme_stylebox_override("panel", WorkbenchOverlays.chalk_row_style(true))
			_menu_active_grid.add_child(cell)

			var icon := MiniDrinkIcon.make(id, 24.0)
			icon.position = Vector2(8.0, 10.0)
			cell.add_child(icon)

			var trend_mark := "◆" if id == trend_id else ""
			var title_lbl := _label(
				cell,
				Rect2(36.0, 6.0, 134.0, 20.0),
				"#%02d %s%s" % [slot_idx + 1, trend_mark, progress.drink_name(id)],
				12,
				WorkbenchOverlays.CHALK_YELLOW if id == trend_id else WorkbenchOverlays.CHALK_WHITE
			)
			title_lbl.clip_text = true

			var q_str := _menu_drink_origin_tag(id)
			var q_lbl := _label(cell, Rect2(36.0, 26.0, 134.0, 18.0), q_str, 12, WorkbenchOverlays.CHALK_MINT)
			q_lbl.clip_text = true

			var fav := str(drink.get("favorite", ""))
			var fav_tag := str(short_sp.get(fav, "通用")) + ("偏爱" if not fav.is_empty() else "客群")
			var sub := "%d金 · %.1fs · %s · 售%d" % [
				progress.list_price(id),
				progress.mix_seconds(id),
				fav_tag,
				int(progress.drink_sales.get(id, 0)),
			]
			var s_lbl := _label(cell, Rect2(8.0, 47.0, 234.0, 18.0), sub, 12, WorkbenchOverlays.CHALK_DIM)
			s_lbl.clip_text = true

			var sole_lock := (cur_n <= 1)
			var btn_cap := "留1保底" if sole_lock else "下架"
			var btn := _dark_button(cell, Rect2(174.0, 10.0, 68.0, 28.0), "Menu_" + id, btn_cap, _toggle_menu_item.bind(id, false), false, true)
			btn.disabled = sole_lock
		else:
			cell.add_theme_stylebox_override("panel", WorkbenchOverlays.chalk_empty_slot_style())
			_menu_active_grid.add_child(cell)
			_label(cell, Rect2(12.0, 12.0, 226.0, 20.0), "#%02d  — 酒单空位 —" % (slot_idx + 1), 12, Color("668077"), true)
			_label(cell, Rect2(12.0, 38.0, 226.0, 18.0), "可从右侧备选酒点「上架」", 12, Color("4d635c"), true)

	# 右区：已收录未上架备选酒架（当前试调酒款若在备选中则置顶高亮）
	var standby_ids: Array[String] = []
	if not focus_id.is_empty() and progress.is_unlocked(focus_id) and focus_id not in progress.menu:
		standby_ids.append(focus_id)
	for id: String in TavernCatalog.DRINK_ORDER:
		if progress.is_unlocked(id) and id not in progress.menu and id not in standby_ids:
			standby_ids.append(id)

	_menu_standby_header.text = "■ 已录备选酒（未上架 %d 款）" % standby_ids.size()

	if standby_ids.is_empty():
		var empty_note := Panel.new()
		empty_note.custom_minimum_size = Vector2(218.0, 96.0)
		empty_note.add_theme_stylebox_override("panel", WorkbenchOverlays.chalk_empty_slot_style())
		_menu_rows.add_child(empty_note)
		_label(
			empty_note,
			Rect2(12.0, 12.0, 194.0, 72.0),
			"已收录酒款已全部上架售卖。\n试调新酒并「只存配方」后会在此备选。",
			12,
			WorkbenchOverlays.CHALK_DIM,
			false,
			true
		)
		return

	for id: String in standby_ids:
		var drink := TavernCatalog.drink(id)
		var is_focus_candidate := (id == focus_id)
		var row := Panel.new()
		row.custom_minimum_size = Vector2(218.0, 68.0)
		var r_style := TavernTheme.pixel_frame(Color("2e2a1e"), WorkbenchOverlays.CHALK_YELLOW, 1) if is_focus_candidate else WorkbenchOverlays.chalk_row_style(false)
		row.add_theme_stylebox_override("panel", r_style)
		_menu_rows.add_child(row)

		var icon := MiniDrinkIcon.make(id, 22.0)
		icon.position = Vector2(8.0, 10.0)
		row.add_child(icon)

		var prefix := ("★" if is_focus_candidate else "") + ("◆" if id == trend_id else "")
		var nm_lbl := _label(
			row,
			Rect2(34.0, 6.0, 114.0, 20.0),
			prefix + progress.drink_name(id),
			12,
			WorkbenchOverlays.CHALK_YELLOW if (is_focus_candidate or id == trend_id) else WorkbenchOverlays.CHALK_WHITE
		)
		nm_lbl.clip_text = true

		var q_tag := _menu_drink_origin_tag(id)
		var qt_lbl := _label(row, Rect2(34.0, 25.0, 114.0, 18.0), q_tag, 12, WorkbenchOverlays.CHALK_DIM)
		qt_lbl.clip_text = true

		var fav := str(drink.get("favorite", ""))
		var fav_short := str(short_sp.get(fav, "通用")) + ("偏爱" if not fav.is_empty() else "客群")
		var sub := "%d金 · %.1fs · %s · 售%d" % [
			progress.list_price(id),
			progress.mix_seconds(id),
			fav_short,
			int(progress.drink_sales.get(id, 0)),
		]
		var sb_lbl := _label(row, Rect2(8.0, 46.0, 202.0, 18.0), sub, 12, WorkbenchOverlays.CHALK_DIM)
		sb_lbl.clip_text = true

		var full_lock := (cur_n >= lim_n)
		var b_cap := ("满%d/%d" % [cur_n, lim_n]) if full_lock else ("★上架" if is_focus_candidate else "上架")
		var btn := _dark_button(row, Rect2(150.0, 10.0, 60.0, 28.0), "Menu_" + id, b_cap, _toggle_menu_item.bind(id, true), not full_lock, true)
		btn.disabled = full_lock


func _menu_drink_origin_tag(id: String) -> String:
	var stars := progress.infusion_stars(id) if progress != null else 0
	var star_tail := ("·★%d" % stars) if stars > 0 else ""
	if id == TavernCatalog.BASE_DRINK:
		return "开张自带" + star_tail
	var rating_val := progress.rating(id) if progress != null else 0
	if rating_val >= DrinkTrial.MIN_QUALITY:
		var g_idx := progress.garnish(id) if progress != null else 0
		var score_tag := "100分宗师" if rating_val >= 100 else ("%d分" % rating_val)
		return "%s·%s%s" % [score_tag, DrinkTrial.GARNISHES[g_idx], star_tail]
	return "默认配方" + star_tail


func _apply_smart_menu_in_workshop() -> void:
	if progress == null:
		return
	var res: Dictionary = progress.smart_optimize_menu()
	var cov_n: int = int(res.get("species_covered", 0))
	var cnt_n: int = int(res.get("count", progress.menu.size()))
	if bool(res.get("changed", false)):
		sfx.play(&"fanfare", 1.05, -13.0)
		if save_now.is_valid():
			save_now.call()
		_rebuild_menu_rows()
		_menu_rule_hint.text = "已按分层精选完成智能配单：在售 %d/%d 款 · 覆盖 %d/6 类客群偏好，已自动剔除低价稀释酒款。" % [
			cnt_n, TavernCatalog.MENU_LIMIT, cov_n
		]
		_menu_rule_hint.add_theme_color_override("font_color", WorkbenchOverlays.CHALK_MINT)
	else:
		sfx.play(&"pop", 1.08, -16.0)
		_menu_rule_hint.text = "当前酒单已是分层精选最优配置（在售 %d 款 · 覆盖 %d/6 类客群偏好）。" % [cnt_n, cov_n]
		_menu_rule_hint.add_theme_color_override("font_color", WorkbenchOverlays.CHALK_MINT)


func _toggle_menu_item(id: String, enabled: bool) -> void:
	if progress != null and progress.set_on_menu(id, enabled):
		sfx.play(&"pop", 1.15 if enabled else 0.9)
		if save_now.is_valid():
			save_now.call()
		_rebuild_menu_rows()


func _toggle_book_menu_item(id: String, enabled: bool) -> void:
	if progress != null and progress.set_on_menu(id, enabled):
		sfx.play(&"pop", 1.15 if enabled else 0.9)
		if save_now.is_valid():
			save_now.call()
		_rebuild_book_rows()


func _on_window_focus_exited() -> void:
	stage.cancel_interactions(true)


func _request_leave() -> void:
	if get_window() == get_tree().root:
		get_tree().quit()
	else:
		get_window().queue_free()


func _process(delta: float) -> void:
	if _backdrop_dismiss_guard > 0.0:
		_backdrop_dismiss_guard = maxf(0.0, _backdrop_dismiss_guard - delta)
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
	# 长按弹铭牌后鼠标仍未松开并大幅拖向目标（兼容慢启动拖拽与带停顿的桌面自动拖拽工具）
	if _overlay == Overlay.INSPECT and stage.has_long_press_drag_candidate():
		var mm := event as InputEventMouseMotion
		if mm != null:
			var local_mm := (stage.make_input_local(mm) as InputEventMouseMotion).position
			if stage.should_promote_long_press(local_mm):
				var promoted_id := stage.long_press_candidate_id()
				var promoted_origin := stage.long_press_candidate_origin()
				close_overlay()
				stage.apply_promoted_long_press_drag(promoted_id, promoted_origin, local_mm, false)
				get_viewport().set_input_as_handled()
				return
		var mb := event as InputEventMouseButton
		if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			var local_mb := (stage.make_input_local(mb) as InputEventMouseButton).position
			if stage.should_promote_long_press(local_mb):
				var promoted_id := stage.long_press_candidate_id()
				var promoted_origin := stage.long_press_candidate_origin()
				close_overlay()
				stage.apply_promoted_long_press_drag(promoted_id, promoted_origin, local_mb, true)
				get_viewport().set_input_as_handled()
				return
			stage.clear_long_press_drag_candidate()

	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_Z and key.ctrl_pressed:
		if _overlay == Overlay.NONE:
			get_viewport().set_input_as_handled()
			stage.undo_last_addition()
			return
	if key != null and key.pressed and not key.echo and not key.ctrl_pressed and not key.alt_pressed and not key.meta_pressed:
		if handle_workshop_hotkey(key.keycode):
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _overlay == Overlay.TASTING and _nickname != null and _nickname.has_focus():
			_nickname.release_focus()
		elif _overlay != Overlay.NONE:
			close_overlay()
		elif stage.has_active_gesture():
			stage.cancel_interactions(true)
			sfx.play(&"hover", 0.82, -19.0)
		else:
			_request_leave()


func handle_workshop_hotkey(keycode: Key) -> bool:
	if _overlay == Overlay.TASTING:
		return false
	if is_inside_tree():
		var focus_owner := get_viewport().gui_get_focus_owner()
		if focus_owner is LineEdit or focus_owner is TextEdit:
			return false
	if stage != null and (stage.has_active_gesture() or stage.mixing or stage.is_auto_tasting_pending()):
		return false
	match keycode:
		KEY_B:
			if _overlay == Overlay.BOOK:
				close_overlay()
			else:
				sfx.play(&"page", 1.02, -18.0)
				open_book()
			return true
		KEY_M:
			if _overlay == Overlay.MENU:
				close_overlay()
			else:
				sfx.play(&"page", 1.0, -18.0)
				open_menu()
			return true
		KEY_T:
			if _overlay == Overlay.TICKET:
				close_overlay()
			else:
				sfx.play(&"page", 1.08, -18.0)
				open_ticket()
			return true
		KEY_H:
			if _overlay == Overlay.NONE and stage != null:
				stage.trigger_calico_coach()
				return true
	return false

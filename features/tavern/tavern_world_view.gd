extends Control
class_name TavernWorldView

## 任务栏条带上的酒馆世界：分层绘制、命中、拖拽、工位提示和浮字。只读模拟状态。

signal object_clicked(object_id: String)
signal selection_changed(object_id: String)
signal drag_started(object_id: String)
signal drag_ended(object_id: String)
signal interior_requested

const INTERIOR_DOOR := "interior_door"
const SHOP := "shop"
const CLEANING := "cleaning"
const DRAG_THRESHOLD := 5.0
const EDGE: Color = Color("463428")
const HIGHLIGHT: Color = TavernTheme.GOLD
const HINT_SIZE := Vector2(86.0, 36.0)
const FLOAT_TIME: float = 1.8
const BUBBLE_BOX_H: float = 22.0
const BUBBLE_TAIL_H: float = 6.0
const BUBBLE_CANDIDATES: Array[Vector2] = [
	Vector2(0.0, 0.0),
	Vector2(0.0, -0.18),
	Vector2(0.0, 0.18),
	Vector2(0.0, -0.26),
	Vector2(0.0, 0.26),
	Vector2(1.0, 0.0),
	Vector2(1.0, -0.18),
	Vector2(1.0, 0.18),
]

var simulation: TavernSimulation
var art: TavernArt
## 建造模式：桌椅和装饰可选中、可横向拖动。
var edit_mode: bool = false
## 桌面窥屏收纳态：隐藏外场建筑与人物，让出 98% 桌面视野与点击穿透。
var peek_hidden: bool = false
var selected_id: String = ""
var hovered_id: String = ""
var shop_hovered: bool = false
var font: Font
## 最近一次整幅重绘的脚本耗时（微秒），供性能检查读取。
var draw_usec: int = 0
var _candidate: String = ""
var _pressed_at: Vector2 = Vector2.ZERO
var _offset: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _drag_attempted: bool = false
var _floaters: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _hearts: Array[Dictionary] = []
var _sales := preload("res://features/tavern/counter_sales_art.gd").new()
var _night: float = 1.0
var _rain_blend: float = 0.0
var _firefly_blend: float = 0.0
var _last_sale_clock: float = -10.0
var _pointer: Vector2 = Vector2(-1000.0, -1000.0)
var _bubble_style: StyleBoxFlat
var _tag_style: StyleBoxFlat
var _hint_style: StyleBoxFlat
var _hint_active_style: StyleBoxFlat


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = Vector2(simulation.layout.width if simulation != null else TavernLayout.DEFAULT_WIDTH, TavernLayout.HEIGHT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	font = TavernTheme.pixel_font()
	art = TavernArt.new()
	_bubble_style = TavernTheme.frame(TavernTheme.PAPER, TavernTheme.BRASS)
	_tag_style = TavernTheme.frame(TavernTheme.INK, TavernTheme.BRASS)
	_hint_style = TavernTheme.frame(TavernTheme.PANEL, TavernTheme.RIM)
	_hint_active_style = TavernTheme.frame(TavernTheme.PANEL_RAISED, HIGHLIGHT)
	_hint_active_style.set_border_width_all(2)
	if simulation != null:
		_night = 1.0 if simulation.is_night() else 0.0
		var w_now := simulation.current_weather()
		_rain_blend = 1.0 if w_now == "rain" else 0.0
		_firefly_blend = 1.0 if w_now == "firefly" else 0.0
		simulation.bonus_earned.connect(_on_bonus_vfx)
		simulation.cat_recruited.connect(_on_cat_recruited_vfx)
		simulation.cat_petted.connect(_on_cat_petted_vfx)
		simulation.cat_socialized.connect(_on_cat_socialized_vfx)
		simulation.vip_served.connect(_on_vip_served_vfx)
		if simulation.progress != null:
			simulation.progress.level_up.connect(_on_level_up_vfx)
			simulation.progress.reputation_up.connect(_on_reputation_up_vfx)
			simulation.progress.drink_infused.connect(_on_drink_infused_vfx)
	_sync_sales_constraints()


func _exit_tree() -> void:
	if simulation != null:
		if simulation.bonus_earned.is_connected(_on_bonus_vfx):
			simulation.bonus_earned.disconnect(_on_bonus_vfx)
		if simulation.cat_recruited.is_connected(_on_cat_recruited_vfx):
			simulation.cat_recruited.disconnect(_on_cat_recruited_vfx)
		if simulation.cat_petted.is_connected(_on_cat_petted_vfx):
			simulation.cat_petted.disconnect(_on_cat_petted_vfx)
		if simulation.cat_socialized.is_connected(_on_cat_socialized_vfx):
			simulation.cat_socialized.disconnect(_on_cat_socialized_vfx)
		if simulation.vip_served.is_connected(_on_vip_served_vfx):
			simulation.vip_served.disconnect(_on_vip_served_vfx)
		if simulation.progress != null:
			if simulation.progress.level_up.is_connected(_on_level_up_vfx):
				simulation.progress.level_up.disconnect(_on_level_up_vfx)
			if simulation.progress.reputation_up.is_connected(_on_reputation_up_vfx):
				simulation.progress.reputation_up.disconnect(_on_reputation_up_vfx)
			if simulation.progress.drink_infused.is_connected(_on_drink_infused_vfx):
				simulation.progress.drink_infused.disconnect(_on_drink_infused_vfx)


func set_peek_hidden(hidden: bool) -> void:
	if peek_hidden == hidden:
		return
	peek_hidden = hidden
	cancel_pointer()
	visible = not hidden
	mouse_filter = Control.MOUSE_FILTER_IGNORE if hidden else Control.MOUSE_FILTER_STOP
	queue_redraw()


func _physical_scale() -> Vector2:
	if DisplayServer.get_name() != "headless" and is_inside_tree():
		var win := get_window()
		if win != null and win.size.x > 0 and win.size.y > 0 and size.x > 0.0 and size.y > 0.0:
			return Vector2(float(win.size.x) / size.x, float(win.size.y) / size.y)
	return Vector2.ONE


func _overlay_ui_scale() -> Vector2:
	var px := _physical_scale()
	if px.y < 0.99 or px.x < 0.99:
		var max_z: float = (TavernLayout.HEIGHT - 4.0) / 136.0
		return Vector2(clampf(1.0 / maxf(0.1, px.x), 1.0, max_z), clampf(1.0 / maxf(0.1, px.y), 1.0, max_z))
	return Vector2.ONE


func _snap_overlay_pos(p: Vector2) -> Vector2:
	var px := _physical_scale()
	return Vector2(roundf(p.x * px.x) / maxf(0.1, px.x), roundf(p.y * px.y) / maxf(0.1, px.y))


func _sync_sales_constraints() -> void:
	var c_rect: Rect2 = object_bounds(CLEANING) if simulation != null else Rect2()
	_sales.set_layout_constraints(size.x, _panel_block, _overlay_ui_scale(), _physical_scale(), c_rect)


func set_canvas_width(width: float) -> void:
	size = Vector2(width, TavernLayout.HEIGHT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sync_sales_constraints()


var _panel_block: Rect2 = Rect2()
var _hud_blocks: Array[Rect2] = []
var _bubble_slots: Dictionary = {}
var _resolved_bubbles: Array[Dictionary] = []
var _resolved_bubble_by_person: Dictionary = {}


func set_panel_occlusion_rect(panel_rect: Rect2) -> void:
	_panel_block = panel_rect
	_sync_sales_constraints()
	queue_redraw()


func set_hud_occlusion_rects(rects: Array[Rect2]) -> void:
	_hud_blocks = rects.duplicate()
	queue_redraw()


func active_door_sign_rect() -> Rect2:
	if simulation == null or edit_mode or not interior_requested.has_connections():
		return Rect2()
	var ui_s := _overlay_ui_scale()
	var scaled_sz := Vector2(46.0, 20.0) * ui_s
	var shop_origin: Vector2 = simulation.layout.shop_bounds().position.round()
	var raw_pos := shop_origin + Vector2(68.0, 146.0) - scaled_sz * 0.5
	raw_pos.y = minf(raw_pos.y, size.y - scaled_sz.y - 2.0)
	var plaque_pos := _snap_overlay_pos(raw_pos)
	return Rect2(plaque_pos, scaled_sz).grow(1.0)


func active_lamp_strip_rect() -> Rect2:
	if simulation == null:
		return Rect2()
	var first: Vector2 = (simulation.layout.shop_bounds().position.round() + Vector2(46.0, 23.0)).round()
	return Rect2(first - Vector2(7.0, 7.0), Vector2(58.0, 14.0))


func active_service_sign_rects() -> Array[Rect2]:
	if simulation == null or _dragged_cat() != null:
		return []
	var no_bar: bool = simulation.open_bar_slots() == 0
	var no_table: bool = simulation.layout.sets.is_empty()
	if not no_bar and not no_table:
		return []
	var ui_s := _overlay_ui_scale()
	var shop_pos: Vector2 = simulation.layout.shop_bounds().position.round()
	if no_bar:
		var base_sz := Vector2(110.0, 22.0)
		var pos := _snap_overlay_pos(shop_pos + Vector2(225.0, 85.0) - base_sz * ui_s * 0.5)
		return [Rect2(pos, base_sz * ui_s).grow(1.0)]
	var base_ts := Vector2(96.0, 20.0)
	var t_pos := _snap_overlay_pos(shop_pos + Vector2(270.0, 85.0) - base_ts * ui_s * 0.5)
	return [Rect2(t_pos, base_ts * ui_s).grow(1.0)]


func active_cleaning_alert_rect() -> Rect2:
	if simulation == null or _dragged_cat() != null or simulation.station_cat("clean_0") != null:
		return Rect2()
	if int(ExteriorHudPresenter.live_seat_counts(simulation)["dirty"]) <= 0:
		return Rect2()
	return _cleaning_alert_rect(object_bounds(CLEANING))


func active_bubble_entries() -> Array[Dictionary]:
	return _compute_visible_bubbles(DisplayServer.get_name() == "headless")


func active_bubble_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for item: Dictionary in active_bubble_entries():
		rects.append(item["rect"] as Rect2)
	return rects


func active_receipt_rects() -> Array[Rect2]:
	if simulation == null:
		return []
	_sync_sales_constraints()
	return _sales.active_receipt_rects(simulation.layout.shop_bounds().position.round(), simulation.clock)


func is_dragging() -> bool:
	return _dragging


## 指针在画布里的位置。透明穿透窗口只在可交互区域内收到鼠标事件，所以从屏幕坐标换算。
func pointer_position() -> Vector2:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return _pointer
	var window: Window = get_window()
	if window.mode == Window.MODE_MINIMIZED or window.size.x <= 0 or window.size.y <= 0:
		return Vector2(-1000.0, -1000.0)
	var local: Vector2 = Vector2(DisplayServer.mouse_get_position() - window.position) * size / Vector2(window.size)
	return local - global_position


## 测试可直接设置指针位置。
func set_pointer_for_test(point: Vector2) -> void:
	_pointer = point


func _process(delta: float) -> void:
	if simulation == null:
		return
	if not _candidate.is_empty() and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and DisplayServer.get_name() != "headless":
		cancel_pointer()
	if DisplayServer.get_name() != "headless" and is_inside_tree() and get_window().mode == Window.MODE_MINIMIZED:
		return
	_pointer = pointer_position()
	var inside: bool = Rect2(Vector2.ZERO, size).has_point(_pointer)
	simulation.set_pointer(_pointer, inside and not _dragging)
	hovered_id = hit_test(_pointer) if inside else ""
	shop_hovered = inside and simulation.layout.shop_bounds().grow(4.0).has_point(_pointer)
	if inside:
		for drop: Dictionary in simulation.drops.duplicate():
			if absf(float(drop["x"]) - _pointer.x) < 16.0 and _pointer.y > TavernLayout.GROUND - 34.0 and float(drop["age"]) > 0.25:
				simulation.collect_drop(int(drop["id"]))
	var draggable: bool = simulation.can_drag(hovered_id, edit_mode)
	mouse_default_cursor_shape = Control.CURSOR_MOVE if _dragging or (edit_mode and draggable) else (Control.CURSOR_POINTING_HAND if not hovered_id.is_empty() else Control.CURSOR_ARROW)
	if texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sync_sales_constraints()
	_night = move_toward(_night, 1.0 if simulation.is_night() else 0.0, delta / 6.0)
	var w_target := simulation.current_weather()
	_rain_blend = move_toward(_rain_blend, 1.0 if w_target == "rain" else 0.0, delta / 2.2)
	_firefly_blend = move_toward(_firefly_blend, 1.0 if w_target == "firefly" else 0.0, delta / 2.2)
	_sales.update(simulation.clock)
	for index: int in range(_floaters.size() - 1, -1, -1):
		_floaters[index]["time"] = float(_floaters[index]["time"]) - delta
		if float(_floaters[index]["time"]) <= 0.0:
			_floaters.remove_at(index)
	for s_idx: int in range(_sparks.size() - 1, -1, -1):
		var sp: Dictionary = _sparks[s_idx]
		sp["left"] = float(sp["left"]) - delta
		if float(sp["left"]) <= 0.0:
			_sparks.remove_at(s_idx)
		else:
			var vel: Vector2 = sp["vel"] as Vector2
			sp["pos"] = (sp["pos"] as Vector2) + vel * delta
			sp["vel"] = Vector2(vel.x * 0.96, vel.y + 84.0 * delta)
	for h_idx: int in range(_hearts.size() - 1, -1, -1):
		_hearts[h_idx]["left"] = float(_hearts[h_idx]["left"]) - delta
		if float(_hearts[h_idx]["left"]) <= 0.0:
			_hearts.remove_at(h_idx)
	queue_redraw()


# --- 浮字 ---------------------------------------------------------------------

func _add_floater(text: String, point: Vector2, color: Color, material: String = "") -> void:
	# 同一位置连续出现的浮字向上错开，避免叠在一起。
	var position: Vector2 = point
	for entry: Dictionary in _floaters:
		if absf((entry["position"] as Vector2).x - position.x) < 60.0 and float(entry["time"]) > FLOAT_TIME - 0.5:
			position.y -= 14.0
	_floaters.append({"text": text, "position": position, "time": FLOAT_TIME, "color": color, "material": material})
	if _floaters.size() > 24:
		_floaters.pop_front()


func show_reward(amount: int, xp: int, point: Vector2) -> void:
	_last_sale_clock = simulation.clock if simulation != null else 0.0
	_sales.record(simulation, amount, xp, point)


func sale_flash_left() -> float:
	if simulation == null or _last_sale_clock < 0.0 or simulation.clock < _last_sale_clock:
		return 0.0
	return maxf(0.0, 0.85 - (simulation.clock - _last_sale_clock))


func sale_flash_active() -> bool:
	return sale_flash_left() > 0.01


func has_roof_reputation_beacon() -> bool:
	if simulation == null or simulation.progress == null:
		return false
	return simulation.progress.demo_cleared or simulation.progress.reputation_rank() > 0


func table_ambience_state(set_id: String) -> Dictionary:
	var result := {
		"left_occupied": false,
		"right_occupied": false,
		"left_vip": false,
		"right_vip": false,
		"dual_drinking": false,
	}
	if simulation == null or not simulation.layout.sets.has(set_id):
		return result
	var full_cups: int = 0
	for index: int in 2:
		var seat_id: String = "%s:%d" % [set_id, index]
		var seat: Dictionary = simulation.layout.seat(seat_id)
		var occ: TavernPerson = simulation.people.get(str(seat.get("occupant", ""))) as TavernPerson
		if occ != null and not occ.is_cat() and occ.state in TavernArt.SEATED_STATES:
			if index == 0:
				result["left_occupied"] = true
				result["left_vip"] = occ.is_vip()
			else:
				result["right_occupied"] = true
				result["right_vip"] = occ.is_vip()
			if str(seat.get("cup", "none")) == "full":
				full_cups += 1
	result["dual_drinking"] = bool(result["left_occupied"]) and bool(result["right_occupied"]) and full_cups == 2
	return result


func show_tip(amount: int, point: Vector2) -> void:
	_add_floater("+%d" % amount, point, Color(1.0, 0.94, 0.7), "__coin__")


func show_material(material: String, point: Vector2) -> void:
	_add_floater("+1", point + Vector2(0.0, -18.0), Color(0.86, 0.98, 0.84), material)


func active_spark_count() -> int:
	return _sparks.size()


func active_heart_count() -> int:
	return _hearts.size()


func _on_cat_petted_vfx(person_id: String, _point: Vector2) -> void:
	for i: int in 3:
		_hearts.append({
			"person_id": person_id,
			"dx": float((i - 1) * 7),
			"left": 0.95 + float(i) * 0.14,
			"dur": 1.15,
			"gold": (i == 1),
		})
	while _hearts.size() > 24:
		_hearts.pop_front()


func _on_cat_socialized_vfx(cat_a_id: String, cat_b_id: String, _mid: Vector2) -> void:
	_hearts.append({"person_id": cat_a_id, "dx": 4.0, "left": 1.05, "dur": 1.05, "gold": false})
	_hearts.append({"person_id": cat_b_id, "dx": -4.0, "left": 1.15, "dur": 1.15, "gold": true})
	while _hearts.size() > 24:
		_hearts.pop_front()


func _on_vip_served_vfx(_vip_id: String, _drink_id: String, wish_unlocked: bool, point: Vector2) -> void:
	if wish_unlocked and simulation != null:
		spawn_celebration_burst(point, 14, TavernTheme.GOLD, TavernTheme.NEON_PINK)


func _on_reputation_up_vfx(_rank: int) -> void:
	if simulation != null and not peek_hidden:
		spawn_celebration_burst(simulation.layout.shop_bounds().get_center(), 16, TavernTheme.GOLD, TavernTheme.NEON_PINK)


func spawn_celebration_burst(center: Vector2, count: int = 12, primary: Color = TavernTheme.GOLD, secondary: Color = TavernTheme.CYAN) -> void:
	var shop_r: Rect2 = simulation.layout.shop_bounds() if simulation != null else Rect2(0, 0, size.x, size.y)
	var origin := Vector2(
		clampf(center.x, shop_r.position.x + 18.0, shop_r.end.x - 18.0),
		clampf(center.y, shop_r.position.y + 18.0, TavernLayout.GROUND - 14.0)
	)
	for i: int in count:
		var ang: float = -PI * 0.12 - (float(i) / maxf(1.0, float(count - 1))) * PI * 0.76
		var spd: float = 34.0 + float((i * 19) % 32)
		var col: Color = primary if i % 2 == 0 else (secondary if i % 3 != 0 else TavernTheme.NEON_PINK)
		_sparks.append({
			"pos": origin,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"color": col,
			"left": 0.62 + float(i % 4) * 0.08,
			"dur": 0.78,
			"cross": (i % 3 == 0),
		})
	while _sparks.size() > 48:
		_sparks.pop_front()


func _on_bonus_vfx(extra: int, material: String, count: int, point: Vector2) -> void:
	_sales.add_bonus(extra, material, count, point)
	if extra > 0 and simulation != null:
		var lamp_pt := simulation.layout.shop_bounds().position + Vector2(68.0, 28.0)
		spawn_celebration_burst(lamp_pt, 14, TavernTheme.NEON_PINK, TavernTheme.GOLD)


func _on_cat_recruited_vfx(_person_id: String) -> void:
	if simulation != null:
		var door_pt := simulation.layout.shop_bounds().position + Vector2(82.0, 118.0)
		spawn_celebration_burst(door_pt, 12, TavernTheme.CYAN, TavernTheme.GOLD)


func _on_level_up_vfx(_level: int) -> void:
	if simulation != null:
		var sign_pt := simulation.layout.shop_bounds().position + Vector2(196.0, 56.0)
		spawn_celebration_burst(sign_pt, 16, TavernTheme.GOLD, TavernTheme.CYAN)


func _on_drink_infused_vfx(drink_id: String, _stars: int) -> void:
	if simulation != null:
		var bar_pt := simulation.layout.shop_bounds().position + Vector2(226.0, 96.0)
		spawn_celebration_burst(bar_pt, 12, _drink_color(drink_id).lightened(0.30), TavernTheme.GOLD)


# --- 位置与范围 ---------------------------------------------------------------

func _behind_counter(person: TavernPerson) -> bool:
	return person.is_cat() and person.at_station and person.cat.station.begins_with("bar")


func counter_surface_y() -> float:
	return simulation.layout.shop_bounds().position.y + TavernArt.COUNTER_SURFACE_Y


## 人物脚底的绘制位置。调酒位上的猫站在柜台后面，露出半身。
func _feet(person: TavernPerson) -> Vector2:
	if _behind_counter(person):
		var height: float = float(CastCatalog.profile(person.profile_id)["height"])
		return Vector2(person.position.x, counter_surface_y() + height - clampf(height * 0.62, 45.0, 65.0))
	return person.position - Vector2(0.0, person.lift)


func object_position(id: String) -> Vector2:
	var person: TavernPerson = simulation.people.get(id) as TavernPerson
	if person != null:
		return person.position
	if simulation.layout.sets.has(id):
		return Vector2(float(simulation.layout.sets[id]["x"]), TavernLayout.GROUND)
	if simulation.layout.decor.has(id):
		return Vector2(float(simulation.layout.decor[id]["x"]), TavernLayout.GROUND)
	return Vector2.ZERO


func person_bounds(person: TavernPerson) -> Rect2:
	var bounds: Rect2 = art.body_bounds(person)
	bounds = Rect2(_feet(person) + bounds.position, bounds.size).grow(3.0)
	if _behind_counter(person):
		var shop: Rect2 = simulation.layout.shop_bounds()
		return bounds.intersection(Rect2(shop.position, Vector2(shop.size.x, TavernArt.COUNTER_FRONT.position.y)))
	return bounds


func object_bounds(id: String) -> Rect2:
	var layout: TavernLayout = simulation.layout
	match id:
		INTERIOR_DOOR: return Rect2(layout.shop_bounds().position + TavernArt.DOOR_RECT.position, TavernArt.DOOR_RECT.size)
		SHOP: return layout.shop_bounds()
		CLEANING: return Rect2(layout.clean_x() - TavernLayout.CLEAN_HALF, TavernLayout.GROUND - TavernPropArt.CLEANING_HEIGHT, TavernLayout.CLEAN_HALF * 2.0, TavernPropArt.CLEANING_HEIGHT)
	var person: TavernPerson = simulation.people.get(id) as TavernPerson
	if person != null:
		return person_bounds(person)
	if layout.sets.has(id):
		var x: float = float(layout.sets[id]["x"])
		var height: float = TavernPropArt.TABLE_SET_HEIGHT if int(layout.sets[id]["look"]) < 2 else TavernPropArt.TABLE_SET_HEIGHT + 8.0
		return Rect2(x - TavernLayout.SET_HALF, TavernLayout.GROUND - height, TavernLayout.SET_HALF * 2.0, height)
	if layout.decor.has(id):
		return TavernPropArt.decor_bounds(id, float(layout.decor[id]["x"]))
	return Rect2()


func _speaker_head_top(person: TavernPerson) -> float:
	var height: float = float(CastCatalog.profile(person.profile_id)["height"])
	if _behind_counter(person):
		return counter_surface_y() - clampf(height * 0.62, 45.0, 65.0) - 2.0
	if art != null and art.frames.has(person.profile_id):
		var regions: Array = art.frames[person.profile_id]
		if regions.size() >= 4:
			var canonical_pose: int = 3 if (not person.is_cat() and person.state in TavernArt.SEATED_STATES) else 0
			var reg: Rect2 = regions[canonical_pose] as Rect2
			var canonical_h: float = roundf(reg.size.y * height / float(art.source_heights[person.profile_id]))
			return _feet(person).y - canonical_h
	return _feet(person).y - art.draw_size(person).y


func _bubble_base_width(speech: String) -> float:
	var text_width: float = font.get_string_size(speech, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	return clampf(roundf(text_width + 16.0), 36.0, 224.0)


func _candidate_bubble_rect(base_w: float, head_x: float, head_y: float, lane: int, bias: float, ui_s: Vector2) -> Rect2:
	var box_sz := Vector2(base_w, BUBBLE_BOX_H) * ui_s
	var total_sz := Vector2(box_sz.x, (BUBBLE_BOX_H + BUBBLE_TAIL_H) * ui_s.y)
	var raw_x: float = head_x - box_sz.x * (0.5 - bias)
	var x: float = clampf(raw_x, 4.0, maxf(4.0, size.x - box_sz.x - 4.0))
	var y: float = (head_y - total_sz.y - 2.0 * ui_s.y) if lane == 0 else (head_y - total_sz.y * 2.0 - 6.0 * ui_s.y)
	return Rect2(_snap_overlay_pos(Vector2(x, y)), total_sz)


func _bubble_slot_fits(
	rect: Rect2,
	head_x: float,
	head_y: float,
	lane: int,
	ui_s: Vector2,
	forbidden: Array[Rect2],
	placed_rects: Array[Rect2]
) -> bool:
	var canvas_inner := Rect2(Vector2(2.0, 2.0), Vector2(maxf(4.0, size.x - 4.0), maxf(4.0, size.y - 4.0)))
	if not canvas_inner.encloses(rect):
		return false
	var margin_x: float = minf(14.0 * ui_s.x, rect.size.x * 0.34)
	if head_x < rect.position.x + margin_x or head_x > rect.end.x - margin_x:
		return false
	for f_rect: Rect2 in forbidden:
		if f_rect.size.x > 0.0 and f_rect.size.y > 0.0 and rect.intersects(f_rect.grow(1.5)):
			return false
	for p_rect: Rect2 in placed_rects:
		if rect.intersects(p_rect.grow(2.0)):
			return false
	if lane > 0:
		var stem_h: float = maxf(0.0, head_y - rect.end.y - 2.0)
		if stem_h > 1.0:
			var stem_col := Rect2(Vector2(head_x - 3.0 * ui_s.x, rect.end.y), Vector2(6.0 * ui_s.x, stem_h))
			for p_rect: Rect2 in placed_rects:
				if stem_col.intersects(p_rect):
					return false
			for f_rect: Rect2 in forbidden:
				if f_rect.size.x > 0.0 and f_rect.size.y > 0.0 and stem_col.intersects(f_rect):
					return false
	return true


func _collect_static_bubble_forbidden_rects() -> Array[Rect2]:
	var blocks: Array[Rect2] = []
	for h_rect: Rect2 in _hud_blocks:
		if h_rect.size.x > 0.0 and h_rect.size.y > 0.0:
			blocks.append(h_rect)
	if _panel_block.size.x > 0.0 and _panel_block.size.y > 0.0:
		blocks.append(_panel_block)
	blocks.append_array(active_receipt_rects())
	blocks.append_array(active_floater_rects())
	blocks.append_array(active_service_sign_rects())
	var clean_alert := active_cleaning_alert_rect()
	if clean_alert.size.x > 0.0:
		blocks.append(clean_alert)
	var door_sign := active_door_sign_rect()
	if door_sign.size.x > 0.0:
		blocks.append(door_sign)
	var lamps := active_lamp_strip_rect()
	if lamps.size.x > 0.0:
		blocks.append(lamps)
	return blocks


func _compute_visible_bubbles(commit_shown: bool = false) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var by_person: Dictionary = {}
	if simulation == null or art == null or font == null:
		_resolved_bubbles = results
		_resolved_bubble_by_person = by_person
		return results
	if _dragging or _dragged_cat() != null:
		_resolved_bubbles = results
		_resolved_bubble_by_person = by_person
		return results

	var live_keys: Dictionary = {}
	var candidates: Array[Dictionary] = []
	for person: TavernPerson in simulation.people.values():
		if person.dragging or person.speech.is_empty():
			continue
		var key: String = person.id + "|" + person.speech
		live_keys[key] = true
		if not _bubble_slots.has(key):
			_bubble_slots[key] = {
				"first_clock": simulation.clock,
				"shown": false,
				"retired": false,
				"lane": 0,
				"bias": 0.0,
			}
		var slot_state: Dictionary = _bubble_slots[key]
		if bool(slot_state["retired"]):
			continue
		var cls: Dictionary = ExteriorHudPresenter.classify_person_speech(simulation, person)
		var prio: int = int(cls["priority"])
		if prio <= 0:
			continue
		candidates.append({
			"key": key,
			"person": person,
			"priority": prio,
			"reason_key": str(cls["reason_key"]),
			"shown": bool(slot_state["shown"]),
			"first_clock": float(slot_state["first_clock"]),
		})

	for old_key: String in _bubble_slots.keys():
		if not live_keys.has(old_key):
			_bubble_slots.erase(old_key)

	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa: int = int(a["priority"])
		var pb: int = int(b["priority"])
		if pa != pb:
			return pa > pb
		var sa: bool = bool(a["shown"])
		var sb: bool = bool(b["shown"])
		if sa != sb:
			return sa
		var ca: float = float(a["first_clock"])
		var cb: float = float(b["first_clock"])
		if not is_equal_approx(ca, cb):
			return ca < cb
		return str((a["person"] as TavernPerson).id) < str((b["person"] as TavernPerson).id)
	)

	var ui_s := _overlay_ui_scale()
	var static_forbidden: Array[Rect2] = _collect_static_bubble_forbidden_rects()
	var hover_person_rect := Rect2()
	if not hovered_id.is_empty() and simulation.people.has(hovered_id):
		hover_person_rect = _raw_tag_rect(hovered_id)
	var placed_rects: Array[Rect2] = []
	var used_reasons: Dictionary = {}
	var max_visible: int = 3 if size.x >= 1600.0 else 2

	for item: Dictionary in candidates:
		var key: String = str(item["key"])
		var person: TavernPerson = item["person"] as TavernPerson
		var prio: int = int(item["priority"])
		var r_key: String = str(item["reason_key"])
		var slot_state: Dictionary = _bubble_slots[key]
		var was_shown: bool = bool(slot_state["shown"])

		if not r_key.is_empty() and used_reasons.has(r_key):
			if was_shown and commit_shown:
				slot_state["retired"] = true
			continue
		if prio < 4 and placed_rects.size() >= max_visible:
			if was_shown and commit_shown:
				slot_state["retired"] = true
			continue

		var forbidden: Array[Rect2] = static_forbidden.duplicate()
		if hover_person_rect.size.x > 0.0 and person.id != hovered_id:
			forbidden.append(hover_person_rect)

		var base_w: float = _bubble_base_width(person.speech)
		var head_x: float = _feet(person).x
		var head_y: float = _speaker_head_top(person)

		if was_shown:
			var locked_lane: int = int(slot_state["lane"])
			var locked_bias: float = float(slot_state["bias"])
			var locked_rect := _candidate_bubble_rect(base_w, head_x, head_y, locked_lane, locked_bias, ui_s)
			if _bubble_slot_fits(locked_rect, head_x, head_y, locked_lane, ui_s, forbidden, placed_rects):
				placed_rects.append(locked_rect)
				if not r_key.is_empty():
					used_reasons[r_key] = true
				var entry_locked := {
					"key": key,
					"person": person,
					"rect": locked_rect,
					"base_w": base_w,
					"head_x": head_x,
					"head_y": head_y,
					"lane": locked_lane,
					"bias": locked_bias,
					"priority": prio,
					"reason_key": r_key,
				}
				results.append(entry_locked)
				by_person[person.id] = locked_rect
			elif commit_shown:
				slot_state["retired"] = true
		else:
			if prio <= 2 and person.speech_left < 0.85:
				continue
			var look_dx: float = 0.0
			if prio <= 2 and person.walking and absf(person.target.x - person.position.x) > 2.0:
				var dir_x: float = signf(person.target.x - person.position.x)
				look_dx = dir_x * minf(absf(person.target.x - person.position.x), person.walk_speed() * person.pace * 0.45)

			var chosen_lane: int = -1
			var chosen_bias: float = 0.0
			var chosen_rect := Rect2()
			for cand: Vector2 in BUBBLE_CANDIDATES:
				var c_lane: int = roundi(cand.x)
				var c_bias: float = cand.y
				var c_rect := _candidate_bubble_rect(base_w, head_x, head_y, c_lane, c_bias, ui_s)
				if not _bubble_slot_fits(c_rect, head_x, head_y, c_lane, ui_s, forbidden, placed_rects):
					continue
				if absf(look_dx) > 1.0:
					var future_hx: float = head_x + look_dx
					var f_rect := _candidate_bubble_rect(base_w, future_hx, head_y, c_lane, c_bias, ui_s)
					var empty_placed: Array[Rect2] = []
					if not _bubble_slot_fits(f_rect, future_hx, head_y, c_lane, ui_s, static_forbidden, empty_placed):
						continue
				chosen_lane = c_lane
				chosen_bias = c_bias
				chosen_rect = c_rect
				break

			if chosen_lane >= 0:
				if commit_shown:
					slot_state["shown"] = true
					slot_state["lane"] = chosen_lane
					slot_state["bias"] = chosen_bias
				placed_rects.append(chosen_rect)
				if not r_key.is_empty():
					used_reasons[r_key] = true
				var entry_new := {
					"key": key,
					"person": person,
					"rect": chosen_rect,
					"base_w": base_w,
					"head_x": head_x,
					"head_y": head_y,
					"lane": chosen_lane,
					"bias": chosen_bias,
					"priority": prio,
					"reason_key": r_key,
				}
				results.append(entry_new)
				by_person[person.id] = chosen_rect

	_resolved_bubbles = results
	_resolved_bubble_by_person = by_person
	return results


func _bubble_rect(person: TavernPerson) -> Rect2:
	if _resolved_bubble_by_person.has(person.id):
		return _resolved_bubble_by_person[person.id] as Rect2
	var ui_s := _overlay_ui_scale()
	return _candidate_bubble_rect(_bubble_base_width(person.speech), _feet(person).x, _speaker_head_top(person), 0, 0.0, ui_s)


func _tag_text(id: String) -> String:
	var person: TavernPerson = simulation.people.get(id) as TavernPerson
	if person == null:
		return ""
	if person.is_cat():
		var purr_mark := "·呼噜中" if person.cat.is_purring() else ""
		return "%s(%s) %d级·%s%s" % [person.cat.name, person.cat.personality_title(), person.cat.level(), ExteriorHudPresenter.station_short(person.cat.station), purr_mark]
	if person.is_vip():
		return "熟客·%s（%s）" % [person.display_name(), TavernCatalog.TIER_NAMES[clampi(person.tier, 0, 2)]]
	return "%s · %s" % [person.display_name(), TavernCatalog.TIER_NAMES[clampi(person.tier, 0, 2)]]


func _raw_tag_rect(id: String) -> Rect2:
	var text: String = _tag_text(id)
	if text.is_empty():
		return Rect2()
	var ui_s := _overlay_ui_scale()
	var person: TavernPerson = simulation.people[id] as TavernPerson
	var extra_icon: float = 18.0 if (person.is_cat() or person.is_vip()) else 0.0
	var base_w: float = roundf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 14.0 + extra_icon)
	var scaled_sz := Vector2(base_w, 20.0) * ui_s
	var bounds: Rect2 = person_bounds(person)
	var origin := Vector2(clampf(bounds.get_center().x - scaled_sz.x * 0.5, 2.0, maxf(2.0, size.x - scaled_sz.x - 2.0)), maxf(2.0, bounds.position.y - scaled_sz.y - 2.0))
	return Rect2(_snap_overlay_pos(origin), scaled_sz)


func _tag_rect(id: String) -> Rect2:
	var raw := _raw_tag_rect(id)
	if raw.size.x <= 0.0:
		return raw
	if _resolved_bubble_by_person.has(id):
		var b_rect: Rect2 = _resolved_bubble_by_person[id] as Rect2
		if raw.intersects(b_rect.grow(1.0)):
			var above_y: float = b_rect.position.y - raw.size.y - 2.0
			if above_y >= 2.0:
				raw.position = _snap_overlay_pos(Vector2(raw.position.x, above_y))
	return raw


func _build_station_hint_entries(held: TavernPerson) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if held == null or simulation == null:
		return entries
	var ui_s := _overlay_ui_scale()
	var target: String = simulation.drop_station()
	var bar_indices: Array[int] = []
	for hint: Dictionary in simulation.station_hints():
		var station: String = str(hint["id"])
		var active: bool = station == target
		var locked: bool = bool(hint["locked"])
		var x: float = float(hint["x"])
		var slot_title := ExteriorHudPresenter.station_short(station)
		var line1 := ""
		var line2 := ""
		var note_col := TavernTheme.SAGE
		if locked:
			line1 = slot_title
			line2 = "%d级后开放" % int(hint["level"])
			note_col = TavernTheme.MUTED
		else:
			var skill: String = str(hint["skill"])
			var prefix := "1号窗" if station == "bar_0" else ("2号窗" if station == "bar_1" else "保洁位")
			line1 = "%s ×%.2f" % [prefix, held.cat.work_speed(skill)]
			var occupant: String = str(hint["occupant"])
			if occupant.is_empty():
				var will_reopen: bool = station.begins_with("bar") and simulation.open_bar_slots() == 0
				line2 = "+上岗复开" if will_reopen else "+空位上岗"
				note_col = TavernTheme.GOLD if will_reopen else TavernTheme.SAGE
			elif occupant == held.cat.name:
				line2 = "✓保持在岗"
				note_col = TavernTheme.CYAN
			else:
				line2 = "↺替" + occupant
				note_col = TavernTheme.GOLD
		var w1: float = 19.0 + font.get_string_size(line1, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 6.0
		var w2: float = 6.0 + font.get_string_size(line2, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 6.0
		var base_sz := Vector2(roundf(clampf(maxf(HINT_SIZE.x, maxf(w1, w2)), HINT_SIZE.x, 176.0)), HINT_SIZE.y)
		var scaled_sz := base_sz * ui_s
		var top: float = simulation.layout.shop_bounds().position.y - scaled_sz.y - 4.0
		if station == "clean_0":
			top = TavernLayout.GROUND - TavernPropArt.CLEANING_HEIGHT - scaled_sz.y - 6.0
		var left_x: float = clampf(x - scaled_sz.x * 0.5, 2.0, maxf(2.0, size.x - scaled_sz.x - 2.0))
		if station.begins_with("bar"):
			bar_indices.append(entries.size())
		entries.append({
			"id": station,
			"x": x,
			"active": active,
			"locked": locked,
			"line1": line1,
			"line2": line2,
			"note_col": note_col,
			"base_size": base_sz,
			"rect": Rect2(_snap_overlay_pos(Vector2(left_x, top)), scaled_sz),
		})
	if bar_indices.size() == 2:
		var r0: Rect2 = entries[bar_indices[0]]["rect"]
		var r1: Rect2 = entries[bar_indices[1]]["rect"]
		var max_right: float = size.x - 2.0
		if _panel_block.size.x > 0.0 and _panel_block.position.x > simulation.layout.shop_bounds().position.x:
			max_right = minf(max_right, _panel_block.position.x - 4.0)
		if r0.end.x + 4.0 > r1.position.x:
			var mid: float = (float(entries[bar_indices[0]]["x"]) + float(entries[bar_indices[1]]["x"])) * 0.5
			r0.position.x = mid - 2.0 - r0.size.x
			r1.position.x = mid + 2.0
		if r1.end.x > max_right:
			var shift_left: float = r1.end.x - max_right
			r1.position.x -= shift_left
			if r0.end.x + 4.0 > r1.position.x:
				r0.position.x = r1.position.x - 4.0 - r0.size.x
		if r0.position.x < 2.0:
			r0.position.x = 2.0
			if r1.position.x < r0.end.x + 4.0:
				r1.position.x = minf(size.x - r1.size.x - 2.0, r0.end.x + 4.0)
		r0.position = _snap_overlay_pos(r0.position)
		r1.position = _snap_overlay_pos(r1.position)
		entries[bar_indices[0]]["rect"] = r0
		entries[bar_indices[1]]["rect"] = r1
	return entries


func active_station_hint_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var held: TavernPerson = _dragged_cat()
	if held != null:
		for item: Dictionary in _build_station_hint_entries(held):
			rects.append(item["rect"] as Rect2)
	return rects


func _floater_bounds(entry: Dictionary) -> Rect2:
	var ui_s := _overlay_ui_scale()
	var age: float = FLOAT_TIME - float(entry["time"])
	var txt: String = str(entry["text"])
	var mat_tag: String = str(entry["material"])
	var txt_w: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var left_pad: float = (18.0 if mat_tag == "__coin__" else (14.0 if not mat_tag.is_empty() else 2.0)) * ui_s.x
	var total_w: float = left_pad + (txt_w + 4.0) * ui_s.x
	var total_h: float = 18.0 * ui_s.y
	var raw_pt: Vector2 = (entry["position"] as Vector2) - Vector2(0.0, age * 18.0)
	var max_x: float = size.x - (txt_w + 4.0) * ui_s.x - 2.0
	if _panel_block.size.x > 0.0 and _panel_block.position.x > simulation.layout.shop_bounds().position.x:
		if raw_pt.x + (txt_w + 4.0) * ui_s.x > _panel_block.position.x and raw_pt.x - left_pad < _panel_block.end.x:
			max_x = minf(max_x, _panel_block.position.x - (txt_w + 6.0) * ui_s.x)
	var clamped_x: float = clampf(raw_pt.x, left_pad + 2.0, maxf(left_pad + 2.0, max_x))
	var clamped_y: float = clampf(raw_pt.y, 15.0 * ui_s.y, size.y - 4.0)
	var top_left := _snap_overlay_pos(Vector2(clamped_x - left_pad, clamped_y - 14.0 * ui_s.y))
	return Rect2(top_left, Vector2(total_w, total_h))


func active_floater_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for entry: Dictionary in _floaters:
		rects.append(_floater_bounds(entry))
	return rects


func _butterfly_point(person: TavernPerson) -> Vector2:
	var head: Vector2 = person.position + Vector2(0.0, -float(CastCatalog.profile(person.profile_id)["height"]) * 0.8)
	var reach: Vector2 = (person.react_point - head).limit_length(52.0)
	return head + reach + Vector2(sin(simulation.clock * 5.0) * 5.0, cos(simulation.clock * 7.0) * 4.0 - 6.0)


func _dragged_cat() -> TavernPerson:
	var person: TavernPerson = simulation.people.get(simulation.dragged_object) as TavernPerson
	return person if person != null and person.is_cat() else null


## 所有需要显示和接收鼠标的矩形。窗口控制器把它们合并成一条立在地面线上的天际线。
func interaction_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if peek_hidden or not visible or simulation == null or art == null:
		return rects
	var layout: TavernLayout = simulation.layout
	rects.append(layout.shop_bounds().grow(6.0))
	_sales.add_bounds(layout.shop_bounds().position, rects)
	var clean_bounds: Rect2 = object_bounds(CLEANING)
	rects.append(clean_bounds.grow(6.0))
	var clean_alert_r := active_cleaning_alert_rect()
	if clean_alert_r.size.x > 0.0:
		rects.append(clean_alert_r.grow(3.0))
	for id: String in layout.sets:
		rects.append(object_bounds(id).grow(8.0))
	for id: String in layout.decor:
		rects.append(object_bounds(id).grow(8.0))
	var vis_bubbles: Array[Dictionary] = active_bubble_entries()
	for person: TavernPerson in simulation.people.values():
		if person.dragging or person.landing > 0.0:
			# 被拎起的猫跟着鼠标快速移动，给一整列余量。
			rects.append(Rect2(person.position.x - 130.0, 0.0, 260.0, TavernLayout.HEIGHT))
			continue
		rects.append(person_bounds(person).grow(10.0))
		if person.state == "pounce":
			var butterfly: Vector2 = _butterfly_point(person)
			rects.append(Rect2(butterfly - Vector2(22.0, 22.0), Vector2(44.0, 44.0)))
			rects.append(person_bounds(person).grow(18.0))
	for b_entry: Dictionary in vis_bubbles:
		rects.append((b_entry["rect"] as Rect2).grow(3.0))
	if not hovered_id.is_empty() and simulation.people.has(hovered_id):
		rects.append(_tag_rect(hovered_id).grow(2.0))
	for drop: Dictionary in simulation.drops:
		rects.append(Rect2(float(drop["x"]) - 14.0, TavernLayout.GROUND - 44.0, 28.0, 44.0))
	for entry: Dictionary in _floaters:
		rects.append(_floater_bounds(entry).grow(6.0))
	if _dragged_cat() != null:
		for h_rect: Rect2 in active_station_hint_rects():
			rects.append(h_rect.grow(3.0))
	return rects


func hit_test(point: Vector2) -> String:
	if simulation == null or art == null:
		return ""
	var layout: TavernLayout = simulation.layout
	if edit_mode:
		for id: String in layout.sets:
			if object_bounds(id).has_point(point):
				return id
		for id: String in layout.decor:
			if object_bounds(id).has_point(point):
				return id
	var seated: Array[TavernPerson] = []
	var standing: Array[TavernPerson] = []
	var counter: Array[TavernPerson] = []
	for person: TavernPerson in simulation.people.values():
		if _behind_counter(person):
			counter.append(person)
		elif not person.is_cat() and person.state in TavernArt.SEATED_STATES:
			seated.append(person)
		else:
			standing.append(person)
	# 与绘制顺序相反：先坐着的客人，再站着走着的，猫优先于客人。
	for group: Array[TavernPerson] in [seated, standing]:
		for cats_first: bool in [true, false]:
			for index: int in range(group.size() - 1, -1, -1):
				var person: TavernPerson = group[index]
				if person.is_cat() == cats_first and person_bounds(person).has_point(point):
					return person.id
	for person: TavernPerson in counter:
		if person_bounds(person).has_point(point):
			var local: Vector2 = point - _feet(person)
			local.x *= person.facing
			if art.uses_walk_animation(person) or Geometry2D.is_point_in_polygon(local, art.body_polygon(person)):
				return person.id
	if not edit_mode and interior_requested.has_connections() and object_bounds(INTERIOR_DOOR).has_point(point):
		return INTERIOR_DOOR
	var clean_badge_hit := active_cleaning_alert_rect()
	if clean_badge_hit.size.x > 0.0 and clean_badge_hit.has_point(point):
		return CLEANING
	if object_bounds(SHOP).has_point(point):
		return SHOP
	if object_bounds(CLEANING).has_point(point):
		return CLEANING
	for id: String in layout.sets:
		if object_bounds(id).has_point(point):
			return id
	for id: String in layout.decor:
		if object_bounds(id).has_point(point):
			return id
	return ""


# --- 输入 ---------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if simulation == null:
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.canceled:
			cancel_pointer()
			accept_event()
		elif button.pressed:
			_drag_attempted = false
			_candidate = hit_test(button.position)
			if _candidate.is_empty():
				return
			_pressed_at = button.position
			if _candidate not in [INTERIOR_DOOR, SHOP, CLEANING]:
				_offset = button.position - object_position(_candidate)
				selected_id = _candidate
				selection_changed.emit(selected_id)
			accept_event()
		else:
			_release_pointer(button.position)
			accept_event()
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and not _candidate.is_empty() and (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		if not _drag_attempted and motion.position.distance_to(_pressed_at) >= DRAG_THRESHOLD:
			_drag_attempted = true
			_dragging = simulation.begin_drag(_candidate, edit_mode)
			if _dragging:
				drag_started.emit(_candidate)
		if _dragging:
			_drag_to(motion.position)
		accept_event()


func _drag_to(point: Vector2) -> void:
	if simulation.people.has(_candidate):
		# 猫被拎起来：脚底至少离地一小段，松手后落回地面。
		simulation.drag_to(Vector2(point.x - _offset.x, minf(point.y - _offset.y, TavernLayout.GROUND - 16.0)))
	else:
		simulation.drag_to(Vector2(point.x - _offset.x, TavernLayout.GROUND))


func _release_pointer(point: Vector2) -> void:
	if _candidate.is_empty():
		return
	if _dragging:
		var finished_id := _candidate
		simulation.end_drag()
		drag_ended.emit(finished_id)
	elif not _drag_attempted:
		if _candidate == INTERIOR_DOOR:
			if point.distance_to(_pressed_at) < DRAG_THRESHOLD and hit_test(point) == INTERIOR_DOOR:
				interior_requested.emit()
		else:
			object_clicked.emit(_candidate)
	_candidate = ""
	_dragging = false
	_drag_attempted = false


func cancel_pointer() -> void:
	if _dragging:
		var finished_id := _candidate
		simulation.end_drag()
		drag_ended.emit(finished_id)
	_candidate = ""
	_dragging = false
	_drag_attempted = false


# --- 绘制 ---------------------------------------------------------------------

func _draw() -> void:
	if simulation == null or art == null:
		return
	var started: int = Time.get_ticks_usec()
	_draw_world()
	draw_usec = Time.get_ticks_usec() - started


func _draw_world() -> void:
	var layout: TavernLayout = simulation.layout
	var time: float = simulation.clock
	var decor_ids: Array = layout.decor.keys()
	# 高的装饰先画，矮的叠在前面。
	decor_ids.sort_custom(func(a: String, b: String) -> bool:
		return float(TavernPropArt.DECOR_HEIGHT[a]) > float(TavernPropArt.DECOR_HEIGHT[b]))
	for id: String in decor_ids:
		TavernPropArt.draw_decor(self, id, float(layout.decor[id]["x"]), time, _night)
	TavernPropArt.draw_cleaning(self, layout.clean_x(), time)
	var raw_shop: Rect2 = layout.shop_bounds()
	var shop_rect: Rect2 = Rect2(raw_shop.position.round(), raw_shop.size.round())
	var wall_light := Color.WHITE.lerp(Color("c6c9f2"), _night * 0.48)
	draw_texture_rect(TavernArt.FACADE, shop_rect, false, wall_light)
	draw_texture_rect(TavernArt.NEON, shop_rect, false, Color(1, 1, 1, 0.32 + 0.68 * _night))
	TavernPropArt.draw_back_bar(self, shop_rect.position, time, _night)
	_draw_door_sign(shop_rect.position)
	var walkers: Array[TavernPerson] = []
	var seated: Array[TavernPerson] = []
	var lifted: Array[TavernPerson] = []
	for person: TavernPerson in simulation.people.values():
		if person.dragging or person.landing > 0.0:
			lifted.append(person)
		elif _behind_counter(person):
			_draw_person(person)
		elif not person.is_cat() and person.state in TavernArt.SEATED_STATES:
			seated.append(person)
		else:
			walkers.append(person)
	var front := TavernArt.COUNTER_FRONT
	var texture_scale := TavernArt.FACADE.get_size() / shop_rect.size
	draw_texture_rect_region(TavernArt.FACADE, Rect2(shop_rect.position + front.position, front.size),
		Rect2(front.position * texture_scale, front.size * texture_scale), wall_light)
	var bar_open_now: bool = simulation.open_bar_slots() > 0 and not layout.sets.is_empty()
	TavernPropArt.draw_bar_lights(self, shop_rect.position, time, _night, bar_open_now, has_roof_reputation_beacon(), sale_flash_left())
	_draw_counter_orders()
	_draw_service_window_shade(shop_rect)
	# 客人先画、猫后画，猫总在路人前面。
	for cats: bool in [false, true]:
		for person: TavernPerson in walkers:
			if person.is_cat() == cats:
				_draw_person(person)
	for id: String in layout.sets:
		var item: Dictionary = layout.sets[id]
		var look: int = int(item["look"])
		var tints: Array = TavernPropArt.LOOK_TINTS[clampi(look, 0, TavernPropArt.LOOK_TINTS.size() - 1)]
		for index: int in range(2):
			var seat_id := "%s:%d" % [id, index]
			var seat_point := layout.seat_position(seat_id) + Vector2(layout.seat_side(seat_id) * 6.0, 0)
			draw_texture_rect(TavernArt.TERRACE_CHAIR, Rect2(seat_point - Vector2(17.0, 50.0), Vector2(34.0, 50.0)), false, tints[0] as Color)
			TavernPropArt.draw_chair_trim(self, seat_point.x, look)
	for person: TavernPerson in seated:
		_draw_person(person)
	for id: String in layout.sets:
		var item: Dictionary = layout.sets[id]
		var look: int = int(item["look"])
		var tints: Array = TavernPropArt.LOOK_TINTS[clampi(look, 0, TavernPropArt.LOOK_TINTS.size() - 1)]
		var x: float = float(item["x"])
		var t_state: Dictionary = table_ambience_state(id)
		draw_texture_rect(TavernArt.TERRACE_TABLE, Rect2(x - 37.0, TavernLayout.GROUND - 38.0, 74.0, 38.0), false, tints[1] as Color)
		TavernPropArt.draw_table_trim(
			self,
			x,
			look,
			time,
			_night,
			bool(t_state["left_occupied"]),
			bool(t_state["right_occupied"]),
			bool(t_state["left_vip"]),
			bool(t_state["right_vip"]),
			bool(t_state["dual_drinking"])
		)
		for index: int in range(2):
			var seat_id: String = "%s:%d" % [id, index]
			var seat: Dictionary = layout.seat(seat_id)
			var cup: String = str(seat["cup"])
			if cup == "none":
				continue
			var occupant: TavernPerson = simulation.people.get(str(seat["occupant"])) as TavernPerson
			if occupant != null and occupant.action == "drink":
				continue
			var remaining: float = 0.0
			if cup == "full" and occupant != null:
				remaining = clampf(1.0 - occupant.drink_time / TavernSimulation.DRINK_DURATION, 0.12, 1.0)
			var cup_pt := layout.cup_position(seat_id) + Vector2(layout.seat_side(seat_id) * 2.0, 2.0)
			var d_col := _drink_color(str(seat["drink"]))
			TavernPropArt.draw_glass(self, cup_pt, d_col, remaining)
			if cup == "full":
				_draw_cup_fizz(cup_pt, d_col, time + float(index) * 1.37 + x * 0.01)
	_draw_weather_pavement(shop_rect, time)
	_draw_drops()
	_draw_weather_atmosphere(shop_rect, time)
	_draw_celebration_sparks(shop_rect)
	_draw_service_window_state(shop_rect)
	_draw_cleaning_alert()
	if edit_mode:
		_draw_build_overlay()
	var held: TavernPerson = _dragged_cat()
	if held != null:
		_draw_station_hints(held)
	for person: TavernPerson in lifted:
		_draw_person(person)
	for person: TavernPerson in simulation.people.values():
		if person.state == "pounce" and person.is_cat():
			TavernPropArt.draw_butterfly(self, _butterfly_point(person), time + float(person.cat.uid))
	_draw_cat_hearts()
	for b_entry: Dictionary in _compute_visible_bubbles(true):
		_draw_bubble_entry(b_entry)
	_draw_hover()
	_sales.draw_sales(self, font, shop_rect.position, time)
	var ui_s := _overlay_ui_scale()
	for entry: Dictionary in _floaters:
		var f_rect: Rect2 = _floater_bounds(entry)
		var mat_tag := str(entry["material"])
		var base_pad: float = 18.0 if mat_tag == "__coin__" else (14.0 if not mat_tag.is_empty() else 2.0)
		var color: Color = entry["color"] as Color
		color.a = minf(1.0, float(entry["time"]) * 1.6)
		draw_set_transform(f_rect.position, 0.0, ui_s)
		var local_pt := Vector2(base_pad, 14.0)
		if mat_tag == "__coin__":
			draw_texture_rect(PixelIcons.tex(PixelIcons.Id.COIN), Rect2(local_pt + Vector2(-17.0, -12.0), Vector2(15, 15)), false, Color(1, 1, 1, color.a))
		elif not mat_tag.is_empty():
			TavernPropArt.draw_material(self, mat_tag, local_pt + Vector2(-9.0, -4.0), 0.9)
		_draw_text(str(entry["text"]), local_pt, color, 12)
		draw_set_transform(Vector2.ZERO)


func _drink_color(drink_id: String) -> Color:
	return TavernCatalog.drink(drink_id)["color"] as Color


func _active_skyline_boxes(shop_rect: Rect2) -> Array[Rect2]:
	var boxes: Array[Rect2] = [shop_rect, object_bounds(CLEANING)]
	for id: String in simulation.layout.sets:
		boxes.append(object_bounds(id))
	for id: String in simulation.layout.decor:
		boxes.append(object_bounds(id))
	return boxes


func _draw_cup_fizz(cup_base: Vector2, liquid: Color, phase_t: float) -> void:
	var fizz_col := Color(liquid.lightened(0.45), 0.78)
	for b: int in 2:
		var cyc := fposmod(phase_t * 0.85 + float(b) * 0.5, 1.0)
		var bx := roundf(cup_base.x - 2.0 + float(b * 3) + sin(cyc * TAU) * 1.0)
		var by := roundf(cup_base.y - 11.0 - cyc * 6.0)
		draw_rect(Rect2(Vector2(bx, by), Vector2(1.0, 1.0)), fizz_col)


func _draw_weather_pavement(shop_rect: Rect2, time: float) -> void:
	if _rain_blend <= 0.02:
		return
	var boxes := _active_skyline_boxes(shop_rect)
	var step_8fps: int = int(floor(time * 8.0))
	for idx: int in boxes.size():
		var box: Rect2 = boxes[idx]
		var sheen_col := TavernTheme.CYAN if idx % 2 == 0 else TavernTheme.NEON_PINK
		var sheen_alpha := _rain_blend * (0.14 + 0.12 * _night)
		draw_rect(Rect2(roundf(box.position.x + 4.0), TavernLayout.GROUND - 2.0, maxf(4.0, roundf(box.size.x - 8.0)), 2.0), Color(sheen_col, sheen_alpha))
		var ripple_cnt := maxi(1, int(box.size.x / 72.0))
		for r_i: int in ripple_cnt:
			var phase := fposmod(time * 1.4 + float(idx) * 0.37 + float(r_i) * 0.61, 1.0)
			var rx := roundf(lerpf(box.position.x + 12.0, box.end.x - 12.0, float(r_i + 1) / float(ripple_cnt + 1)))
			var rw := 2.0 + roundf(phase * 6.0)
			var r_col := Color(TavernTheme.CYAN.lightened(0.25) if (r_i + step_8fps) % 2 == 0 else TavernTheme.NEON_PINK.lightened(0.25), (1.0 - phase) * 0.46 * _rain_blend)
			draw_rect(Rect2(Vector2(rx - roundf(rw * 0.5), TavernLayout.GROUND - 2.0), Vector2(rw, 1.0)), r_col)


func _draw_weather_atmosphere(shop_rect: Rect2, time: float) -> void:
	var boxes := _active_skyline_boxes(shop_rect)
	if _rain_blend > 0.02:
		# 1. 各既有天际线轮廓内的斜向赛博霓虹雨丝（绝不越出列顶，零穿透污染）
		for idx: int in boxes.size():
			var box: Rect2 = boxes[idx]
			if box.size.x < 16.0 or box.size.y < 20.0:
				continue
			var streak_count := clampi(int(box.size.x / 26.0), 2, 14)
			for s_i: int in streak_count:
				var speed := 1.65 + float((s_i + idx) % 3) * 0.28
				var prog := fposmod(time * speed + float(s_i) * 0.29 + float(idx) * 0.17, 1.0)
				var sx := roundf(box.position.x + 6.0 + fposmod(float(s_i * 31 + idx * 17) + prog * 10.0, maxf(4.0, box.size.x - 12.0)))
				var sy := roundf(lerpf(box.position.y + 4.0, TavernLayout.GROUND - 7.0, prog))
				var rain_tint := TavernTheme.CYAN.lightened(0.32) if (s_i + idx) % 3 != 0 else TavernTheme.NEON_PINK.lightened(0.35)
				var alpha := _rain_blend * (0.30 + 0.24 * _night)
				draw_rect(Rect2(Vector2(sx, sy), Vector2(1.0, 3.0)), Color(rain_tint, alpha))
				draw_rect(Rect2(Vector2(sx - 1.0, sy + 3.0), Vector2(1.0, 2.0)), Color(Color.WHITE, alpha * 0.85))
		# 2. 条纹雨篷檐口水珠垂落（x = shop_rect.x + 148..318, y = shop_rect.y + 84..GROUND）
		var eave_y: float = shop_rect.position.y + 84.0
		for d_i: int in 5:
			var d_prog := fposmod(time * (1.15 + float(d_i % 3) * 0.22) + float(d_i) * 0.41, 1.0)
			var dx := roundf(shop_rect.position.x + 154.0 + float(d_i) * 38.0)
			var dy := roundf(lerpf(eave_y, TavernLayout.GROUND - 3.0, d_prog * d_prog))
			draw_rect(Rect2(Vector2(dx, dy), Vector2(1.0, 2.0)), Color(TavernTheme.CYAN.lightened(0.4), 0.55 * _rain_blend))

	var mote_power: float = maxf(_firefly_blend, (1.0 - _night) * 0.45 * (1.0 - _rain_blend))
	if mote_power > 0.02:
		for idx: int in boxes.size():
			var box: Rect2 = boxes[idx]
			if box.size.x < 18.0 or box.size.y < 24.0:
				continue
			var count := clampi(int(box.size.x / 54.0), 1, 6)
			for f_i: int in count:
				var phase := time * (0.75 + float(f_i % 3) * 0.18) + float(idx * 5 + f_i * 11)
				var pulse := 0.5 + 0.5 * sin(phase * 2.6)
				var fx := roundf(clampf(
					lerpf(box.position.x + 8.0, box.end.x - 8.0, fposmod(float(f_i * 37 + idx * 13) * 0.19, 1.0)) + sin(phase) * 5.0,
					box.position.x + 4.0,
					box.end.x - 6.0
				))
				var fy := roundf(clampf(
					lerpf(maxf(box.position.y + 8.0, TavernLayout.GROUND - 76.0), TavernLayout.GROUND - 12.0, fposmod(float(f_i * 23 + idx * 7) * 0.27, 1.0)) + cos(phase * 1.3) * 4.0,
					box.position.y + 4.0,
					TavernLayout.GROUND - 8.0
				))
				var base_col := (TavernTheme.GOLD if (f_i + idx) % 2 == 0 else TavernTheme.CYAN) if _night > 0.45 else TavernTheme.PAPER
				var a := mote_power * (0.28 + 0.58 * pulse)
				if pulse > 0.65 and _night > 0.4:
					draw_rect(Rect2(Vector2(fx - 1.0, fy - 1.0), Vector2(4.0, 4.0)), Color(base_col, a * 0.25))
				draw_rect(Rect2(Vector2(fx, fy), Vector2(2.0, 2.0)), Color(base_col.lightened(0.25), a))


func _draw_celebration_sparks(shop_rect: Rect2) -> void:
	if _sparks.is_empty():
		return
	for sp: Dictionary in _sparks:
		var pos := (sp["pos"] as Vector2).round()
		if not shop_rect.encloses(Rect2(pos, Vector2(3.0, 3.0))):
			continue
		var alpha := clampf(float(sp["left"]) / maxf(0.1, float(sp["dur"])), 0.0, 1.0)
		var col := Color(sp["color"] as Color, alpha)
		if bool(sp["cross"]):
			draw_rect(Rect2(pos - Vector2(1.0, 0.0), Vector2(3.0, 1.0)), col)
			draw_rect(Rect2(pos - Vector2(0.0, 1.0), Vector2(1.0, 3.0)), Color(Color.WHITE, alpha * 0.9))
		else:
			draw_rect(Rect2(pos, Vector2(2.0, 2.0)), col)


func _draw_door_sign(origin: Vector2) -> void:
	if edit_mode or not interior_requested.has_connections():
		return
	var lit := hovered_id == INTERIOR_DOOR
	var ui_s := _overlay_ui_scale()
	var base_sz := Vector2(46.0, 20.0)
	var scaled_sz := base_sz * ui_s
	var door_center := origin + Vector2(68.0, 146.0)
	var raw_plaque := door_center - scaled_sz * 0.5
	raw_plaque.y = minf(raw_plaque.y, size.y - scaled_sz.y - 2.0)
	var plaque_pos := _snap_overlay_pos(raw_plaque)
	draw_set_transform(plaque_pos, 0.0, ui_s)
	var plaque := Rect2(Vector2.ZERO, base_sz)
	draw_rect(plaque.grow(1), Color("120e24"))
	draw_rect(plaque, Color("2a3366") if lit else Color("161a36"))
	draw_rect(plaque, TavernTheme.CYAN if lit else TavernTheme.BRASS, false, 1.0)
	draw_texture_rect(PixelIcons.tex(PixelIcons.Id.DOOR_IN), Rect2(Vector2(3.0, 3.0), Vector2(14, 14)), false)
	draw_string(font, Vector2(19.0, 15.0), "进店", HORIZONTAL_ALIGNMENT_LEFT, 26.0, 12, TavernTheme.GOLD if lit else TavernTheme.TEXT)
	draw_set_transform(Vector2.ZERO)
	if lit:
		draw_rect(Rect2((origin + Vector2(48, 58)).round(), Vector2(40, 74)), Color(0.17, 0.96, 1.0, 0.18))


func _cleaning_alert_rect(clean_bounds: Rect2) -> Rect2:
	var ui_s := _overlay_ui_scale()
	var total_sz := Vector2(64.0, 20.0) * ui_s
	var x := clampf(clean_bounds.get_center().x - total_sz.x * 0.5, 2.0, maxf(2.0, size.x - total_sz.x - 2.0))
	# 固定锚定于最高猫咪体型（102px，含3px包围盒余量顶边 y=172）站立耳尖上方净空，既不被驻留猫咪遮盖也不随路人经过上下跳动
	var y := maxf(4.0, TavernLayout.GROUND - 110.0 - total_sz.y)
	if simulation != null and _panel_block.size.x > 0.0 and _panel_block.end.x <= simulation.layout.shop_bounds().position.x:
		x = maxf(x, _panel_block.end.x + 3.0)
	var cand := Rect2(_snap_overlay_pos(Vector2(x, y)), total_sz)
	# 窄屏右停靠且店铺左侧叠放小票若与徽标高度相交时，保持在保洁站正上方轴线（x 不漂移至远处装饰），仅上提至左侧最顶小票上方
	for _pass_i: int in 2:
		for r_rect: Rect2 in active_receipt_rects():
			if cand.intersects(r_rect.grow(2.0)):
				y = maxf(4.0, r_rect.position.y - total_sz.y - 3.0)
				cand = Rect2(_snap_overlay_pos(Vector2(x, y)), total_sz)
	return cand


func _draw_service_window_shade(shop_rect: Rect2) -> void:
	if _dragged_cat() != null:
		return
	if simulation.open_bar_slots() == 0:
		draw_rect(Rect2((shop_rect.position + Vector2(160, 72)).round(), Vector2(130, 52)), Color(0.05, 0.06, 0.12, 0.56))


## 调酒窗全空或外场无桌时，在前景提示层挂出街铺木牌，不被经过的高个路人、猫咪或引导手势遮挡。
func _draw_service_window_state(shop_rect: Rect2) -> void:
	if _dragged_cat() != null:
		return
	var no_bar: bool = simulation.open_bar_slots() == 0
	var no_table: bool = simulation.layout.sets.is_empty()
	if not no_bar and not no_table:
		return
	var ui_s := _overlay_ui_scale()
	if no_bar:
		var base_sz := Vector2(110.0, 22.0)
		var pos := _snap_overlay_pos(shop_rect.position + Vector2(225.0, 85.0) - base_sz * ui_s * 0.5)
		draw_set_transform(pos, 0.0, ui_s)
		var sign_rect := Rect2(Vector2.ZERO, base_sz)
		draw_line(Vector2(16, -5), Vector2(16, 0), TavernTheme.BRASS, 1.0)
		draw_line(Vector2(94, -5), Vector2(94, 0), TavernTheme.BRASS, 1.0)
		draw_rect(sign_rect.grow(1), TavernTheme.OUTLINE)
		draw_rect(sign_rect, TavernTheme.WOOD if shop_hovered else TavernTheme.WOOD_DARK)
		draw_rect(sign_rect, TavernTheme.GOLD if shop_hovered else TavernTheme.CORAL, false, 1.0)
		draw_texture_rect(PixelIcons.tex(PixelIcons.Id.SHAKER), Rect2(Vector2(5, 4), Vector2(14, 14)), false)
		var label_txt := "打烊·点此派猫" if shop_hovered else "打烊·缺调酒"
		draw_string(font, Vector2(21, 16), label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12,
			TavernTheme.GOLD if shop_hovered else TavernTheme.CORAL)
		draw_set_transform(Vector2.ZERO)
	elif no_table:
		var base_ts := Vector2(96.0, 20.0)
		var t_pos := _snap_overlay_pos(shop_rect.position + Vector2(270.0, 85.0) - base_ts * ui_s * 0.5)
		draw_set_transform(t_pos, 0.0, ui_s)
		var table_sign := Rect2(Vector2.ZERO, base_ts)
		draw_rect(table_sign.grow(1), TavernTheme.OUTLINE)
		draw_rect(table_sign, TavernTheme.WOOD if shop_hovered else TavernTheme.WOOD_DARK)
		draw_rect(table_sign, TavernTheme.GOLD if shop_hovered else TavernTheme.CORAL, false, 1.0)
		draw_texture_rect(PixelIcons.tex(PixelIcons.Id.CHAIR), Rect2(Vector2(5, 3), Vector2(14, 14)), false)
		draw_string(font, Vector2(21, 15), "停业·无餐桌", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12,
			TavernTheme.GOLD if shop_hovered else TavernTheme.CORAL)
		draw_set_transform(Vector2.ZERO)


func _draw_cleaning_alert() -> void:
	if _dragged_cat() != null or simulation.station_cat("clean_0") != null:
		return
	var dirty_cnt: int = int(ExteriorHudPresenter.live_seat_counts(simulation)["dirty"])
	if dirty_cnt <= 0:
		return
	var ui_s := _overlay_ui_scale()
	var clean_bounds: Rect2 = object_bounds(CLEANING)
	var badge := _cleaning_alert_rect(clean_bounds)
	var lit: bool = hovered_id == CLEANING
	var edge_col: Color = TavernTheme.GOLD if lit else TavernTheme.CORAL
	draw_set_transform(badge.position, 0.0, ui_s)
	var local_b := Rect2(Vector2.ZERO, Vector2(64.0, 18.0))
	draw_rect(local_b.grow(1), TavernTheme.OUTLINE)
	draw_rect(local_b, TavernTheme.PANEL_RAISED if lit else TavernTheme.DEEP)
	draw_rect(local_b, edge_col, false, 1.0)
	var tx: float = roundf(clampf((clean_bounds.get_center().x - badge.position.x) / ui_s.x, 8.0, 56.0))
	draw_rect(Rect2(tx - 1.0, 17.0, 3.0, 1.0), TavernTheme.PANEL_RAISED if lit else TavernTheme.DEEP)
	draw_rect(Rect2(tx - 3.0, 18.0, 7.0, 1.0), TavernTheme.OUTLINE)
	draw_rect(Rect2(tx - 2.0, 18.0, 5.0, 1.0), edge_col)
	draw_rect(Rect2(tx - 1.0, 18.0, 3.0, 1.0), TavernTheme.PANEL_RAISED if lit else TavernTheme.DEEP)
	draw_rect(Rect2(tx - 2.0, 19.0, 5.0, 1.0), TavernTheme.OUTLINE)
	draw_rect(Rect2(tx - 1.0, 19.0, 3.0, 1.0), edge_col)
	draw_rect(Rect2(tx - 1.0, 20.0, 3.0, 1.0), TavernTheme.OUTLINE)
	draw_texture_rect(PixelIcons.tex(PixelIcons.Id.BROOM), Rect2(Vector2(4, 3), Vector2(12, 12)), false)
	draw_string(font, Vector2(18, 14), "脏杯×%d" % dirty_cnt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, edge_col)
	draw_set_transform(Vector2.ZERO)


## 柜面上正在制作的酒：杯中酒液随制作进度升高。
func _draw_counter_orders() -> void:
	_sales.draw_lights(self, simulation.layout.shop_bounds().position, simulation.lit_lamps(), simulation.clock)
	for slot: int in range(2):
		var guest: TavernPerson = simulation.people.get(simulation.slot_guests[slot]) as TavernPerson
		if guest == null or guest.state != "waiting":
			continue
		var need: float = guest.mix_seconds
		var point := Vector2(simulation.layout.order_x(slot) - 20.0, counter_surface_y() + 1.0)
		TavernPropArt.draw_glass(self, point, _drink_color(guest.drink_id), clampf(guest.mix_progress / need, 0.0, 1.0), 0.95)


func _draw_drops() -> void:
	for drop: Dictionary in simulation.drops:
		var age: float = float(drop["age"])
		# 掉出来时弹两下，然后在地上轻轻跳动提示可拾取。
		var hop: float = absf(sin(minf(age, 0.9) / 0.9 * PI * 2.0)) * 16.0 * (1.0 - minf(age, 0.9) / 0.9)
		hop += absf(sin(age * 4.0)) * 2.0
		var point := Vector2(float(drop["x"]), TavernLayout.GROUND - 9.0 - hop)
		draw_circle(Vector2(point.x, TavernLayout.GROUND - 1.5), 6.0, Color(0.12, 0.08, 0.05, 0.16), true, -1.0, true)
		draw_circle(point, 11.0, Color(1.0, 0.9, 0.55, 0.16 + 0.08 * sin(age * 6.0)), true, -1.0, true)
		TavernPropArt.draw_material(self, str(drop["material"]), point, 1.05)


func _draw_build_overlay() -> void:
	var layout: TavernLayout = simulation.layout
	var ids: Array = layout.sets.keys()
	ids.append_array(layout.decor.keys())
	for id: String in ids:
		var bounds: Rect2 = object_bounds(id)
		var active: bool = id == selected_id or id == simulation.dragged_object
		draw_rect(bounds, Color(HIGHLIGHT.r, HIGHLIGHT.g, HIGHLIGHT.b, 0.16 if active else 0.06), true)
		draw_rect(bounds, TavernTheme.CYAN if active else Color(HIGHLIGHT.r, HIGHLIGHT.g, HIGHLIGHT.b, 0.55), false, 2.0 if active else 1.0)
		var handle := Vector2(bounds.get_center().x - 8.0, bounds.position.y + 3.0).round()
		draw_texture_rect(PixelIcons.tex(PixelIcons.Id.DRAG_LR), Rect2(handle, Vector2(16, 16)), false, Color(1, 1, 1, 0.96 if active else 0.72))


func _draw_station_hints(held: TavernPerson) -> void:
	var ui_s := _overlay_ui_scale()
	for item: Dictionary in _build_station_hint_entries(held):
		var station: String = str(item["id"])
		var active: bool = bool(item["active"])
		var locked: bool = bool(item["locked"])
		var x: float = float(item["x"])
		var marker_y: float = counter_surface_y() - 2.0 if station.begins_with("bar") else TavernLayout.GROUND - 3.0
		var ring: Color = Color(0.6, 0.55, 0.5, 0.7) if locked else (TavernTheme.CYAN if active else Color(1.0, 0.92, 0.7, 0.75))
		var pulse: float = 1.0 + (0.12 * sin(simulation.clock * 7.0) if active else 0.0)
		draw_set_transform(Vector2(x, marker_y), 0.0, Vector2(pulse, 0.35 * pulse))
		draw_arc(Vector2.ZERO, 22.0, 0.0, TAU, 28, ring, 5.0 if active else 3.0, true)
		draw_set_transform(Vector2.ZERO)
		var aligned: Rect2 = item["rect"] as Rect2
		var base_sz: Vector2 = item["base_size"] as Vector2
		var line_x: float = clampf(x, aligned.position.x + 6.0, aligned.end.x - 6.0)
		draw_line(Vector2(line_x, aligned.end.y), Vector2(x, marker_y - 8.0), Color(ring.r, ring.g, ring.b, 0.55), 1.0, false)
		draw_set_transform(aligned.position, 0.0, ui_s)
		var local_rect := Rect2(Vector2.ZERO, base_sz)
		draw_style_box(_hint_active_style if active else _hint_style, local_rect)
		if locked:
			draw_texture_rect(PixelIcons.tex(PixelIcons.Id.LOCK), Rect2(Vector2(5, 3), Vector2(13, 13)), false)
			draw_string(font, Vector2(19.0, 14.0), str(item["line1"]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, TavernTheme.CORAL)
			draw_string(font, Vector2(6.0, 30.0), str(item["line2"]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, TavernTheme.MUTED)
		else:
			var st_icon := PixelIcons.Id.SHAKER if station.begins_with("bar") else PixelIcons.Id.BROOM
			draw_texture_rect(PixelIcons.tex(st_icon), Rect2(Vector2(4, 3), Vector2(13, 13)), false)
			draw_string(font, Vector2(19.0, 14.0), str(item["line1"]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12,
				TavernTheme.GOLD if active else TavernTheme.TEXT)
			draw_string(font, Vector2(6.0, 30.0), str(item["line2"]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, item["note_col"] as Color)
		draw_set_transform(Vector2.ZERO)


func _draw_hover() -> void:
	if _dragging or hovered_id.is_empty():
		return
	if simulation.people.has(hovered_id):
		var ui_s := _overlay_ui_scale()
		var rect: Rect2 = _tag_rect(hovered_id)
		var base_sz := Vector2(rect.size.x / ui_s.x, rect.size.y / ui_s.y)
		draw_set_transform(rect.position, 0.0, ui_s)
		draw_style_box(_tag_style, Rect2(Vector2.ZERO, base_sz))
		var person: TavernPerson = simulation.people[hovered_id] as TavernPerson
		var text_x := 6.0
		if person.is_cat():
			var st := person.cat.station
			var icon_id := PixelIcons.Id.SLEEP if st.is_empty() else (PixelIcons.Id.SHAKER if st.begins_with("bar") else PixelIcons.Id.BROOM)
			draw_texture_rect(PixelIcons.tex(icon_id), Rect2(Vector2(5, 3), Vector2(14, 14)), false)
			text_x = 22.0
		elif person.is_vip():
			draw_texture_rect(PixelIcons.tex(PixelIcons.Id.STAR), Rect2(Vector2(5, 3), Vector2(14, 14)), false)
			text_x = 22.0
		draw_string(font, Vector2(text_x, 15.0), _tag_text(hovered_id), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, TavernTheme.TEXT)
		draw_set_transform(Vector2.ZERO)
	elif hovered_id == CLEANING:
		draw_rect(object_bounds(hovered_id), Color(HIGHLIGHT.r, HIGHLIGHT.g, HIGHLIGHT.b, 0.6), false, 1.0)


func _draw_person(person: TavernPerson) -> void:
	var height: float = float(CastCatalog.profile(person.profile_id)["height"])
	var shift: Vector2 = Vector2.ZERO
	var rotation: float = 0.0
	var stretch: Vector2 = Vector2.ONE
	var phase_seed: float = float(absi(person.id.hash()) % 13) * 0.23
	match person.action:
		"mix_drink":
			# 任天堂式摇壶节奏弹跳：整像素高频律动 + 赛博调酒星火
			var beat: int = int(floor(person.action_time * 10.0)) % 4
			shift = Vector2(1.0 if beat == 1 else (-1.0 if beat == 3 else 0.0), -2.0 if beat % 2 == 1 else 0.0)
		"pour_drink", "place_drink", "serve_drink":
			shift.y = -1.0 if int(floor(person.action_time * 6.0)) % 2 == 1 else 0.0
		"drag_hold":
			rotation = sin(simulation.clock * 6.0) * 0.06
			shift.y = roundf(sin(simulation.clock * 8.0) * 2.0)
		"land":
			stretch = Vector2(1.0 + person.landing * 0.25, 1.0 - person.landing * 0.28)
		"slow_nod", "listen":
			shift.y = -1.0 if int(floor(person.action_time * 3.0)) % 2 == 1 else 0.0
		"chat", "story", "quip", "greet":
			var amp: float = 2.0 if person.profile_id == "customer_squirrel" else 1.0
			shift.y = -amp if int(floor(person.action_time * 6.5)) % 2 == 1 else 0.0
		"laugh":
			shift.y = -2.0 if int(floor(person.action_time * 9.0)) % 2 == 1 else 0.0
		"react_click":
			shift.y = -roundf(absf(sin(person.action_time * 10.0)) * 5.0)
		"nap":
			stretch = Vector2(1.05, 0.86)
			shift.y = -1.0 if int(floor(person.state_time * 1.4)) % 2 == 1 else 0.0
		"play":
			shift.y = -roundf(absf(sin(person.state_time * 7.0)) * 7.0)
		"pounce":
			var hop: float = absf(sin(person.state_time * 7.5))
			shift = Vector2(roundf(person.facing * hop * 5.0), -roundf(hop * 12.0))
			rotation = person.facing * (0.08 + hop * 0.06)
		"walk", "carry_tray", "sit_down", "stand_up":
			pass
		_:
			# 坐姿与岗位常态保持清晰 1px 呼吸节拍，绝不产生亚像素边缘锯齿。
			if not art.uses_walk_animation(person):
				shift.y = -1.0 if int(floor((person.animation_time + phase_seed) * 2.2)) % 2 == 1 else 0.0
	if person.is_cat() and person.boop_left > 0.0:
		var hop_b: float = -2.0 if int(floor(person.boop_left * 7.0)) % 2 == 1 else 0.0
		shift += Vector2(person.boop_facing * 2.0, hop_b)
	var anchor: Vector2 = (_feet(person) + shift).round()
	var pose_transform := Transform2D(rotation, Vector2(person.facing, 1.0) * stretch, 0.0, anchor)
	draw_set_transform_matrix(pose_transform)
	if art.uses_walk_animation(person):
		art.walk_animation.draw_on(self, person)
	elif art.drinks.supports(person):
		art.drinks.draw_on(self, person)
	else:
		art.draw_pose_on(self, person)
	if person.is_cat() and person.cat != null and person.cat.keepsake != "none":
		_draw_cat_keepsake(person, height)
	if person.action == "mix_drink":
		var spark_step: int = int(floor(person.action_time * 12.0)) % 3
		var spark_pos := Vector2(14.0 + float(spark_step) * 3.0, -roundf(height * 0.58) - float(spark_step) * 3.0)
		draw_rect(Rect2(spark_pos, Vector2(2, 2)), TavernTheme.CYAN if spark_step != 1 else TavernTheme.NEON_PINK)
	if person.profile_id == "customer_dog" and not art.uses_walk_animation(person) and art.pose_for(person) != 5 and art.pose_for(person) != 1:
		var bag_size: Vector2 = TavernWalkArt.BRIEFCASE.get_size()
		var bag_pos := Vector2(-26, -18) if person.state in TavernArt.SEATED_STATES else Vector2(-18, -32)
		draw_texture_rect(TavernWalkArt.BRIEFCASE, Rect2(bag_pos, bag_size), false, person.tint)
	if person.holding_drink and not art.drinks.supports(person):
		TavernPropArt.draw_glass(self, Vector2(roundf(height * 0.20), -roundf(height * 0.42)), _drink_color(person.drink_id), 1.0, 1.0)
	draw_set_transform(Vector2.ZERO)
	if person.is_cat() and not person.dragging:
		var p_box := person_bounds(person)
		if has_master_cat_glint(person):
			var glint_pulse := 0.5 + 0.5 * sin(simulation.clock * 3.1 + phase_seed * 2.0)
			if glint_pulse > 0.25:
				var gx := clampf(roundf(anchor.x + 7.0), p_box.position.x + 3.0, p_box.end.x - 6.0)
				var gy := clampf(roundf(p_box.position.y + 4.0), p_box.position.y + 2.0, p_box.end.y - 6.0)
				var g_alpha := clampf(0.42 + glint_pulse * 0.52, 0.0, 0.95)
				draw_rect(Rect2(Vector2(gx + 1.0, gy), Vector2(1.0, 3.0)), Color(TavernTheme.GOLD, g_alpha))
				draw_rect(Rect2(Vector2(gx, gy + 1.0), Vector2(3.0, 1.0)), Color(TavernTheme.GOLD, g_alpha))
				draw_rect(Rect2(Vector2(gx + 1.0, gy + 1.0), Vector2(1.0, 1.0)), Color(Color.WHITE, g_alpha))
		if person.action == "nap":
			for z_i: int in 2:
				var z_cyc := fposmod(simulation.clock * 0.65 + float(z_i) * 0.5, 1.0)
				var zp := Vector2(roundf(anchor.x + 6.0 + float(z_i) * 4.0), roundf(maxf(p_box.position.y - 4.0, anchor.y - height * 0.72 - z_cyc * 7.0)))
				var zc := Color(TavernTheme.CYAN.lightened(0.35), (1.0 - z_cyc) * 0.82)
				draw_rect(Rect2(zp, Vector2(3, 1)), zc)
				draw_rect(Rect2(zp + Vector2(1, 1), Vector2(1, 1)), zc)
				draw_rect(Rect2(zp + Vector2(0, 2), Vector2(3, 1)), zc)
		elif person.cat != null and person.cat.is_purring():
			var bob_y := -1.0 if int(floor(simulation.clock * 4.0 + phase_seed)) % 2 == 0 else 0.0
			var hp := Vector2(roundf(anchor.x + person.facing * 10.0), roundf(maxf(p_box.position.y - 5.0, anchor.y - height + 2.0 + bob_y)))
			_draw_pixel_heart(hp, TavernTheme.NEON_PINK, 0.92)
			if not person.cat.station.is_empty() and simulation.is_purr_choir_active():
				var note_bob := -1.0 if int(floor(simulation.clock * 4.5 + phase_seed)) % 2 == 1 else 0.0
				var np := Vector2(
					clampf(roundf(anchor.x - person.facing * 9.0), p_box.position.x + 3.0, p_box.end.x - 5.0),
					clampf(roundf(anchor.y - height * 0.88 + note_bob), p_box.position.y + 3.0, p_box.end.y - 6.0)
				)
				_draw_pixel_note(np, TavernTheme.GOLD)
	elif not person.is_cat():
		var g_box := person_bounds(person)
		_draw_guest_weather_micro_vfx(person, g_box, anchor, height, phase_seed)
		if person.is_vip():
			var v_bob := -1.0 if int(floor(simulation.clock * 3.6 + phase_seed)) % 2 == 0 else 0.0
			var vp := Vector2(roundf(anchor.x), roundf(maxf(g_box.position.y - 4.0, anchor.y - height - 2.0 + v_bob)))
			_draw_vip_badge(vp)


func has_guest_weather_detail(person: TavernPerson) -> bool:
	if person == null or person.is_cat():
		return false
	return _rain_blend > 0.15 or _night > 0.55


func has_master_cat_glint(person: TavernPerson) -> bool:
	if person == null or not person.is_cat() or person.dragging or person.cat == null:
		return false
	return person.cat.level() >= TavernCatalog.CAT_MAX_LEVEL


func _draw_pixel_note(origin: Vector2, col: Color) -> void:
	var p := origin.round()
	draw_rect(Rect2(p + Vector2(0, 3), Vector2(2, 2)), col)
	draw_rect(Rect2(p + Vector2(1, 0), Vector2(1, 4)), col)
	draw_rect(Rect2(p + Vector2(2, 0), Vector2(2, 1)), Color.WHITE)


func _draw_guest_weather_micro_vfx(person: TavernPerson, g_box: Rect2, anchor: Vector2, height: float, phase_seed: float) -> void:
	if g_box.size.x < 10.0 or g_box.size.y < 14.0:
		return
	# 1. 微雨街面过客/候单客：严格钳制在角色包围盒内的霓虹防雨肩檐反光与滑落水珠
	if _rain_blend > 0.15 and person.state in ["passing", "leaving", "queueing", "to_counter", "ordering", "waiting"]:
		var rim_col := TavernTheme.CYAN.lightened(0.25) if (absi(person.id.hash()) % 2 == 0) else TavernTheme.NEON_PINK.lightened(0.25)
		var rim_a := _rain_blend * (0.32 + 0.18 * _night)
		var rx := clampf(roundf(anchor.x - 4.0), g_box.position.x + 2.0, g_box.end.x - 10.0)
		var ry := clampf(roundf(anchor.y - height * 0.78), g_box.position.y + 3.0, g_box.end.y - 8.0)
		draw_rect(Rect2(Vector2(rx, ry), Vector2(7.0, 1.0)), Color(rim_col, rim_a))
		var drop_cyc := fposmod(simulation.clock * 1.8 + phase_seed * 3.0, 1.0)
		var dx := clampf(roundf(anchor.x - person.facing * 5.0), g_box.position.x + 2.0, g_box.end.x - 3.0)
		var dy := clampf(roundf(ry + 2.0 + drop_cyc * 7.0), g_box.position.y + 3.0, g_box.end.y - 4.0)
		draw_rect(Rect2(Vector2(dx, dy), Vector2(1.0, 2.0)), Color(Color.WHITE, rim_a * (1.0 - drop_cyc)))

	# 2. 寒夜/雨夜户外暖息微雾：严格钳制在角色包围盒内的 1~2px 柔和呵气
	if _night > 0.55 and person.state not in TavernArt.SEATED_STATES:
		var breath_window := fposmod(simulation.clock * 0.42 + phase_seed * 2.1, 1.0)
		if breath_window < 0.34:
			var prog := breath_window / 0.34
			var bx := clampf(roundf(anchor.x + person.facing * (5.0 + prog * 4.0)), g_box.position.x + 2.0, g_box.end.x - 4.0)
			var by := clampf(roundf(anchor.y - height * 0.68 - prog * 4.0), g_box.position.y + 2.0, g_box.end.y - 4.0)
			var ba := (1.0 - prog) * 0.36 * _night * (1.25 if _rain_blend > 0.15 else 1.0)
			draw_rect(Rect2(Vector2(bx, by), Vector2(2.0, 1.0)), Color(1.0, 0.98, 0.94, clampf(ba, 0.0, 0.55)))


func _draw_vip_badge(center: Vector2) -> void:
	var c := center.round()
	draw_rect(Rect2(c + Vector2(-3, -3), Vector2(7, 7)), TavernTheme.OUTLINE)
	draw_rect(Rect2(c + Vector2(-2, -2), Vector2(5, 5)), TavernTheme.GOLD)
	draw_rect(Rect2(c + Vector2(-3, -1), Vector2(7, 3)), TavernTheme.GOLD)
	draw_rect(Rect2(c + Vector2(-1, -3), Vector2(3, 7)), TavernTheme.GOLD)
	draw_rect(Rect2(c + Vector2(-1, -1), Vector2(2, 2)), Color.WHITE)


func _draw_cat_keepsake(person: TavernPerson, height: float) -> void:
	var kid := person.cat.keepsake
	var bob := -1.0 if (art.is_walking(person) and int(floor(person.animation_time * 8.0)) % 2 == 1) else 0.0
	var c := Vector2(3.0, -roundf(height * 0.42) + bob).round()
	match kid:
		"brass_bell":
			draw_rect(Rect2(c + Vector2(-2, -2), Vector2(5, 5)), TavernTheme.OUTLINE)
			draw_rect(Rect2(c + Vector2(-1, -1), Vector2(3, 3)), TavernTheme.GOLD)
			draw_rect(Rect2(c + Vector2(-1, -1), Vector2(1, 1)), Color.WHITE)
			draw_rect(Rect2(c + Vector2(0, 1), Vector2(1, 1)), TavernTheme.WOOD_DARK)
		"neon_bow":
			draw_rect(Rect2(c + Vector2(-4, -2), Vector2(9, 5)), TavernTheme.OUTLINE)
			draw_rect(Rect2(c + Vector2(-3, -1), Vector2(2, 3)), TavernTheme.CYAN)
			draw_rect(Rect2(c + Vector2(2, -1), Vector2(2, 3)), TavernTheme.NEON_PINK)
			draw_rect(Rect2(c + Vector2(-1, 0), Vector2(3, 1)), TavernTheme.GOLD)
		"emerald_clover":
			draw_rect(Rect2(c + Vector2(-2, -3), Vector2(5, 6)), TavernTheme.OUTLINE)
			draw_rect(Rect2(c + Vector2(-3, -1), Vector2(7, 3)), TavernTheme.OUTLINE)
			draw_rect(Rect2(c + Vector2(-1, -2), Vector2(3, 2)), TavernTheme.SAGE)
			draw_rect(Rect2(c + Vector2(-2, 0), Vector2(2, 2)), TavernTheme.SAGE)
			draw_rect(Rect2(c + Vector2(1, 0), Vector2(2, 2)), TavernTheme.SAGE)
			draw_rect(Rect2(c + Vector2(0, -1), Vector2(1, 1)), Color.WHITE)
		"master_star":
			draw_rect(Rect2(c + Vector2(-3, -3), Vector2(7, 7)), TavernTheme.OUTLINE)
			draw_rect(Rect2(c + Vector2(-2, -2), Vector2(5, 5)), TavernTheme.GOLD)
			draw_rect(Rect2(c + Vector2(-3, -1), Vector2(7, 3)), TavernTheme.GOLD)
			draw_rect(Rect2(c + Vector2(-1, -3), Vector2(3, 7)), TavernTheme.GOLD)
			draw_rect(Rect2(c + Vector2(-1, -1), Vector2(2, 2)), Color.WHITE)


func _draw_pixel_heart(center: Vector2, fill: Color, alpha: float = 1.0) -> void:
	var c := center.round()
	var out := Color(TavernTheme.OUTLINE, alpha)
	var col := Color(fill, alpha)
	draw_rect(Rect2(c + Vector2(-3, -2), Vector2(7, 4)), out)
	draw_rect(Rect2(c + Vector2(-2, -3), Vector2(2, 1)), out)
	draw_rect(Rect2(c + Vector2(1, -3), Vector2(2, 1)), out)
	draw_rect(Rect2(c + Vector2(-2, 2), Vector2(5, 1)), out)
	draw_rect(Rect2(c + Vector2(-1, 3), Vector2(3, 1)), out)
	draw_rect(Rect2(c + Vector2(-2, -2), Vector2(2, 2)), col)
	draw_rect(Rect2(c + Vector2(1, -2), Vector2(2, 2)), col)
	draw_rect(Rect2(c + Vector2(-2, -1), Vector2(5, 2)), col)
	draw_rect(Rect2(c + Vector2(-1, 1), Vector2(3, 2)), col)
	draw_rect(Rect2(c + Vector2(-2, -2), Vector2(1, 1)), Color(1, 1, 1, alpha * 0.9))


func _draw_cat_hearts() -> void:
	if _hearts.is_empty() or simulation == null:
		return
	for h: Dictionary in _hearts:
		var p := simulation.people.get(str(h["person_id"])) as TavernPerson
		if p == null:
			continue
		var p_box := person_bounds(p).grow(8.0)
		var prog := 1.0 - clampf(float(h["left"]) / maxf(0.1, float(h["dur"])), 0.0, 1.0)
		var hx := clampf(p.position.x + float(h["dx"]) + sin(prog * PI * 2.0) * 2.0, p_box.position.x + 4.0, p_box.end.x - 4.0)
		var hy := clampf(p_box.position.y + 12.0 - prog * 11.0, maxf(4.0, p_box.position.y + 1.0), TavernLayout.GROUND - 16.0)
		var alpha := clampf(float(h["left"]) * 2.2, 0.0, 1.0)
		_draw_pixel_heart(Vector2(hx, hy), TavernTheme.GOLD if bool(h["gold"]) else TavernTheme.NEON_PINK, alpha)


func _draw_bubble_entry(entry: Dictionary) -> void:
	var person: TavernPerson = entry["person"] as TavernPerson
	var rect: Rect2 = entry["rect"] as Rect2
	var base_w: float = float(entry["base_w"])
	var head_x: float = float(entry["head_x"])
	var head_y: float = float(entry["head_y"])
	var lane: int = int(entry["lane"])
	var ui_s := _overlay_ui_scale()
	draw_set_transform(rect.position, 0.0, ui_s)
	var box := Rect2(Vector2.ZERO, Vector2(base_w, BUBBLE_BOX_H))
	var rim_col := Color(TavernTheme.OUTLINE, 0.72)
	draw_rect(box.grow(1.0), rim_col)
	draw_style_box(_bubble_style, box)
	var tx: float = roundf(clampf((head_x - rect.position.x) / ui_s.x, 10.0, base_w - 10.0))
	draw_rect(Rect2(tx - 2.0, BUBBLE_BOX_H - 1.0, 5.0, 1.0), TavernTheme.PAPER)
	draw_rect(Rect2(tx - 4.0, BUBBLE_BOX_H, 9.0, 1.0), rim_col)
	draw_rect(Rect2(tx - 3.0, BUBBLE_BOX_H, 7.0, 1.0), TavernTheme.BRASS)
	draw_rect(Rect2(tx - 2.0, BUBBLE_BOX_H, 5.0, 1.0), TavernTheme.PAPER)
	draw_rect(Rect2(tx - 3.0, BUBBLE_BOX_H + 1.0, 7.0, 1.0), rim_col)
	draw_rect(Rect2(tx - 2.0, BUBBLE_BOX_H + 1.0, 5.0, 1.0), TavernTheme.BRASS)
	draw_rect(Rect2(tx - 1.0, BUBBLE_BOX_H + 1.0, 3.0, 1.0), TavernTheme.PAPER)
	draw_rect(Rect2(tx - 2.0, BUBBLE_BOX_H + 2.0, 5.0, 1.0), rim_col)
	draw_rect(Rect2(tx - 1.0, BUBBLE_BOX_H + 2.0, 3.0, 1.0), TavernTheme.BRASS)
	draw_rect(Rect2(tx, BUBBLE_BOX_H + 2.0, 1.0, 1.0), TavernTheme.PAPER)
	draw_rect(Rect2(tx - 2.0, BUBBLE_BOX_H + 3.0, 5.0, 1.0), rim_col)
	draw_rect(Rect2(tx - 1.0, BUBBLE_BOX_H + 3.0, 3.0, 1.0), TavernTheme.BRASS)
	draw_rect(Rect2(tx, BUBBLE_BOX_H + 3.0, 1.0, 1.0), TavernTheme.PAPER)
	draw_rect(Rect2(tx - 1.0, BUBBLE_BOX_H + 4.0, 3.0, 1.0), rim_col)
	draw_rect(Rect2(tx, BUBBLE_BOX_H + 4.0, 1.0, 1.0), TavernTheme.BRASS)
	draw_rect(Rect2(tx, BUBBLE_BOX_H + 5.0, 1.0, 1.0), rim_col)
	if lane > 0:
		var gap_local: float = (head_y - rect.position.y) / ui_s.y - (BUBBLE_BOX_H + BUBBLE_TAIL_H)
		if gap_local >= 8.0:
			var bead_y: float = roundf(BUBBLE_BOX_H + BUBBLE_TAIL_H + minf(12.0, gap_local * 0.45))
			draw_rect(Rect2(tx - 2.0, bead_y - 1.0, 5.0, 5.0), rim_col)
			draw_rect(Rect2(tx - 1.0, bead_y, 3.0, 3.0), TavernTheme.BRASS)
			draw_rect(Rect2(tx, bead_y + 1.0, 1.0, 1.0), TavernTheme.PAPER)
	draw_string(font, Vector2(8.0, 15.0), person.speech, HORIZONTAL_ALIGNMENT_LEFT, base_w - 14.0, 12, Color("18142b"))
	draw_set_transform(Vector2.ZERO)


func _draw_text(text: String, point: Vector2, color: Color, font_size: int) -> void:
	draw_string_outline(font, point, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, 3, Color(0.2, 0.13, 0.08, color.a))
	draw_string(font, point, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)

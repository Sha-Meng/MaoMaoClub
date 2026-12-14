extends Control
class_name TavernWorldView

## 任务栏条带上的酒馆世界：分层绘制、命中、拖拽、工位提示和浮字。只读模拟状态。

signal object_clicked(object_id: String)
signal selection_changed(object_id: String)
signal interior_requested

const INTERIOR_DOOR := "interior_door"
const SHOP := "shop"
const CLEANING := "cleaning"
const DRAG_THRESHOLD := 5.0
const EDGE: Color = Color("463428")
const HIGHLIGHT: Color = TavernTheme.GOLD
const HINT_SIZE := Vector2(78.0, 26.0)
const FLOAT_TIME: float = 1.8

var simulation: TavernSimulation
var art: TavernArt
## 建造模式：桌椅和装饰可选中、可横向拖动。
var edit_mode: bool = false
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
var _sales := preload("res://features/tavern/counter_sales_art.gd").new()
var _night: float = 1.0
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
		simulation.bonus_earned.connect(_sales.add_bonus)


func set_canvas_width(width: float) -> void:
	size = Vector2(width, TavernLayout.HEIGHT)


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
	if is_inside_tree() and get_window().mode == Window.MODE_MINIMIZED:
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
	_night = move_toward(_night, 1.0 if simulation.is_night() else 0.0, delta / 6.0)
	_sales.update(simulation.clock)
	for index: int in range(_floaters.size() - 1, -1, -1):
		_floaters[index]["time"] = float(_floaters[index]["time"]) - delta
		if float(_floaters[index]["time"]) <= 0.0:
			_floaters.remove_at(index)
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
	_sales.record(simulation, amount, xp, point)


func show_tip(amount: int, point: Vector2) -> void:
	_add_floater("+%d" % amount, point, Color(1.0, 0.94, 0.7), "__coin__")


func show_material(material: String, point: Vector2) -> void:
	_add_floater("+1", point + Vector2(0.0, -18.0), Color(0.86, 0.98, 0.84), material)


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


func _bubble_rect(person: TavernPerson) -> Rect2:
	var text_width: float = font.get_string_size(person.speech, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var width: float = minf(216.0, text_width + 16.0)
	var top: float = person_bounds(person).position.y if _behind_counter(person) else _feet(person).y - art.draw_size(person).y
	var origin := Vector2(_feet(person).x - width * 0.5, top - 26.0).round()
	origin.x = clampf(origin.x, 4.0, maxf(4.0, size.x - width - 4.0))
	origin.y = maxf(3.0, origin.y)
	return Rect2(origin, Vector2(roundf(width), 22.0))


func _tag_text(id: String) -> String:
	var person: TavernPerson = simulation.people.get(id) as TavernPerson
	if person == null:
		return ""
	if person.is_cat():
		return "%s Lv.%d" % [person.cat.name, person.cat.level()]
	return "%s %s" % [person.display_name(), "★".repeat(person.tier + 1)]


func _tag_rect(id: String) -> Rect2:
	var text: String = _tag_text(id)
	if text.is_empty():
		return Rect2()
	var person: TavernPerson = simulation.people[id] as TavernPerson
	var extra_icon: float = 18.0 if person.is_cat() else 0.0
	var width: float = roundf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 14.0 + extra_icon)
	var bounds: Rect2 = person_bounds(person)
	var origin := Vector2(clampf(bounds.get_center().x - width * 0.5, 2.0, maxf(2.0, size.x - width - 2.0)), maxf(2.0, bounds.position.y - 22.0)).round()
	if not person.speech.is_empty():
		origin.y = maxf(2.0, _bubble_rect(person).position.y - 22.0)
	return Rect2(origin, Vector2(width, 20.0))


func _hint_rect(hint: Dictionary) -> Rect2:
	var x: float = float(hint["x"])
	var top: float = simulation.layout.shop_bounds().position.y - HINT_SIZE.y - 4.0
	if str(hint["id"]) == "clean_0":
		top = TavernLayout.GROUND - TavernPropArt.CLEANING_HEIGHT - HINT_SIZE.y - 6.0
	return Rect2(clampf(x - HINT_SIZE.x * 0.5, 2.0, maxf(2.0, size.x - HINT_SIZE.x - 2.0)), top, HINT_SIZE.x, HINT_SIZE.y)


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
	if simulation == null or art == null:
		return rects
	var layout: TavernLayout = simulation.layout
	rects.append(layout.shop_bounds().grow(6.0))
	_sales.add_bounds(layout.shop_bounds().position, rects)
	rects.append(object_bounds(CLEANING).grow(6.0))
	for id: String in layout.sets:
		rects.append(object_bounds(id).grow(8.0))
	for id: String in layout.decor:
		rects.append(object_bounds(id).grow(8.0))
	for person: TavernPerson in simulation.people.values():
		if person.dragging or person.landing > 0.0:
			# 被拎起的猫跟着鼠标快速移动，给一整列余量。
			rects.append(Rect2(person.position.x - 130.0, 0.0, 260.0, TavernLayout.HEIGHT))
			continue
		rects.append(person_bounds(person).grow(10.0))
		if not person.speech.is_empty():
			rects.append(_bubble_rect(person).grow(3.0))
		if person.state == "pounce":
			var butterfly: Vector2 = _butterfly_point(person)
			rects.append(Rect2(butterfly - Vector2(22.0, 22.0), Vector2(44.0, 44.0)))
			rects.append(person_bounds(person).grow(18.0))
	if not hovered_id.is_empty() and simulation.people.has(hovered_id):
		rects.append(_tag_rect(hovered_id).grow(2.0))
	for drop: Dictionary in simulation.drops:
		rects.append(Rect2(float(drop["x"]) - 14.0, TavernLayout.GROUND - 44.0, 28.0, 44.0))
	for entry: Dictionary in _floaters:
		var point: Vector2 = entry["position"] as Vector2
		rects.append(Rect2(point.x - 16.0, point.y - 50.0, 150.0, 60.0))
	if _dragged_cat() != null:
		for hint: Dictionary in simulation.station_hints():
			rects.append(_hint_rect(hint).grow(3.0))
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
		simulation.end_drag()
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
		simulation.end_drag()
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
	TavernPropArt.draw_bar_lights(self, shop_rect.position, time, _night)
	_draw_counter_orders()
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
		draw_texture_rect(TavernArt.TERRACE_TABLE, Rect2(x - 37.0, TavernLayout.GROUND - 38.0, 74.0, 38.0), false, tints[1] as Color)
		TavernPropArt.draw_table_trim(self, x, look, time, _night)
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
			TavernPropArt.draw_glass(self, layout.cup_position(seat_id) + Vector2(layout.seat_side(seat_id) * 2.0, 2.0), _drink_color(str(seat["drink"])), remaining)
	_draw_drops()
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
		if not person.speech.is_empty():
			_draw_bubble(person)
	_draw_hover()
	_sales.draw_sales(self, font, shop_rect.position, time)
	for entry: Dictionary in _floaters:
		var age: float = FLOAT_TIME - float(entry["time"])
		var point: Vector2 = ((entry["position"] as Vector2) - Vector2(0.0, age * 18.0)).round()
		var color: Color = entry["color"] as Color
		color.a = minf(1.0, float(entry["time"]) * 1.6)
		var mat_tag := str(entry["material"])
		if mat_tag == "__coin__":
			draw_texture_rect(PixelIcons.tex(PixelIcons.Id.COIN), Rect2(point + Vector2(-17.0, -12.0), Vector2(15, 15)), false, Color(1, 1, 1, color.a))
		elif not mat_tag.is_empty():
			TavernPropArt.draw_material(self, mat_tag, point + Vector2(-9.0, -4.0), 0.9)
		_draw_text(str(entry["text"]), point, color, 12)


func _drink_color(drink_id: String) -> Color:
	return TavernCatalog.drink(drink_id)["color"] as Color


func _draw_door_sign(origin: Vector2) -> void:
	if edit_mode or not interior_requested.has_connections():
		return
	var lit := hovered_id == INTERIOR_DOOR
	var plaque := Rect2((origin + Vector2(53, 137)).round(), Vector2(30, 20))
	draw_rect(plaque.grow(1), Color("120e24"))
	draw_rect(plaque, Color("2a3366") if lit else Color("161a36"))
	draw_rect(plaque, TavernTheme.CYAN if lit else TavernTheme.NEON_PINK, false, 1.0)
	var shift_x := 1.0 if lit else 0.0
	draw_texture_rect(PixelIcons.tex(PixelIcons.Id.DOOR_IN), Rect2(plaque.position + Vector2(7.0 + shift_x, 2.0), Vector2(16, 16)), false)
	if lit:
		draw_rect(Rect2((origin + Vector2(48, 58)).round(), Vector2(40, 74)), Color(0.17, 0.96, 1.0, 0.18))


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
	var target: String = simulation.drop_station()
	for hint: Dictionary in simulation.station_hints():
		var station: String = str(hint["id"])
		var active: bool = station == target
		var locked: bool = bool(hint["locked"])
		var x: float = float(hint["x"])
		var marker_y: float = counter_surface_y() - 2.0 if station.begins_with("bar") else TavernLayout.GROUND - 3.0
		var ring: Color = Color(0.6, 0.55, 0.5, 0.7) if locked else (TavernTheme.CYAN if active else Color(1.0, 0.92, 0.7, 0.75))
		var pulse: float = 1.0 + (0.12 * sin(simulation.clock * 7.0) if active else 0.0)
		draw_set_transform(Vector2(x, marker_y), 0.0, Vector2(pulse, 0.35 * pulse))
		draw_arc(Vector2.ZERO, 22.0, 0.0, TAU, 28, ring, 5.0 if active else 3.0, true)
		draw_set_transform(Vector2.ZERO)
		var rect: Rect2 = _hint_rect(hint)
		var aligned := Rect2(rect.position.round(), rect.size.round())
		draw_line(Vector2(x, aligned.end.y), Vector2(x, marker_y - 8.0), Color(ring.r, ring.g, ring.b, 0.55), 1.0, false)
		draw_style_box(_hint_active_style if active else _hint_style, aligned)
		if locked:
			draw_texture_rect(PixelIcons.tex(PixelIcons.Id.LOCK), Rect2(aligned.position + Vector2(10, 5), Vector2(16, 16)), false)
			draw_string(font, aligned.position + Vector2(30.0, 18.0), "Lv.%d" % int(hint["level"]), HORIZONTAL_ALIGNMENT_LEFT, 42.0, 12, TavernTheme.CORAL)
		else:
			var skill: String = str(hint["skill"])
			var st_icon := PixelIcons.Id.SHAKER if station.begins_with("bar") else PixelIcons.Id.BROOM
			draw_texture_rect(PixelIcons.tex(st_icon), Rect2(aligned.position + Vector2(6, 5), Vector2(16, 16)), false)
			var mult := "×%.2f" % held.cat.work_speed(skill)
			draw_string(font, aligned.position + Vector2(23.0, 18.0), mult, HORIZONTAL_ALIGNMENT_LEFT, 42.0, 12,
				TavernTheme.GOLD if active else TavernTheme.TEXT)
			var occupant: String = str(hint["occupant"])
			var mark_icon := PixelIcons.Id.PLUS if occupant.is_empty() else (PixelIcons.Id.CHECK if occupant == held.cat.name else PixelIcons.Id.RESET)
			draw_texture_rect(PixelIcons.tex(mark_icon), Rect2(aligned.position + Vector2(60, 6), Vector2(14, 14)), false)


func _draw_hover() -> void:
	if _dragging or hovered_id.is_empty():
		return
	if simulation.people.has(hovered_id):
		var rect: Rect2 = _tag_rect(hovered_id)
		draw_style_box(_tag_style, rect)
		var person: TavernPerson = simulation.people[hovered_id] as TavernPerson
		var text_x := 6.0
		if person.is_cat():
			var st := person.cat.station
			var icon_id := PixelIcons.Id.SLEEP if st.is_empty() else (PixelIcons.Id.SHAKER if st.begins_with("bar") else PixelIcons.Id.BROOM)
			draw_texture_rect(PixelIcons.tex(icon_id), Rect2(rect.position + Vector2(5, 3), Vector2(14, 14)), false)
			text_x = 22.0
		draw_string(font, rect.position + Vector2(text_x, 15.0), _tag_text(hovered_id), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, TavernTheme.TEXT)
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
	var anchor: Vector2 = (_feet(person) + shift).round()
	var pose_transform := Transform2D(rotation, Vector2(person.facing, 1.0) * stretch, 0.0, anchor)
	draw_set_transform_matrix(pose_transform)
	if art.uses_walk_animation(person):
		art.walk_animation.draw_on(self, person)
	elif art.drinks.supports(person):
		art.drinks.draw_on(self, person)
	else:
		art.draw_pose_on(self, person)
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


func _draw_bubble(person: TavernPerson) -> void:
	var rect: Rect2 = _bubble_rect(person)
	draw_style_box(_bubble_style, rect)
	draw_string(font, rect.position + Vector2(8.0, 15.0), person.speech, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 14.0, 12, Color("18142b"))


func _draw_text(text: String, point: Vector2, color: Color, font_size: int) -> void:
	draw_string_outline(font, point, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, 3, Color(0.2, 0.13, 0.08, color.a))
	draw_string(font, point, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)

extends RefCounted
class_name TavernLayout

## 任务栏条带上的横向布局。所有对象站在同一条地面线上，只有 X 可变。
## 酒摊中心固定在画布宽度的黄金分割点；桌椅和装饰保存相对酒摊的偏移。

const HEIGHT: float = 280.0
const GROUND: float = HEIGHT
const DEFAULT_WIDTH: float = 1920.0
const MIN_WIDTH: float = 1280.0
const MAX_WIDTH: float = 4096.0
const GOLDEN: float = 0.382
const SHOP_SIZE := Vector2(352.0, 176.0)
## 关卡资源中酒摊标记相对立面左缘的偏移，沿用旧立面的吧台岗位锚点。
const SHOP_ANCHOR := Vector2(218.0, SHOP_SIZE.y)
## 两个调酒位相对立面左缘的 X，以及顾客在双窗口前的点单锚点（间距 74px > 最宽水豚站姿 73px，零袖口叠压）。
const BAR_SLOT_X: Array[float] = [166.0, 256.0]
const BAR_ORDER_X: Array[float] = [152.0, 226.0]
const ORDER_OFFSET: float = 46.0
const QUEUE_START: float = 26.0
const QUEUE_STEP: float = 38.0
const QUEUE_FIRST_X: float = 300.0
const QUEUE_SLOT_GAP: float = 73.0
const QUEUE_MAX: int = 4
## 各顾客物种站姿横向完整半宽（逻辑像素），保证同物种最宽水豚(73px)在排队与候单时完全不重叠。
const PERSON_HALF_SPAN: Dictionary = {
	"customer_capybara": 36.5,
	"customer_raccoon": 34.0,
	"customer_fox": 33.0,
	"customer_squirrel": 32.5,
	"customer_dog": 26.5,
	"customer_rabbit": 23.0,
}
const SET_HALF: float = 78.0
const SEAT_OFFSET: float = 48.0
const CLEAN_HALF: float = 30.0
const MAX_SETS: int = 4
const EDGE_MARGIN: float = 10.0
## 1280 基准宽度下 spawn_x 与 decision_x 的标准街区前置距离，用于多屏宽到达时间对齐。
const REFERENCE_APPROACH_PX: float = 467.0
const APRON_RIGHT_BUFFER: float = 180.0
const APRON_LEFT_BUFFER: float = 260.0
const COMMUTE_BLEND_PX: float = 180.0

const DEFAULT_LEVEL: GDLevelSceneRes = preload("res://game_res/level/desktop_tavern.tres")

var width: float = DEFAULT_WIDTH
var shop_left: float = 0.0
## 以下偏移均相对立面左缘。
var clean_offset: float = -44.0
var set_slots: Array[float] = [620.0, 790.0, 960.0, -180.0]
var cat_spots: Array[float] = [423.0, 503.0, -87.0]
## id -> {"x": float, "look": int, "seats": [seat, seat]}，seat = {"occupant", "dirty", "dirty_time", "cup", "drink"}
var sets: Dictionary = {}
## 装饰 id -> {"x": float}，只包含已摆放的装饰。
var decor: Dictionary = {}
var next_set_id: int = 1
var _level: GDLevelSceneRes


func _init(level: GDLevelSceneRes = DEFAULT_LEVEL, canvas_width: float = DEFAULT_WIDTH) -> void:
	_level = level
	_read_level()
	width = clampf(canvas_width, MIN_WIDTH, MAX_WIDTH)
	shop_left = _shop_left_for(width)


static func validate_level(level: GDLevelSceneRes) -> PackedStringArray:
	var errors := PackedStringArray()
	if level == null or level.archetype_library == null:
		errors.append("缺少桌面关卡或原型库")
		return errors
	var roles := _placement_roles(level)
	var counts := {"shop": 0, "table_set": 0, "cleaning": 0, "cat_spot": 0}
	var ids: Dictionary[int, bool] = {}
	for value: Variant in level.placements:
		var point := value as GDPlacementData.PlacementInstance
		if point == null or not roles.has(point.archetype_stable_id):
			errors.append("桌面摆放缺少有效原型")
			continue
		if point.instance_id <= 0 or ids.has(point.instance_id) or not is_finite(point.position.x):
			errors.append("无效的桌面摆放编号或坐标 %d" % point.instance_id)
		ids[point.instance_id] = true
		var role: String = roles[point.archetype_stable_id]
		if counts.has(role):
			counts[role] += 1
	if counts["shop"] != 1:
		errors.append("桌面关卡需要一个酒摊，实际为 %d" % counts["shop"])
	if counts["cleaning"] != 1:
		errors.append("桌面关卡需要一个保洁区，实际为 %d" % counts["cleaning"])
	if counts["table_set"] < MAX_SETS:
		errors.append("桌面关卡需要 %d 个桌椅落位，实际为 %d" % [MAX_SETS, counts["table_set"]])
	if counts["cat_spot"] < TavernCatalog.STARTER_CATS.size():
		errors.append("桌面关卡需要 %d 个猫出生点，实际为 %d" % [TavernCatalog.STARTER_CATS.size(), counts["cat_spot"]])
	return errors


static func _placement_roles(level: GDLevelSceneRes) -> Dictionary[int, String]:
	var roles: Dictionary[int, String] = {}
	for archetype: GDArchetypeRes in level.archetypes:
		if archetype is TavernPlacementArchetype:
			roles[archetype.stable_id] = (archetype as TavernPlacementArchetype).role
	return roles


func _read_level() -> void:
	if _level == null or not validate_level(_level).is_empty():
		return
	var roles := _placement_roles(_level)
	var origin: float = 0.0
	for point: GDPlacementData.PlacementInstance in _level.placements:
		if roles[point.archetype_stable_id] == "shop":
			origin = point.position.x - SHOP_ANCHOR.x
	var slots: Array[float] = []
	var spots: Array[float] = []
	for point: GDPlacementData.PlacementInstance in _level.placements:
		var offset: float = point.position.x - origin
		match roles[point.archetype_stable_id]:
			"table_set": slots.append(offset)
			"cat_spot": spots.append(offset)
			"cleaning": clean_offset = offset
	set_slots = slots
	cat_spots = spots


static func _shop_left_for(canvas_width: float) -> float:
	return roundf(canvas_width * GOLDEN - SHOP_SIZE.x * 0.5)


## 画布宽度变化后，酒摊回到黄金分割点，其余对象保持相对酒摊的偏移并校正到可用范围。
func set_width(canvas_width: float) -> void:
	var new_width: float = clampf(canvas_width, MIN_WIDTH, MAX_WIDTH)
	var new_left: float = _shop_left_for(new_width)
	var shift: float = new_left - shop_left
	width = new_width
	shop_left = new_left
	for id: String in sets:
		sets[id]["x"] = float(sets[id]["x"]) + shift
	for id: String in decor:
		decor[id]["x"] = float(decor[id]["x"]) + shift
	_settle_all()


func _settle_all() -> void:
	for id: String in sets.keys():
		var settled: float = resolve_set_x(float(sets[id]["x"]), id)
		if is_nan(settled):
			sets.erase(id)
		else:
			sets[id]["x"] = settled
	for id: String in decor.keys():
		decor[id]["x"] = resolve_decor_x(float(decor[id]["x"]), id)


# --- 酒摊与工位 ---------------------------------------------------------------

func shop_bounds() -> Rect2:
	return Rect2(Vector2(shop_left, GROUND - SHOP_SIZE.y), SHOP_SIZE)


func shop_center() -> float:
	return shop_left + SHOP_SIZE.x * 0.5


func shop_right() -> float:
	return shop_left + SHOP_SIZE.x


func clean_x() -> float:
	return clampf(shop_left + clean_offset, CLEAN_HALF + EDGE_MARGIN, width - CLEAN_HALF - EDGE_MARGIN)


func station_x(station: String) -> float:
	match station:
		"bar_0": return shop_left + BAR_SLOT_X[0]
		"bar_1": return shop_left + BAR_SLOT_X[1]
		"clean_0": return clean_x()
	return shop_center()


func order_x(slot: int) -> float:
	return shop_left + BAR_ORDER_X[clampi(slot, 0, BAR_ORDER_X.size() - 1)]


func queue_zone_end_x() -> float:
	return shop_right() + QUEUE_START + QUEUE_STEP * float(QUEUE_MAX)


func queue_x(index: int) -> float:
	if index >= QUEUE_MAX:
		return queue_zone_end_x()
	return shop_left + QUEUE_FIRST_X + QUEUE_SLOT_GAP * float(maxi(0, index))


static func min_queue_spacing(front_profile: String, back_profile: String) -> float:
	return float(PERSON_HALF_SPAN.get(front_profile, 28.0)) + float(PERSON_HALF_SPAN.get(back_profile, 28.0))


## 路人走到这里时决定是否进店（当队尾延伸时由模拟层按体宽顺延）。
func decision_x() -> float:
	return queue_zone_end_x() + 20.0


func spawn_x() -> float:
	return width + 50.0


func reference_spawn_x() -> float:
	return decision_x() + REFERENCE_APPROACH_PX


## 全画布保持 1.0 倍角色原生接地步速，消除超宽屏远端快进步频与店前加减速跳变。
func outer_commute_factor(_x: float) -> float:
	return 1.0


func max_street_guests() -> int:
	return maxi(36, ceili(width / 64.0))


func exit_x() -> float:
	return -50.0


func clamp_x(x: float, half: float = 24.0) -> float:
	return clampf(x, half + EDGE_MARGIN, width - half - EDGE_MARGIN)


func cat_spot_x(index: int) -> float:
	if cat_spots.is_empty():
		return clamp_x(shop_right() + 80.0)
	return clamp_x(shop_left + cat_spots[index % cat_spots.size()])


# --- 桌椅 ---------------------------------------------------------------------

func set_ids() -> Array[String]:
	var result: Array[String] = []
	for id: String in sets:
		result.append(id)
	return result


func seat_ids() -> Array[String]:
	var result: Array[String] = []
	for id: String in sets:
		result.append(id + ":0")
		result.append(id + ":1")
	return result


func has_seat(seat_id: String) -> bool:
	var parts: PackedStringArray = seat_id.split(":")
	return parts.size() == 2 and sets.has(parts[0]) and parts[1] in ["0", "1"]


func seat(seat_id: String) -> Dictionary:
	var parts: PackedStringArray = seat_id.split(":")
	return sets[parts[0]]["seats"][parts[1].to_int()]


func seat_set(seat_id: String) -> String:
	return seat_id.get_slice(":", 0)


func seat_index(seat_id: String) -> int:
	return seat_id.get_slice(":", 1).to_int()


## 左座为 -1，右座为 +1。
func seat_side(seat_id: String) -> float:
	return -1.0 if seat_index(seat_id) == 0 else 1.0


func seat_position(seat_id: String) -> Vector2:
	return Vector2(float(sets[seat_set(seat_id)]["x"]) + SEAT_OFFSET * seat_side(seat_id), GROUND)


func cup_position(seat_id: String) -> Vector2:
	return Vector2(float(sets[seat_set(seat_id)]["x"]) + 13.0 * seat_side(seat_id), GROUND - 34.0)


func partner_seat(seat_id: String) -> String:
	return "%s:%d" % [seat_set(seat_id), 1 - seat_index(seat_id)]


func is_seat_free(seat_id: String) -> bool:
	var data: Dictionary = seat(seat_id)
	return str(data["occupant"]).is_empty() and not bool(data["dirty"])


func free_seats(excluded_set: String = "") -> Array[String]:
	var result: Array[String] = []
	for id: String in seat_ids():
		if seat_set(id) != excluded_set and is_seat_free(id):
			result.append(id)
	return result


func set_in_use(set_id: String) -> bool:
	if not sets.has(set_id):
		return false
	for data: Dictionary in sets[set_id]["seats"]:
		if not str(data["occupant"]).is_empty():
			return true
	return false


static func _new_seat() -> Dictionary:
	return {"occupant": "", "dirty": false, "dirty_time": 0.0, "cup": "none", "drink": ""}


## 在首个可用的默认落位摆一套桌椅，返回其 id；没有空位时返回空串。
func place_set(look: int = 0) -> String:
	if sets.size() >= MAX_SETS:
		return ""
	var target: float = NAN
	for offset: float in set_slots:
		var candidate: float = resolve_set_x(shop_left + offset, "")
		if not is_nan(candidate) and absf(candidate - (shop_left + offset)) < 1.0:
			target = candidate
			break
	if is_nan(target):
		target = resolve_set_x(shop_right() + 260.0, "")
	if is_nan(target):
		return ""
	var id: String = "set_%d" % next_set_id
	next_set_id += 1
	sets[id] = {"x": target, "look": look, "seats": [_new_seat(), _new_seat()]}
	return id


func remove_set(set_id: String) -> bool:
	if not sets.has(set_id) or set_in_use(set_id):
		return false
	sets.erase(set_id)
	return true


## 桌椅不能压住酒摊、排队区、保洁区或其他桌椅。返回最近的合法 X，放不下时返回 NAN。
func resolve_set_x(x: float, ignore_id: String) -> float:
	var blocked: Array[Vector2] = [
		Vector2(shop_left - 6.0, queue_x(QUEUE_MAX) - 8.0),
		Vector2(clean_x() - CLEAN_HALF - 4.0, clean_x() + CLEAN_HALF + 4.0)]
	for id: String in sets:
		if id != ignore_id:
			blocked.append(Vector2(float(sets[id]["x"]) - SET_HALF - 4.0, float(sets[id]["x"]) + SET_HALF + 4.0))
	return _resolve(x, SET_HALF, blocked)


## 装饰画在立面之后，只需避开立面本身。
func resolve_decor_x(x: float, decor_id: String) -> float:
	var half: float = float(TavernCatalog.DECOR.get(decor_id, {"half": 24.0})["half"])
	var settled: float = _resolve(x, half, [Vector2(shop_left + 6.0, shop_right() - 6.0)])
	return clamp_x(x, half) if is_nan(settled) else settled


func _resolve(x: float, half: float, blocked: Array[Vector2]) -> float:
	var start: float = clamp_x(x, half)
	if _is_clear(start, half, blocked):
		return start
	var offset: float = 4.0
	while offset < width:
		for direction: float in [1.0, -1.0]:
			var candidate: float = start + offset * direction
			if candidate == clamp_x(candidate, half) and _is_clear(candidate, half, blocked):
				return candidate
		offset += 4.0
	return NAN


func _is_clear(x: float, half: float, blocked: Array[Vector2]) -> bool:
	for zone: Vector2 in blocked:
		if x + half > zone.x and x - half < zone.y:
			return false
	return true


# --- 装饰 ---------------------------------------------------------------------

func place_decor(decor_id: String) -> bool:
	if not TavernCatalog.DECOR.has(decor_id) or decor.has(decor_id):
		return false
	# 默认落位从立面两侧向外交替展开，避免堆在一起。
	var index: int = TavernCatalog.DECOR_ORDER.find(decor_id)
	var side: float = -1.0 if index % 2 == 0 else 1.0
	var distance: float = 70.0 + 62.0 * float(index / 2)
	var base: float = shop_left - distance if side < 0.0 else queue_x(QUEUE_MAX) + distance
	decor[decor_id] = {"x": resolve_decor_x(base, decor_id)}
	return true


func remove_decor(decor_id: String) -> bool:
	return decor.erase(decor_id)


func prosperity() -> int:
	var total: int = 0
	for id: String in decor:
		total += int(TavernCatalog.DECOR[id]["prosperity"])
	return total


# --- 存档 ---------------------------------------------------------------------

func to_data() -> Dictionary:
	var saved_sets: Dictionary = {}
	for id: String in sets:
		var item: Dictionary = sets[id]
		saved_sets[id] = {"offset": float(item["x"]) - shop_left, "look": int(item["look"])}
	var saved_decor: Dictionary = {}
	for id: String in decor:
		saved_decor[id] = float(decor[id]["x"]) - shop_left
	return {"sets": saved_sets, "decor": saved_decor, "next_set_id": next_set_id}


func restore(data: Dictionary, owned_sets: int, owned_decor: Array[String]) -> void:
	sets.clear()
	decor.clear()
	next_set_id = TavernData.integer(data.get("next_set_id", 1), 1, 1, 2000000000)
	var saved_sets: Variant = data.get("sets")
	if saved_sets is Dictionary:
		for raw_key: Variant in saved_sets:
			var id: String = str(raw_key)
			var value: Variant = saved_sets[raw_key]
			if sets.size() >= mini(owned_sets, MAX_SETS) or not id.begins_with("set_") or not value is Dictionary:
				continue
			var item: Dictionary = value as Dictionary
			var x: float = resolve_set_x(shop_left + TavernData.number(item.get("offset", 0.0), 0.0, -MAX_WIDTH, MAX_WIDTH), "")
			if is_nan(x):
				continue
			# 顾客不随存档恢复，座位总是以空净状态重建。
			sets[id] = {"x": x, "look": TavernData.integer(item.get("look", 0), 0, 0, TavernCatalog.TABLE_LOOKS.size() - 1),
				"seats": [_new_seat(), _new_seat()]}
			next_set_id = maxi(next_set_id, id.trim_prefix("set_").to_int() + 1)
	var saved_decor: Variant = data.get("decor")
	if saved_decor is Dictionary:
		for raw_key: Variant in saved_decor:
			var id: String = str(raw_key)
			if id in owned_decor and TavernCatalog.DECOR.has(id) and not decor.has(id):
				decor[id] = {"x": resolve_decor_x(shop_left + TavernData.number(saved_decor[raw_key], 0.0, -MAX_WIDTH, MAX_WIDTH), id)}

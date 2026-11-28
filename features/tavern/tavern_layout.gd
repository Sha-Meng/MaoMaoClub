extends RefCounted
class_name TavernLayout

const SIZE: Vector2 = Vector2(960.0, 280.0)
const GROUND: float = SIZE.y
const SHOP_SIZE: Vector2 = Vector2(258.0, 172.0)
const MAX_FURNITURE: int = 16

const DEFAULT_LEVEL: GDLevelSceneRes = preload("res://game_res/level/desktop_tavern.tres")
# 这些实例在首版存档中已有业务键。新增家具使用关卡实例号。
const LEGACY_FURNITURE: Dictionary[int, String] = {
	10001: "chair_0", 10002: "chair_1", 10003: "chair_2", 10004: "chair_3",
	10005: "table_0", 10006: "table_1",
}

var _level: GDLevelSceneRes
var objects: Dictionary = {}
var homes: Dictionary = {}
var next_id: int = 10


func _init(level: GDLevelSceneRes = DEFAULT_LEVEL) -> void:
	_level = level
	reset()


static func validate_level(level: GDLevelSceneRes) -> PackedStringArray:
	var errors := PackedStringArray()
	if level == null or level.archetype_library == null:
		errors.append("缺少桌面关卡或原型库")
		return errors
	var roles := _placement_roles(level)
	var required := {"shop": 0, "manager": 0, "server": 0}
	var ids: Dictionary[int, bool] = {}
	var furniture_count := 0
	for value: Variant in level.placements:
		var point := value as GDPlacementData.PlacementInstance
		if point == null or not roles.has(point.archetype_stable_id):
			errors.append("桌面摆放缺少有效原型")
			continue
		if point.instance_id <= 0 or ids.has(point.instance_id) or not is_finite(point.position.x):
			errors.append("无效的桌面摆放编号或坐标 %d" % point.instance_id)
		ids[point.instance_id] = true
		var role: String = roles[point.archetype_stable_id]
		if required.has(role):
			required[role] += 1
		if role in ["shop", "chair", "table"]:
			furniture_count += 1
	for role: String in required:
		if required[role] != 1:
			errors.append("桌面关卡需要一个 %s，实际为 %d" % [role, required[role]])
	if furniture_count > MAX_FURNITURE:
		errors.append("桌面初始家具超过容量 %d" % MAX_FURNITURE)
	return errors


static func _placement_roles(level: GDLevelSceneRes) -> Dictionary[int, String]:
	var roles: Dictionary[int, String] = {}
	for archetype: GDArchetypeRes in level.archetypes:
		if archetype is TavernPlacementArchetype:
			roles[archetype.stable_id] = (archetype as TavernPlacementArchetype).role
	return roles


func reset() -> void:
	objects.clear()
	homes.clear()
	var roles := _placement_roles(_level)
	for point: GDPlacementData.PlacementInstance in _level.placements:
		var kind: String = roles[point.archetype_stable_id]
		var position := clamp_position(Vector2(point.position.x, GROUND), kind)
		if kind in ["manager", "server"]:
			homes[kind] = position
		elif kind == "shop":
			objects["shop"] = {"kind": kind, "position": position}
			homes["bartender"] = position
		else:
			var key: String = LEGACY_FURNITURE.get(point.instance_id, "")
			if not key.begins_with(kind + "_"):
				key = "%s_level_%d" % [kind, point.instance_id]
			objects[key] = {"kind": kind, "position": position}
			if kind == "chair":
				objects[key].merge({"occupant": "", "dirty": false, "cup": "none"})
	next_id = 10


func clamp_position(point: Vector2, kind: String = "person") -> Vector2:
	var margin: float = 52.0 if kind != "shop" else SHOP_SIZE.x * 0.5 + 4.0
	return Vector2(clampf(point.x, margin, SIZE.x - margin), GROUND)


func place_position(point: Vector2, kind: String = "person") -> Vector2:
	return clamp_position(point, kind)


func shop_position() -> Vector2:
	return objects["shop"]["position"] as Vector2


func shop_bounds() -> Rect2:
	return Rect2(shop_position() - Vector2(SHOP_SIZE.x * 0.5, SHOP_SIZE.y), SHOP_SIZE)


func pickup_position() -> Vector2:
	return clamp_position(shop_position() + Vector2(88.0, 0.0))


func chair_ids() -> Array[String]:
	var result: Array[String] = []
	for key: String in objects:
		if objects[key]["kind"] == "chair":
			result.append(key)
	return result


func nearest_free_chair(point: Vector2, excluded_id: String = "") -> String:
	var result: String = ""
	var distance: float = INF
	for key: String in chair_ids():
		if key == excluded_id:
			continue
		var item: Dictionary = objects[key]
		if str(item.get("occupant", "")) != "" or bool(item.get("dirty", false)):
			continue
		var current_distance: float = point.distance_squared_to(item["position"] as Vector2)
		if current_distance < distance:
			result = key
			distance = current_distance
	return result


func cup_position(chair_id: String) -> Vector2:
	if not objects.has(chair_id):
		return Vector2.ZERO
	var chair_position: Vector2 = objects[chair_id]["position"] as Vector2
	var closest: Vector2 = chair_position + Vector2(2.0, -27.0)
	var distance: float = 90.0
	for key: String in objects:
		if objects[key]["kind"] == "table":
			var point: Vector2 = objects[key]["position"] as Vector2
			var current: float = point.distance_to(chair_position)
			if current < distance:
				distance = current
				closest = point + Vector2(-12.0 if chair_position.x < point.x else 12.0, -34.0)
	return closest


func add_furniture(kind: String) -> String:
	if kind not in ["chair", "table"] or objects.size() >= MAX_FURNITURE:
		return ""
	var key: String = "%s_%d" % [kind, next_id]
	next_id += 1
	objects[key] = {"kind": kind, "position": Vector2(80.0 + float((next_id * 73) % 800), GROUND), "occupant": "", "dirty": false, "cup": "none"}
	return key


func to_data() -> Dictionary:
	return {"objects": objects.duplicate(true), "homes": homes.duplicate(true), "next_id": next_id}


func restore(data: Dictionary) -> void:
	reset()
	var source: Variant = data.get("objects")
	if source is Dictionary:
		var cleaned: Dictionary = {}
		for raw_key: Variant in source:
			if cleaned.size() >= MAX_FURNITURE:
				break
			var key: String = str(raw_key)
			var item_value: Variant = source[raw_key]
			if not item_value is Dictionary:
				continue
			var item: Dictionary = item_value as Dictionary
			var kind: String = str(item.get("kind", ""))
			if kind not in ["chair", "table", "shop"] or (kind == "shop" and key != "shop"):
				continue
			if kind != "shop" and not key.begins_with(kind + "_"):
				continue
			cleaned[key] = {"kind": kind, "position": clamp_position(TavernPerson.safe_vector(item.get("position"), Vector2(480.0, GROUND)), kind),
				"occupant": str(item.get("occupant", "")), "dirty": bool(item.get("dirty", false)), "cup": str(item.get("cup", "none")) if str(item.get("cup", "none")) in ["none", "full", "empty"] else "none", "order": TavernData.integer(item.get("order", 0))}
		if not cleaned.has("shop"):
			cleaned["shop"] = objects["shop"]
		objects = cleaned
	var saved_homes: Variant = data.get("homes")
	if saved_homes is Dictionary:
		for key: String in CastCatalog.STAFF_IDS:
			homes[key] = clamp_position(TavernPerson.safe_vector(saved_homes.get(key), homes[key] as Vector2))
	homes["bartender"] = shop_position()
	next_id = TavernData.integer(data.get("next_id", 10), 10, 10, 2000000000)
	while objects.has("chair_%d" % next_id) or objects.has("table_%d" % next_id):
		next_id += 1

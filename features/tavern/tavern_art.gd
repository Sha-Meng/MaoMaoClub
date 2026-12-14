extends RefCounted
class_name TavernArt

const SHEETS: Array[Texture2D] = [preload("res://assets/tavern/customers_first.png"), preload("res://assets/tavern/customers_extra.png"), preload("res://assets/tavern/cat_team.png")]
const FACADE: Texture2D = preload("res://assets/tavern/outdoor_frontage.png")
const TERRACE_CHAIR: Texture2D = preload("res://assets/tavern/terrace_chair.png")
const TERRACE_TABLE: Texture2D = preload("res://assets/tavern/terrace_table.png")
const NEON: Texture2D = preload("res://assets/tavern/street_props/frontage_lights.png")
# 以下坐标相对立面左上角，单位为桌面逻辑像素。
const DOOR_RECT := Rect2(40, 37, 56, 136)
const COUNTER_FRONT := Rect2(104, 123, 229, 53)
const COUNTER_SURFACE_Y := 125.0
const SUPPORTED_ACTIONS: Array[String] = ["idle", "idle_work", "idle_stand", "idle_sit", "walk", "sit_down", "drink", "chat", "listen", "stand_up", "drag_hold", "land", "pay", "mix_drink", "pour_drink", "place_drink", "take_tray", "carry_tray", "hold_tray", "serve_drink", "collect_glass", "react_click", "story", "loosen_tie", "slow_nod", "quip", "sketch", "phone", "greet", "align_glass", "apron", "order", "receive_drink", "wipe_glass", "wipe_counter", "pickup_bottle", "toast", "adjust_chain", "laugh", "show_sketch", "wipe_table", "nap", "play", "pounce"]
## 顾客落座后的状态：坐姿绘制，不参与行走动画。
const SEATED_STATES: Array[String] = ["seating", "drinking", "standing"]

var frames: Dictionary = {}
var source_heights: Dictionary = {}
var polygons: Dictionary = {}
var texture_uvs: Dictionary = {}
var pivots: Dictionary = {}
var walk_animation: TavernWalkArt = TavernWalkArt.new()
var drinks: TavernDrinkArt


func _init() -> void:
	for profile_id: String in CastCatalog.all_ids():
		var profile: Dictionary = CastCatalog.profile(profile_id)
		var sheet_index: int = int(profile["sheet"])
		var row: int = int(profile["row"])
		var texture: Texture2D = SHEETS[sheet_index]
		var source_image: Image = texture.get_image()
		var image_size: Vector2i = source_image.get_size()
		var regions: Array[Rect2] = []
		var row_polygons: Array[PackedVector2Array] = []
		var row_uvs: Array[PackedVector2Array] = []
		var row_pivots: Array[Vector2] = []
		var bitmap: BitMap = BitMap.new()
		bitmap.create_from_image_alpha(source_image, 0.12)
		for column: int in range(6):
			var x0: int = roundi(float(column) * image_size.x / 6.0)
			var x1: int = roundi(float(column + 1) * image_size.x / 6.0)
			var y0: int = row * image_size.y / 3
			var y1: int = (row + 1) * image_size.y / 3
			var cell: Rect2i = Rect2i(x0, y0, x1 - x0, y1 - y0)
			var contours: Array[PackedVector2Array] = bitmap.opaque_to_polygons(cell, 1.0)
			var largest: PackedVector2Array = PackedVector2Array()
			var largest_area: float = 0.0
			for contour: PackedVector2Array in contours:
				var area: float = _polygon_area(contour)
				if area > largest_area:
					largest_area = area
					largest = contour
			var source_polygon: PackedVector2Array = PackedVector2Array()
			var uvs: PackedVector2Array = PackedVector2Array()
			var bounds: Rect2 = Rect2(Vector2(cell.position), Vector2.ZERO)
			for point: Vector2 in largest:
				var source_point: Vector2 = point + Vector2(cell.position)
				if source_polygon.is_empty():
					bounds.position = source_point
				else:
					bounds = bounds.expand(source_point)
				source_polygon.append(source_point)
				uvs.append(source_point / Vector2(image_size))
			var foot_min: float = INF
			var foot_max: float = -INF
			for point: Vector2 in source_polygon:
				if point.y >= bounds.end.y - bounds.size.y * 0.045:
					foot_min = minf(foot_min, point.x)
					foot_max = maxf(foot_max, point.x)
			var origin_point := Vector2((foot_min + foot_max) * 0.5, bounds.end.y)
			# 若单元格按 160×128 统一中心脚底线 (80, 120) 绘制，则优先对齐整数网格基准避免切帧抖动。
			var nominal_bottom := float(cell.position.y + cell.size.y - roundi(float(cell.size.y) * 8.0 / 128.0))
			if absf(bounds.end.y - nominal_bottom) <= 5.0:
				origin_point = Vector2(float(cell.position.x) + float(cell.size.x) * 0.5, nominal_bottom)
			row_pivots.append(origin_point)
			row_polygons.append(source_polygon)
			row_uvs.append(uvs)
			regions.append(bounds)
		frames[profile_id] = regions
		polygons[profile_id] = row_polygons
		texture_uvs[profile_id] = row_uvs
		pivots[profile_id] = row_pivots
		var target_h: float = float(CastCatalog.profile(profile_id)["height"])
		var raw_h: float = maxf(1.0, regions[0].size.y)
		source_heights[profile_id] = target_h if absf(raw_h - target_h) <= 4.0 else raw_h
	var seated_heights: Dictionary = {}
	for id: String in CastCatalog.CUSTOMER_IDS:
		seated_heights[id] = (frames[id][3] as Rect2).size.y * float(CastCatalog.profile(id)["height"]) / float(source_heights[id])
	drinks = TavernDrinkArt.new(seated_heights)


func _polygon_area(points: PackedVector2Array) -> float:
	var area: float = 0.0
	for index: int in range(points.size()):
		var next: Vector2 = points[(index + 1) % points.size()]
		area += points[index].x * next.y - next.x * points[index].y
	return absf(area) * 0.5


func body_polygon(person: TavernPerson) -> PackedVector2Array:
	var pose: int = pose_for(person)
	var points: PackedVector2Array = polygons[person.profile_id][pose] as PackedVector2Array
	var origin: Vector2 = pivots[person.profile_id][pose] as Vector2
	var factor: float = float(CastCatalog.profile(person.profile_id)["height"]) / float(source_heights[person.profile_id])
	var result: PackedVector2Array = PackedVector2Array()
	var settling: bool = person.action in ["sit_down", "stand_up"] and CastCatalog.is_customer(person.profile_id)
	for point: Vector2 in points:
		var local: Vector2 = (point - origin) * factor
		result.append(posture_point(person, local) if settling else local)
	return result


func posture_point(person: TavernPerson, point: Vector2) -> Vector2:
	if not CastCatalog.is_customer(person.profile_id) or person.action not in ["sit_down", "stand_up"]:
		return point
	# Only the upper body settles around the seated pelvis; pelvis and feet never slide.
	var pelvis: Vector2 = Vector2(0.0, -27.0)
	var height: float = float(CastCatalog.profile(person.profile_id)["height"])
	var weight: float = smoothstep(0.0, 1.0, (pelvis.y - point.y) / (height * 0.38))
	var progress: float = smoothstep(0.0, 1.0, person.state_time / (0.55 if person.action == "sit_down" else 0.5))
	var angle: float = -0.035 * (1.0 - progress) if person.action == "sit_down" else -0.045 * progress
	return point.lerp(pelvis + (point - pelvis).rotated(angle), weight)


func body_bounds(person: TavernPerson) -> Rect2:
	if walk_animation.supports(person):
		return walk_animation.bounds_for(person)
	if drinks.supports(person):
		return drinks.bounds_for(person)
	var source: Rect2 = region_for(person)
	var origin: Vector2 = pivots[person.profile_id][pose_for(person)] as Vector2
	var factor: float = float(CastCatalog.profile(person.profile_id)["height"]) / float(source_heights[person.profile_id])
	var offset: Vector2 = (source.position - origin) * factor
	var dimensions: Vector2 = source.size * factor
	if person.facing < 0.0:
		offset.x = -offset.x - dimensions.x
	return Rect2(offset, dimensions)


func pose_for(person: TavernPerson) -> int:
	var seated: bool = person.state in SEATED_STATES
	if CastCatalog.is_customer(person.profile_id):
		if person.action in ["idle_sit", "sit_down", "stand_up"]:
			return 3
		if person.action in ["chat", "story", "quip", "greet", "order", "phone", "loosen_tie", "slow_nod", "sketch", "show_sketch", "react_click"]:
			return 5 if seated else 1
		return 3 if seated else 0
	match person.action:
		"mix_drink": return 3
		"pour_drink", "pickup_bottle": return 4
		"place_drink", "serve_drink", "align_glass": return 5
		"collect_glass", "wipe_counter", "wipe_table": return 2
		"wipe_glass": return 1 if person.profile_id == "bartender" else 2
		"take_tray", "hold_tray", "carry_tray": return 1 if person.profile_id == "server" else 5
		"greet", "story", "chat", "quip", "laugh": return 1 if person.profile_id == "manager" else 0
	return 0


func is_walking(person: TavernPerson) -> bool:
	return person.walking and person.action in ["walk", "carry_tray"] and not person.dragging


func uses_walk_animation(person: TavernPerson) -> bool:
	return walk_animation.supports(person)


func region_for(person: TavernPerson) -> Rect2:
	var regions: Array = frames[person.profile_id]
	return regions[pose_for(person)] as Rect2


func texture_for(profile_id: String) -> Texture2D:
	return SHEETS[int(CastCatalog.profile(profile_id)["sheet"])]


func draw_pose_on(canvas: CanvasItem, person: TavernPerson) -> void:
	var pose: int = pose_for(person)
	var raw_src: Rect2 = frames[person.profile_id][pose] as Rect2
	var src: Rect2 = Rect2(raw_src.position.round(), raw_src.size.round())
	var origin: Vector2 = pivots[person.profile_id][pose] as Vector2
	var factor: float = float(CastCatalog.profile(person.profile_id)["height"]) / float(source_heights[person.profile_id])
	var dst_pos: Vector2 = ((src.position - origin) * factor).round()
	var dst_size: Vector2 = (src.size * factor).round()
	canvas.draw_texture_rect_region(texture_for(person.profile_id), Rect2(dst_pos, dst_size), src, person.tint)


func draw_size(person: TavernPerson) -> Vector2:
	var region: Rect2 = region_for(person)
	return (region.size * float(CastCatalog.profile(person.profile_id)["height"]) / float(source_heights[person.profile_id])).round()

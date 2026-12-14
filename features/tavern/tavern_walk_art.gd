extends RefCounted
class_name TavernWalkArt

const SHEETS: Dictionary = {
	"customer_squirrel": preload("res://assets/tavern/walk_complete/customer_squirrel.png"),
	"customer_dog": preload("res://assets/tavern/walk_complete/customer_dog.png"),
	"customer_capybara": preload("res://assets/tavern/walk_complete/customer_capybara.png"),
	"customer_fox": preload("res://assets/tavern/walk_complete/customer_fox.png"),
	"customer_rabbit": preload("res://assets/tavern/walk_complete/customer_rabbit.png"),
	"customer_raccoon": preload("res://assets/tavern/walk_complete/customer_raccoon.png"),
	"manager": preload("res://assets/tavern/walk_complete/manager.png"),
	"bartender": preload("res://assets/tavern/walk_complete/bartender.png"),
	"server": preload("res://assets/tavern/walk_complete/server.png"),
	"server_carry": preload("res://assets/tavern/walk_complete/server_carry.png"),
}
const BRIEFCASE: Texture2D = preload("res://assets/tavern/street_props/briefcase.png")
const WALK_FRAMES: int = 8
const IDLE_FRAME: int = 8
const GREET_FRAME: int = 9
const COLS: int = 5
const ROWS: int = 2
const FOOT_FROM_BOTTOM_RATIO: float = 8.0 / 128.0
# 保留历史常量签名以便外部工具兼容。
const SMOOTH_FRAMES: int = 32
const SMOOTH_CELL: Vector2 = Vector2(320.0, 240.0)
const SMOOTH_ORIGIN: Vector2 = Vector2(160.0, 224.0)
const SMOOTH_SCALE: float = 2.0
const SMOOTH_FOLDER: String = "res://assets/tavern/walk_smooth/"

static var _catalog: Dictionary = {}
var frames: Dictionary:
	get:
		if _catalog.is_empty():
			for key: String in SHEETS:
				_catalog[key] = _register_sheet(key)
		return _catalog


static func invalidate_cache() -> void:
	_catalog.clear()


func _register_sheet(key: String) -> Array[Dictionary]:
	var texture: Texture2D = SHEETS[key] as Texture2D
	var image: Image = texture.get_image()
	var tex_size: Vector2i = image.get_size()
	var cell_w: int = tex_size.x / COLS
	var cell_h: int = tex_size.y / ROWS
	var profile_id: String = "server" if key == "server_carry" else key
	var target_height: float = float(CastCatalog.profile(profile_id)["height"])
	var poses: Array[Dictionary] = []
	var idle_used_h: int = 1
	var raw_cells: Array[Dictionary] = []
	for index: int in range(COLS * ROWS):
		var col: int = index % COLS
		var row: int = index / COLS
		var cell_rect := Rect2i(col * cell_w, row * cell_h, cell_w, cell_h)
		var sub: Image = image.get_region(cell_rect)
		var used: Rect2i = sub.get_used_rect()
		if used.size.x <= 0 or used.size.y <= 0:
			used = Rect2i(cell_w / 4, cell_h / 4, cell_w / 2, cell_h / 2)
		if index == IDLE_FRAME:
			idle_used_h = maxi(1, used.size.y)
		raw_cells.append({"cell": cell_rect, "used": used})
	# 若原画已按 1:1 逻辑像素高度绘制（误差 2px 内），严格锁定 factor = 1.0，杜绝非整数 Mixel 模糊。
	var raw_factor: float = target_height / float(idle_used_h)
	var factor: float = 1.0 if absf(float(idle_used_h) - target_height) <= 4.0 else (0.5 if absf(raw_factor - 0.5) < 0.08 else raw_factor)
	var baseline_in_cell: int = cell_h - roundi(float(cell_h) * FOOT_FROM_BOTTOM_RATIO)
	for index: int in range(raw_cells.size()):
		var cell_rect: Rect2i = raw_cells[index]["cell"]
		var used: Rect2i = raw_cells[index]["used"]
		var src_rect := Rect2(Vector2(cell_rect.position + used.position), Vector2(used.size))
		# 统一以单元格水平中心和固定脚底线注册；若旧尺寸帧脚底不同，则回退到实测像素底边。
		var anchor_x: float = float(cell_rect.position.x) + float(cell_w) * 0.5
		var measured_bottom: float = float(cell_rect.position.y + used.end.y)
		var nominal_bottom: float = float(cell_rect.position.y + baseline_in_cell)
		var anchor_y: float = nominal_bottom if absf(measured_bottom - nominal_bottom) <= 5.0 else measured_bottom
		var origin := Vector2(anchor_x, anchor_y)
		var draw_offset := ((src_rect.position - origin) * factor).round()
		var draw_size := (src_rect.size * factor).round()
		poses.append({
			"src_rect": src_rect,
			"bounds": Rect2(draw_offset, draw_size),
			"factor": factor,
		})
	return poses


func supports(person: TavernPerson) -> bool:
	if person.profile_id == "manager" and person.action in ["idle", "toast"]:
		return true
	if person.dragging:
		return true
	if person.action in ["walk", "carry_tray", "hold_tray", "idle_stand", "drag_hold", "land"]:
		return true
	if CastCatalog.is_customer(person.profile_id):
		return person.state in ["entering", "leaving", "reseating"]
	return person.profile_id == "server" and person.action in ["idle", "apron"]


func key_for(person: TavernPerson) -> String:
	return "server_carry" if person.profile_id == "server" and person.carrying else person.profile_id


func frame_for(person: TavernPerson) -> int:
	if person.dragging:
		return 1 if int(floor(person.animation_time * 6.0)) % 2 == 0 else 5
	if person.walking and person.action in ["walk", "carry_tray"]:
		return posmod(floori(fposmod(person.walk_phase, 1.0) * float(WALK_FRAMES)), WALK_FRAMES)
	if person.action in ["toast", "greet"]:
		return GREET_FRAME
	# 任天堂式双帧呼吸律动（含耳尖与尾巴微摆），每角色相位错开避免齐步闪烁。
	var phase_seed: float = float(absi(person.id.hash()) % 11) * 0.27
	return GREET_FRAME if int(floor((person.animation_time + phase_seed) * 2.2)) % 2 == 1 else IDLE_FRAME


func pose_for(person: TavernPerson) -> Dictionary:
	return frames[key_for(person)][frame_for(person)]


func draw_on(canvas: CanvasItem, person: TavernPerson) -> void:
	var key: String = key_for(person)
	var pose: Dictionary = frames[key][frame_for(person)]
	var dst: Rect2 = pose["bounds"] as Rect2
	var src: Rect2 = pose["src_rect"] as Rect2
	canvas.draw_texture_rect_region(SHEETS[key] as Texture2D, dst, src, person.tint)
	if key == "customer_dog":
		var step_bob: int = -1 if frame_for(person) in [1, 2, 5, 6] else 0
		var swing: int = (1 if frame_for(person) in [0, 1, 7] else (-1 if frame_for(person) in [3, 4, 5] else 0)) if person.walking else 0
		var bag_size: Vector2 = BRIEFCASE.get_size()
		canvas.draw_texture_rect(BRIEFCASE, Rect2(Vector2(-18 + swing * 2, -32 + step_bob), bag_size), false, person.tint)


func smooth_frame_for(person: TavernPerson) -> int:
	return floori(fposmod(person.walk_phase, 1.0) * SMOOTH_FRAMES)


func bounds_for(person: TavernPerson) -> Rect2:
	var bounds: Rect2 = (frames[key_for(person)][frame_for(person)]["bounds"] as Rect2)
	var padded := Rect2(bounds.position - Vector2(6.0, 2.0), bounds.size + Vector2(12.0, 2.0))
	if person.facing < 0.0:
		padded.position.x = -padded.end.x
	return padded

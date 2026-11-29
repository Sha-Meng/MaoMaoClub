extends RefCounted
class_name TavernGroundedGait

# 新立绘中的骨盆高度、鞋面高度、左右腿分界及腿部影响范围（逻辑像素）。
const ANATOMY: Dictionary = {
	"customer_squirrel": [-25.0, -6.0, 0.0, -19.0, 19.0],
	"customer_dog": [-41.0, -8.0, 6.0, -18.0, 29.0],
	"customer_capybara": [-26.0, -8.0, -1.0, -23.0, 23.0],
	"customer_fox": [-40.0, -8.0, 4.0, -17.0, 25.0],
	"customer_rabbit": [-22.0, -7.0, 8.5, -12.0, 27.0],
	"customer_raccoon": [-27.0, -7.0, 4.0, -13.0, 23.0],
	"manager": [-24.0, -7.0, 4.0, -18.0, 28.0],
	"bartender": [-31.0, -8.0, 3.5, -19.0, 28.0],
	"server": [-22.0, -6.0, 3.0, -18.0, 24.0]}
const ARMS: Dictionary = {
	"customer_squirrel": [Rect2(-12,-49,8,24), Rect2(10,-46,8,23)],
	"customer_dog": [Rect2(-14,-65,10,34), Rect2(21,-64,11,33)],
	"customer_capybara": [Rect2(-29,-51,15,31), Rect2(23,-48,12,29)],
	"customer_fox": [Rect2(-14,-65,10,35), Rect2(17,-62,9,32)],
	"customer_rabbit": [Rect2(), Rect2()],
	"customer_raccoon": [Rect2(-12,-47,9,26), Rect2(15,-44,7,23)],
	"manager": [Rect2(-15,-46,12,23), Rect2()],
	"bartender": [Rect2(-19,-64,12,36), Rect2(19,-63,12,35)],
	"server": [Rect2(-16,-44,8,25), Rect2(18,-42,7,24)]}
# In the reviewed three-quarter portraits, source-left (0) is the camera-near
# leg. Source-right (1) is the far leg, irrespective of gait phase or mirroring.
# Keep this explicit per portrait so future art cannot inherit screen-X order.
const NEAR_LEG: Dictionary = {
	"customer_squirrel": 0, "customer_dog": 0, "customer_capybara": 0,
	"customer_fox": 0, "customer_rabbit": 0, "customer_raccoon": 0,
	"manager": 0, "bartender": 0, "server": 0, "server_carry": 0}

## 原画中露出的腿根高度、尾巴与近腿的分界、尾尖底边。衣摆以下才取腿部纹理。
## 坐标相对脚底原点，持盘图的围裙和尾根单独注册。
const CUTS: Dictionary[String, Vector3] = {
	"bartender": Vector3(-23, -13.5, -8), "manager": Vector3(-23, -12.5, -10),
	"server": Vector3(-11, -12.5, -12), "server_carry": Vector3(-11, -13.5, -12),
	"customer_dog": Vector3(-31, -11, -14), "customer_capybara": Vector3(-22, -23, -24),
	"customer_fox": Vector3(-16, -12.5, -8), "customer_rabbit": Vector3(-8, -10, -10),
	"customer_raccoon": Vector3(-15, -9, -6), "customer_squirrel": Vector3(-16, -13, -10),
}

## 双脚完成对齐所需的步数，见 TavernWalkPose.alignment_for。
const ALIGNED_CYCLES: float = 0.7
## 全速行走的共享网格按相位分档。128 档按最近相位取样，关键触地点落在整档上。
const PHASE_STEPS: int = 128
var _grids: Dictionary = {}
var _meshes: Dictionary = {}
var _signatures: Dictionary = {}
var _shared: Dictionary = {}
var _cache_frame: int = -1

static func stride_for(id: String) -> float:
	return float(TavernWalkPose.STRIDES[id])

static func speed_for(id: String) -> float:
	return float(CastCatalog.profile(id)["speed"])

static func is_supporting(person: TavernPerson, side: int) -> bool:
	return TavernWalkPose.phase_for(person,side) < TavernWalkPose.STANCE

static func foot_offset(person: TavernPerson, side: int) -> Vector2:
	return TavernWalkPose.foot_offset(person,side)

func _arm_weights(point: Vector2, person: TavernPerson) -> Vector2:
	var weights := Vector2.ZERO
	if person.carrying:
		return weights
	for side: int in range(2):
		var region: Rect2 = ARMS[person.profile_id][side]
		if not region.has_area():
			continue
		var horizontal := smoothstep(region.position.x-3.0, region.position.x+2.0, point.x) * (1.0-smoothstep(region.end.x-2.0, region.end.x+3.0, point.x))
		var vertical := smoothstep(region.position.y, region.end.y-5.0, point.y) * (1.0-smoothstep(region.end.y, region.end.y+4.0, point.y))
		weights[side] = horizontal * vertical
	return weights


func _body_point(point: Vector2, weight: Vector2, body: Vector2, arms: Array[Transform2D]) -> Vector2:
	return point + body + (arms[0]*point-point-body)*weight.x + (arms[1]*point-point-body)*weight.y


func displacement(point: Vector2, person: TavernPerson) -> Vector2:
	var pose := TavernWalkPose.evaluate(person)
	var cut := CUTS["server_carry" if person.profile_id == "server" and person.carrying else person.profile_id]
	if point.y < cut.x or (point.x < cut.y and point.y < cut.z):
		return _body_point(point, _arm_weights(point, person), pose.body, _arm_transforms(person, pose.body)) - point
	var side: int = 0 if point.x < float(ANATOMY[person.profile_id][2]) else 1
	return TavernWalkPose.row_transform(point.y, pose.legs[side], pose.body, cut.x) * point - point


func _arm_transforms(person: TavernPerson, body: Vector2) -> Array[Transform2D]:
	var result: Array[Transform2D] = []
	for side: int in range(2):
		var region: Rect2 = ARMS[person.profile_id][side]
		var shoulder: Vector2 = Vector2(region.get_center().x,region.position.y)
		var travel: float = foot_offset(person,side).x-TavernWalkPose.track_shift(person,side)
		var angle: float = travel/person.stride_length()*0.24*person.gait_lift
		var transform: Transform2D = Transform2D(angle,Vector2.ZERO)
		transform.origin = shoulder+body-transform.basis_xform(shoulder)
		result.append(transform)
	return result

func draw_on(canvas: CanvasItem, person: TavernPerson, texture: Texture2D, bounds: Rect2) -> void:
	var frame: int = Engine.get_process_frames()
	if frame != _cache_frame:
		_cache_frame = frame
		# Keep all meshes referenced by this frame's queued canvas commands alive,
		# including galleries which create temporary people inside _draw().
		for old: int in _meshes.keys():
			if not is_instance_id_valid(old):
				_meshes.erase(old)
				_signatures.erase(old)
	var key: String = "server_carry" if person.profile_id == "server" and person.carrying else person.profile_id
	if not _grids.has(key):
		_grids[key] = _make_grid(person, bounds)
	var identity: int = person.get_instance_id()
	var aligned: bool = person.walk_cycles >= ALIGNED_CYCLES
	if aligned and person.gait_lift >= 1.0:
		# 全速行走是同屏最多的情况：按体型和相位档共享网格，不再逐人逐帧变形。
		canvas.draw_mesh(_shared_walk_mesh(person, key), texture, Transform2D(), person.tint)
		return
	# 站立或起步、收步：姿势不变时沿用上一帧的网格。
	var signature := Vector4(person.walk_phase, person.gait_lift, minf(person.walk_cycles, ALIGNED_CYCLES), float(key.hash() % 1000))
	if _meshes.has(identity) and _signatures.get(identity) == signature:
		canvas.draw_mesh(_meshes[identity] as ArrayMesh, texture, Transform2D(), person.tint)
		return
	_signatures[identity] = signature
	if not _meshes.has(identity):
		_meshes[identity] = ArrayMesh.new()
	var mesh: ArrayMesh = _meshes[identity]
	_fill_mesh(mesh, person, _grids[key] as Dictionary)
	canvas.draw_mesh(mesh, texture, Transform2D(), person.tint)


func _shared_walk_mesh(person: TavernPerson, key: String) -> ArrayMesh:
	var step: int = roundi(fposmod(person.walk_phase, 1.0) * PHASE_STEPS) % PHASE_STEPS
	var slots: Array = _shared.get_or_add(key, [])
	if slots.is_empty():
		slots.resize(PHASE_STEPS)
	if slots[step] == null:
		var proxy := TavernPerson.new()
		proxy.profile_id = person.profile_id
		proxy.carrying = person.carrying
		proxy.walk_cycles = 1.0
		proxy.gait_lift = 1.0
		proxy.walk_phase = float(step) / float(PHASE_STEPS)
		var mesh := ArrayMesh.new()
		_fill_mesh(mesh, proxy, _grids[key] as Dictionary)
		slots[step] = mesh
	return slots[step] as ArrayMesh


func _fill_mesh(mesh: ArrayMesh, person: TavernPerson, grid: Dictionary) -> void:
	var positions: PackedVector2Array = PackedVector2Array()
	var weights: PackedVector2Array = grid.weights
	var source: PackedVector2Array = grid.points
	var pose := TavernWalkPose.evaluate(person)
	var arms := _arm_transforms(person, pose.body)
	var row_transforms: Dictionary = {}
	for index: int in range(source.size()):
		var point := source[index]
		var side: int = grid.sides[index]
		if side == -1:
			positions.append(_body_point(point, weights[index], pose.body, arms))
		else:
			var row_key := Vector2(side, point.y)
			if not row_transforms.has(row_key):
				row_transforms[row_key] = TavernWalkPose.row_transform(point.y, pose.legs[side], pose.body, grid.hem)
			positions.append((row_transforms[row_key] as Transform2D) * point)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = positions
	arrays[Mesh.ARRAY_TEX_UV] = grid.uvs
	arrays[Mesh.ARRAY_INDEX] = grid.indices
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

## 腿部条带延伸至衣摆后方，遮住交错时新露出的腿根。隐藏部分沿用同一条裤腿的颜色。
func _append_panel(grid: Dictionary, person: TavernPerson, rect: Rect2, side: int, texture_top: float) -> void:
	if not rect.has_area():
		return
	var points: PackedVector2Array = grid.points
	var articulated_arms := false
	if side == -1 and not person.carrying:
		for arm: Rect2 in ARMS[person.profile_id]:
			if arm.has_area() and rect.intersects(arm.grow(4.0)):
				articulated_arms = true
	var columns := 1
	var rows := 1
	if side >= 0 or articulated_arms:
		columns = ceili(rect.size.x / (4.0 if side >= 0 else 2.0))
		rows = ceili(rect.size.y / (1.0 if side >= 0 else 2.0))
	var start := points.size()
	for row: int in range(rows + 1):
		var y := lerpf(rect.position.y, rect.end.y, float(row) / rows)
		for column: int in range(columns + 1):
			var point := Vector2(lerpf(rect.position.x, rect.end.x, float(column) / columns), y)
			points.append(point)
			grid.sides.append(side)
			grid.weights.append(_arm_weights(point, person) if side == -1 else Vector2.ZERO)
			grid.uvs.append((Vector2(point.x, maxf(texture_top, y)) * 2.0 + Vector2(160, 224)) / Vector2(320, 240))
	for row: int in range(rows):
		for column: int in range(columns):
			var i := start + row * (columns + 1) + column
			grid.indices.append_array(PackedInt32Array([i, i+1, i+columns+1, i+1, i+columns+2, i+columns+1]))


## 用尾根原画最后半个像素的明暗向髋后收尖。静立时这一小段藏在裤腿后。
func _append_tail_root(grid: Dictionary, cut: Vector3) -> void:
	var start: int = grid.points.size()
	var edge_u := cut.y - 0.25
	var width := minf(8.0, cut.z - cut.x)
	for corner: Vector2 in [Vector2(cut.y, cut.x), Vector2(cut.y, cut.z),
			Vector2(cut.y + width, cut.x - 3.0), Vector2(cut.y + width, cut.x - 1.0)]:
		grid.points.append(corner)
		grid.sides.append(-1)
		grid.weights.append(Vector2.ZERO)
	for y: float in [cut.x, cut.z, cut.x, cut.z]:
		grid.uvs.append((Vector2(edge_u, y) * 2.0 + Vector2(160, 224)) / Vector2(320, 240))
	grid.indices.append_array(PackedInt32Array([start, start+2, start+1, start+1, start+2, start+3]))


func _make_grid(person: TavernPerson, bounds: Rect2) -> Dictionary:
	var grid := {"points": PackedVector2Array(), "uvs": PackedVector2Array(), "indices": PackedInt32Array(),
		"sides": PackedInt32Array(), "weights": PackedVector2Array()}
	var key := "server_carry" if person.profile_id == "server" and person.carrying else person.profile_id
	var cut := CUTS[key]
	grid.hem = cut.x
	var rect := bounds.grow(1.0)
	var split := float(ANATOMY[person.profile_id][2])
	var near := int(NEAR_LEG[key])
	var hidden_top := minf(cut.x - 2.0, (TavernWalkPose.JOINTS[person.profile_id][0][0] as Vector2).y)
	# 尾部在腿后，只到尾尖。脚掌超出尾根的部分仍跟随脚踝。
	if cut.z > cut.x:
		_append_tail_root(grid, cut)
		_append_panel(grid, person, Rect2(rect.position.x, cut.x, cut.y - rect.position.x, cut.z - cut.x), -1, cut.x)
	for side: int in [1-near, near]:
		var x0 := cut.y if side == 0 else split
		var x1 := split if side == 0 else rect.end.x
		_append_panel(grid, person, Rect2(x0, hidden_top, x1-x0, cut.x-hidden_top), side, cut.x + 0.25)
		_append_panel(grid, person, Rect2(x0, cut.x, x1-x0, rect.end.y-cut.x), side, cut.x)
		if side == 0:
			var y0 := maxf(cut.z, cut.x)
			_append_panel(grid, person, Rect2(rect.position.x, y0, x0-rect.position.x, rect.end.y-y0), side, y0)
	# 整块上身最后覆盖腿根，避免把裙摆、围裙和手上的杯盘分成左右两半。
	var shoulder_y := cut.x
	for arm: Rect2 in ARMS[person.profile_id]:
		if arm.has_area() and not person.carrying:
			shoulder_y = minf(shoulder_y, arm.position.y - 5.0)
	_append_panel(grid, person, Rect2(rect.position, Vector2(rect.size.x, shoulder_y-rect.position.y)), -1, rect.position.y)
	_append_panel(grid, person, Rect2(rect.position.x, shoulder_y, rect.size.x, cut.x-shoulder_y), -1, shoulder_y)
	return grid

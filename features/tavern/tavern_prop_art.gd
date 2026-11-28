extends RefCounted
class_name TavernPropArt

## 程序绘制的道具：保洁区、十种装饰、材料与酒水图标、桌椅外观变体和蝴蝶。
## 所有函数以“地面上的落脚点”为原点作画，y 轴向上为负。换成手绘素材时只需改这里。

const EDGE: Color = Color("463428")
const BRASS: Color = Color("c9963f")
const BRASS_DARK: Color = Color("8f6427")
const COPPER: Color = Color("b8683a")
const WOOD: Color = Color("a8703f")
const WOOD_DARK: Color = Color("7a4d2a")
const CREAM: Color = Color("f1e2b9")
const GREEN: Color = Color("5f8a56")
const GLOW: Color = Color(1.0, 0.82, 0.42)

## 各装饰的可见高度（逻辑像素），用于命中与天际线。
const DECOR_HEIGHT: Dictionary = {"camp_flags": 78.0, "barrel": 48.0, "lantern": 86.0, "fern": 52.0, "chalkboard": 58.0,
	"brazier": 62.0, "string_lights": 118.0, "gramophone": 70.0, "steam_boiler": 104.0, "gear_clock": 140.0}
const CLEANING_HEIGHT: float = 66.0
const TABLE_SET_HEIGHT: float = 58.0
## 各桌椅外观的椅子和桌子色调。
const LOOK_TINTS: Array = [
	[Color.WHITE, Color.WHITE],
	[Color(1.0, 0.82, 0.66), Color(1.0, 0.88, 0.74)],
	[Color(0.93, 0.86, 0.70), Color(0.96, 0.90, 0.76)],
	[Color(0.92, 0.62, 0.70), Color(0.90, 0.80, 0.72)],
]


static func decor_bounds(id: String, x: float) -> Rect2:
	var half: float = float(TavernCatalog.DECOR[id]["half"])
	var height: float = float(DECOR_HEIGHT.get(id, 60.0))
	return Rect2(x - half, TavernLayout.GROUND - height, half * 2.0, height)


static func _poly(canvas: CanvasItem, points: PackedVector2Array, fill: Color, width: float = 1.2) -> void:
	canvas.draw_colored_polygon(points, fill)
	var outline := points.duplicate()
	outline.append(points[0])
	canvas.draw_polyline(outline, EDGE, width, true)


static func _box(canvas: CanvasItem, rect: Rect2, fill: Color, width: float = 1.2) -> void:
	canvas.draw_rect(rect, fill)
	canvas.draw_rect(rect, EDGE, false, width, true)


static func _disc(canvas: CanvasItem, center: Vector2, radius: float, fill: Color, width: float = 1.2) -> void:
	canvas.draw_circle(center, radius, fill, true, -1.0, true)
	canvas.draw_arc(center, radius, 0.0, TAU, 24, EDGE, width, true)


static func _glow(canvas: CanvasItem, center: Vector2, radius: float, strength: float) -> void:
	if strength <= 0.0:
		return
	for ring: int in range(3):
		canvas.draw_circle(center, radius * (1.0 - 0.28 * float(ring)), Color(GLOW.r, GLOW.g, GLOW.b, 0.07 * strength * float(ring + 1)), true, -1.0, true)


## 当前道具的落脚点，以及图标绘制时叠加的整体变换。
static var _origin: Vector2 = Vector2.ZERO
static var _base: Transform2D = Transform2D.IDENTITY


static func _place(canvas: CanvasItem, position: Vector2, rotation: float = 0.0, scale: Vector2 = Vector2.ONE) -> void:
	canvas.draw_set_transform_matrix(_base * Transform2D(rotation, scale, 0.0, position))


static func _shadow(canvas: CanvasItem, half: float) -> void:
	_place(canvas, _origin, 0.0, Vector2(1.0, 0.22))
	canvas.draw_circle(Vector2(0.0, -2.0), half, Color(0.12, 0.08, 0.05, 0.16), true, -1.0, true)
	_place(canvas, _origin)


static func _begin(canvas: CanvasItem, x: float, half: float) -> void:
	_origin = Vector2(x, TavernLayout.GROUND)
	_place(canvas, _origin)
	_shadow(canvas, half)


static func _end(canvas: CanvasItem) -> void:
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


## night 为 0–1 的夜色程度，time 为连续时钟（秒）。
static func draw_decor(canvas: CanvasItem, id: String, x: float, time: float, night: float) -> void:
	_begin(canvas, x, float(TavernCatalog.DECOR.get(id, {"half": 20.0})["half"]) * 0.9)
	match id:
		"camp_flags": _camp_flags(canvas, time)
		"barrel": _barrel(canvas)
		"lantern": _lantern(canvas, time, night)
		"fern": _fern(canvas, time)
		"chalkboard": _chalkboard(canvas)
		"brazier": _brazier(canvas, time, night)
		"string_lights": _string_lights(canvas, time, night)
		"gramophone": _gramophone(canvas, time)
		"steam_boiler": _steam_boiler(canvas, time)
		"gear_clock": _gear_clock(canvas, time, night)
	_end(canvas)


static func _camp_flags(canvas: CanvasItem, time: float) -> void:
	for side: float in [-1.0, 1.0]:
		_box(canvas, Rect2(side * 30.0 - 1.5, -72.0, 3.0, 72.0), WOOD)
		_disc(canvas, Vector2(side * 30.0, -74.0), 2.6, BRASS)
	var colors: Array[Color] = [Color("d9603f"), CREAM, GREEN, Color("e0a43a"), CREAM, Color("d9603f")]
	var previous := Vector2(-30.0, -68.0)
	for index: int in range(1, 13):
		var ratio: float = float(index) / 12.0
		var point := Vector2(lerpf(-30.0, 30.0, ratio), -68.0 + sin(ratio * PI) * 9.0)
		canvas.draw_line(previous, point, EDGE, 1.0, true)
		previous = point
	for index: int in range(6):
		var ratio: float = (float(index) + 0.5) / 6.0
		var top := Vector2(lerpf(-30.0, 30.0, ratio), -68.0 + sin(ratio * PI) * 9.0)
		var sway: float = sin(time * 1.7 + float(index) * 0.9) * 1.6
		_poly(canvas, PackedVector2Array([top + Vector2(-4.5, 0.0), top + Vector2(4.5, 0.0), top + Vector2(sway, 11.0)]), colors[index], 1.0)


static func _barrel(canvas: CanvasItem) -> void:
	_poly(canvas, PackedVector2Array([Vector2(-14, 0), Vector2(-18, -14), Vector2(-18, -28), Vector2(-14, -42),
		Vector2(14, -42), Vector2(18, -28), Vector2(18, -14), Vector2(14, 0)]), WOOD)
	for offset: float in [-8.0, 0.0, 8.0]:
		canvas.draw_line(Vector2(offset, -41.0), Vector2(offset * 1.15, -1.0), WOOD_DARK, 1.0, true)
	for y: float in [-33.0, -9.0]:
		_box(canvas, Rect2(-17.0, y - 2.0, 34.0, 4.0), BRASS, 1.0)
	_box(canvas, Rect2(-3.0, -24.0, 6.0, 5.0), BRASS_DARK, 1.0)
	_disc(canvas, Vector2(0.0, -43.0), 0.1, WOOD)
	_poly(canvas, PackedVector2Array([Vector2(-13, -42), Vector2(-9, -46), Vector2(9, -46), Vector2(13, -42)]), Color("c08a52"), 1.0)


static func _lantern(canvas: CanvasItem, time: float, night: float) -> void:
	_box(canvas, Rect2(-2.0, -80.0, 4.0, 80.0), Color("5b4a3c"))
	_box(canvas, Rect2(-6.0, -4.0, 12.0, 4.0), Color("5b4a3c"))
	canvas.draw_arc(Vector2(5.0, -80.0), 5.0, PI, TAU, 10, EDGE, 2.4, true)
	canvas.draw_arc(Vector2(5.0, -80.0), 5.0, PI, TAU, 10, Color("5b4a3c"), 1.2, true)
	var swing: float = sin(time * 1.3) * 0.06
	var hang := Vector2(10.0, -80.0)
	var body: Vector2 = hang + Vector2(sin(swing) * 12.0, 12.0)
	canvas.draw_line(hang, body + Vector2(0.0, -7.0), EDGE, 1.0, true)
	_glow(canvas, body, 26.0, 0.35 + night * 0.65)
	_poly(canvas, PackedVector2Array([body + Vector2(-5, -7), body + Vector2(5, -7), body + Vector2(3, -10), body + Vector2(-3, -10)]), BRASS, 1.0)
	_box(canvas, Rect2(body + Vector2(-4.5, -7.0), Vector2(9.0, 13.0)), Color(1.0, 0.86, 0.5, 0.92), 1.0)
	_box(canvas, Rect2(body + Vector2(-5.5, 6.0), Vector2(11.0, 2.5)), BRASS, 1.0)
	canvas.draw_circle(body + Vector2(0.0, 1.0), 2.0 + sin(time * 9.0) * 0.3, Color("fff3c4"), true, -1.0, true)


static func _fern(canvas: CanvasItem, time: float) -> void:
	for index: int in range(7):
		var angle: float = lerpf(-1.25, 1.25, float(index) / 6.0) + sin(time * 0.9 + float(index)) * 0.03
		var length: float = 30.0 - absf(float(index) - 3.0) * 2.5
		var base := Vector2(0.0, -18.0)
		var points := PackedVector2Array()
		for step: int in range(7):
			var ratio: float = float(step) / 6.0
			points.append(base + Vector2(sin(angle) * length * ratio, -cos(angle) * length * ratio + ratio * ratio * 9.0))
		canvas.draw_polyline(points, Color("3f6b3d"), 3.4, true)
		canvas.draw_polyline(points, Color("6fa25f") if index % 2 == 0 else Color("5c8f52"), 2.0, true)
	_poly(canvas, PackedVector2Array([Vector2(-11, -20), Vector2(11, -20), Vector2(8, 0), Vector2(-8, 0)]), Color("c0703f"))
	_box(canvas, Rect2(-12.5, -23.0, 25.0, 4.5), Color("d18451"), 1.0)


static func _chalkboard(canvas: CanvasItem) -> void:
	canvas.draw_line(Vector2(-15.0, 0.0), Vector2(-11.0, -52.0), EDGE, 4.2, true)
	canvas.draw_line(Vector2(15.0, 0.0), Vector2(11.0, -52.0), EDGE, 4.2, true)
	canvas.draw_line(Vector2(-15.0, 0.0), Vector2(-11.0, -52.0), WOOD, 2.6, true)
	canvas.draw_line(Vector2(15.0, 0.0), Vector2(11.0, -52.0), WOOD, 2.6, true)
	_box(canvas, Rect2(-15.0, -54.0, 30.0, 40.0), WOOD)
	_box(canvas, Rect2(-12.0, -51.0, 24.0, 34.0), Color("2f3d36"), 1.0)
	var chalk := Color(0.96, 0.95, 0.88, 0.9)
	canvas.draw_arc(Vector2(0.0, -42.0), 4.0, 0.3, PI - 0.3, 8, chalk, 1.1, true)
	canvas.draw_line(Vector2(-4.0, -42.0), Vector2(4.0, -42.0), chalk, 1.1, true)
	canvas.draw_line(Vector2(0.0, -38.0), Vector2(0.0, -34.0), chalk, 1.1, true)
	for row: int in range(3):
		canvas.draw_line(Vector2(-8.0, -30.0 + float(row) * 4.0), Vector2(8.0 - float(row) * 3.0, -30.0 + float(row) * 4.0), chalk, 0.9, true)


static func _brazier(canvas: CanvasItem, time: float, night: float) -> void:
	for side: float in [-1.0, 1.0]:
		canvas.draw_line(Vector2(side * 16.0, 0.0), Vector2(side * 6.0, -22.0), EDGE, 3.6, true)
		canvas.draw_line(Vector2(side * 16.0, 0.0), Vector2(side * 6.0, -22.0), Color("4d443d"), 2.0, true)
	_glow(canvas, Vector2(0.0, -36.0), 40.0, 0.45 + night * 0.55)
	for index: int in range(4):
		var phase: float = time * (3.2 + float(index) * 0.7) + float(index) * 1.9
		var tip := Vector2(-9.0 + float(index) * 6.0 + sin(phase) * 2.0, -42.0 - absf(sin(phase * 0.8)) * 12.0 - float(index % 2) * 5.0)
		var base_x: float = -10.0 + float(index) * 6.5
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(base_x - 4.0, -26.0), tip, Vector2(base_x + 4.0, -26.0)]),
			Color("f08a3c") if index % 2 == 0 else Color("f6c453"))
	_poly(canvas, PackedVector2Array([Vector2(-20, -30), Vector2(20, -30), Vector2(13, -18), Vector2(-13, -18)]), Color("4d443d"))
	_box(canvas, Rect2(-21.0, -32.0, 42.0, 3.5), BRASS_DARK, 1.0)
	for index: int in range(3):
		var rise: float = fposmod(time * 14.0 + float(index) * 13.0, 30.0)
		canvas.draw_circle(Vector2(sin(time * 2.0 + float(index) * 2.1) * 8.0, -46.0 - rise), 0.9, Color(1.0, 0.8, 0.4, 1.0 - rise / 30.0))


static func _string_lights(canvas: CanvasItem, time: float, night: float) -> void:
	for side: float in [-1.0, 1.0]:
		_box(canvas, Rect2(side * 42.0 - 2.0, -112.0, 4.0, 112.0), WOOD_DARK)
		_box(canvas, Rect2(side * 42.0 - 5.0, -4.0, 10.0, 4.0), WOOD_DARK)
		_disc(canvas, Vector2(side * 42.0, -114.0), 3.0, BRASS)
	var previous := Vector2(-42.0, -108.0)
	for index: int in range(1, 17):
		var ratio: float = float(index) / 16.0
		var point := Vector2(lerpf(-42.0, 42.0, ratio), -108.0 + sin(ratio * PI) * 16.0)
		canvas.draw_line(previous, point, EDGE, 1.0, true)
		previous = point
	var bulbs: Array[Color] = [Color("ffd27a"), Color("ff9f6a"), Color("ffe9a8"), Color("9fd8b0")]
	for index: int in range(7):
		var ratio: float = (float(index) + 0.5) / 7.0
		var bulb := Vector2(lerpf(-42.0, 42.0, ratio), -104.0 + sin(ratio * PI) * 16.0)
		var twinkle: float = 0.75 + 0.25 * sin(time * 2.4 + float(index) * 1.7)
		_glow(canvas, bulb, 13.0, (0.25 + night * 0.75) * twinkle)
		_disc(canvas, bulb, 3.0, bulbs[index % bulbs.size()], 0.9)


static func _gramophone(canvas: CanvasItem, time: float) -> void:
	_box(canvas, Rect2(-18.0, -22.0, 36.0, 22.0), WOOD)
	canvas.draw_line(Vector2(-18.0, -11.0), Vector2(18.0, -11.0), WOOD_DARK, 1.0, true)
	_box(canvas, Rect2(-13.0, -32.0, 26.0, 10.0), Color("8a5a36"))
	_place(canvas, _origin + Vector2(-2.0, -33.5), 0.0, Vector2(1.0, 0.3))
	_disc(canvas, Vector2.ZERO, 10.0, Color("2b2623"), 1.0)
	canvas.draw_arc(Vector2.ZERO, 6.0, time * 3.0, time * 3.0 + 1.6, 8, Color("6c625b"), 1.0, true)
	canvas.draw_circle(Vector2.ZERO, 2.4, Color("d9603f"), true, -1.0, true)
	_place(canvas, _origin)
	canvas.draw_line(Vector2(9.0, -33.0), Vector2(9.0, -46.0), EDGE, 3.4, true)
	canvas.draw_line(Vector2(9.0, -33.0), Vector2(9.0, -46.0), BRASS_DARK, 1.8, true)
	_poly(canvas, PackedVector2Array([Vector2(7, -44), Vector2(11, -46), Vector2(-2, -68), Vector2(-20, -62), Vector2(-16, -48)]), BRASS)
	_poly(canvas, PackedVector2Array([Vector2(-2, -68), Vector2(-20, -62), Vector2(-16, -48), Vector2(-8, -56)]), Color("e3b558"), 1.0)
	var note: float = fposmod(time * 0.6, 1.0)
	canvas.draw_circle(Vector2(-22.0 - note * 6.0, -66.0 - note * 10.0), 1.6, Color(EDGE.r, EDGE.g, EDGE.b, 1.0 - note), true, -1.0, true)
	canvas.draw_line(Vector2(-20.6 - note * 6.0, -66.0 - note * 10.0), Vector2(-20.6 - note * 6.0, -72.0 - note * 10.0), Color(EDGE.r, EDGE.g, EDGE.b, 1.0 - note), 0.9, true)


static func _steam_boiler(canvas: CanvasItem, time: float) -> void:
	for index: int in range(4):
		var rise: float = fposmod(time * 9.0 + float(index) * 11.0, 44.0)
		canvas.draw_circle(Vector2(14.0 + sin(time * 1.1 + float(index) * 1.7) * (2.0 + rise * 0.12), -84.0 - rise * 0.45),
			3.0 + rise * 0.14, Color(0.95, 0.95, 0.93, 0.5 * (1.0 - rise / 44.0)), true, -1.0, true)
	_box(canvas, Rect2(10.0, -84.0, 8.0, 22.0), COPPER)
	_box(canvas, Rect2(8.0, -87.0, 12.0, 4.0), BRASS, 1.0)
	_box(canvas, Rect2(-24.0, -6.0, 48.0, 6.0), Color("4d443d"))
	_poly(canvas, PackedVector2Array([Vector2(-22, -6), Vector2(-22, -52), Vector2(-14, -64), Vector2(14, -64), Vector2(22, -52), Vector2(22, -6)]), COPPER)
	canvas.draw_line(Vector2(-16.0, -58.0), Vector2(-16.0, -10.0), Color(1.0, 0.82, 0.66, 0.45), 2.0, true)
	for y: float in [-48.0, -18.0]:
		_box(canvas, Rect2(-23.0, y - 2.0, 46.0, 4.0), BRASS, 1.0)
		for rivet: int in range(6):
			canvas.draw_circle(Vector2(-19.0 + float(rivet) * 7.6, y), 0.9, BRASS_DARK)
	_disc(canvas, Vector2(-2.0, -33.0), 8.0, CREAM)
	canvas.draw_arc(Vector2(-2.0, -33.0), 6.0, PI * 0.8, PI * 2.2, 12, BRASS_DARK, 1.0, true)
	canvas.draw_line(Vector2(-2.0, -33.0), Vector2(-2.0, -33.0) + Vector2.from_angle(-PI * 0.5 + sin(time * 1.4) * 0.7) * 5.5, Color("b23b2e"), 1.2, true)
	_box(canvas, Rect2(-8.0, -12.0, 12.0, 8.0), Color("3a302a"), 1.0)
	canvas.draw_rect(Rect2(-6.5, -10.5, 9.0, 5.0), Color(1.0, 0.6, 0.25, 0.75 + 0.2 * sin(time * 6.0)))
	canvas.draw_arc(Vector2(22.0, -40.0), 7.0, -PI * 0.5, PI * 0.5, 10, EDGE, 4.0, true)
	canvas.draw_arc(Vector2(22.0, -40.0), 7.0, -PI * 0.5, PI * 0.5, 10, BRASS, 2.2, true)


static func _gear(canvas: CanvasItem, center: Vector2, radius: float, teeth: int, angle: float, fill: Color) -> void:
	var points := PackedVector2Array()
	for index: int in range(teeth * 4):
		var turn: float = angle + TAU * float(index) / float(teeth * 4)
		points.append(center + Vector2.from_angle(turn) * (radius if index % 4 < 2 else radius * 0.78))
	_poly(canvas, points, fill, 1.0)
	_disc(canvas, center, radius * 0.3, BRASS_DARK, 0.9)


static func _gear_clock(canvas: CanvasItem, time: float, night: float) -> void:
	_poly(canvas, PackedVector2Array([Vector2(-11, 0), Vector2(-8, -92), Vector2(8, -92), Vector2(11, 0)]), WOOD_DARK)
	for y: float in [-24.0, -52.0, -80.0]:
		_box(canvas, Rect2(-10.0, y - 1.5, 20.0, 3.0), BRASS, 0.9)
	_box(canvas, Rect2(-16.0, -6.0, 32.0, 6.0), Color("4d443d"))
	_gear(canvas, Vector2(-17.0, -100.0), 10.0, 8, time * 0.8, BRASS)
	_gear(canvas, Vector2(19.0, -96.0), 7.5, 6, -time * 1.07 + 0.3, COPPER)
	_glow(canvas, Vector2(0.0, -112.0), 34.0, night * 0.8)
	_disc(canvas, Vector2(0.0, -112.0), 22.0, BRASS, 1.4)
	_disc(canvas, Vector2(0.0, -112.0), 18.0, Color(1.0, 0.95, 0.8) if night > 0.5 else CREAM, 1.0)
	for hour: int in range(12):
		var direction := Vector2.from_angle(TAU * float(hour) / 12.0)
		canvas.draw_line(Vector2(0.0, -112.0) + direction * 14.5, Vector2(0.0, -112.0) + direction * 17.0, EDGE, 1.4 if hour % 3 == 0 else 0.8, true)
	canvas.draw_line(Vector2(0.0, -112.0), Vector2(0.0, -112.0) + Vector2.from_angle(-PI * 0.5 + time * 0.02) * 9.0, EDGE, 2.0, true)
	canvas.draw_line(Vector2(0.0, -112.0), Vector2(0.0, -112.0) + Vector2.from_angle(-PI * 0.5 + time * 0.24) * 13.5, EDGE, 1.2, true)
	canvas.draw_circle(Vector2(0.0, -112.0), 1.8, Color("b23b2e"), true, -1.0, true)
	_poly(canvas, PackedVector2Array([Vector2(-9, -134), Vector2(0, -140), Vector2(9, -134)]), COPPER, 1.0)


## 保洁区：猫砂盆、扫把、拖布和水桶。
static func draw_cleaning(canvas: CanvasItem, x: float) -> void:
	_begin(canvas, x, 28.0)
	canvas.draw_line(Vector2(-22.0, -62.0), Vector2(-16.0, -8.0), EDGE, 3.4, true)
	canvas.draw_line(Vector2(-22.0, -62.0), Vector2(-16.0, -8.0), WOOD, 1.8, true)
	_poly(canvas, PackedVector2Array([Vector2(-21, -10), Vector2(-11, -10), Vector2(-8, 0), Vector2(-24, 0)]), Color("d8b26a"), 1.0)
	for bristle: int in range(4):
		canvas.draw_line(Vector2(-19.5 + float(bristle) * 2.6, -8.0), Vector2(-21.0 + float(bristle) * 3.4, -1.0), Color("a8843f"), 0.8, true)
	canvas.draw_line(Vector2(24.0, -64.0), Vector2(20.0, -10.0), EDGE, 3.4, true)
	canvas.draw_line(Vector2(24.0, -64.0), Vector2(20.0, -10.0), WOOD, 1.8, true)
	for strand: int in range(5):
		canvas.draw_line(Vector2(17.0 + float(strand) * 1.5, -11.0), Vector2(14.0 + float(strand) * 3.0, -1.0), Color("dfe5e2"), 2.0, true)
	_box(canvas, Rect2(15.0, -13.0, 10.0, 3.0), Color("6c8fa3"), 1.0)
	_poly(canvas, PackedVector2Array([Vector2(-14, -13), Vector2(12, -13), Vector2(15, 0), Vector2(-17, 0)]), Color("7fa7b8"))
	_poly(canvas, PackedVector2Array([Vector2(-12, -13), Vector2(10, -13), Vector2(8, -16), Vector2(2, -17), Vector2(-5, -15)]), Color("e6d6ae"), 1.0)
	_box(canvas, Rect2(-16.0, -15.0, 30.0, 3.0), Color("9cc0cf"), 1.0)
	canvas.draw_circle(Vector2(-1.0, -6.0), 2.2, Color("f1e2b9"), true, -1.0, true)
	for toe: int in range(3):
		canvas.draw_circle(Vector2(-3.4 + float(toe) * 2.4, -9.4), 0.9, Color("f1e2b9"), true, -1.0, true)
	_end(canvas)


## 一套桌椅的装饰件：外观越高档，细节越多。椅子和桌面贴图由世界视图按色调绘制。
static func draw_table_trim(canvas: CanvasItem, x: float, look: int, time: float, night: float) -> void:
	canvas.draw_set_transform(Vector2(x, TavernLayout.GROUND))
	if look >= 2:
		canvas.draw_line(Vector2(-25.0, -33.5), Vector2(25.0, -33.5), BRASS, 1.6, true)
		for rivet: int in range(7):
			canvas.draw_circle(Vector2(-21.0 + float(rivet) * 7.0, -33.5), 1.0, BRASS_DARK)
	if look == 1:
		_box(canvas, Rect2(-3.0, -44.0, 6.0, 7.0), Color("c0703f"), 0.9)
		canvas.draw_line(Vector2(0.0, -44.0), Vector2(-2.0, -50.0), Color("5c8f52"), 1.6, true)
		canvas.draw_line(Vector2(0.0, -44.0), Vector2(2.5, -49.0), Color("6fa25f"), 1.6, true)
	elif look == 2:
		_glow(canvas, Vector2(0.0, -45.0), 16.0, 0.3 + night * 0.7)
		_box(canvas, Rect2(-2.5, -41.0, 5.0, 3.0), BRASS_DARK, 0.9)
		_box(canvas, Rect2(-2.0, -48.0, 4.0, 7.0), Color(1.0, 0.86, 0.5, 0.95), 0.9)
		_box(canvas, Rect2(-3.0, -50.0, 6.0, 2.0), BRASS, 0.9)
	elif look >= 3:
		_glow(canvas, Vector2(0.0, -50.0), 18.0, 0.3 + night * 0.7)
		_box(canvas, Rect2(-1.2, -47.0, 2.4, 9.0), CREAM, 0.8)
		_box(canvas, Rect2(-3.5, -39.0, 7.0, 2.0), BRASS, 0.8)
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(-1.6, -47.0), Vector2(sin(time * 7.0) * 0.8, -52.5), Vector2(1.6, -47.0)]), Color("f6c453"))
	canvas.draw_set_transform(Vector2.ZERO)


## 椅面软垫，画在椅子贴图之上、顾客之下。
static func draw_chair_trim(canvas: CanvasItem, seat_x: float, look: int) -> void:
	if look <= 0:
		return
	var cushion: Color = [Color.WHITE, Color("c98a5b"), Color("7d9a8e"), Color("8f3550")][mini(look, 3)]
	canvas.draw_set_transform(Vector2(seat_x, TavernLayout.GROUND))
	_box(canvas, Rect2(-12.0, -27.0, 24.0, 4.5), cushion, 0.9)
	if look >= 3:
		canvas.draw_line(Vector2(-12.0, -23.2), Vector2(12.0, -23.2), BRASS, 1.0, true)
	canvas.draw_set_transform(Vector2.ZERO)


static func draw_material(canvas: CanvasItem, id: String, center: Vector2, factor: float = 1.0) -> void:
	canvas.draw_set_transform(center, 0.0, Vector2(factor, factor))
	match id:
		"pine_bark":
			_poly(canvas, PackedVector2Array([Vector2(-7, -3), Vector2(-3, -6), Vector2(6, -4), Vector2(7, 3), Vector2(1, 6), Vector2(-6, 4)]), Color("9a6a3f"), 1.0)
			canvas.draw_line(Vector2(-4.0, -2.0), Vector2(3.0, -1.0), Color("6d4526"), 1.0, true)
			canvas.draw_line(Vector2(-3.0, 2.0), Vector2(4.0, 2.5), Color("6d4526"), 1.0, true)
		"goji":
			for offset: Vector2 in [Vector2(-3.5, 1.5), Vector2(3.0, 2.0), Vector2(0.0, -3.0)]:
				_disc(canvas, offset, 3.4, Color("d6452d"), 0.9)
				canvas.draw_circle(offset + Vector2(-1.0, -1.0), 0.9, Color(1.0, 0.8, 0.7, 0.8))
		"black_pepper":
			for offset: Vector2 in [Vector2(-3.5, 2.0), Vector2(3.2, 2.4), Vector2(0.2, -3.0), Vector2(0.0, 2.6)]:
				_disc(canvas, offset, 2.6, Color("4a4039"), 0.9)
		"mint_leaf":
			_poly(canvas, PackedVector2Array([Vector2(-7, 4), Vector2(-3, -4), Vector2(5, -6), Vector2(6, 1), Vector2(0, 6)]), Color("5aa468"), 1.0)
			canvas.draw_line(Vector2(-6.0, 4.0), Vector2(4.5, -5.0), Color("2f6f44"), 0.9, true)
		"coffee_bean":
			for offset: Vector2 in [Vector2(-3.0, 0.5), Vector2(3.5, -0.5)]:
				canvas.draw_set_transform(center + offset * factor, 0.5, Vector2(factor, factor * 1.35))
				_disc(canvas, Vector2.ZERO, 3.2, Color("6f4628"), 0.9)
				canvas.draw_line(Vector2(0.0, -2.6), Vector2(0.0, 2.6), Color("3f2414"), 0.9, true)
			canvas.draw_set_transform(center, 0.0, Vector2(factor, factor))
		"smoked_plum":
			_disc(canvas, Vector2(0.0, 0.5), 6.0, Color("6a3a70"), 1.0)
			canvas.draw_circle(Vector2(-2.0, -1.5), 1.6, Color(1.0, 0.85, 1.0, 0.45))
			canvas.draw_line(Vector2(0.0, -5.5), Vector2(1.5, -8.5), Color("5c4a2e"), 1.2, true)
		_:
			_disc(canvas, Vector2.ZERO, 5.0, Color("b9a27c"), 1.0)
	canvas.draw_set_transform(Vector2.ZERO)


## 一只酒杯。point 为杯底中心。
static func draw_glass(canvas: CanvasItem, point: Vector2, liquid: Color, fill: float, factor: float = 1.0) -> void:
	var rect := Rect2(point - Vector2(4.0, 10.0) * factor, Vector2(8.0, 10.0) * factor)
	canvas.draw_rect(rect, Color(0.91, 0.97, 0.94, 0.25), true)
	if fill > 0.0:
		var height: float = 8.0 * clampf(fill, 0.0, 1.0) * factor
		canvas.draw_rect(Rect2(rect.position.x + factor, rect.end.y - factor - height, 6.0 * factor, height), Color(liquid.r, liquid.g, liquid.b, 0.9), true)
		canvas.draw_rect(Rect2(rect.position.x + factor, rect.end.y - factor - height, 6.0 * factor, 1.2 * factor), Color(1.0, 0.97, 0.88, 0.85), true)
	canvas.draw_rect(rect, Color("ede2c9"), false, 0.9, true)
	canvas.draw_line(rect.position + Vector2(1.5, 2.0) * factor, rect.position + Vector2(1.5, 6.0) * factor, Color.WHITE, 0.8, true)


static func draw_butterfly(canvas: CanvasItem, point: Vector2, time: float) -> void:
	var flap: float = 0.35 + 0.65 * absf(sin(time * 16.0))
	canvas.draw_set_transform(point, sin(time * 3.0) * 0.3, Vector2.ONE)
	for side: float in [-1.0, 1.0]:
		canvas.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(side * 7.0 * flap, -6.0), Vector2(side * 8.0 * flap, 0.5)]), Color("f6c453"))
		canvas.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(side * 5.5 * flap, 1.0), Vector2(side * 4.0 * flap, 5.0)]), Color("f08a3c"))
		canvas.draw_polyline(PackedVector2Array([Vector2.ZERO, Vector2(side * 7.0 * flap, -6.0), Vector2(side * 8.0 * flap, 0.5), Vector2(side * 4.0 * flap, 5.0), Vector2.ZERO]), EDGE, 0.8, true)
	canvas.draw_line(Vector2(0.0, -3.0), Vector2(0.0, 3.5), EDGE, 1.4, true)
	canvas.draw_set_transform(Vector2.ZERO)


## 装饰在面板里的小图标：按高度缩放到给定方框内。
static func draw_decor_icon(canvas: CanvasItem, id: String, box: Rect2, time: float = 0.0) -> void:
	var height: float = float(DECOR_HEIGHT.get(id, 60.0))
	var width: float = float(TavernCatalog.DECOR[id]["half"]) * 2.0 + 8.0
	var factor: float = minf(box.size.x / width, box.size.y / (height + 4.0))
	var origin := Vector2(box.get_center().x, box.end.y - 1.0)
	# 图标沿用场景画法：把“地面上的落脚点”换算到方框底边中点并整体缩放。
	_base = Transform2D(0.0, Vector2(factor, factor), 0.0, origin - Vector2(0.0, TavernLayout.GROUND) * factor)
	draw_decor(canvas, id, 0.0, time, 0.0)
	_base = Transform2D.IDENTITY

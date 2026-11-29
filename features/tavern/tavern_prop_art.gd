extends RefCounted
class_name TavernPropArt

## 街边道具像素贴图、日夜灯光与桌面交互小图标。
## 道具以地面为基线；建造页和场景共用贴图。

const EDGE: Color = Color("354445")
const BRASS: Color = TavernTheme.BRASS
const BRASS_DARK: Color = Color("8f7049")
const DECOR_TEXTURES: Dictionary[String, Texture2D] = {
	"camp_flags": preload("res://assets/tavern/street_props/camp_flags.png"),
	"barrel": preload("res://assets/tavern/street_props/barrel.png"),
	"lantern": preload("res://assets/tavern/street_props/lantern.png"),
	"fern": preload("res://assets/tavern/street_props/fern.png"),
	"chalkboard": preload("res://assets/tavern/street_props/chalkboard.png"),
	"brazier": preload("res://assets/tavern/street_props/brazier.png"),
	"string_lights": preload("res://assets/tavern/street_props/string_lights.png"),
	"gramophone": preload("res://assets/tavern/street_props/gramophone.png"),
	"steam_boiler": preload("res://assets/tavern/street_props/steam_boiler.png"),
	"gear_clock": preload("res://assets/tavern/street_props/gear_clock.png"),
}
const LAMPS: Dictionary[String, Texture2D] = {
	"lantern": preload("res://assets/tavern/street_props/lantern_lights.png"),
	"brazier": preload("res://assets/tavern/street_props/brazier_lights.png"),
	"string_lights": preload("res://assets/tavern/street_props/festoon_bulbs.png"),
}
const INGREDIENTS: Texture2D = preload("res://assets/tavern/street_props/ingredients.png")
const CLEANING_CART: Texture2D = preload("res://assets/tavern/street_props/cleaning.png")
const CREAM: Color = TavernTheme.PAPER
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
	[Color(0.80, 0.96, 0.92), Color(0.96, 0.90, 0.76)],
	[Color(1.0, 0.76, 0.71), Color(0.90, 0.80, 0.72)],
]


static func decor_bounds(id: String, x: float) -> Rect2:
	var half: float = float(TavernCatalog.DECOR[id]["half"])
	var height: float = float(DECOR_HEIGHT.get(id, 60.0))
	var native_size := DECOR_TEXTURES[id].get_size()
	var fitted := (native_size * minf(half * 2.0 / native_size.x, height / native_size.y)).round()
	return Rect2(Vector2(x - fitted.x * 0.5, TavernLayout.GROUND - fitted.y), fitted)


static func _box(canvas: CanvasItem, rect: Rect2, fill: Color, width: float = 1.2) -> void:
	canvas.draw_rect(rect, fill)
	canvas.draw_rect(rect, EDGE, false, width, true)


static func _glow(canvas: CanvasItem, center: Vector2, radius: float, strength: float) -> void:
	if strength <= 0.0:
		return
	for ring: int in range(3):
		canvas.draw_circle(center, radius * (1.0 - 0.28 * float(ring)), Color(GLOW.r, GLOW.g, GLOW.b, 0.07 * strength * float(ring + 1)), true, -1.0, true)


## 本体、灯芯和活动物件均使用相同的底边与缩放。
static func draw_decor(canvas: CanvasItem, id: String, x: float, time: float, night: float) -> void:
	var rect := decor_bounds(id, x)
	_draw_street_prop(canvas, id, rect, time, night)


static func _draw_street_prop(canvas: CanvasItem, id: String, rect: Rect2, time: float, night: float) -> void:
	var ambient := Color.WHITE.lerp(Color("c1c5d6"), night)
	canvas.draw_texture_rect(DECOR_TEXTURES[id], rect, false, ambient)
	if night > 0.01 and LAMPS.has(id):
		canvas.draw_texture_rect(LAMPS[id], rect, false, Color(1, 1, 1, night))
		match id:
			"lantern":
				_lamp(canvas, rect, Vector2(0.70, 0.43), night)
			"string_lights":
				for lamp: Vector2 in [Vector2(0.19, 0.30), Vector2(0.31, 0.36), Vector2(0.42, 0.40), Vector2(0.55, 0.41), Vector2(0.68, 0.37), Vector2(0.80, 0.31)]:
					_lamp(canvas, rect, lamp, night * 0.65)
			"brazier":
				_lamp(canvas, rect, Vector2(0.50, 0.27), night * (0.80 + 0.15 * sin(time * 4.0)))
	if id == "steam_boiler":
		var phase := fposmod(time * 0.65, 1.0)
		var steam := rect.position + rect.size * Vector2(0.61 + phase * 0.09, 0.10 - phase * 0.08)
		canvas.draw_rect(Rect2(steam.round(), Vector2(3, 2)), Color(0.93, 0.86, 0.74, sin(phase * PI) * 0.65))


static func _lamp(canvas: CanvasItem, rect: Rect2, uv: Vector2, strength: float) -> void:
	var point := rect.position + rect.size * uv
	_glow(canvas, point, minf(rect.size.x, rect.size.y) * 0.16, strength)


static func draw_cleaning(canvas: CanvasItem, x: float) -> void:
	var box := Rect2(x - TavernLayout.CLEAN_HALF, TavernLayout.GROUND - CLEANING_HEIGHT, TavernLayout.CLEAN_HALF * 2.0, CLEANING_HEIGHT)
	canvas.draw_texture_rect(CLEANING_CART, box, false)


## 一套桌椅的装饰件：外观越高档，细节越多。椅子和桌面贴图由世界视图按色调绘制。
static func draw_table_trim(canvas: CanvasItem, x: float, look: int, time: float, night: float) -> void:
	canvas.draw_set_transform(Vector2(x, TavernLayout.GROUND))
	if look >= 2:
		canvas.draw_line(Vector2(-32.0, -33.5), Vector2(32.0, -33.5), BRASS, 1.6, true)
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
	var cushion: Color = [Color.WHITE, Color("c78172"), Color("759c91"), Color("833e57")][mini(look, 3)]
	canvas.draw_set_transform(Vector2(seat_x, TavernLayout.GROUND))
	_box(canvas, Rect2(-12.0, -27.0, 24.0, 4.5), cushion, 0.9)
	if look >= 3:
		canvas.draw_line(Vector2(-12.0, -23.2), Vector2(12.0, -23.2), BRASS, 1.0, true)
	canvas.draw_set_transform(Vector2.ZERO)


static func draw_material(canvas: CanvasItem, id: String, center: Vector2, factor: float = 1.0) -> void:
	var index := TavernCatalog.MATERIAL_ORDER.find(id)
	if index < 0:
		return
	var dimensions := Vector2(18, 18) * factor
	var region := Rect2((index % 3) * 20, (index / 3) * 20, 20, 20)
	canvas.draw_texture_rect_region(INGREDIENTS, Rect2(center - dimensions * 0.5, dimensions), region)


## 一只酒杯。point 为杯底中心。
static func draw_glass(canvas: CanvasItem, point: Vector2, liquid: Color, fill: float, factor: float = 1.0) -> void:
	var rim := Color("f2e4c9")
	var edge := Color("36535c")
	# 六行杯肚从杯底往上展开，每行只画到实际液面。
	const WIDTHS := [3, 5, 7, 9, 11, 11]
	var filled_rows := roundi(clampf(fill, 0.0, 1.0) * WIDTHS.size())
	for row: int in WIDTHS.size():
		var width: int = WIDTHS[row]
		var left := point + Vector2(-width * 0.5, -4 - row) * factor
		canvas.draw_rect(Rect2(left, Vector2(width, 1) * factor), edge)
		var color := liquid if row < filled_rows else Color("91b8b8")
		if row == filled_rows - 1:
			color = liquid.lightened(0.35)
		canvas.draw_rect(Rect2(left + Vector2(factor, 0), Vector2(width - 2, 1) * factor), color)
	canvas.draw_rect(Rect2(point + Vector2(-5.5, -10) * factor, Vector2(11, 1) * factor), rim)
	canvas.draw_rect(Rect2(point + Vector2(-0.5, -3) * factor, Vector2(1, 3) * factor), rim)
	canvas.draw_rect(Rect2(point + Vector2(-3, -1) * factor, Vector2(6, 1) * factor), rim)


static func draw_butterfly(canvas: CanvasItem, point: Vector2, time: float) -> void:
	var reach := 2.0 + roundf(4.0 * absf(sin(time * 12.0)))
	var center := point.round()
	for side: float in [-1.0, 1.0]:
		var wing_x := center.x - reach if side < 0 else center.x + 1.0
		canvas.draw_rect(Rect2(wing_x, center.y - 4, reach, 4), Color("dda470"))
		var tip_x := wing_x if side < 0 else wing_x + reach - 2
		canvas.draw_rect(Rect2(tip_x, center.y - 5, 2, 2), Color("95d9ca"))
		canvas.draw_rect(Rect2(wing_x + (1 if side < 0 else 0), center.y, maxf(1, reach - 1), 2), Color("bb6d70"))
	canvas.draw_rect(Rect2(center - Vector2(1, 2), Vector2(2, 5)), EDGE)


## 装饰在面板里的小图标：按高度缩放到给定方框内。
static func draw_decor_icon(canvas: CanvasItem, id: String, box: Rect2, time: float = 0.0) -> void:
	var native := DECOR_TEXTURES[id].get_size()
	var fitted := native * minf(box.size.x / native.x, box.size.y / native.y)
	_draw_street_prop(canvas, id, Rect2(box.get_center() - fitted * 0.5, fitted), time, 0.0)

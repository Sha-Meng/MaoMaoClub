extends RefCounted
class_name WorkbenchArt

## 1080×660 实体调酒工作台的背景家具、像素风器物、杯内流体冰块、凝霜星芒与悬停气泡绘制。
const BACKDROP: Texture2D = preload("res://assets/cat_bar/environment/research_counter.png")
const BOTTLES: Array[Texture2D] = [
	preload("res://assets/cat_bar/ingredients/moon_gin_bottle_generated.png"),
	preload("res://assets/cat_bar/ingredients/dusk_liqueur_bottle_generated.png"),
	preload("res://assets/cat_bar/ingredients/sunset_whiskey_bottle_generated.png"),
	preload("res://assets/cat_bar/ingredients/dawn_vodka_bottle_generated.png"),
	preload("res://assets/cat_bar/ingredients/daybreak_white_rum_bottle_generated.png"),
]
const ICE_BUCKET: Texture2D = preload("res://assets/cat_bar/ingredients/clear_ice_generated.png")
const JIGGER: Texture2D = preload("res://assets/cat_bar/tools/jigger_generated.png")
const SHAKER: Texture2D = preload("res://assets/cat_bar/tools/shaker_open_generated.png")
const LID: Texture2D = preload("res://assets/cat_bar/tools/shaker_lid_generated.png")
const SPOON: Texture2D = preload("res://assets/cat_bar/tools/bar_spoon_generated.png")
const GLASS: Texture2D = preload("res://assets/cat_bar/glassware/coupe_glass_generated.png")

const OUTLINE := Color("24151c")
const WOOD_DARK := Color("3b1e1b")
const WOOD_MID := Color("653326")
const WOOD_LIGHT := Color("9a5337")
const BRASS := Color("d6a45c")
const BRASS_LIGHT := Color("ffe39f")
const BRASS_DARK := Color("885e30")
const CREAM := Color("fff2d6")
const INK := Color("19272e")
const MINT := Color("87e8c5")
const GOLD := Color("ffcb72")
const FROST := Color("dff7ff")


static func shadow(canvas: CanvasItem, at: Vector2, rx: float, ry: float, alpha: float = 0.42) -> void:
	canvas.draw_set_transform(at, 0.0, Vector2(1.0, maxf(0.12, ry / maxf(1.0, rx))))
	canvas.draw_circle(Vector2.ZERO, rx, Color(0.11, 0.03, 0.06, alpha))
	canvas.draw_set_transform(Vector2.ZERO)


static func star(canvas: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	var p := at.round()
	canvas.draw_rect(Rect2(p - Vector2(1.0, radius), Vector2(2.0, radius * 2.0)), color)
	canvas.draw_rect(Rect2(p - Vector2(radius, 1.0), Vector2(radius * 2.0, 2.0)), color)


static func draw_environment(canvas: CanvasItem, size: Vector2, time: float, ready_to_pour: bool) -> void:
	# 等比截取原背景 y=88..854，完美保留吊灯、弯月、流星、山城夜景、三花猫与宽阔樱桃木台面。
	canvas.draw_texture_rect_region(BACKDROP, Rect2(Vector2.ZERO, size), Rect2(0.0, 88.0, 1254.0, 766.0))
	for i: int in 10:
		var pulse := 0.46 + 0.46 * sin(time * 1.8 + float(i) * 9.7)
		star(canvas, Vector2(315.0 + float(i) * 44.0, 48.0 + float((i * 53) % 108)), 2.0, Color(1.0, 0.97, 0.78, pulse))
	# 吊灯暖色呼吸柔光
	var lantern_alpha := 0.09 + 0.03 * sin(time * 2.3)
	canvas.draw_circle(Vector2(182.0, 114.0), 68.0, Color(1.0, 0.72, 0.28, lantern_alpha))
	canvas.draw_circle(Vector2(898.0, 114.0), 68.0, Color(1.0, 0.72, 0.28, lantern_alpha))
	# 后排实木阶梯酒架（基酒陈列底座）
	shadow(canvas, Vector2(272.0, 421.0), 246.0, 16.0, 0.38)
	var shelf := Rect2(34.0, 388.0, 476.0, 30.0)
	canvas.draw_rect(shelf, WOOD_DARK)
	canvas.draw_rect(Rect2(34.0, 388.0, 476.0, 7.0), WOOD_LIGHT)
	canvas.draw_rect(Rect2(34.0, 395.0, 476.0, 3.0), WOOD_MID)
	canvas.draw_rect(shelf, OUTLINE, false, 2.0)
	# 黄铜护栏杆
	canvas.draw_rect(Rect2(44.0, 381.0, 456.0, 4.0), BRASS)
	canvas.draw_rect(Rect2(44.0, 381.0, 456.0, 1.5), BRASS_LIGHT)
	for post_x: float in [52.0, 272.0, 492.0]:
		canvas.draw_rect(Rect2(post_x - 3.0, 381.0, 6.0, 10.0), BRASS_DARK)
	# 左侧辅料木托盘
	shadow(canvas, Vector2(142.0, 548.0), 104.0, 14.0, 0.34)
	var condiment_tray := Rect2(46.0, 524.0, 192.0, 24.0)
	canvas.draw_rect(condiment_tray, WOOD_DARK)
	canvas.draw_rect(Rect2(50.0, 526.0, 184.0, 7.0), WOOD_MID)
	canvas.draw_rect(condiment_tray, OUTLINE, false, 2.0)
	canvas.draw_rect(Rect2(54.0, 536.0, 176.0, 3.0), BRASS_DARK)
	# 中央吧台沥水调酒胶垫
	shadow(canvas, Vector2(562.0, 636.0), 204.0, 16.0, 0.36)
	var mat := Rect2(366.0, 474.0, 392.0, 162.0)
	canvas.draw_rect(mat, Color("1c242b"))
	canvas.draw_rect(mat.grow(-5.0), Color("25313a"))
	canvas.draw_rect(mat, OUTLINE, false, 2.0)
	canvas.draw_rect(mat.grow(-4.0), BRASS_DARK, false, 1.5)
	for row: int in 6:
		for col: int in 16:
			canvas.draw_rect(Rect2(382.0 + float(col) * 23.0, 490.0 + float(row) * 23.0, 4.0, 4.0), Color("141b20"))
	# 右侧出品软木杯垫
	var coaster_at := Vector2(832.0, 566.0)
	shadow(canvas, coaster_at + Vector2(0.0, 5.0), 66.0, 15.0, 0.40)
	canvas.draw_set_transform(coaster_at, 0.0, Vector2(1.0, 0.28))
	canvas.draw_circle(Vector2.ZERO, 60.0, OUTLINE)
	canvas.draw_circle(Vector2.ZERO, 56.0, Color("b98252"))
	canvas.draw_circle(Vector2.ZERO, 49.0, Color("9c693e"))
	canvas.draw_arc(Vector2.ZERO, 45.0, 0.0, TAU, 36, GOLD if ready_to_pour else BRASS, 3.0)
	canvas.draw_set_transform(Vector2.ZERO)
	if ready_to_pour:
		var shimmer := 0.22 + 0.12 * sin(time * 5.0)
		canvas.draw_circle(coaster_at - Vector2(0.0, 38.0), 54.0, Color(1.0, 0.84, 0.44, shimmer))
	# 右前杯饰三格木盒底座
	shadow(canvas, Vector2(898.0, 646.0), 134.0, 13.0, 0.38)
	var box := Rect2(768.0, 586.0, 260.0, 60.0)
	canvas.draw_rect(box, WOOD_DARK)
	canvas.draw_rect(box.grow(-4.0), Color("4f2820"))
	canvas.draw_rect(box, OUTLINE, false, 2.0)
	for slot: int in 3:
		var cell := Rect2(775.0 + float(slot) * 84.0, 592.0, 78.0, 48.0)
		canvas.draw_rect(cell, Color("2d1715"))
		canvas.draw_rect(cell, BRASS_DARK, false, 1.5)


static func draw_lemon_pitcher(canvas: CanvasItem, fill_ratio: float = 0.85) -> void:
	# 像素感宽肚玻璃鲜榨柠檬汁瓶（原点为中心）
	var glass_outer := PackedVector2Array([
		Vector2(-12, -46), Vector2(12, -46), Vector2(10, -28),
		Vector2(26, -8), Vector2(24, 38), Vector2(16, 46),
		Vector2(-16, 46), Vector2(-24, 38), Vector2(-26, -8), Vector2(-10, -28),
	])
	canvas.draw_colored_polygon(glass_outer, Color("d8f4ff54"))
	var top_y := lerpf(38.0, -6.0, clampf(fill_ratio, 0.15, 1.0))
	var liquid := PackedVector2Array([
		Vector2(-21, top_y), Vector2(21, top_y),
		Vector2(20, 36), Vector2(13, 42), Vector2(-13, 42), Vector2(-20, 36),
	])
	canvas.draw_colored_polygon(liquid, Color("ffe548eb"))
	canvas.draw_line(Vector2(-20, top_y), Vector2(20, top_y), Color("fff9a6"), 3.0)
	# 软木塞与瓶口黄铜圈
	canvas.draw_rect(Rect2(-9, -56, 18, 11), Color("c58b52"))
	canvas.draw_rect(Rect2(-9, -56, 18, 11), OUTLINE, false, 2.0)
	canvas.draw_rect(Rect2(-14, -47, 28, 5), BRASS)
	# 瓶身柠檬小贴标
	canvas.draw_rect(Rect2(-15, 4, 30, 22), CREAM)
	canvas.draw_rect(Rect2(-15, 4, 30, 22), BRASS_DARK, false, 1.5)
	canvas.draw_circle(Vector2(0, 15), 7.0, Color("f6b922"))
	canvas.draw_circle(Vector2(-2, 13), 2.5, Color("fff7b2"))
	canvas.draw_colored_polygon(
		PackedVector2Array([Vector2(4, 8), Vector2(11, 6), Vector2(8, 12)]), Color("52b765"))
	# 玻璃高光与轮廓
	canvas.draw_line(Vector2(-16, -6), Vector2(-15, 34), Color(1, 1, 1, 0.55), 3.0)
	for i: int in glass_outer.size():
		canvas.draw_line(glass_outer[i], glass_outer[(i + 1) % glass_outer.size()], OUTLINE, 2.2)


static func draw_syrup_bottle(canvas: CanvasItem) -> void:
	# 琥珀糖浆尖嘴调酒瓶（原点为中心）
	var body := PackedVector2Array([
		Vector2(-9, -38), Vector2(9, -38), Vector2(10, -24),
		Vector2(23, -10), Vector2(23, 38), Vector2(16, 46),
		Vector2(-16, 46), Vector2(-23, 38), Vector2(-23, -10), Vector2(-10, -24),
	])
	canvas.draw_colored_polygon(body, Color("ffe7cf55"))
	var syrup := PackedVector2Array([
		Vector2(-19, -2), Vector2(19, -2), Vector2(19, 36),
		Vector2(13, 42), Vector2(-13, 42), Vector2(-19, 36),
	])
	canvas.draw_colored_polygon(syrup, Color("e88628ee"))
	canvas.draw_line(Vector2(-18, -2), Vector2(18, -2), Color("ffc96b"), 3.0)
	# 黄铜导流尖嘴
	canvas.draw_rect(Rect2(-11, -42, 22, 6), BRASS)
	canvas.draw_rect(Rect2(-11, -42, 22, 6), OUTLINE, false, 2.0)
	canvas.draw_line(Vector2(0, -42), Vector2(6, -57), OUTLINE, 5.0)
	canvas.draw_line(Vector2(0, -42), Vector2(6, -57), BRASS_LIGHT, 2.6)
	# 蜂巢琥珀贴标
	canvas.draw_rect(Rect2(-15, 6, 30, 22), Color("3c1d1b"))
	canvas.draw_rect(Rect2(-15, 6, 30, 22), GOLD, false, 1.5)
	canvas.draw_circle(Vector2(0, 17), 5.5, GOLD)
	canvas.draw_circle(Vector2(0, 14), 3.0, BRASS_LIGHT)
	canvas.draw_line(Vector2(-15, -6), Vector2(-15, 34), Color(1, 1, 1, 0.50), 3.0)
	for i: int in body.size():
		canvas.draw_line(body[i], body[(i + 1) % body.size()], OUTLINE, 2.2)


static func draw_ice_cube(canvas: CanvasItem, at: Vector2, angle: float = 0.15, scale_f: float = 1.0) -> void:
	var pts := PackedVector2Array([
		Vector2(-11, -12), Vector2(11, -12), Vector2(14, 7), Vector2(7, 13), Vector2(-12, 11),
	])
	for i: int in pts.size():
		pts[i] = at + (pts[i] * scale_f).rotated(angle)
	canvas.draw_colored_polygon(pts, Color("c4f4ffdf"))
	for i: int in pts.size():
		canvas.draw_line(pts[i], pts[(i + 1) % pts.size()], Color("366882"), 2.0)
	canvas.draw_line(pts[0], pts[1], Color.WHITE, 2.5)
	canvas.draw_rect(Rect2(at - Vector2(5, 6) * scale_f, Vector2(5, 5) * scale_f), Color.WHITE)


static func draw_garnish_item(canvas: CanvasItem, kind: int, scale_f: float = 1.0, at: Vector2 = Vector2.ZERO) -> void:
	# 不调用 draw_set_transform，直接叠加局部偏移与缩放，兼容父级弹簧变换。
	match kind:
		0:
			canvas.draw_circle(at, 20.0 * scale_f, OUTLINE)
			canvas.draw_circle(at, 18.0 * scale_f, Color("ff9326"))
			canvas.draw_circle(at, 14.5 * scale_f, CREAM)
			canvas.draw_circle(at, 12.5 * scale_f, Color("ffa93a"))
			for i: int in 6:
				canvas.draw_line(at, at + Vector2.RIGHT.rotated(float(i) * PI / 3.0) * (13.0 * scale_f), CREAM, 1.8)
		1:
			var stem := at + Vector2(0.0, 12.0) * scale_f
			for i: int in 5:
				var tip := (Vector2(26.0 + float(i % 2) * 8.0, 0.0) * scale_f).rotated(-2.65 + float(i) * 0.58)
				var side := tip.orthogonal() * 0.28
				var mid := stem + tip * 0.52
				var leaf := PackedVector2Array([stem, mid - side, stem + tip, mid + side])
				canvas.draw_colored_polygon(leaf, Color("6be285") if i % 2 == 0 else Color("289e74"))
				for p_i: int in leaf.size():
					canvas.draw_line(leaf[p_i], leaf[(p_i + 1) % leaf.size()], OUTLINE, 1.5)
				canvas.draw_line(stem, stem + tip * 0.82, Color("d8f89e"), 1.6)
		2:
			var p0 := at + Vector2(-18.0, 14.0) * scale_f
			var p1 := at + Vector2(20.0, -18.0) * scale_f
			canvas.draw_line(p0, p1, OUTLINE, 4.2)
			canvas.draw_line(p0, p1, CREAM, 2.2)
			for i: int in 2:
				var berry := at + Vector2(-4.0 + float(i) * 12.0, 4.0 - float(i) * 9.5) * scale_f
				canvas.draw_circle(berry, 10.0 * scale_f, OUTLINE)
				canvas.draw_circle(berry, 8.4 * scale_f, Color("861d47"))
				canvas.draw_circle(berry - Vector2(1.0, 1.5) * scale_f, 6.8 * scale_f, Color("f44363"))
				canvas.draw_circle(berry - Vector2(2.8, 3.2) * scale_f, 2.3 * scale_f, CREAM)


static func draw_mini_drink(canvas: CanvasItem, drink_id: String, at: Vector2, scale_f: float = 1.0) -> void:
	var drink := TavernCatalog.drink(drink_id)
	var hue: Color = drink["color"]
	var ideal: Array = DrinkTrial.TARGETS.get(drink_id, [0, 3, 1, 1, 2, 0])
	var shaken := int(ideal[5]) == 1
	if shaken:
		var outer := PackedVector2Array([
			at + Vector2(-11, -9) * scale_f, at + Vector2(11, -9) * scale_f,
			at + Vector2(4, -1) * scale_f, at + Vector2(-4, -1) * scale_f,
		])
		var inner := PackedVector2Array([
			at + Vector2(-9, -8) * scale_f, at + Vector2(9, -8) * scale_f,
			at + Vector2(3, -2) * scale_f, at + Vector2(-3, -2) * scale_f,
		])
		canvas.draw_colored_polygon(outer, OUTLINE)
		canvas.draw_colored_polygon(inner, hue)
		canvas.draw_line(at + Vector2(-8, -8) * scale_f, at + Vector2(8, -8) * scale_f, hue.lightened(0.45), 1.6)
		canvas.draw_rect(Rect2(at + Vector2(-1.2, -1.0) * scale_f, Vector2(2.4, 9.0) * scale_f), CREAM)
		canvas.draw_rect(Rect2(at + Vector2(-6.0, 7.5) * scale_f, Vector2(12.0, 2.2) * scale_f), CREAM)
	else:
		canvas.draw_rect(Rect2(at + Vector2(-8, -9) * scale_f, Vector2(16, 18) * scale_f), OUTLINE)
		canvas.draw_rect(Rect2(at + Vector2(-6.5, -7.5) * scale_f, Vector2(13, 15) * scale_f), Color("d9f4ff38"))
		canvas.draw_rect(Rect2(at + Vector2(-6.5, -4.5) * scale_f, Vector2(13, 11.5) * scale_f), hue)
		canvas.draw_line(at + Vector2(-6.5, -4.5) * scale_f, at + Vector2(6.5, -4.5) * scale_f, hue.lightened(0.45), 1.6)


static func draw_material_token(canvas: CanvasItem, mat_id: String, at: Vector2, scale_f: float = 1.0) -> void:
	var col: Color = TavernCatalog.MATERIALS.get(mat_id, {"color": BRASS})["color"]
	match mat_id:
		"pine_bark":
			var bark := PackedVector2Array([
				at + Vector2(-8, -4) * scale_f, at + Vector2(6, -7) * scale_f,
				at + Vector2(9, 3) * scale_f, at + Vector2(-5, 7) * scale_f,
			])
			canvas.draw_colored_polygon(bark, col)
			for i: int in bark.size():
				canvas.draw_line(bark[i], bark[(i + 1) % bark.size()], OUTLINE, 1.6)
			canvas.draw_line(at + Vector2(-4, -1) * scale_f, at + Vector2(4, -3) * scale_f, col.lightened(0.32), 1.5)
		"goji":
			for off: Vector2 in [Vector2(-4, 1), Vector2(4, -2)]:
				var p := at + off * scale_f
				canvas.draw_circle(p, 4.8 * scale_f, OUTLINE)
				canvas.draw_circle(p, 3.6 * scale_f, col)
				canvas.draw_circle(p - Vector2(1, 1) * scale_f, 1.2 * scale_f, CREAM)
		"black_pepper":
			for off: Vector2 in [Vector2(-4, 2), Vector2(3, 3), Vector2(0, -3)]:
				var p := at + off * scale_f
				canvas.draw_circle(p, 3.8 * scale_f, OUTLINE)
				canvas.draw_circle(p, 2.6 * scale_f, col.lightened(0.12))
		"mint_leaf":
			var leaf := PackedVector2Array([
				at + Vector2(-7, 5) * scale_f, at + Vector2(-2, -5) * scale_f,
				at + Vector2(8, -6) * scale_f, at + Vector2(3, 4) * scale_f,
			])
			canvas.draw_colored_polygon(leaf, col)
			for i: int in leaf.size():
				canvas.draw_line(leaf[i], leaf[(i + 1) % leaf.size()], OUTLINE, 1.5)
		"coffee_bean":
			canvas.draw_circle(at, 6.2 * scale_f, OUTLINE)
			canvas.draw_circle(at, 4.9 * scale_f, col)
			canvas.draw_line(at + Vector2(-3, -3) * scale_f, at + Vector2(3, 3) * scale_f, OUTLINE, 1.6)
		_:
			canvas.draw_circle(at, 6.5 * scale_f, OUTLINE)
			canvas.draw_circle(at, 5.2 * scale_f, col)
			canvas.draw_circle(at + Vector2(-1.8, -1.8) * scale_f, 1.6 * scale_f, col.lightened(0.4))


static func draw_specialty_dish(canvas: CanvasItem, drink_id: String) -> void:
	# 特调秘料小陶钵（原点为中心）
	var bowl := PackedVector2Array([
		Vector2(-32, -4), Vector2(32, -4), Vector2(24, 18), Vector2(-24, 18),
	])
	canvas.draw_colored_polygon(bowl, Color("483034"))
	canvas.draw_rect(Rect2(-34, -8, 68, 6), BRASS)
	canvas.draw_rect(Rect2(-34, -8, 68, 6), OUTLINE, false, 2.0)
	for i: int in bowl.size():
		canvas.draw_line(bowl[i], bowl[(i + 1) % bowl.size()], OUTLINE, 2.0)
	var costs: Dictionary = TavernCatalog.drink(drink_id).get("cost", {})
	var keys := costs.keys()
	for i: int in keys.size():
		var offset_x := (float(i) - float(keys.size() - 1) * 0.5) * 18.0
		draw_material_token(canvas, str(keys[i]), Vector2(offset_x, -12.0), 1.15)


static func draw_bar_sink(canvas: CanvasItem, highlight: bool) -> void:
	# 吧台内嵌黄铜沥水冲洗槽（原点为中心）
	var outer := Rect2(-38, -24, 76, 48)
	canvas.draw_rect(outer, BRASS_LIGHT if highlight else BRASS_DARK)
	canvas.draw_rect(outer.grow(-4.0), Color("162026"))
	canvas.draw_rect(outer, OUTLINE, false, 2.0)
	for i: int in 4:
		var y := -12.0 + float(i) * 8.0
		canvas.draw_line(Vector2(-26, y), Vector2(26, y), Color("324652"), 2.0)
	canvas.draw_circle(Vector2(0, 0), 7.0, Color("294858"))
	canvas.draw_circle(Vector2(0, 0), 4.0, Color("6ec7e8") if highlight else Color("0e1519"))


static func draw_service_bell(canvas: CanvasItem, ready: bool, ring_wave: float, time: float) -> void:
	# 黄铜出品按铃（原点为中心）
	canvas.draw_rect(Rect2(-32, 14, 64, 10), WOOD_DARK)
	canvas.draw_rect(Rect2(-32, 14, 64, 10), OUTLINE, false, 2.0)
	canvas.draw_rect(Rect2(-26, 10, 52, 6), BRASS_DARK)
	var dome := PackedVector2Array([
		Vector2(-26, 10), Vector2(-23, -6), Vector2(-13, -18),
		Vector2(0, -21), Vector2(13, -18), Vector2(23, -6), Vector2(26, 10),
	])
	canvas.draw_colored_polygon(dome, GOLD if ready else BRASS)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(-15, 8), Vector2(-11, -6), Vector2(-4, -15), Vector2(1, -15), Vector2(-4, 8),
	]), BRASS_LIGHT)
	for i: int in dome.size():
		canvas.draw_line(dome[i], dome[(i + 1) % dome.size()], OUTLINE, 2.0)
	var plunger_y := -27.0 + (4.0 if ring_wave > 0.5 else 0.0)
	canvas.draw_rect(Rect2(-3, plunger_y + 4.0, 6, 7), BRASS_DARK)
	canvas.draw_rect(Rect2(-8, plunger_y, 16, 5), BRASS_LIGHT)
	canvas.draw_rect(Rect2(-8, plunger_y, 16, 5), OUTLINE, false, 1.8)
	if ready:
		var pulse := 0.5 + 0.5 * sin(time * 5.5)
		star(canvas, Vector2(22, -22), 3.5 + pulse * 2.0, CREAM)
	if ring_wave > 0.01:
		for side: float in [-1.0, 1.0]:
			var r := 32.0 + (1.0 - ring_wave) * 16.0
			canvas.draw_arc(Vector2(0, -6), r, (-0.55 if side > 0 else PI - 0.35), (0.35 if side > 0 else PI + 0.55), 10, Color(1, 0.92, 0.62, ring_wave), 2.4)


static func draw_recipe_ticket(canvas: CanvasItem, drink_id: String, is_project: bool) -> void:
	# 目标配方便签夹（原点为中心）
	var card := Rect2(-32, -24, 64, 48)
	canvas.draw_rect(card, Color("f6e4c1") if is_project else Color("e8d5b5"))
	canvas.draw_rect(card, OUTLINE, false, 2.0)
	canvas.draw_rect(card.grow(-3.0), BRASS_DARK, false, 1.0)
	# 顶部黄铜夹子
	canvas.draw_rect(Rect2(-12, -29, 24, 8), BRASS)
	canvas.draw_rect(Rect2(-12, -29, 24, 8), OUTLINE, false, 1.8)
	draw_mini_drink(canvas, drink_id, Vector2(-8.0, 4.0), 1.35)
	if is_project:
		var costs: Dictionary = TavernCatalog.drink(drink_id).get("cost", {})
		var keys := costs.keys()
		if not keys.is_empty():
			draw_material_token(canvas, str(keys[0]), Vector2(16.0, 4.0), 1.05)
	else:
		star(canvas, Vector2(15.0, -4.0), 4.0, Color("c47d38"))
		canvas.draw_line(Vector2(8, 9), Vector2(22, 9), BRASS_DARK, 2.0)
		canvas.draw_line(Vector2(8, 14), Vector2(19, 14), BRASS_DARK, 2.0)


static func draw_recipe_book(canvas: CanvasItem, unlocked_count: int) -> void:
	# 皮革装帧研发图鉴手账（原点为中心）
	var cover := PackedVector2Array([
		Vector2(-34, -22), Vector2(26, -26), Vector2(36, 18), Vector2(-24, 24),
	])
	var pages := PackedVector2Array([
		Vector2(-24, 24), Vector2(36, 18), Vector2(34, 25), Vector2(-26, 30),
	])
	canvas.draw_colored_polygon(pages, CREAM)
	canvas.draw_colored_polygon(cover, Color("244948"))
	canvas.draw_line(Vector2(-29, -21), Vector2(-19, 23), GOLD, 3.0)
	for i: int in cover.size():
		canvas.draw_line(cover[i], cover[(i + 1) % cover.size()], OUTLINE, 2.2)
	canvas.draw_line(pages[1], pages[2], OUTLINE, 2.0)
	canvas.draw_line(pages[2], pages[3], OUTLINE, 2.0)
	# 封面猫爪烫金徽章与书签丝带
	canvas.draw_circle(Vector2(3, -2), 6.0, GOLD)
	for toe: Vector2 in [Vector2(-5, -10), Vector2(1, -12), Vector2(8, -11), Vector2(12, -5)]:
		canvas.draw_circle(toe, 2.4, GOLD)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(10, 22), Vector2(17, 21), Vector2(20, 35), Vector2(15, 31), Vector2(11, 36),
	]), Color("d94854"))
	if unlocked_count > 1:
		canvas.draw_circle(Vector2(26, -18), 5.0, MINT)


static func draw_menu_board(canvas: CanvasItem, font: Font, menu_count: int) -> void:
	# 台面木框小黑板立牌（原点为中心）
	canvas.draw_line(Vector2(18, -24), Vector2(34, 26), OUTLINE, 5.0)
	canvas.draw_line(Vector2(18, -24), Vector2(34, 26), WOOD_MID, 2.5)
	var frame_rect := Rect2(-34, -30, 62, 58)
	canvas.draw_rect(frame_rect, WOOD_LIGHT)
	canvas.draw_rect(frame_rect.grow(-5.0), Color("1d302c"))
	canvas.draw_rect(frame_rect, OUTLINE, false, 2.2)
	draw_mini_drink(canvas, "golden_tide", Vector2(-14.0, 2.0), 1.2)
	canvas.draw_line(Vector2(2, -10), Vector2(17, -10), CREAM, 2.0)
	canvas.draw_line(Vector2(2, -2), Vector2(15, -2), MINT, 2.0)
	if font != null:
		canvas.draw_string(font, Vector2(-2, 16), "%d" % menu_count, HORIZONTAL_ALIGNMENT_CENTER, 22, 14, GOLD)


static func draw_exit_sign(canvas: CanvasItem) -> void:
	# 右上角悬吊小木门牌（原点为中心）
	canvas.draw_line(Vector2(-16, -24), Vector2(-16, -12), BRASS, 2.0)
	canvas.draw_line(Vector2(16, -24), Vector2(16, -12), BRASS, 2.0)
	var board := Rect2(-26, -14, 52, 32)
	canvas.draw_rect(board, WOOD_DARK)
	canvas.draw_rect(board.grow(-3.0), WOOD_MID)
	canvas.draw_rect(board, OUTLINE, false, 2.0)
	# 小木门与返回箭头纯图形符号（无常驻文字）
	canvas.draw_rect(Rect2(2, -7, 14, 18), BRASS_LIGHT)
	canvas.draw_rect(Rect2(4, -5, 10, 16), WOOD_DARK)
	canvas.draw_circle(Vector2(12, 3), 1.6, GOLD)
	canvas.draw_line(Vector2(-16, 2), Vector2(-3, 2), CREAM, 2.6)
	canvas.draw_line(Vector2(-16, 2), Vector2(-10, -4), CREAM, 2.6)
	canvas.draw_line(Vector2(-16, 2), Vector2(-10, 8), CREAM, 2.6)


static func draw_chill_arc(canvas: CanvasItem, center: Vector2, meter: float, goal_val: int, active: bool, time: float) -> void:
	# 调酒壶右侧的弧形冰镇融合指示器：无文字，金色弧段代表最佳冰镇甜点区。
	var radius := 106.0
	var a0 := 0.56
	var a1 := -0.56
	canvas.draw_arc(center, radius, a1 - 0.03, a0 + 0.03, 28, Color(0.08, 0.05, 0.08, 0.72), 11.0)
	canvas.draw_arc(center, radius, a1, a0, 28, Color("3c2d35"), 6.0)
	var g_low := clampf(float(goal_val - 7) / 100.0, 0.0, 1.0)
	var g_high := clampf(float(goal_val + 7) / 100.0, 0.0, 1.0)
	var sweet_a0 := lerpf(a0, a1, g_low)
	var sweet_a1 := lerpf(a0, a1, g_high)
	canvas.draw_arc(center, radius, sweet_a1, sweet_a0, 12, GOLD, 7.5)
	var progress_ratio := clampf(meter / 100.0, 0.0, 1.0)
	if progress_ratio > 0.005:
		var cur_a := lerpf(a0, a1, progress_ratio)
		var in_sweet := absf(meter - float(goal_val)) <= 7.0
		var over := meter > float(goal_val + 7)
		var fill_col := GOLD.lightened(0.25) if in_sweet else (Color("6da9ff") if over else MINT)
		canvas.draw_arc(center, radius, cur_a, a0, 22, fill_col, 5.0)
		var tip := center + Vector2(cos(cur_a), sin(cur_a)) * radius
		canvas.draw_circle(tip, 6.5 if active else 5.5, OUTLINE)
		canvas.draw_circle(tip, 4.5 if active else 3.8, CREAM if in_sweet else fill_col)
		if in_sweet:
			star(canvas, tip + Vector2(10.0, -6.0 * sin(time * 8.0)), 4.5, BRASS_LIGHT)


static func draw_hover_pill(canvas: CanvasItem, font: Font, text: String, anchor: Vector2, pop_scale: float, bounds: Vector2) -> void:
	if font == null or text.is_empty() or pop_scale <= 0.02:
		return
	var font_size := 15
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var box_size := Vector2(maxf(64.0, text_size.x + 24.0), 30.0)
	var pos := Vector2(
		clampf(anchor.x, box_size.x * 0.5 + 10.0, bounds.x - box_size.x * 0.5 - 10.0),
		clampf(anchor.y, box_size.y + 12.0, bounds.y - 16.0)
	)
	canvas.draw_set_transform(pos, 0.0, Vector2.ONE * pop_scale)
	var rect := Rect2(-box_size.x * 0.5, -box_size.y - 6.0, box_size.x, box_size.y)
	canvas.draw_rect(Rect2(rect.position + Vector2(0, 3), rect.size), Color(0, 0, 0, 0.35))
	canvas.draw_rect(rect, INK)
	canvas.draw_rect(rect, GOLD, false, 2.0)
	var tip := PackedVector2Array([Vector2(-6, -6), Vector2(6, -6), Vector2(0, 1)])
	canvas.draw_colored_polygon(tip, GOLD)
	var ascent := font.get_ascent(font_size)
	var text_y := rect.position.y + (rect.size.y + ascent) * 0.5 - 2.0
	canvas.draw_string(font, Vector2(rect.position.x, text_y), text, HORIZONTAL_ALIGNMENT_CENTER, box_size.x, font_size, CREAM)
	canvas.draw_set_transform(Vector2.ZERO)


static func draw_charge_ring(canvas: CanvasItem, at: Vector2, ratio: float) -> void:
	if ratio <= 0.01:
		return
	var clamped := clampf(ratio, 0.0, 1.0)
	canvas.draw_arc(at, 20.0, 0.0, TAU, 28, Color(0.06, 0.1, 0.13, 0.65), 6.0)
	canvas.draw_arc(at, 20.0, -PI * 0.5, -PI * 0.5 + TAU * clamped, 28, GOLD.lerp(MINT, clamped), 4.0)

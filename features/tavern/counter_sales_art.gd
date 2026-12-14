extends RefCounted

## 去文字化像素收银票据：以酒杯原画、飞币、经验星与赠料像素图标表达每单结算与满堂彩奖励。
const LIGHTS: int = TavernSimulation.STAMPS_PER_BONUS
const LIFETIME: float = TavernSimulation.RECEIPT_DURATION
const RECEIPT := Rect2(364, 14, 136, 30)
const LAMP := Vector2(46, 23)
const AMBER := Color("ffd377")
const CREAM := Color("fff5d6")

class Receipt:
	var time: float
	var point: Vector2
	var drink_id: String
	var price: int
	var xp: int
	var stamp: int
	var extra: int = 0
	var material: String = ""
	var material_count: int = 0


var _receipts: Array[Receipt] = []


func record(shop: TavernSimulation, price: int, xp: int, point: Vector2) -> void:
	var receipt := Receipt.new()
	receipt.time = shop.clock
	receipt.point = point
	receipt.drink_id = shop.last_sold_drink
	receipt.price = price
	receipt.xp = xp
	receipt.stamp = shop.sale_stamp()
	_receipts.push_front(receipt)
	if _receipts.size() > 2:
		_receipts.pop_back()


func add_bonus(extra: int, material: String, count: int, _point: Vector2) -> void:
	if _receipts.is_empty():
		return
	_receipts[0].extra = extra
	_receipts[0].material = material
	_receipts[0].material_count = count


func update(clock: float) -> void:
	while not _receipts.is_empty() and clock - _receipts.back().time >= LIFETIME:
		_receipts.pop_back()


func add_bounds(origin: Vector2, rects: Array[Rect2]) -> void:
	for index: int in _receipts.size():
		rects.append(Rect2(_ticket_origin(origin, index), _ticket_size(_receipts[index])).grow(8.0))


func _ticket_size(bill: Receipt) -> Vector2:
	return Vector2(174.0 if bill.material_count > 0 else RECEIPT.size.x, RECEIPT.size.y)


func _ticket_origin(origin: Vector2, index: int) -> Vector2:
	var step_x := 0.0
	for prev: int in index:
		step_x += _ticket_size(_receipts[prev]).x + 6.0
	return origin + RECEIPT.position + Vector2(step_x, 0.0)


## 门楣五盏赛博猫爪集章霓虹灯。第五杯成交后，灯带短暂全亮再开始新一轮。
func draw_lights(canvas: CanvasItem, origin: Vector2, stamp: int, time: float) -> void:
	var first: Vector2 = (origin + LAMP).round()
	canvas.draw_rect(Rect2(first - Vector2(7, 7), Vector2(58, 14)), Color("120e24"))
	canvas.draw_rect(Rect2(first - Vector2(6, 6), Vector2(56, 12)), Color("1c2142"))
	canvas.draw_rect(Rect2(first - Vector2(6, 6), Vector2(56, 12)), TavernTheme.CYAN, false, 1)
	for i: int in LIGHTS:
		var light := first + Vector2(11 * i, 0)
		var lit: bool = i < stamp
		if lit:
			var glow_col := TavernTheme.NEON_PINK if stamp >= LIGHTS else TavernTheme.CYAN
			canvas.draw_circle(light, 8.0, Color(glow_col.r, glow_col.g, glow_col.b, 0.24 + 0.08 * sin(time * 7.0 - i)))
		canvas.draw_rect(Rect2(light - Vector2(4, 4), Vector2(8, 8)), Color("120e24"))
		canvas.draw_rect(Rect2(light - Vector2(3, 3), Vector2(6, 6)), (AMBER if stamp >= LIGHTS else TavernTheme.CYAN) if lit else Color("2a3158"))
		canvas.draw_rect(Rect2(light - Vector2(2, 2), Vector2(2, 2)), Color.WHITE if lit else Color("546396"))


func draw_sales(canvas: CanvasItem, font: Font, origin: Vector2, time: float) -> void:
	for index: int in _receipts.size():
		var bill: Receipt = _receipts[index]
		var age: float = time - bill.time
		var target := origin + LAMP + Vector2(11 * ((bill.stamp + LIGHTS - 1) % LIGHTS), 0)
		for n: int in (6 if bill.extra > 0 else 3):
			var t: float = (age - n * 0.085) / 0.66
			if t > 0.0 and t < 1.0:
				var arc := bill.point.lerp(target, t)
				arc.y -= sin(t * PI) * (35.0 + n * 3.0)
				_coin(canvas, arc.round(), absf(cos(3.0 * PI * t)))
		var progress: float = (age - 0.63) / 0.58
		if progress > 0.0 and progress < 1.0:
			_glints(canvas, target, progress, bill.extra > 0)
		var pos: Vector2 = _ticket_origin(origin, index)
		pos.y += roundf(7.0 * exp(-age * 14.0) - 4.0 * maxf(0.0, age - 1.5))
		_draw_receipt(canvas, font, bill, pos, clampf((LIFETIME - age) * 3.0, 0.0, 1.0))


func _coin(canvas: CanvasItem, point: Vector2, turn: float) -> void:
	canvas.draw_circle(point, 10, Color(1, 0.55, 0.05, 0.16))
	canvas.draw_set_transform(point, 0, Vector2(maxf(0.32, turn), 1))
	canvas.draw_circle(Vector2.ZERO, 6.0, Color("673214"))
	canvas.draw_circle(Vector2.ZERO, 5.0, AMBER)
	canvas.draw_circle(Vector2.ZERO, 3.5, Color("e98c25"))
	canvas.draw_rect(Rect2(-1, -2, 2, 4), CREAM)
	canvas.draw_rect(Rect2(-3, -4, 3, 1), Color.WHITE)
	canvas.draw_set_transform(Vector2.ZERO)


func _glints(canvas: CanvasItem, point: Vector2, t: float, jackpot: bool) -> void:
	for i: int in (10 if jackpot else 5):
		var spark := point + Vector2.RIGHT.rotated(i * 2.4) * (8.0 + t * (18.0 if jackpot else 9.0))
		var radius: float = roundf(3.5 * sin(t * PI))
		canvas.draw_rect(Rect2(spark.round() - Vector2(radius, 0), Vector2(1 + 2 * radius, 1)), AMBER)
		canvas.draw_rect(Rect2(spark.round() - Vector2(0, radius), Vector2(1, 1 + 2 * radius)), CREAM)


func _draw_receipt(canvas: CanvasItem, font: Font, bill: Receipt, pos: Vector2, alpha: float) -> void:
	var p := pos.round()
	var rect := Rect2(p, _ticket_size(bill))
	var jackpot: bool = bill.extra > 0
	var edge: Color = TavernTheme.NEON_PINK if jackpot else TavernTheme.CYAN
	canvas.draw_rect(rect.grow(1.0), Color(TavernTheme.OUTLINE, alpha))
	canvas.draw_rect(rect, Color(Color("2e1642") if jackpot else Color("14182e"), alpha * 0.96))
	canvas.draw_rect(rect, Color(edge, alpha), false, 1.0)
	canvas.draw_rect(Rect2(p, Vector2(3, rect.size.y)), Color(edge, alpha))

	var tint := Color(1, 1, 1, alpha)
	var gold := Color(AMBER, alpha)
	var text := Color(CREAM, alpha)
	var drink_col: Color = TavernCatalog.drink(bill.drink_id)["color"] as Color
	drink_col.a = alpha
	TavernPropArt.draw_glass(canvas, p + Vector2(14, 24), drink_col, 0.9, 1.2)

	canvas.draw_texture_rect(PixelIcons.tex(PixelIcons.Id.COIN), Rect2(p + Vector2(26, 7), Vector2(16, 16)), false, tint)
	var income := "+%d" % (bill.price + bill.extra)
	canvas.draw_string(font, p + Vector2(44, 20), income, HORIZONTAL_ALIGNMENT_LEFT, 42, 12, gold)

	canvas.draw_texture_rect(PixelIcons.tex(PixelIcons.Id.STAR), Rect2(p + Vector2(84, 7), Vector2(16, 16)), false, tint)
	canvas.draw_string(font, p + Vector2(101, 20), "+%d" % bill.xp, HORIZONTAL_ALIGNMENT_LEFT, 32, 12, text)

	if bill.material_count > 0 and not bill.material.is_empty():
		canvas.draw_rect(Rect2(p + Vector2(131, 5), Vector2(1, 20)), Color(edge, alpha * 0.45))
		TavernPropArt.draw_material(canvas, bill.material, p + Vector2(143, 15), 0.95)
		canvas.draw_string(font, p + Vector2(153, 20), "×%d" % bill.material_count, HORIZONTAL_ALIGNMENT_LEFT, 22, 12, gold)

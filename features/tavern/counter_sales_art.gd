extends RefCounted

## 像素收银小票：以酒杯原画、飞币、经验星与赠料像素图标表达每单结算与满堂彩奖励。
## 1. 当经营面板在窄屏/放大档位停靠于店铺右侧时，小票自动改挂在店铺左侧净空并纵向叠放。
## 2. 当窗口处于 80% 等下采样档位（px_scale < 1.0）时，小票按 ui_scale 锁定 1:1 物理像素绘制，保证数字与乘号笔画完整清晰。
const LIGHTS: int = TavernSimulation.STAMPS_PER_BONUS
const LIFETIME: float = TavernSimulation.RECEIPT_DURATION
const RECEIPT := Rect2(364, 14, 116, 30)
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
var _panel_block: Rect2 = Rect2()
var _clean_block: Rect2 = Rect2()
var _canvas_width: float = TavernLayout.DEFAULT_WIDTH
var _ui_scale: Vector2 = Vector2.ONE
var _px_scale: Vector2 = Vector2.ONE


func set_layout_constraints(canvas_width: float, panel_rect: Rect2, ui_scale: Vector2 = Vector2.ONE, px_scale: Vector2 = Vector2.ONE, clean_rect: Rect2 = Rect2()) -> void:
	_canvas_width = maxf(320.0, canvas_width)
	_panel_block = panel_rect
	_ui_scale = Vector2(maxf(1.0, ui_scale.x), maxf(1.0, ui_scale.y))
	_px_scale = Vector2(maxf(0.1, px_scale.x), maxf(0.1, px_scale.y))
	_clean_block = clean_rect


func _snap_pos(p: Vector2) -> Vector2:
	return Vector2(roundf(p.x * _px_scale.x) / _px_scale.x, roundf(p.y * _px_scale.y) / _px_scale.y)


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


static func _float_dy(age: float) -> float:
	return roundf(5.0 * exp(-age * 14.0) - minf(4.0, 2.5 * maxf(0.0, age - 1.5)))


func _base_ticket_size(bill: Receipt) -> Vector2:
	return Vector2(158.0 if bill.material_count > 0 else RECEIPT.size.x, RECEIPT.size.y)


func _ticket_size(bill: Receipt) -> Vector2:
	return _base_ticket_size(bill) * _ui_scale


func active_receipt_rects(origin: Vector2, clock: float = -1.0) -> Array[Rect2]:
	if clock >= 0.0:
		update(clock)
	var result: Array[Rect2] = []
	for index: int in _receipts.size():
		var bill: Receipt = _receipts[index]
		var pos: Vector2 = _ticket_origin(origin, index)
		if clock >= 0.0:
			pos.y += _float_dy(clock - bill.time) * _ui_scale.y
		result.append(Rect2(_snap_pos(pos), _ticket_size(bill)))
	return result


func add_bounds(origin: Vector2, rects: Array[Rect2]) -> void:
	for rect: Rect2 in active_receipt_rects(origin):
		rects.append(rect.grow(8.0))


func _ticket_origin(origin: Vector2, index: int) -> Vector2:
	var sz: Vector2 = _ticket_size(_receipts[index])
	var step_y: float = (RECEIPT.size.y + 12.0) * _ui_scale.y
	var max_y: float = maxf(4.0, TavernLayout.HEIGHT - sz.y - 4.0)
	var right_y: float = clampf(origin.y + RECEIPT.position.y + float(index) * step_y, 4.0, max_y)
	var right_x: float = origin.x + RECEIPT.position.x
	var right_candidate := Rect2(Vector2(right_x, right_y), sz)
	var blocked_on_right: bool = (right_candidate.end.x > _canvas_width - 4.0) or (
		_panel_block.size.x > 0.0 and _panel_block.intersects(right_candidate.grow(2.0))
	)
	if blocked_on_right:
		var clean_top: float = _clean_block.position.y if _clean_block.size.y > 0.0 else (TavernLayout.GROUND - TavernPropArt.CLEANING_HEIGHT)
		var clean_left: float = _clean_block.position.x if _clean_block.size.x > 0.0 else (origin.x - 44.0 - TavernLayout.CLEAN_HALF)
		var left_x: float = maxf(4.0, origin.x - sz.x - 12.0)
		var left_y: float = clampf(origin.y + RECEIPT.position.y + float(index) * step_y, 4.0, max_y)
		if left_y + sz.y > clean_top - 4.0 and left_x + sz.x > clean_left - 4.0:
			if clean_left - sz.x - 8.0 >= 4.0:
				left_x = clean_left - sz.x - 8.0
			else:
				left_y = clampf(clean_top - sz.y - 6.0 - float(1 - index) * step_y, 4.0, max_y)
		var left_candidate := Rect2(Vector2(left_x, left_y), sz)
		if _panel_block.size.x <= 0.0 or not _panel_block.intersects(left_candidate.grow(2.0)):
			return _snap_pos(Vector2(left_x, left_y))
	return _snap_pos(Vector2(clampf(right_x, 4.0, maxf(4.0, _canvas_width - sz.x - 4.0)), right_y))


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
	update(time)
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
		pos.y += _float_dy(age) * _ui_scale.y
		_draw_receipt(canvas, font, bill, _snap_pos(pos), clampf((LIFETIME - age) * 3.0, 0.0, 1.0))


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
	canvas.draw_set_transform(pos, 0.0, _ui_scale)
	var rect := Rect2(Vector2.ZERO, _base_ticket_size(bill))
	var jackpot: bool = bill.extra > 0
	var edge: Color = TavernTheme.NEON_PINK if jackpot else TavernTheme.CYAN
	canvas.draw_rect(rect.grow(1.0), Color(TavernTheme.OUTLINE, alpha))
	canvas.draw_rect(rect, Color(Color("2e1642") if jackpot else Color("14182e"), alpha * 0.96))
	canvas.draw_rect(rect, Color(edge, alpha), false, 1.0)
	canvas.draw_rect(Rect2(Vector2.ZERO, Vector2(3, rect.size.y)), Color(edge, alpha))

	var tint := Color(1, 1, 1, alpha)
	var gold := Color(AMBER, alpha)
	var text := Color(CREAM, alpha)
	var drink_col: Color = TavernCatalog.drink(bill.drink_id)["color"] as Color
	drink_col.a = alpha
	TavernPropArt.draw_glass(canvas, Vector2(14, 24), drink_col, 0.9, 1.2)

	canvas.draw_texture_rect(PixelIcons.tex(PixelIcons.Id.COIN), Rect2(Vector2(25, 7), Vector2(16, 16)), false, tint)
	var income := "+%d" % (bill.price + bill.extra)
	canvas.draw_string(font, Vector2(42, 20), income, HORIZONTAL_ALIGNMENT_LEFT, 36, 12, gold)

	canvas.draw_texture_rect(PixelIcons.tex(PixelIcons.Id.STAR), Rect2(Vector2(74, 7), Vector2(16, 16)), false, tint)
	canvas.draw_string(font, Vector2(91, 20), "+%d" % bill.xp, HORIZONTAL_ALIGNMENT_LEFT, 26, 12, text)

	if bill.material_count > 0 and not bill.material.is_empty():
		canvas.draw_rect(Rect2(Vector2(115, 5), Vector2(1, 20)), Color(edge, alpha * 0.45))
		TavernPropArt.draw_material(canvas, bill.material, Vector2(127, 15), 0.95)
		canvas.draw_string(font, Vector2(137, 20), "×%d" % bill.material_count, HORIZONTAL_ALIGNMENT_LEFT, 22, 12, gold)
	canvas.draw_set_transform(Vector2.ZERO)

extends SceneTree

## 赛博拟猫酒馆全套室外家具装饰、原料图集与调酒工坊器物 1:1 像素生成器（Godot 4.7.2 无头运行）：
## 全部道具统一采用 #120E24 1px 清晰轮廓线、立体明暗高光与零杂色透明通道，彻底消除 4× 粗块与模糊贴图。

const OUTLINE := Color("120e24")
const CYAN := Color("35f2ff")
const CYAN_LO := Color("167a99")
const PINK := Color("ff4fd8")
const PINK_LO := Color("9e227f")
const GOLD := Color("ffd663")
const BRASS := Color("d49a45")
const BRASS_HI := Color("fff0ad")
const BRASS_LO := Color("7d4f22")
const WOOD := Color("5e342c")
const WOOD_HI := Color("874d3d")
const WOOD_LO := Color("361b1c")
const STEEL := Color("b8c7de")
const STEEL_HI := Color("f2f7ff")
const STEEL_LO := Color("6a7894")
const DARK_METAL := Color("242942")
const WHITE := Color("fffdf7")


func _initialize() -> void:
	_build_exterior_furniture_and_cart()
	_build_ingredients_atlas()
	_build_exterior_decors_and_lamps()
	_build_workbench_bottles()
	_build_workbench_jars_and_ice()
	_build_workbench_tools_glass_and_cursor()
	print("全套室外家具、装饰、原料图集及调酒工坊瓶罐器具像素资产生成完毕。")
	quit(0)


func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and x < img.get_width() and y >= 0 and y < img.get_height() and c.a > 0.01:
		img.set_pixel(x, y, c)


func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy: int in range(y, y + h):
		for xx: int in range(x, x + w):
			_px(img, xx, yy, c)


func _box(img: Image, x: int, y: int, w: int, h: int, fill: Color, hi: Color, lo: Color) -> void:
	if w <= 0 or h <= 0:
		return
	_rect(img, x, y, w, h, OUTLINE)
	if w > 2 and h > 2:
		_rect(img, x + 1, y + 1, w - 2, h - 2, fill)
		_rect(img, x + 1, y + 1, w - 2, 1, hi)
		_rect(img, x + 1, y + 1, 1, h - 2, hi)
		_rect(img, x + 1, y + h - 2, w - 2, 1, lo)
		_rect(img, x + w - 2, y + 1, 1, h - 2, lo)


func _oval(img: Image, cx: int, cy: int, rx: int, ry: int, mid: Color, hi: Color, lo: Color, outlined: bool = true) -> void:
	var rxf := maxf(1.0, float(rx))
	var ryf := maxf(1.0, float(ry))
	for yy: int in range(cy - ry - 1, cy + ry + 2):
		for xx: int in range(cx - rx - 1, cx + rx + 2):
			var nx := (float(xx) - float(cx)) / rxf
			var ny := (float(yy) - float(cy)) / ryf
			var d := nx * nx + ny * ny
			if d <= 1.0:
				var c := mid
				if nx + ny < -0.35:
					c = hi
				elif nx * 0.5 + ny > 0.40:
					c = lo
				_px(img, xx, yy, c)
			elif outlined and d <= 1.0 + 1.9 / minf(rxf, ryf):
				if xx >= 0 and xx < img.get_width() and yy >= 0 and yy < img.get_height() and img.get_pixel(xx, yy).a < 0.5:
					_px(img, xx, yy, OUTLINE)


func _line(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color, thick: int = 1) -> void:
	var steps := maxi(1, maxi(absi(x1 - x0), absi(y1 - y0)))
	for i: int in range(steps + 1):
		var t := float(i) / float(steps)
		var px_x := int(round(lerpf(float(x0), float(x1), t)))
		var px_y := int(round(lerpf(float(y0), float(y1), t)))
		for dy: int in range(-thick / 2, thick - thick / 2):
			for dx: int in range(-thick / 2, thick - thick / 2):
				_px(img, px_x + dx, px_y + dy, c)


func _outline_all(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var snap := img.duplicate() as Image
	for y: int in h:
		for x: int in w:
			if snap.get_pixel(x, y).a > 0.05:
				continue
			for off: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				var nx := x + off.x
				var ny := y + off.y
				if nx >= 0 and nx < w and ny >= 0 and ny < h and snap.get_pixel(nx, ny).a > 0.05:
					img.set_pixel(x, y, OUTLINE)
					break


# --- 1. 室外露台桌椅、公文包与保洁机器人基站 ----------------------------------

func _build_exterior_furniture_and_cart() -> void:
	# terrace_table.png (74×38)
	var tbl := Image.create_empty(74, 38, false, Image.FORMAT_RGBA8)
	# 铸铁猫爪底座与黄铜中柱
	_oval(tbl, 37, 35, 16, 2, DARK_METAL, STEEL_LO, OUTLINE, false)
	_rect(tbl, 34, 13, 6, 22, DARK_METAL)
	_rect(tbl, 35, 13, 2, 22, STEEL_LO)
	_rect(tbl, 33, 22, 8, 3, BRASS)
	_rect(tbl, 31, 33, 12, 3, BRASS)
	# 椭圆形胡桃木+黄铜包边桌面 (y=2..13)
	_oval(tbl, 37, 8, 33, 5, BRASS_LO, BRASS, OUTLINE, false)
	_oval(tbl, 37, 6, 33, 4, WOOD, WOOD_HI, WOOD_LO, false)
	_rect(tbl, 14, 10, 46, 1, CYAN)
	_outline_all(tbl)
	tbl.save_png(ProjectSettings.globalize_path("res://assets/tavern/terrace_table.png"))

	# terrace_chair.png (34×50)
	var chr := Image.create_empty(34, 50, false, Image.FORMAT_RGBA8)
	# 四腿与黄铜踏圈 (y=26..49)
	_line(chr, 9, 26, 6, 48, DARK_METAL, 2)
	_line(chr, 24, 26, 27, 48, DARK_METAL, 2)
	_line(chr, 13, 27, 12, 47, WOOD_LO, 2)
	_line(chr, 20, 27, 21, 47, WOOD_LO, 2)
	_rect(chr, 8, 38, 18, 2, BRASS)
	# 猫耳造型椅背 (y=3..24)
	_box(chr, 8, 7, 18, 15, WOOD, WOOD_HI, WOOD_LO)
	for side: int in [10, 21]:
		_rect(chr, side, 4, 4, 4, WOOD_HI)
		_px(chr, side + 1, 5, PINK)
	_rect(chr, 12, 11, 10, 7, DARK_METAL)
	_rect(chr, 13, 12, 8, 1, CYAN)
	# 软垫座面 (y=22..27)
	_oval(chr, 17, 24, 12, 3, Color("7a2846"), Color("a33b60"), Color("4d172b"), false)
	_outline_all(chr)
	chr.save_png(ProjectSettings.globalize_path("res://assets/tavern/terrace_chair.png"))

	# briefcase.png (20×16)
	var bag := Image.create_empty(20, 16, false, Image.FORMAT_RGBA8)
	_rect(bag, 7, 1, 6, 3, OUTLINE)
	_rect(bag, 8, 2, 4, 1, BRASS)
	_box(bag, 2, 3, 16, 12, Color("6b3f28"), Color("8f5739"), Color("452718"))
	_rect(bag, 5, 3, 2, 12, Color("4f2d1c"))
	_rect(bag, 13, 3, 2, 12, Color("4f2d1c"))
	_rect(bag, 9, 8, 2, 3, GOLD)
	bag.save_png(ProjectSettings.globalize_path("res://assets/tavern/street_props/briefcase.png"))

	# cleaning.png (60×66) 赛博猫耳洗杯与扫地机保洁基站
	var cln := Image.create_empty(60, 66, false, Image.FORMAT_RGBA8)
	# 顶部猫耳遮罩
	for ex: int in [12, 42]:
		for r: int in range(8):
			_rect(cln, ex + r / 2, 9 - r, 7 - r, 1, DARK_METAL)
			if r < 5:
				_px(cln, ex + 2, 8 - r, CYAN)
	# 主柜体
	_box(cln, 6, 10, 48, 55, DARK_METAL, Color("384066"), Color("171a2b"))
	_rect(cln, 10, 14, 40, 2, CYAN)
	# 上层净水消毒视窗 + 洗净倒扣杯架 (y=18..38)
	_box(cln, 10, 18, 22, 19, Color("13263a"), CYAN_LO, OUTLINE)
	_rect(cln, 12, 26, 18, 9, Color("209ec4"))
	_rect(cln, 12, 25, 18, 1, CYAN)
	_px(cln, 15, 29, WHITE)
	_px(cln, 23, 31, WHITE)
	_box(cln, 34, 18, 16, 19, WOOD_LO, WOOD, OUTLINE)
	for gx: int in [37, 43]:
		_rect(cln, gx, 22, 4, 5, STEEL_HI)
		_rect(cln, gx, 30, 4, 5, STEEL)
	# 下层圆盘猫耳扫地机器人停泊舱 (y=41..64)
	_box(cln, 11, 42, 38, 21, Color("121524"), BRASS, OUTLINE)
	_oval(cln, 30, 56, 14, 5, Color("323a5c"), STEEL, DARK_METAL, true)
	_rect(cln, 24, 54, 12, 2, CYAN)
	_px(cln, 21, 51, PINK)
	_px(cln, 39, 51, PINK)
	_outline_all(cln)
	cln.save_png(ProjectSettings.globalize_path("res://assets/tavern/street_props/cleaning.png"))


# --- 2. 六种掉落与特调原料图集 (60×40, 3×2 格 20×20) --------------------------

func _build_ingredients_atlas() -> void:
	# MATERIAL_ORDER: pine_bark, goji, black_pepper, mint_leaf, coffee_bean, smoked_plum
	var img := Image.create_empty(60, 40, false, Image.FORMAT_RGBA8)

	# (0,0) pine_bark 松木皮
	var c0 := Image.create_empty(20, 20, false, Image.FORMAT_RGBA8)
	_oval(c0, 10, 11, 7, 5, Color("8f5b34"), Color("bd7d4a"), Color("5c371d"), false)
	_line(c0, 5, 9, 15, 7, Color("bd7d4a"), 2)
	_line(c0, 6, 12, 14, 10, Color("5c371d"), 1)
	_line(c0, 7, 14, 15, 13, Color("dba06b"), 1)
	_outline_all(c0)
	img.blit_rect(c0, Rect2i(0, 0, 20, 20), Vector2i(0, 0))

	# (1,0) goji 枸杞
	var c1 := Image.create_empty(20, 20, false, Image.FORMAT_RGBA8)
	_line(c1, 9, 4, 12, 7, Color("53a653"), 2)
	_oval(c1, 7, 12, 4, 5, Color("d93829"), Color("ff735c"), Color("8f1d18"), false)
	_oval(c1, 13, 11, 4, 5, Color("e64230"), Color("ff8873"), Color("99201b"), false)
	_px(c1, 6, 10, WHITE)
	_px(c1, 12, 9, WHITE)
	_outline_all(c1)
	img.blit_rect(c1, Rect2i(0, 0, 20, 20), Vector2i(20, 0))

	# (2,0) black_pepper 黑胡椒粒簇
	var c2 := Image.create_empty(20, 20, false, Image.FORMAT_RGBA8)
	for pt: Vector2i in [Vector2i(7, 12), Vector2i(13, 12), Vector2i(10, 8), Vector2i(10, 14)]:
		_oval(c2, pt.x, pt.y, 3, 3, Color("4a423d"), Color("786d65"), Color("292320"), false)
		_px(c2, pt.x - 1, pt.y - 1, Color("b5a89e"))
	_outline_all(c2)
	img.blit_rect(c2, Rect2i(0, 0, 20, 20), Vector2i(40, 0))

	# (0,1) mint_leaf 薄荷叶
	var c3 := Image.create_empty(20, 20, false, Image.FORMAT_RGBA8)
	_oval(c3, 8, 12, 5, 4, Color("3ca365"), Color("7ae398"), Color("226341"), false)
	_oval(c3, 13, 9, 5, 4, Color("4ec278"), Color("98f5b1"), Color("28734b"), false)
	_line(c3, 5, 14, 15, 7, Color("b8ffd0"), 1)
	_outline_all(c3)
	img.blit_rect(c3, Rect2i(0, 0, 20, 20), Vector2i(0, 20))

	# (1,1) coffee_bean 咖啡豆
	var c4 := Image.create_empty(20, 20, false, Image.FORMAT_RGBA8)
	_oval(c4, 8, 11, 5, 6, Color("6e4226"), Color("9c623c"), Color("422513"), false)
	_line(c4, 8, 6, 7, 15, OUTLINE, 1)
	_oval(c4, 13, 10, 4, 5, Color("7d4c2d"), Color("ab6e46"), Color("4a2a16"), false)
	_line(c4, 13, 6, 13, 14, OUTLINE, 1)
	_outline_all(c4)
	img.blit_rect(c4, Rect2i(0, 0, 20, 20), Vector2i(20, 20))

	# (2,1) smoked_plum 烟熏梅
	var c5 := Image.create_empty(20, 20, false, Image.FORMAT_RGBA8)
	_oval(c5, 10, 12, 6, 5, Color("6e3575"), Color("a459ad"), Color("411b47"), false)
	_px(c5, 8, 9, Color("e5b8eb"))
	_px(c5, 9, 9, WHITE)
	_line(c5, 10, 5, 12, 3, GOLD, 1)
	_outline_all(c5)
	img.blit_rect(c5, Rect2i(0, 0, 20, 20), Vector2i(40, 20))

	img.save_png(ProjectSettings.globalize_path("res://assets/tavern/street_props/ingredients.png"))


# --- 3. 十种街边赛博拟猫装饰与三张灯效遮罩 ------------------------------------

func _build_exterior_decors_and_lamps() -> void:
	var base_dir := "res://assets/tavern/street_props/"

	# 1) camp_flags.png (68×78) 霓虹猫耳旗
	var flags := Image.create_empty(68, 78, false, Image.FORMAT_RGBA8)
	_rect(flags, 5, 12, 3, 65, DARK_METAL)
	_rect(flags, 60, 12, 3, 65, DARK_METAL)
	_rect(flags, 3, 74, 7, 3, BRASS)
	_rect(flags, 58, 74, 7, 3, BRASS)
	_rect(flags, 5, 9, 3, 3, GOLD)
	_rect(flags, 60, 9, 3, 3, GOLD)
	for x: int in range(7, 61):
		var sag := int(round(sin(float(x - 7) / 53.0 * PI) * 8.0))
		_px(flags, x, 15 + sag, BRASS)
	for i: int in range(5):
		var fx := 12 + i * 10
		var fy := 16 + int(round(sin(float(fx - 7) / 53.0 * PI) * 8.0))
		var col := CYAN if i % 2 == 0 else PINK
		for r: int in range(9):
			_rect(flags, fx + r / 2, fy + r, maxi(1, 8 - r), 1, col)
		_px(flags, fx + 1, fy - 1, col)
		_px(flags, fx + 6, fy - 1, col)
	_outline_all(flags)
	flags.save_png(ProjectSettings.globalize_path(base_dir + "camp_flags.png"))

	# 2) barrel.png (40×48) 赛博精酿桶
	var barrel := Image.create_empty(40, 48, false, Image.FORMAT_RGBA8)
	_rect(barrel, 8, 42, 24, 5, DARK_METAL)
	_oval(barrel, 20, 24, 14, 18, WOOD, WOOD_HI, WOOD_LO, false)
	for hy: int in [12, 24, 35]:
		_rect(barrel, 7, hy, 26, 3, BRASS)
		_rect(barrel, 8, hy, 24, 1, BRASS_HI)
	_oval(barrel, 20, 19, 5, 5, DARK_METAL, STEEL, OUTLINE, true)
	_rect(barrel, 19, 18, 3, 3, CYAN)
	_rect(barrel, 19, 30, 3, 5, GOLD)
	_outline_all(barrel)
	barrel.save_png(ProjectSettings.globalize_path(base_dir + "barrel.png"))

	# 3) lantern.png + lantern_lights.png (28×86) 猫耳霓虹灯
	var ltn := Image.create_empty(28, 86, false, Image.FORMAT_RGBA8)
	var ltn_l := Image.create_empty(28, 86, false, Image.FORMAT_RGBA8)
	_rect(ltn, 5, 81, 10, 4, BRASS)
	_rect(ltn, 8, 16, 4, 66, DARK_METAL)
	_rect(ltn, 9, 16, 1, 66, STEEL_LO)
	_rect(ltn, 8, 14, 13, 3, BRASS)
	_box(ltn, 14, 21, 10, 16, Color("4a1c40"), PINK, PINK_LO)
	_rect(ltn, 16, 24, 6, 10, PINK)
	_rect(ltn, 17, 26, 4, 6, WHITE)
	_px(ltn, 15, 19, BRASS)
	_px(ltn, 22, 19, BRASS)
	_rect(ltn_l, 15, 22, 8, 14, Color(PINK.r, PINK.g, PINK.b, 0.95))
	_rect(ltn_l, 17, 25, 4, 8, WHITE)
	_outline_all(ltn)
	ltn.save_png(ProjectSettings.globalize_path(base_dir + "lantern.png"))
	ltn_l.save_png(ProjectSettings.globalize_path(base_dir + "lantern_lights.png"))

	# 4) fern.png (40×52) 荧光猫草盆
	var fern := Image.create_empty(40, 52, false, Image.FORMAT_RGBA8)
	_box(fern, 9, 33, 22, 18, DARK_METAL, STEEL_LO, OUTLINE)
	_rect(fern, 11, 37, 18, 2, CYAN)
	for blade: Array in [
		[20, 33, 8, 14], [20, 33, 14, 7], [20, 33, 20, 5], [20, 33, 26, 8], [20, 33, 32, 15]
	]:
		_line(fern, int(blade[0]), int(blade[1]), int(blade[2]), int(blade[3]), Color("35b87b"), 3)
		_oval(fern, int(blade[2]), int(blade[3]), 2, 2, CYAN, WHITE, CYAN, false)
	_outline_all(fern)
	fern.save_png(ProjectSettings.globalize_path(base_dir + "fern.png"))

	# 5) chalkboard.png (44×58) 全息特调牌
	var board := Image.create_empty(44, 58, false, Image.FORMAT_RGBA8)
	_line(board, 9, 12, 5, 56, WOOD, 3)
	_line(board, 34, 12, 38, 56, WOOD, 3)
	_box(board, 7, 10, 30, 38, Color("14192e"), BRASS_HI, BRASS_LO)
	_rect(board, 11, 15, 22, 2, PINK)
	# 全息发光酒杯小画
	_rect(board, 17, 21, 10, 2, CYAN)
	_rect(board, 19, 23, 6, 3, CYAN)
	_rect(board, 21, 26, 2, 5, WHITE)
	_rect(board, 18, 31, 8, 1, CYAN)
	_rect(board, 12, 36, 20, 2, GOLD)
	_rect(board, 12, 40, 15, 2, STEEL)
	_outline_all(board)
	board.save_png(ProjectSettings.globalize_path(base_dir + "chalkboard.png"))

	# 6) brazier.png + brazier_lights.png (48×62) 等离子猫炉
	var brz := Image.create_empty(48, 62, false, Image.FORMAT_RGBA8)
	var brz_l := Image.create_empty(48, 62, false, Image.FORMAT_RGBA8)
	_line(brz, 14, 38, 9, 60, DARK_METAL, 3)
	_line(brz, 34, 38, 39, 60, DARK_METAL, 3)
	_rect(brz, 22, 40, 4, 20, DARK_METAL)
	_oval(brz, 24, 34, 16, 8, DARK_METAL, STEEL_LO, OUTLINE, false)
	_rect(brz, 9, 29, 30, 3, BRASS)
	# 等离子火焰与猫耳炉沿
	_rect(brz, 10, 25, 4, 4, BRASS)
	_rect(brz, 34, 25, 4, 4, BRASS)
	_oval(brz, 24, 22, 9, 8, CYAN_LO, CYAN, DARK_METAL, false)
	_oval(brz, 24, 20, 5, 7, CYAN, WHITE, CYAN_LO, false)
	_oval(brz, 24, 22, 3, 4, WHITE, WHITE, CYAN, false)
	_oval(brz_l, 24, 20, 9, 9, Color(CYAN.r, CYAN.g, CYAN.b, 0.9), WHITE, Color(CYAN.r, CYAN.g, CYAN.b, 0.5), false)
	_outline_all(brz)
	brz.save_png(ProjectSettings.globalize_path(base_dir + "brazier.png"))
	brz_l.save_png(ProjectSettings.globalize_path(base_dir + "brazier_lights.png"))

	# 7) string_lights.png + festoon_bulbs.png (92×118) 猫爪霓虹廊
	var str_l := Image.create_empty(92, 118, false, Image.FORMAT_RGBA8)
	var bulbs := Image.create_empty(92, 118, false, Image.FORMAT_RGBA8)
	_rect(str_l, 6, 18, 4, 99, DARK_METAL)
	_rect(str_l, 82, 18, 4, 99, DARK_METAL)
	_rect(str_l, 3, 113, 10, 4, BRASS)
	_rect(str_l, 79, 113, 10, 4, BRASS)
	_oval(str_l, 8, 15, 4, 4, BRASS, GOLD, BRASS_LO, false)
	_oval(str_l, 84, 15, 4, 4, BRASS, GOLD, BRASS_LO, false)
	for x: int in range(9, 84):
		var u := float(x - 9) / 74.0
		var y := 24 + int(round(sin(u * PI) * 21.0))
		_px(str_l, x, y, DARK_METAL)
		_px(str_l, x, y + 1, BRASS_LO)
	var bulb_pts: Array[Vector2] = [Vector2(0.18, 0.30), Vector2(0.31, 0.36), Vector2(0.44, 0.40), Vector2(0.57, 0.40), Vector2(0.70, 0.36), Vector2(0.82, 0.30)]
	for idx: int in bulb_pts.size():
		var bx := int(round(bulb_pts[idx].x * 92.0))
		var by := int(round(bulb_pts[idx].y * 118.0))
		var bc := CYAN if idx % 2 == 0 else PINK
		_rect(str_l, bx - 1, by - 5, 2, 4, BRASS)
		_oval(str_l, bx, by, 4, 4, bc, WHITE, bc.darkened(0.25), false)
		_oval(bulbs, bx, by, 5, 5, Color(bc.r, bc.g, bc.b, 0.95), WHITE, Color(bc.r, bc.g, bc.b, 0.6), false)
	_outline_all(str_l)
	str_l.save_png(ProjectSettings.globalize_path(base_dir + "string_lights.png"))
	bulbs.save_png(ProjectSettings.globalize_path(base_dir + "festoon_bulbs.png"))

	# 8) gramophone.png (48×70) 赛博猫音响
	var gram := Image.create_empty(48, 70, false, Image.FORMAT_RGBA8)
	_box(gram, 10, 38, 28, 31, WOOD, WOOD_HI, WOOD_LO)
	_box(gram, 14, 44, 20, 14, DARK_METAL, BRASS, OUTLINE)
	for eq: int in range(5):
		var eh := 4 + (eq * 3) % 7
		_rect(gram, 16 + eq * 4, 56 - eh, 2, eh, CYAN if eq % 2 == 0 else PINK)
	_rect(gram, 13, 34, 22, 4, DARK_METAL)
	_rect(gram, 15, 33, 18, 1, PINK)
	# 大号黄铜猫耳留声喇叭
	_line(gram, 28, 33, 33, 18, BRASS, 3)
	_oval(gram, 22, 16, 11, 10, BRASS, GOLD, BRASS_LO, false)
	_oval(gram, 20, 16, 7, 7, WOOD_LO, DARK_METAL, OUTLINE, false)
	_oval(gram, 20, 16, 3, 3, CYAN, WHITE, CYAN_LO, false)
	_rect(gram, 15, 5, 4, 4, GOLD)
	_rect(gram, 26, 5, 4, 4, GOLD)
	_outline_all(gram)
	gram.save_png(ProjectSettings.globalize_path(base_dir + "gramophone.png"))

	# 9) steam_boiler.png (60×104) 猫头蒸馏塔
	var boil := Image.create_empty(60, 104, false, Image.FORMAT_RGBA8)
	_box(boil, 10, 74, 40, 29, DARK_METAL, STEEL_LO, OUTLINE)
	_rect(boil, 14, 78, 32, 3, BRASS)
	# 透明青光蒸馏玻璃中舱 (y=36..74)
	_box(boil, 14, 36, 32, 38, Color("14384d"), BRASS_HI, BRASS_LO)
	_rect(boil, 17, 46, 26, 25, Color("20b8d9"))
	_rect(boil, 17, 44, 26, 2, CYAN)
	_rect(boil, 19, 39, 3, 30, WHITE)
	for b_pt: Vector2i in [Vector2i(26, 62), Vector2i(33, 55), Vector2i(28, 49)]:
		_rect(boil, b_pt.x, b_pt.y, 3, 3, WHITE)
	# 黄铜猫耳顶盖与外侧导汽铜管
	_oval(boil, 30, 28, 16, 10, BRASS, GOLD, BRASS_LO, false)
	for ex: int in [17, 38]:
		for r: int in range(8):
			_rect(boil, ex + r / 2, 20 - r, 7 - r, 1, BRASS_HI if r < 4 else BRASS)
	_oval(boil, 30, 86, 6, 6, WHITE, WHITE, STEEL, true)
	_line(boil, 30, 86, 33, 83, PINK, 1)
	_rect(boil, 46, 28, 5, 44, BRASS)
	_outline_all(boil)
	boil.save_png(ProjectSettings.globalize_path(base_dir + "steam_boiler.png"))

	# 10) gear_clock.png (56×140) 招财猫钟塔
	var clk := Image.create_empty(56, 140, false, Image.FORMAT_RGBA8)
	_box(clk, 6, 112, 44, 27, DARK_METAL, BRASS, OUTLINE)
	_box(clk, 11, 46, 34, 67, WOOD, WOOD_HI, WOOD_LO)
	# 钟摆霓虹视窗 (y=56..104)
	_box(clk, 17, 56, 22, 48, Color("13172b"), BRASS, OUTLINE)
	_rect(clk, 27, 58, 2, 32, GOLD)
	_oval(clk, 28, 92, 5, 5, GOLD, BRASS_HI, BRASS_LO, false)
	_oval(clk, 22, 74, 4, 4, CYAN_LO, CYAN, OUTLINE, false)
	_oval(clk, 34, 80, 4, 4, PINK_LO, PINK, OUTLINE, false)
	# 顶部猫头大表盘 (y=10..48)
	for ex: int in [12, 36]:
		for r: int in range(10):
			_rect(clk, ex + r / 2, 17 - r, 9 - r, 1, BRASS)
			if r < 6:
				_px(clk, ex + 3, 16 - r, CYAN)
	_oval(clk, 28, 30, 19, 17, BRASS, GOLD, BRASS_LO, false)
	_oval(clk, 28, 30, 14, 13, WHITE, WHITE, Color("e6dec8"), true)
	_line(clk, 28, 30, 28, 20, OUTLINE, 2)
	_line(clk, 28, 30, 35, 30, PINK, 2)
	_px(clk, 28, 30, GOLD)
	_outline_all(clk)
	clk.save_png(ProjectSettings.globalize_path(base_dir + "gear_clock.png"))


# --- 4. 调酒工坊 5 款精绘基酒瓶 (36×70, 锚点 18,60) --------------------------

func _build_workbench_bottles() -> void:
	var dir := "res://assets/cat_bar/ingredients/"
	var specs: Array[Dictionary] = [
		{"file": "moon_gin_bottle_generated.png", "body": Color("1f7ea6"), "hi": Color("6ef2ff"), "lo": Color("114563"), "cap": STEEL_HI, "label": Color("e8f8ff"), "motif": CYAN, "shape": "tall"},
		{"file": "dusk_liqueur_bottle_generated.png", "body": Color("7a3b9e"), "hi": Color("d896ff"), "lo": Color("471c63"), "cap": GOLD, "label": Color("fff0fa"), "motif": PINK, "shape": "round"},
		{"file": "sunset_whiskey_bottle_generated.png", "body": Color("c46523"), "hi": Color("ffb35c"), "lo": Color("783510"), "cap": WOOD, "label": Color("fff4db"), "motif": BRASS_LO, "shape": "square"},
		{"file": "dawn_vodka_bottle_generated.png", "body": Color("5da8db"), "hi": Color("d9f4ff"), "lo": Color("31648f"), "cap": CYAN, "label": Color("182642"), "motif": CYAN, "shape": "slim"},
		{"file": "daybreak_white_rum_bottle_generated.png", "body": Color("d9a84e"), "hi": Color("fff0a6"), "lo": Color("8f6520"), "cap": BRASS, "label": Color("fff7e6"), "motif": Color("e06a3b"), "shape": "classic"},
	]
	for s: Dictionary in specs:
		var b := Image.create_empty(36, 70, false, Image.FORMAT_RGBA8)
		var body_c: Color = s["body"]
		var hi_c: Color = s["hi"]
		var lo_c: Color = s["lo"]
		var shape := str(s["shape"])
		# 瓶盖与瓶颈 (y=5..23)
		_rect(b, 15, 5, 6, 5, s["cap"] as Color)
		_rect(b, 14, 10, 8, 3, GOLD)
		_rect(b, 15, 13, 6, 10, body_c.lightened(0.18))
		_rect(b, 16, 13, 2, 10, hi_c)
		# 瓶身 (y=23..63)
		if shape == "round":
			_oval(b, 18, 44, 12, 19, body_c, hi_c, lo_c, false)
			_rect(b, 10, 58, 16, 5, lo_c)
		elif shape == "square":
			_box(b, 8, 24, 20, 39, body_c, hi_c, lo_c)
		elif shape == "slim":
			_oval(b, 18, 26, 8, 5, body_c, hi_c, lo_c, false)
			_rect(b, 10, 26, 16, 37, body_c)
			_rect(b, 11, 26, 3, 36, hi_c)
			_rect(b, 23, 26, 3, 36, lo_c)
		else:
			_oval(b, 18, 27, 10, 6, body_c, hi_c, lo_c, false)
			_rect(b, 8, 27, 20, 36, body_c)
			_rect(b, 10, 27, 3, 35, hi_c)
			_rect(b, 24, 27, 3, 35, lo_c)
		# 玻璃厚底高光与酒标 (y=35..51)
		_rect(b, 10, 60, 16, 3, hi_c.lerp(WHITE, 0.4))
		_box(b, 10, 35, 16, 16, s["label"] as Color, WHITE, STEEL_LO)
		_oval(b, 18, 43, 4, 4, s["motif"] as Color, WHITE, s["motif"] as Color, false)
		_rect(b, 10, 29, 2, 26, WHITE)
		_outline_all(b)
		b.save_png(ProjectSettings.globalize_path(dir + str(s["file"])))


# --- 5. 冰桶、猫薄荷罐、发酵秘料罐与特级鱼油瓶 -------------------------------

func _build_workbench_jars_and_ice() -> void:
	var dir := "res://assets/cat_bar/ingredients/"

	# clear_ice_generated.png (44×48) 晶莹老冰黄铜冰桶
	var ice := Image.create_empty(44, 48, false, Image.FORMAT_RGBA8)
	# 顶部堆叠晶莹冰块 (y=6..20)
	for cube: Vector2i in [Vector2i(11, 10), Vector2i(20, 7), Vector2i(28, 11)]:
		_box(ice, cube.x, cube.y, 9, 9, Color("9be8ff"), WHITE, Color("4aa3cc"))
	# 冰桶桶身 (y=17..44)
	_box(ice, 8, 17, 28, 27, DARK_METAL, STEEL, Color("141829"))
	_rect(ice, 7, 17, 30, 4, BRASS)
	_rect(ice, 8, 18, 28, 1, BRASS_HI)
	_rect(ice, 9, 39, 26, 3, BRASS)
	# 两侧黄铜提环
	_oval(ice, 7, 27, 3, 4, BRASS, GOLD, BRASS_LO, false)
	_oval(ice, 37, 27, 3, 4, BRASS, GOLD, BRASS_LO, false)
	_outline_all(ice)
	ice.save_png(ProjectSettings.globalize_path(dir + "clear_ice_generated.png"))

	# catnip_generated.png (44×48) 猫薄荷玻璃罐
	var nip := Image.create_empty(44, 48, false, Image.FORMAT_RGBA8)
	_box(nip, 13, 6, 18, 6, WOOD, WOOD_HI, WOOD_LO)
	_box(nip, 9, 12, 26, 32, Color("bfeef7"), WHITE, Color("6ca6bd"))
	_oval(nip, 22, 30, 10, 11, Color("3cb86e"), Color("82f2a6"), Color("1e6e42"), false)
	_box(nip, 14, 24, 16, 11, WHITE, WHITE, STEEL_LO)
	_oval(nip, 22, 29, 3, 3, Color("3cb86e"), Color("82f2a6"), Color("1e6e42"), false)
	_rect(nip, 11, 15, 2, 25, WHITE)
	_outline_all(nip)
	nip.save_png(ProjectSettings.globalize_path(dir + "catnip_generated.png"))

	# animal_droppings_generated.png (44×48) 封蜡琥珀香料罐
	var drp := Image.create_empty(44, 48, false, Image.FORMAT_RGBA8)
	_box(drp, 13, 6, 18, 7, Color("9e243b"), Color("db4662"), Color("5e1121"))
	_box(drp, 10, 13, 24, 31, Color("5c3c28"), Color("8f6243"), Color("362014"))
	for pt: Vector2i in [Vector2i(16, 33), Vector2i(22, 35), Vector2i(27, 32), Vector2i(19, 28), Vector2i(25, 27)]:
		_oval(drp, pt.x, pt.y, 4, 3, Color("3b2416"), Color("754c32"), OUTLINE, false)
	_box(drp, 15, 19, 14, 9, GOLD, BRASS_HI, BRASS_LO)
	_outline_all(drp)
	drp.save_png(ProjectSettings.globalize_path(dir + "animal_droppings_generated.png"))

	# premium_fish_oil_generated.png (40×54) 特级金琥珀鱼油滴管瓶
	var oil := Image.create_empty(40, 54, false, Image.FORMAT_RGBA8)
	_oval(oil, 20, 8, 4, 5, Color("9e2b3e"), Color("d44a61"), Color("591521"), false)
	_rect(oil, 15, 12, 10, 4, BRASS)
	_oval(oil, 20, 34, 12, 16, Color("e69d22"), GOLD, Color("995c0d"), false)
	_oval(oil, 16, 29, 3, 6, WHITE, WHITE, GOLD, false)
	_box(oil, 13, 31, 14, 10, Color("1a233b"), CYAN, OUTLINE)
	_oval(oil, 20, 36, 4, 2, CYAN, WHITE, CYAN_LO, false)
	_outline_all(oil)
	oil.save_png(ProjectSettings.globalize_path(dir + "premium_fish_oil_generated.png"))


# --- 6. 摇酒壶三件套、量酒器、长柄吧勺、水晶浅碟杯与双帧猫爪光标 --------------

func _build_workbench_tools_glass_and_cursor() -> void:
	# shaker_open_generated.png (64×96) 开放式拉丝不锈钢雪克主壶
	var open_s := Image.create_empty(64, 96, false, Image.FORMAT_RGBA8)
	for y: int in range(22, 94):
		var t := float(y - 22) / 71.0
		var half := int(round(lerpf(21.0, 15.0, t)))
		for dx: int in range(-half, half + 1):
			var c := STEEL
			if dx < -half + 6 and dx > -half + 2:
				c = STEEL_HI
			elif dx > half - 6:
				c = STEEL_LO
			_px(open_s, 32 + dx, y, c)
	_rect(open_s, 10, 20, 44, 4, BRASS)
	_rect(open_s, 11, 21, 42, 1, BRASS_HI)
	_rect(open_s, 16, 91, 32, 4, BRASS)
	_rect(open_s, 14, 48, 36, 2, CYAN)
	_outline_all(open_s)
	open_s.save_png(ProjectSettings.globalize_path("res://assets/cat_bar/tools/shaker_open_generated.png"))

	# shaker_generated.png (64×96) 扣盖完整雪克壶
	var full_s := open_s.duplicate() as Image
	_oval(full_s, 32, 18, 19, 8, STEEL, STEEL_HI, STEEL_LO, false)
	_box(full_s, 27, 5, 10, 9, BRASS, BRASS_HI, BRASS_LO)
	_outline_all(full_s)
	full_s.save_png(ProjectSettings.globalize_path("res://assets/cat_bar/tools/shaker_generated.png"))

	# shaker_lid_generated.png (72×48, 锚点 36,41)
	var lid := Image.create_empty(72, 48, false, Image.FORMAT_RGBA8)
	_oval(lid, 36, 33, 21, 10, STEEL, STEEL_HI, STEEL_LO, false)
	_rect(lid, 14, 38, 44, 4, BRASS)
	_rect(lid, 15, 39, 42, 1, BRASS_HI)
	_box(lid, 30, 12, 12, 12, BRASS, BRASS_HI, BRASS_LO)
	_rect(lid, 32, 14, 3, 8, WHITE)
	_outline_all(lid)
	lid.save_png(ProjectSettings.globalize_path("res://assets/cat_bar/tools/shaker_lid_generated.png"))

	# jigger_generated.png (40×60) 双头沙漏黄铜不锈钢量酒器
	var jig := Image.create_empty(40, 60, false, Image.FORMAT_RGBA8)
	for y: int in range(6, 58):
		var dist := absf(float(y) - 34.0)
		var half := maxi(4, int(round(4.0 + dist * (11.0 / 28.0))))
		for dx: int in range(-half, half + 1):
			var c := STEEL_HI if (dx >= -half + 2 and dx <= -half + 4) else (STEEL_LO if dx > half - 4 else STEEL)
			_px(jig, 20 + dx, y, c)
	_rect(jig, 8, 5, 24, 3, BRASS)
	_rect(jig, 15, 32, 10, 4, GOLD)
	_rect(jig, 10, 56, 20, 3, BRASS)
	_outline_all(jig)
	jig.save_png(ProjectSettings.globalize_path("res://assets/cat_bar/tools/jigger_generated.png"))

	# bar_spoon_generated.png (72×64) 螺旋长柄黄铜吧勺
	var spn := Image.create_empty(72, 64, false, Image.FORMAT_RGBA8)
	_line(spn, 18, 47, 57, 10, BRASS, 2)
	for k: int in range(8):
		var sx := int(round(lerpf(22.0, 52.0, float(k) / 7.0)))
		var sy := int(round(lerpf(43.0, 14.0, float(k) / 7.0)))
		_px(spn, sx, sy, BRASS_HI if k % 2 == 0 else STEEL_HI)
	_oval(spn, 14, 51, 6, 4, STEEL, WHITE, STEEL_LO, false)
	_oval(spn, 59, 8, 3, 3, GOLD, WHITE, BRASS_LO, false)
	_outline_all(spn)
	spn.save_png(ProjectSettings.globalize_path("res://assets/cat_bar/tools/bar_spoon_generated.png"))

	# coupe_glass_generated.png (60×64, 锚点 30,64) 1px 精细水晶浅碟香槟杯（彻底告别 4× 粗大方块）
	var gls := Image.create_empty(60, 64, false, Image.FORMAT_RGBA8)
	# 浅碟杯肚 (y=12..31)
	for y: int in range(12, 32):
		var u := float(y - 12) / 19.0
		var half := int(round(21.0 * sqrt(maxf(0.04, 1.0 - u * u * 0.92))))
		for dx: int in range(-half, half + 1):
			var edge_d := absi(dx)
			var c := Color(0.82, 0.95, 1.0, 0.42)
			if y == 12:
				c = WHITE
			elif dx <= -half + 3 and dx >= -half + 1:
				c = WHITE
			elif edge_d >= half - 1:
				c = Color("9ad9f5")
			_px(gls, 30 + dx, y, c)
	# 纤细水晶杯柱与底座 (y=32..62)
	_rect(gls, 29, 32, 3, 27, Color("bfeaff"))
	_rect(gls, 29, 32, 1, 27, WHITE)
	_oval(gls, 30, 60, 13, 2, Color("bfeaff"), WHITE, Color("7cb8db"), false)
	_outline_all(gls)
	gls.save_png(ProjectSettings.globalize_path("res://assets/cat_bar/glassware/coupe_glass_generated.png"))

	# cat_paws_cursor_generated.png (164×82 = 两帧 82×82, 热点 41,18)
	var cur := Image.create_empty(164, 82, false, Image.FORMAT_RGBA8)
	for frame: int in [0, 1]:
		var paw := Image.create_empty(82, 82, false, Image.FORMAT_RGBA8)
		var fur := Color("fff2db")
		var fur_lo := Color("d9be9c")
		var pad := Color("ff94b2")
		var patch := Color("e67e35")
		# 前臂与猫掌主垫
		_oval(paw, 41, 56, 13, 18, fur, WHITE, fur_lo, false)
		_oval(paw, 48, 60, 6, 8, patch, patch, fur_lo, false)
		_oval(paw, 41, 36 if frame == 0 else 38, 15, 13 if frame == 0 else 11, fur, WHITE, fur_lo, false)
		if frame == 0:
			# 帧 0：舒展张开四趾肉垫（指尖瞄准热点 41,18）
			for toe: Vector2i in [Vector2i(28, 25), Vector2i(36, 19), Vector2i(46, 19), Vector2i(54, 25)]:
				_oval(paw, toe.x, toe.y, 4, 5, fur, WHITE, fur_lo, false)
				_oval(paw, toe.x, toe.y + 1, 2, 3, pad, pad.lightened(0.2), pad, false)
			_oval(paw, 41, 35, 7, 5, pad, pad.lightened(0.2), pad.darkened(0.1), false)
		else:
			# 帧 1：抓握收拢猫爪
			for toe: Vector2i in [Vector2i(30, 29), Vector2i(37, 25), Vector2i(45, 25), Vector2i(52, 29)]:
				_oval(paw, toe.x, toe.y, 4, 4, fur, WHITE, fur_lo, false)
			_oval(paw, 41, 38, 6, 4, pad, pad, pad.darkened(0.15), false)
		# 赛博青腕带
		_rect(paw, 29, 64, 24, 4, DARK_METAL)
		_rect(paw, 31, 65, 20, 2, CYAN)
		_outline_all(paw)
		cur.blit_rect(paw, Rect2i(0, 0, 82, 82), Vector2i(frame * 82, 0))
	cur.save_png(ProjectSettings.globalize_path("res://assets/cat_bar/ui/cat_paws_cursor_generated.png"))

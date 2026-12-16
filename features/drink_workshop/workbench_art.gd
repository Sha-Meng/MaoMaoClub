extends RefCounted
class_name WorkbenchArt

## 1080×660 实体调酒工作台的像素风背景家具、器物精灵、观液刻度窗、冰镇温度计、四步工序轨与新手引导弧。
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

const OUTLINE := Color("120e24")
const WOOD_DARK := Color("361a1b")
const WOOD_MID := Color("5e2e24")
const WOOD_LIGHT := Color("944e34")
const BRASS := Color("d69e56")
const BRASS_LIGHT := Color("ffe39f")
const BRASS_DARK := Color("7d532b")
const CREAM := Color("fff3db")
const PAPER_MID := Color("ead4ad")
const INK := Color("161a30")
const MINT := Color("8be6b8")
const GOLD := Color("ffd46b")
const FROST := Color("dff7ff")
const CORAL := Color("ff7c70")
const CYAN := Color("5be8ff")

static var _sprite_cache: Dictionary[StringName, ImageTexture] = {}

const PIXEL_PALETTE: Dictionary = {
	".": Color(0, 0, 0, 0),
	"k": Color("120e24"),
	"w": Color("fff9eb"),
	"c": Color("f5e5c6"),
	"p": Color("dfc69c"),
	"g": Color("ffd86e"),
	"b": Color("d49a52"),
	"d": Color("7c4f2b"),
	"u": Color("4a251d"),
	"m": Color("6e3929"),
	"y": Color("ffe74c"),
	"l": Color("d9a61c"),
	"o": Color("f38e2c"),
	"a": Color("b85919"),
	"s": Color("7fe39c"),
	"e": Color("2a8b63"),
	"f": Color("1c493d"),
	"r": Color("ee4b5e"),
	"v": Color("8e1e3d"),
	"i": Color("ccf4ff"),
	"q": Color("73c5e8"),
	"t": Color("273642"),
	"n": Color("17222b"),
}

const SPRITE_LEMON: Array[String] = [
	"........kkkk........",
	".......kbbbbk.......",
	".......kddddk.......",
	"......kkkkkkkk......",
	"......kbbbbbbk......",
	"......kiiwwiik......",
	".....kiw....iik.....",
	"....kiw......iik....",
	"...kiw........iik...",
	"..kiwwwwyyyyyyyiik..",
	"..kiwyyyyyyyyyyllk..",
	"..kiwyccccccccyllk..",
	"..kiwycwwyycccyllk..",
	"..kiwycwyllsycyllk..",
	"..kiwyccyllcccyllk..",
	"..kiwyccccccccyllk..",
	"..kiwyyyyyyyyyyllk..",
	"..kiwyyyyyyyyyyllk..",
	"...kiyyyyyyyyyllk...",
	"....kiiyyyyyyllk....",
	".....kkkkkkkkkk.....",
]

const SPRITE_SYRUP: Array[String] = [
	"...........kkk......",
	"..........kggk......",
	".........kggk.......",
	"........kbbk........",
	"......kkkkkkkk......",
	"......kbbbbbbk......",
	"......kiiwwiik......",
	".....kiw....iik.....",
	"....kiw......iik....",
	"...kiwwwwggggooik...",
	"..kiwooooooooooaak..",
	"..kiwouuuuuuuuoaak..",
	"..kiwougggggguoaak..",
	"..kiwougwwwwguoaak..",
	"..kiwougwggwguoaak..",
	"..kiwougggggguoaak..",
	"..kiwouuuuuuuuoaak..",
	"..kiwooooooooooaak..",
	"...kioooooooooaak...",
	"....kiiooooooaak....",
	".....kkkkkkkkkk.....",
]

const SPRITE_ORANGE: Array[String] = [
	".....kkkkkk.....",
	"...kkooooookk...",
	"..koowwwwwwwok..",
	".kowwooyyoowwok.",
	".kowooyyyyoowok.",
	"kowoyywwwwyyowok",
	"kowywwwoowwwywok",
	"kowywwoooowwywok",
	"kowywwwoowwwywok",
	"kowoyywwwwyyowok",
	".kowooyyyyoowok.",
	".kowwooyyoowwok.",
	"..koowwwwwwwok..",
	"...kkooooookk...",
	".....kkkkkk.....",
	"................",
]

const SPRITE_MINT: Array[String] = [
	"........kkkk....",
	".......kssssk...",
	"..kkkk.kswsssk..",
	".ksssskkswsssk..",
	"kswsssskswsssk..",
	"ksswssssksssek..",
	".kssswssksseek..",
	"..ksssswkssek...",
	"...kkkkwkseekkk.",
	"......kwkssssssk",
	".....kewkswssssk",
	"....keekssswsssk",
	"...keek.ksssssk.",
	"...kkk...kkkkk..",
	"................",
	"................",
]

const SPRITE_CHERRY: Array[String] = [
	"............kkk.",
	"...........kcck.",
	"..........kcck..",
	"....kkkk.kcck...",
	"...krrrrkkck....",
	"..krwwrrrrk.....",
	"..krwrrrrvk.....",
	"..krrrrrvvkkkk..",
	"...kkrvvkkrrrrk.",
	"....kcckkrwwrrrk",
	"...kcck.krwrrrvk",
	"..kcck..krrrrvvk",
	".kcck....kkrvvkk",
	".kkk.......kkkk.",
	"................",
	"................",
]


static func _sprite(key: StringName, rows: Array[String]) -> ImageTexture:
	if _sprite_cache.has(key):
		return _sprite_cache[key]
	var h := rows.size()
	var w := rows[0].length() if h > 0 else 16
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y: int in h:
		var line := rows[y]
		for x: int in mini(w, line.length()):
			var ch := line.substr(x, 1)
			img.set_pixel(x, y, PIXEL_PALETTE.get(ch, Color(0, 0, 0, 0)) as Color)
	var tex := ImageTexture.create_from_image(img)
	_sprite_cache[key] = tex
	return tex


static func px_rect(canvas: CanvasItem, x: float, y: float, w: float, h: float, color: Color) -> void:
	canvas.draw_rect(Rect2(roundf(x), roundf(y), roundf(w), roundf(h)), color)


## 绘制带 16-bit 阶梯切角与高光底唇的像素方框。
static func draw_pixel_plaque(canvas: CanvasItem, rect: Rect2, fill: Color, edge: Color, bevel_dark: Color = OUTLINE) -> void:
	var r := Rect2(rect.position.round(), rect.size.round())
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	px_rect(canvas, x + 2, y, w - 4, h, OUTLINE)
	px_rect(canvas, x, y + 2, w, h - 4, OUTLINE)
	px_rect(canvas, x + 2, y + 2, w - 4, h - 4, edge)
	px_rect(canvas, x + 2, y + h - 4, w - 4, 2, bevel_dark)
	px_rect(canvas, x + 4, y + 4, w - 8, h - 8, fill)
	px_rect(canvas, x + 4, y + 4, w - 8, 2, fill.lightened(0.12))


static func shadow(canvas: CanvasItem, at: Vector2, rx: float, ry: float, alpha: float = 0.42) -> void:
	var p := at.round()
	var w := roundf(rx * 2.0)
	var h := maxf(6.0, roundf(ry * 2.0))
	var col := Color(0.07, 0.04, 0.11, alpha)
	px_rect(canvas, p.x - w * 0.5 + 4.0, p.y - h * 0.5, w - 8.0, h, col)
	px_rect(canvas, p.x - w * 0.5, p.y - h * 0.5 + 2.0, w, maxf(2.0, h - 4.0), col)


static func star(canvas: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	var p := at.round()
	var r := maxf(2.0, roundf(radius))
	px_rect(canvas, p.x - 1.0, p.y - r, 2.0, r * 2.0, color)
	px_rect(canvas, p.x - r, p.y - 1.0, r * 2.0, 2.0, color)
	px_rect(canvas, p.x - 1.0, p.y - 1.0, 2.0, 2.0, CREAM)


static func _blit_region_1to1(
	canvas: CanvasItem,
	tex: Texture2D,
	src_rect: Rect2,
	dst_pos: Vector2,
	scale_u: Vector2,
	flip_x: bool = false
) -> void:
	var dst_size := src_rect.size * scale_u
	if flip_x:
		canvas.draw_set_transform(Vector2(dst_pos.x + dst_size.x, dst_pos.y), 0.0, Vector2(-1.0, 1.0))
		canvas.draw_texture_rect_region(tex, Rect2(Vector2.ZERO, dst_size), src_rect)
		canvas.draw_set_transform(Vector2.ZERO)
	else:
		canvas.draw_texture_rect_region(tex, Rect2(dst_pos, dst_size), src_rect)


static func _blit_column_660(
	canvas: CanvasItem,
	tex: Texture2D,
	sx: float,
	sw: float,
	dx: float,
	y_cut: float,
	scale_u: Vector2,
	flip_x: bool
) -> void:
	var h_main := 660.0 - y_cut
	_blit_region_1to1(canvas, tex, Rect2(sx, y_cut, sw, h_main), Vector2(dx * scale_u.x, 0.0), scale_u, flip_x)
	_blit_region_1to1(canvas, tex, Rect2(sx, 660.0 - y_cut, sw, y_cut), Vector2(dx * scale_u.x, h_main * scale_u.y), scale_u, flip_x)


static func draw_adaptive_backdrop(canvas: CanvasItem, size: Vector2, tex: Texture2D) -> void:
	if tex == null:
		return
	var tw := float(tex.get_width())
	var th := float(tex.get_height())
	if tw <= 0.0 or th <= 0.0:
		return
	# 宽幅高图（如本地 1254×1254 研发台背景）：等比截取 y=88..854 的 18:11 核心构图带（台面顶边落在 y≈356，三花猫对齐在 x≈687..913）
	if tw >= 960.0 and th >= 900.0:
		var crop_y := roundf(th * 88.0 / 1254.0)
		var crop_h := clampf(roundf(th * 766.0 / 1254.0), 1.0, th - crop_y)
		canvas.draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), Rect2(0.0, crop_y, tw, crop_h))
		return
	# 远端 HEAD 方形原图（660×660）：严格保持 1:1 原画方正像素比例（严禁横向拉伸猫脸、护目镜、猫爪与月牙，且不重复猫脸）。
	# 左右两侧木墙、藤蔓、挂灯、拱窗、圆月与右侧三花猫（x=840..970, y=212..368）全部 1:1 原比例落位；
	# 中部 350px 沿水平木窗梁、窗台与吧台木纹 1:1 自然延展，并以两根原生 16px 竖向木窗棂（x=420, 648）分格、抹除重复飞车与星点。
	if is_equal_approx(tw, 660.0) and is_equal_approx(th, 660.0):
		var scale_u := Vector2(size.x / 1080.0, size.y / 660.0)
		var y_cut := 40.0
		_blit_column_660(canvas, tex, 0.0, 366.0, 0.0, y_cut, scale_u, false)
		_blit_column_660(canvas, tex, 296.0, 70.0, 366.0, y_cut, scale_u, true)
		_blit_column_660(canvas, tex, 296.0, 70.0, 436.0, y_cut, scale_u, false)
		_blit_column_660(canvas, tex, 296.0, 70.0, 506.0, y_cut, scale_u, true)
		_blit_column_660(canvas, tex, 296.0, 70.0, 576.0, y_cut, scale_u, false)
		_blit_column_660(canvas, tex, 296.0, 70.0, 646.0, y_cut, scale_u, true)
		_blit_column_660(canvas, tex, 296.0, 364.0, 716.0, y_cut, scale_u, false)
		# 用无星点纯夜空带（src x=356..368）抹平延展窗格内的重复飞车与连线星点
		var dx := 366.0
		while dx < 716.0:
			var w := minf(12.0, 716.0 - dx)
			_blit_region_1to1(canvas, tex, Rect2(356.0, 126.0, w, 28.0), Vector2(dx * scale_u.x, (126.0 - y_cut) * scale_u.y), scale_u, false)
			_blit_region_1to1(canvas, tex, Rect2(356.0, 212.0, w, 24.0), Vector2(dx * scale_u.x, (212.0 - y_cut) * scale_u.y), scale_u, false)
			dx += 12.0
		# 中格引入左窗无灯影的远景霓虹楼群（src x=116..188），打破镜像对称感
		_blit_region_1to1(canvas, tex, Rect2(116.0, 182.0, 72.0, 166.0), Vector2(436.0 * scale_u.x, (182.0 - y_cut) * scale_u.y), scale_u, false)
		# 在窗框平梁与窗台之间落两根原生 1:1 竖向木窗棂（src x=188..204, y=58..356）自然遮挡楼群接缝
		for mx: float in [420.0, 648.0]:
			_blit_region_1to1(canvas, tex, Rect2(188.0, 58.0, 16.0, 298.0), Vector2(mx * scale_u.x, (58.0 - y_cut) * scale_u.y), scale_u, false)
		return
	# 其它未知尺寸兜底：等比居中裁剪铺满，不越界采样
	var target_aspect := size.x / maxf(1.0, size.y)
	var src_aspect := tw / th
	if src_aspect >= target_aspect:
		var cw := th * target_aspect
		canvas.draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), Rect2((tw - cw) * 0.5, 0.0, cw, th))
	else:
		var ch := tw / target_aspect
		canvas.draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), Rect2(0.0, (th - ch) * 0.5, tw, ch))


static func draw_environment(
	canvas: CanvasItem,
	size: Vector2,
	time: float,
	ready_to_pour: bool,
	selected_garnish: int = 0,
	current_step: int = 0,
	error_step: int = -1,
	backdrop_override: Texture2D = null,
	weather_id: String = "clear"
) -> void:
	draw_adaptive_backdrop(canvas, size, backdrop_override if backdrop_override != null else BACKDROP)
	for i: int in 8:
		var pulse := 0.35 + 0.50 * sin(time * 2.0 + float(i) * 7.3)
		star(canvas, Vector2(332.0 + float(i) * 48.0, 56.0 + float((i * 47) % 92)), 2.0, Color(1.0, 0.96, 0.78, pulse))
	# 中央夜景窗格动态天气同步（严格约束于 x=328..700, y=56..168，零侵入右窗圆月区 x=796..864 与三花猫区）
	if weather_id == "rain":
		for r_i: int in 14:
			var r_prog := fposmod(time * (1.35 + float(r_i % 3) * 0.22) + float(r_i) * 0.17, 1.0)
			var rx := roundf(332.0 + fposmod(float(r_i * 29) + r_prog * 14.0, 360.0))
			var ry := roundf(lerpf(58.0, 162.0, r_prog))
			var r_col := CYAN if r_i % 3 != 0 else CORAL.lightened(0.25)
			px_rect(canvas, rx, ry, 2.0, 5.0, Color(r_col, 0.46))
			if r_i % 4 == 0:
				var bead_y := roundf(lerpf(62.0, 164.0, fposmod(time * 0.20 + float(r_i) * 0.33, 1.0)))
				px_rect(canvas, 344.0 + float(r_i * 24), bead_y, 2.0, 2.0, Color(FROST, 0.58))
	elif weather_id == "firefly":
		for f_i: int in 8:
			var phase := time * (0.68 + float(f_i % 3) * 0.14) + float(f_i * 5)
			var pulse_f := 0.5 + 0.5 * sin(phase * 2.3)
			var fx := roundf(338.0 + float(f_i * 44) + sin(phase) * 7.0)
			var fy := roundf(62.0 + float((f_i * 31) % 88) + cos(phase * 1.1) * 6.0)
			var f_col := GOLD if f_i % 2 == 0 else MINT
			px_rect(canvas, fx, fy, 2.0, 2.0, Color(f_col, 0.36 + 0.52 * pulse_f))

	# 后排实木阶梯酒架与像素黄铜护栏
	shadow(canvas, Vector2(272.0, 420.0), 244.0, 11.0, 0.38)
	draw_pixel_plaque(canvas, Rect2(34.0, 388.0, 476.0, 30.0), WOOD_DARK, WOOD_LIGHT, Color("220f14"))
	px_rect(canvas, 38.0, 392.0, 468.0, 4.0, WOOD_MID)
	px_rect(canvas, 44.0, 380.0, 456.0, 6.0, OUTLINE)
	px_rect(canvas, 46.0, 381.0, 452.0, 2.0, BRASS_LIGHT)
	px_rect(canvas, 46.0, 383.0, 452.0, 2.0, BRASS)
	for post_x: float in [54.0, 272.0, 490.0]:
		px_rect(canvas, post_x - 3.0, 380.0, 6.0, 10.0, BRASS_DARK)
		px_rect(canvas, post_x - 2.0, 381.0, 2.0, 8.0, BRASS_LIGHT)

	# 左侧辅料木托盘
	shadow(canvas, Vector2(142.0, 548.0), 100.0, 9.0, 0.34)
	draw_pixel_plaque(canvas, Rect2(46.0, 524.0, 192.0, 24.0), WOOD_DARK, WOOD_LIGHT, Color("220f14"))
	px_rect(canvas, 54.0, 535.0, 176.0, 3.0, BRASS_DARK)

	# 中央吧台沥水调酒胶垫（像素铆钉与网格孔）
	shadow(canvas, Vector2(562.0, 634.0), 202.0, 11.0, 0.36)
	var mat := Rect2(366.0, 474.0, 392.0, 156.0)
	draw_pixel_plaque(canvas, mat, Color("1f2836"), BRASS_DARK, OUTLINE)
	for row: int in 5:
		for col: int in 15:
			px_rect(canvas, 384.0 + float(col) * 24.0, 490.0 + float(row) * 24.0, 4.0, 4.0, Color("131924"))
	for corner: Vector2 in [Vector2(374, 482), Vector2(746, 482), Vector2(374, 618), Vector2(746, 618)]:
		px_rect(canvas, corner.x, corner.y, 4.0, 4.0, BRASS_LIGHT)

	# 调酒垫前缘四步黄铜工序轨（零长句，纯像素图标+二字工序灯；错误未恢复时阻断在当前步警示）
	draw_step_rail(canvas, Rect2(366.0, 632.0, 392.0, 24.0), current_step, time, error_step)

	# 右侧出品像素软木杯垫
	var coaster_at := Vector2(832.0, 566.0)
	shadow(canvas, coaster_at + Vector2(0.0, 5.0), 62.0, 10.0, 0.40)
	px_rect(canvas, coaster_at.x - 56.0, coaster_at.y - 12.0, 112.0, 24.0, OUTLINE)
	px_rect(canvas, coaster_at.x - 52.0, coaster_at.y - 14.0, 104.0, 28.0, OUTLINE)
	px_rect(canvas, coaster_at.x - 52.0, coaster_at.y - 10.0, 104.0, 20.0, Color("9c663c"))
	px_rect(canvas, coaster_at.x - 48.0, coaster_at.y - 12.0, 96.0, 24.0, Color("bd8352"))
	var rim_col := GOLD if (ready_to_pour and fmod(time * 4.0, 2.0) < 1.2) else BRASS_DARK
	px_rect(canvas, coaster_at.x - 44.0, coaster_at.y - 8.0, 88.0, 2.0, rim_col)
	px_rect(canvas, coaster_at.x - 44.0, coaster_at.y + 6.0, 88.0, 2.0, rim_col)
	if ready_to_pour:
		var pulse_y := roundf(sin(time * 6.0) * 3.0)
		star(canvas, coaster_at + Vector2(-48.0, -34.0 + pulse_y), 4.0, GOLD)
		star(canvas, coaster_at + Vector2(48.0, -34.0 - pulse_y), 4.0, GOLD)

	# 右前杯饰三格像素木盒底座（高亮当前选中杯饰槽）
	shadow(canvas, Vector2(898.0, 646.0), 134.0, 9.0, 0.38)
	draw_pixel_plaque(canvas, Rect2(768.0, 586.0, 260.0, 60.0), WOOD_DARK, WOOD_LIGHT, OUTLINE)
	for slot: int in 3:
		var active_slot := (slot == selected_garnish)
		var cell := Rect2(775.0 + float(slot) * 84.0, 592.0, 78.0, 48.0)
		draw_pixel_plaque(
			canvas,
			cell,
			Color("3c2322") if active_slot else Color("251417"),
			GOLD if active_slot else BRASS_DARK,
			OUTLINE
		)


static func draw_step_rail(canvas: CanvasItem, rect: Rect2, current_step: int, time: float, error_step: int = -1) -> void:
	var font := TavernTheme.pixel_font()
	var icons: Array[PixelIcons.Id] = [
		PixelIcons.Id.SPIRIT,
		PixelIcons.Id.SHAKER,
		PixelIcons.Id.MENU,
		PixelIcons.Id.STAR,
	]
	var titles: Array[String] = ["投料", "混合", "入杯", "品鉴"]
	var err_titles: Array[String] = ["纠错", "纠错", "入杯", "品鉴"]
	var step_w := 92.0
	for i: int in 4:
		var sx := rect.position.x + float(i) * 99.0
		var box := Rect2(sx, rect.position.y, step_w, rect.size.y)
		var is_err := (i == error_step)
		var done := (i < current_step) and (error_step < 0 or i < error_step)
		var active := (i == current_step) and not is_err
		var bg := Color("451a22") if is_err else (Color("2b3a34") if done else (Color("3e2b1d") if active else Color("181d2c")))
		var edge := CORAL if is_err else (MINT if done else (GOLD if active else Color("4c5670")))
		if is_err and sin(time * 7.0) > 0.0:
			edge = Color("ff9e92")
		elif active and sin(time * 5.5) > 0.15:
			edge = BRASS_LIGHT
		draw_pixel_plaque(canvas, box, bg, edge, OUTLINE)
		var icon_id := PixelIcons.Id.ALERT if is_err else (PixelIcons.Id.CHECK if done else icons[i])
		canvas.draw_texture_rect(PixelIcons.tex(icon_id), Rect2(sx + 6.0, rect.position.y + 4.0, 16.0, 16.0), false)
		var txt_col := CORAL if is_err else (MINT if done else (GOLD if active else Color("92a0be")))
		var cap := "%d.%s" % [i + 1, err_titles[i] if is_err else titles[i]]
		canvas.draw_string(font, Vector2(sx + 25.0, rect.position.y + 17.0), cap, HORIZONTAL_ALIGNMENT_LEFT, 62.0, 12, txt_col)
		if i < 3:
			px_rect(canvas, sx + step_w + 1.0, rect.position.y + 11.0, 5.0, 2.0, GOLD if done else BRASS_DARK)


static func draw_target_pin(canvas: CanvasItem, at: Vector2, time: float, label: String = "目标", alert_mode: bool = false) -> void:
	var font := TavernTheme.pixel_font()
	var bob := roundf(sin(time * (6.2 if alert_mode else 4.8)) * 2.0)
	var p := (at + Vector2(0.0, bob)).round()
	var text_w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var box_w := maxf(44.0, roundf(text_w + 20.0))
	var box := Rect2(roundf(p.x - box_w * 0.5), p.y - 10.0, box_w, 18.0)
	var bg := Color("481920") if alert_mode else Color("3c2419")
	var edge := CORAL if alert_mode else GOLD
	draw_pixel_plaque(canvas, box, bg, edge, OUTLINE)
	var ic := PixelIcons.Id.ALERT if alert_mode else PixelIcons.Id.STAR
	canvas.draw_texture_rect(PixelIcons.tex(ic), Rect2(box.position.x + 3.0, box.position.y + 3.0, 12.0, 12.0), false)
	canvas.draw_string(font, Vector2(box.position.x + 16.0, box.position.y + 14.0), label, HORIZONTAL_ALIGNMENT_LEFT, box_w - 18.0, 12, CREAM if alert_mode else BRASS_LIGHT)


static func draw_novice_guide(canvas: CanvasItem, from_pos: Vector2, to_pos: Vector2, caption: String, time: float, alert_mode: bool = false) -> void:
	var ctrl := (from_pos + to_pos) * 0.5 - Vector2(0.0, 46.0 if alert_mode else 58.0)
	var dots := 11
	var head_idx := int(fposmod(time * 8.0, float(dots)))
	var dot_hi := Color("ffada3") if alert_mode else BRASS_LIGHT
	var dot_lo := CORAL if alert_mode else GOLD
	for i: int in dots:
		var t := float(i) / float(dots - 1)
		var omt := 1.0 - t
		var pt := (omt * omt * from_pos + 2.0 * omt * t * ctrl + t * t * to_pos).round()
		var bright := (i == head_idx or i == (head_idx + 1) % dots)
		var sz := 6.0 if bright else 4.0
		px_rect(canvas, pt.x - sz * 0.5 - 1.0, pt.y - sz * 0.5 - 1.0, sz + 2.0, sz + 2.0, OUTLINE)
		px_rect(canvas, pt.x - sz * 0.5, pt.y - sz * 0.5, sz, sz, dot_hi if bright else dot_lo)
	var hand_t := fposmod(time * 0.65, 1.0)
	var omt_h := 1.0 - hand_t
	var hand_pos := (omt_h * omt_h * from_pos + 2.0 * omt_h * hand_t * ctrl + hand_t * hand_t * to_pos).round()
	canvas.draw_texture_rect(PixelIcons.tex(PixelIcons.Id.HAND_HOLD), Rect2(hand_pos.x - 12.0, hand_pos.y - 12.0, 24.0, 24.0), false)
	if not caption.is_empty():
		var font := TavernTheme.pixel_font()
		var tw := roundf(font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 16.0)
		var tx := clampf(roundf(ctrl.x - tw * 0.5), 10.0, 1070.0 - tw)
		var ty := maxf(64.0, roundf(ctrl.y - 14.0))
		var tag_box := Rect2(tx, ty, tw, 22.0)
		# 避让后排基酒瓶身区（x=44..494, y=246..396），防止引导字签遮挡酒瓶与邻近器物
		var bottle_shelf_rect := Rect2(44.0, 246.0, 450.0, 150.0)
		if tag_box.intersects(bottle_shelf_rect):
			tag_box.position.y = 220.0
		draw_pixel_plaque(canvas, tag_box, Color("3c151c") if alert_mode else INK, CORAL if alert_mode else GOLD, OUTLINE)
		canvas.draw_string(font, Vector2(tag_box.position.x, tag_box.position.y + 16.0), caption, HORIZONTAL_ALIGNMENT_CENTER, tag_box.size.x, 12, CREAM)


## 顶部悬吊黄铜调配核对牌（非阻断双行直读：第1行当前/目标剂量，第2行松手预览/下一步真实缺量/纠错指引）。
static func draw_dosage_plaque(
	canvas: CanvasItem,
	rect: Rect2,
	line1_parts: Array[Dictionary],
	line2_text: String,
	line2_color: Color,
	alert_mode: bool = false
) -> void:
	var rx := roundf(rect.position.x)
	var ry := roundf(rect.position.y)
	var rw := roundf(rect.size.x)
	px_rect(canvas, rx + 36.0, 0.0, 3.0, ry + 2.0, BRASS)
	px_rect(canvas, rx + rw - 39.0, 0.0, 3.0, ry + 2.0, BRASS)
	var bg := Color("361820") if alert_mode else Color("151a2c")
	var edge := CORAL if alert_mode else BRASS
	draw_pixel_plaque(canvas, rect, bg, edge, OUTLINE)
	px_rect(canvas, rx + 8.0, ry + 25.0, rw - 16.0, 1.0, Color(edge, 0.32))

	var font := TavernTheme.pixel_font()
	var total_w := 0.0
	for seg: Dictionary in line1_parts:
		total_w += font.get_string_size(str(seg.get("text", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var pen_x := maxf(rx + 10.0, roundf(rx + (rw - total_w) * 0.5))
	var baseline1 := ry + 19.0
	for seg: Dictionary in line1_parts:
		var stxt := str(seg.get("text", ""))
		var scol: Color = seg.get("color", CREAM)
		var sw := font.get_string_size(stxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		canvas.draw_string(font, Vector2(pen_x, baseline1), stxt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, scol)
		pen_x += sw

	if not line2_text.is_empty():
		canvas.draw_string(
			font,
			Vector2(rx + 8.0, ry + 41.0),
			line2_text,
			HORIZONTAL_ALIGNMENT_CENTER,
			rw - 16.0,
			12,
			line2_color
		)


## 悬停壶口/量酒器瞄准时的松手单份剂量预览微牌（明确“松手+1份”后的新剂量与目标对比，按住期间不自动连倒）。
static func draw_drop_preview_pill(canvas: CanvasItem, text: String, center_at: Vector2, edge_col: Color) -> void:
	if text.is_empty():
		return
	var font := TavernTheme.pixel_font()
	var tw := roundf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 20.0)
	var bx := clampf(roundf(center_at.x - tw * 0.5), 10.0, 1070.0 - tw)
	var by := clampf(roundf(center_at.y - 12.0), 64.0, 624.0)
	var box := Rect2(bx, by, tw, 24.0)
	draw_pixel_plaque(canvas, box, Color("14192a"), edge_col, OUTLINE)
	canvas.draw_string(font, Vector2(box.position.x, box.position.y + 17.0), text, HORIZONTAL_ALIGNMENT_CENTER, tw, 12, CREAM)


static func draw_lemon_pitcher(canvas: CanvasItem, _fill_ratio: float = 0.85) -> void:
	var tex := _sprite(&"lemon_pitcher", SPRITE_LEMON)
	canvas.draw_texture_rect(tex, Rect2(-30.0, -48.0, 60.0, 96.0), false)


static func draw_syrup_bottle(canvas: CanvasItem) -> void:
	var tex := _sprite(&"syrup_bottle", SPRITE_SYRUP)
	canvas.draw_texture_rect(tex, Rect2(-30.0, -48.0, 60.0, 96.0), false)


static func draw_ice_cube(canvas: CanvasItem, at: Vector2, _angle: float = 0.0, scale_f: float = 1.0) -> void:
	var side := roundf(24.0 * scale_f)
	var p := (at - Vector2(side, side) * 0.5).round()
	canvas.draw_texture_rect(PixelIcons.tex(PixelIcons.Id.ICE), Rect2(p, Vector2(side, side)), false)


static func draw_garnish_item(canvas: CanvasItem, kind: int, scale_f: float = 1.0, at: Vector2 = Vector2.ZERO) -> void:
	var tex: ImageTexture
	match kind:
		0:
			tex = _sprite(&"garnish_orange", SPRITE_ORANGE)
		1:
			tex = _sprite(&"garnish_mint", SPRITE_MINT)
		_:
			tex = _sprite(&"garnish_cherry", SPRITE_CHERRY)
	var side := roundf(40.0 * scale_f)
	var p := (at - Vector2(side, side) * 0.5).round()
	canvas.draw_texture_rect(tex, Rect2(p, Vector2(side, side)), false)


static func draw_mini_drink(canvas: CanvasItem, drink_id: String, at: Vector2, scale_f: float = 1.0) -> void:
	var drink := TavernCatalog.drink(drink_id)
	var hue: Color = drink["color"]
	var ideal: Array = DrinkTrial.TARGETS.get(drink_id, [0, 3, 1, 1, 2, 0])
	var shaken := int(ideal[5]) == 1
	var u := maxf(1.0, roundf(2.0 * scale_f))
	var c := at.round()
	if shaken:
		# 像素玛格丽特/浅碟高脚杯
		px_rect(canvas, c.x - 6 * u, c.y - 5 * u, 12 * u, 2 * u, OUTLINE)
		px_rect(canvas, c.x - 5 * u, c.y - 3 * u, 10 * u, 2 * u, OUTLINE)
		px_rect(canvas, c.x - 3 * u, c.y - 1 * u, 6 * u, 2 * u, OUTLINE)
		px_rect(canvas, c.x - 5 * u, c.y - 4 * u, 10 * u, 1 * u, hue.lightened(0.45))
		px_rect(canvas, c.x - 4 * u, c.y - 3 * u, 8 * u, 2 * u, hue)
		px_rect(canvas, c.x - 2 * u, c.y - 1 * u, 4 * u, 1 * u, hue.darkened(0.15))
		px_rect(canvas, c.x - 1 * u, c.y + 1 * u, 2 * u, 4 * u, CREAM)
		px_rect(canvas, c.x - 4 * u, c.y + 5 * u, 8 * u, 1 * u, CREAM)
		px_rect(canvas, c.x - 4 * u, c.y + 6 * u, 8 * u, 1 * u, OUTLINE)
	else:
		# 像素古典威士忌矮杯
		px_rect(canvas, c.x - 5 * u, c.y - 5 * u, 10 * u, 11 * u, OUTLINE)
		px_rect(canvas, c.x - 4 * u, c.y - 4 * u, 8 * u, 9 * u, Color("cdefff55"))
		px_rect(canvas, c.x - 4 * u, c.y - 2 * u, 8 * u, 7 * u, hue)
		px_rect(canvas, c.x - 4 * u, c.y - 2 * u, 8 * u, 1 * u, hue.lightened(0.42))
		px_rect(canvas, c.x - 3 * u, c.y - 3 * u, 2 * u, 6 * u, Color(1, 1, 1, 0.35))


static func draw_material_token(canvas: CanvasItem, mat_id: String, at: Vector2, scale_f: float = 1.0) -> void:
	if TavernCatalog.MATERIAL_ORDER.has(mat_id):
		TavernPropArt.draw_material(canvas, mat_id, at.round(), scale_f)
		return
	var col: Color = TavernCatalog.MATERIALS.get(mat_id, {"color": BRASS})["color"]
	var u := maxf(1.0, roundf(2.0 * scale_f))
	var c := at.round()
	px_rect(canvas, c.x - 4 * u, c.y - 4 * u, 8 * u, 8 * u, OUTLINE)
	px_rect(canvas, c.x - 3 * u, c.y - 3 * u, 6 * u, 6 * u, col)


static func draw_specialty_dish(canvas: CanvasItem, drink_id: String) -> void:
	draw_pixel_plaque(canvas, Rect2(-34.0, -8.0, 68.0, 8.0), BRASS, BRASS_LIGHT, OUTLINE)
	draw_pixel_plaque(canvas, Rect2(-28.0, -2.0, 56.0, 20.0), Color("462932"), WOOD_LIGHT, OUTLINE)
	var costs: Dictionary = TavernCatalog.drink(drink_id).get("cost", {})
	var keys := costs.keys()
	for i: int in keys.size():
		var offset_x := (float(i) - float(keys.size() - 1) * 0.5) * 18.0
		draw_material_token(canvas, str(keys[i]), Vector2(offset_x, -12.0), 1.0)


static func draw_bar_sink(canvas: CanvasItem, highlight: bool, has_dirty_contents: bool = false) -> void:
	var rim := BRASS_LIGHT if highlight else (BRASS if has_dirty_contents else BRASS_DARK)
	draw_pixel_plaque(canvas, Rect2(-40.0, -26.0, 80.0, 52.0), Color("14202b"), rim, OUTLINE)
	px_rect(canvas, -32.0, -18.0, 64.0, 36.0, Color("0d161e"))
	for i: int in 4:
		var y := -12.0 + float(i) * 8.0
		px_rect(canvas, -26.0, y, 52.0, 2.0, Color("314b5c"))
	# 排水旋涡口与水滴图标
	px_rect(canvas, -8.0, -8.0, 16.0, 16.0, OUTLINE)
	px_rect(canvas, -6.0, -6.0, 12.0, 12.0, CYAN if highlight else Color("284d63"))
	px_rect(canvas, -2.0, -2.0, 4.0, 4.0, CREAM if highlight else OUTLINE)
	canvas.draw_texture_rect(PixelIcons.tex(PixelIcons.Id.RESET), Rect2(18.0, -22.0, 16.0, 16.0), false)


static func draw_undo_token(canvas: CanvasItem, available: bool, highlight: bool) -> void:
	var fill := Color("3b2820") if available else Color("1b202e")
	var edge := BRASS_LIGHT if highlight else (GOLD if available else Color("464f68"))
	draw_pixel_plaque(canvas, Rect2(-25.0, -21.0, 50.0, 42.0), fill, edge, OUTLINE)
	var tint := Color.WHITE if available else Color(1, 1, 1, 0.35)
	canvas.draw_texture_rect(PixelIcons.tex(PixelIcons.Id.BACK), Rect2(-18.0, -12.0, 18.0, 18.0), false, tint)
	canvas.draw_texture_rect(PixelIcons.tex(PixelIcons.Id.SPOON), Rect2(-1.0, -10.0, 18.0, 18.0), false, tint)
	var font := TavernTheme.pixel_font()
	canvas.draw_string(font, Vector2(-22.0, 16.0), "退1份", HORIZONTAL_ALIGNMENT_CENTER, 44.0, 12, GOLD if available else Color("687494"))


static func draw_service_bell(canvas: CanvasItem, ready: bool, ring_wave: float, time: float) -> void:
	draw_pixel_plaque(canvas, Rect2(-34.0, 12.0, 68.0, 12.0), WOOD_DARK, WOOD_LIGHT, OUTLINE)
	px_rect(canvas, -28.0, 8.0, 56.0, 6.0, OUTLINE)
	px_rect(canvas, -26.0, 9.0, 52.0, 4.0, BRASS_DARK)
	var dome_col := GOLD if ready else BRASS
	# 像素阶梯半圆铜铃罩
	px_rect(canvas, -26.0, -2.0, 52.0, 12.0, OUTLINE)
	px_rect(canvas, -22.0, -12.0, 44.0, 12.0, OUTLINE)
	px_rect(canvas, -14.0, -20.0, 28.0, 10.0, OUTLINE)
	px_rect(canvas, -24.0, 0.0, 48.0, 9.0, dome_col)
	px_rect(canvas, -20.0, -10.0, 40.0, 10.0, dome_col)
	px_rect(canvas, -12.0, -18.0, 24.0, 8.0, dome_col)
	# 像素高光条
	px_rect(canvas, -14.0, -14.0, 6.0, 20.0, BRASS_LIGHT)
	px_rect(canvas, -8.0, -16.0, 4.0, 4.0, CREAM)
	var plunger_y := -26.0 + (4.0 if ring_wave > 0.5 else 0.0)
	px_rect(canvas, -4.0, plunger_y + 4.0, 8.0, 6.0, OUTLINE)
	px_rect(canvas, -2.0, plunger_y + 4.0, 4.0, 5.0, BRASS_DARK)
	px_rect(canvas, -9.0, plunger_y, 18.0, 6.0, OUTLINE)
	px_rect(canvas, -7.0, plunger_y + 1.0, 14.0, 4.0, BRASS_LIGHT)
	if ready:
		var pulse := 3.0 + roundf(1.5 * sin(time * 6.0))
		star(canvas, Vector2(24.0, -22.0), pulse, CREAM)
	if ring_wave > 0.05:
		var off := roundf((1.0 - ring_wave) * 12.0)
		px_rect(canvas, -34.0 - off, -14.0, 4.0, 12.0, Color(1, 0.92, 0.62, ring_wave))
		px_rect(canvas, 30.0 + off, -14.0, 4.0, 12.0, Color(1, 0.92, 0.62, ring_wave))


static func draw_recipe_ticket(canvas: CanvasItem, drink_id: String, has_target: bool) -> void:
	# 樱桃木夹板 + 羊皮便签纸 + 顶部像素黄铜夹
	draw_pixel_plaque(canvas, Rect2(-36.0, -26.0, 72.0, 54.0), WOOD_MID, WOOD_LIGHT, OUTLINE)
	px_rect(canvas, -30.0, -20.0, 60.0, 42.0, CREAM if has_target else PAPER_MID)
	px_rect(canvas, -30.0, 18.0, 60.0, 2.0, Color("c4ab82"))
	draw_pixel_plaque(canvas, Rect2(-14.0, -32.0, 28.0, 10.0), BRASS, BRASS_LIGHT, OUTLINE)
	if has_target:
		draw_mini_drink(canvas, drink_id, Vector2(-12.0, 2.0), 1.0)
		var ideal: Array = DrinkTrial.TARGETS.get(drink_id, [0, 3, 1, 1, 2, 0])
		var tool_icon := PixelIcons.Id.SHAKER if int(ideal[5]) == 1 else PixelIcons.Id.SPOON
		canvas.draw_texture_rect(PixelIcons.tex(tool_icon), Rect2(4.0, -12.0, 16.0, 16.0), false)
		px_rect(canvas, 4.0, 8.0, 20.0, 2.0, BRASS_DARK)
		px_rect(canvas, 4.0, 13.0, 14.0, 2.0, Color("b84434"))
	else:
		canvas.draw_texture_rect(PixelIcons.tex(PixelIcons.Id.SPARKLE), Rect2(-22.0, -10.0, 16.0, 16.0), false)
		px_rect(canvas, -2.0, -8.0, 24.0, 2.0, BRASS_DARK)
		px_rect(canvas, -2.0, -1.0, 20.0, 2.0, BRASS_DARK)
		px_rect(canvas, -20.0, 9.0, 40.0, 2.0, Color("2e6e58"))


static func draw_recipe_book(canvas: CanvasItem, unlocked_count: int) -> void:
	# 像素线装皮革手账本 + 米白书页厚度 + 烫金猫爪与红丝带书签
	draw_pixel_plaque(canvas, Rect2(-34.0, -18.0, 68.0, 48.0), CREAM, PAPER_MID, OUTLINE)
	draw_pixel_plaque(canvas, Rect2(-36.0, -26.0, 68.0, 48.0), Color("1f473e"), Color("397566"), OUTLINE)
	px_rect(canvas, -30.0, -22.0, 4.0, 40.0, GOLD)
	px_rect(canvas, 10.0, 20.0, 8.0, 14.0, OUTLINE)
	px_rect(canvas, 12.0, 20.0, 4.0, 12.0, Color("e24a58"))
	canvas.draw_texture_rect(PixelIcons.tex(PixelIcons.Id.CAT), Rect2(-8.0, -12.0, 20.0, 20.0), false)
	if unlocked_count > 1:
		px_rect(canvas, 18.0, -22.0, 10.0, 10.0, OUTLINE)
		px_rect(canvas, 20.0, -20.0, 6.0, 6.0, MINT)


static func draw_menu_board(canvas: CanvasItem, _font: Font, menu_count: int) -> void:
	var pfont := TavernTheme.pixel_font()
	px_rect(canvas, 24.0, -20.0, 8.0, 46.0, OUTLINE)
	px_rect(canvas, 26.0, -18.0, 4.0, 42.0, WOOD_DARK)
	draw_pixel_plaque(canvas, Rect2(-34.0, -30.0, 62.0, 58.0), Color("1b2c27"), WOOD_LIGHT, OUTLINE)
	canvas.draw_texture_rect(PixelIcons.tex(PixelIcons.Id.MENU), Rect2(-26.0, -18.0, 18.0, 18.0), false)
	px_rect(canvas, -4.0, -14.0, 22.0, 2.0, CREAM)
	px_rect(canvas, -4.0, -7.0, 18.0, 2.0, MINT)
	var col := CORAL if menu_count >= TavernCatalog.MENU_LIMIT else GOLD
	canvas.draw_string(pfont, Vector2(-28.0, 18.0), "%d/10" % menu_count, HORIZONTAL_ALIGNMENT_CENTER, 50.0, 12, col)


static func draw_exit_sign(canvas: CanvasItem) -> void:
	px_rect(canvas, -18.0, -24.0, 3.0, 12.0, BRASS)
	px_rect(canvas, 15.0, -24.0, 3.0, 12.0, BRASS)
	draw_pixel_plaque(canvas, Rect2(-28.0, -14.0, 56.0, 32.0), WOOD_DARK, WOOD_LIGHT, OUTLINE)
	canvas.draw_texture_rect(PixelIcons.tex(PixelIcons.Id.BACK), Rect2(-22.0, -6.0, 16.0, 16.0), false)
	canvas.draw_texture_rect(PixelIcons.tex(PixelIcons.Id.DOOR_OUT), Rect2(2.0, -6.0, 16.0, 16.0), false)


## 调酒壶嵌入式深色观液窗 + 四列像素份数格（基酒、柠檬、糖浆、老冰）。
static func draw_shaker_sight_window(
	canvas: CanvasItem,
	trial: DrinkTrial,
	time: float,
	stir_phase: float,
	slosh_wave: float,
	preview_kind: int = -1
) -> void:
	var win_rect := Rect2(-23.0, -48.0, 46.0, 118.0)
	draw_pixel_plaque(canvas, win_rect, Color("121926"), BRASS_DARK, OUTLINE)
	var vol := trial.volume() if trial != null else 0
	var bottom := 64.0
	var top := bottom - 104.0 * clampf(float(vol) / 100.0, 0.0, 1.0)
	if vol > 0 and trial != null:
		var hue := trial.tint()
		var wave := roundf(sin(time * 8.5 + stir_phase) * 2.0 + slosh_wave * 3.0)
		var fill_h := maxf(4.0, bottom - top)
		px_rect(canvas, -17.0, top, 34.0, fill_h, Color(hue, 0.90))
		px_rect(canvas, -17.0, top + wave, 17.0, 3.0, hue.lightened(0.45))
		px_rect(canvas, 0.0, top - wave, 17.0, 3.0, hue.lightened(0.32))
		px_rect(canvas, -15.0, top + 4.0, 4.0, maxf(2.0, fill_h - 8.0), Color(1, 1, 1, 0.24))
	for tick: int in 4:
		var ty := roundf(bottom - 104.0 * float(tick + 1) * 0.25)
		px_rect(canvas, 13.0, ty, 6.0, 2.0, BRASS_LIGHT)

	# 壶身左侧像素剂量格阵列（带酒/柠/糖/冰微图标与目标份数金框，超量格亮珊瑚红）
	if trial == null:
		return
	var slot_colors: Array[Color] = [
		DrinkTrial.TINTS[clampi(trial.spirit, 0, 4)],
		Color("ffe74c"),
		Color("f38e2c"),
		Color("8be8ff"),
	]
	var slot_icons: Array[PixelIcons.Id] = [
		PixelIcons.Id.SPIRIT,
		PixelIcons.Id.LEMON,
		PixelIcons.Id.SYRUP,
		PixelIcons.Id.ICE,
	]
	var preview_slot := -1
	if preview_kind >= 0 and preview_kind <= 4:
		preview_slot = 0
		slot_colors[0] = DrinkTrial.TINTS[preview_kind]
	elif preview_kind == 10:
		preview_slot = 1
	elif preview_kind == 11:
		preview_slot = 2
	elif preview_kind == 20:
		preview_slot = 3

	var has_target := trial.has_explicit_target()
	var ideal: Array = trial.target() if has_target else []
	var wrong_sp := has_target and trial.doses[0] > 0 and trial.spirit != int(ideal[0])

	for s: int in 4:
		var max_n: int = DrinkTrial.MAX_DOSES[s]
		var cur_n: int = trial.doses[s]
		var need_n: int = int(ideal[s + 1]) if has_target else -1
		var row_y := -38.0 + float(s) * 24.0
		px_rect(canvas, -68.0, row_y - 2.0, 43.0, 18.0, Color(0.07, 0.09, 0.16, 0.90))
		px_rect(canvas, -68.0, row_y - 2.0, 43.0, 1.0, BRASS_DARK)
		canvas.draw_texture_rect(PixelIcons.tex(slot_icons[s]), Rect2(-66.0, row_y + 2.0, 10.0, 10.0), false)
		for p_i: int in max_n:
			var px := -54.0 + float(p_i) * 7.0
			var filled := p_i < cur_n
			var in_target := has_target and p_i < need_n
			var is_excess := has_target and filled and (p_i >= need_n or (s == 0 and wrong_sp))
			var is_next_preview := (s == preview_slot and p_i == cur_n and cur_n < max_n)
			if in_target:
				px_rect(canvas, px - 1.0, row_y, 7.0, 14.0, CORAL if (s == 0 and wrong_sp) else GOLD)
			var base_col := CORAL if is_excess else (slot_colors[s] if filled else (Color("1c2436") if in_target else Color("2a3348")))
			if is_next_preview:
				var preview_warn := has_target and (cur_n >= need_n or (s == 0 and preview_kind <= 4 and preview_kind != int(ideal[0])))
				base_col = CREAM if fmod(time * 8.0, 2.0) < 1.0 else (CORAL if preview_warn else slot_colors[s])
			px_rect(canvas, px, row_y + 1.0, 5.0, 12.0, base_col)
			if filled:
				px_rect(canvas, px, row_y + 1.0, 5.0, 2.0, base_col.lightened(0.38))


## 像素冰镇进度计（自下而上推进，标示搅拌/摇和图标、金星最佳时机区间与过久化水态）。
static func draw_chill_gauge(
	canvas: CanvasItem,
	shaker_pos: Vector2,
	meter: float,
	goal_val: int,
	method_idx: int,
	method_matches_target: bool,
	active: bool,
	time: float,
	click_stop_mode: bool = false
) -> void:
	var gx := roundf(shaker_pos.x + 76.0)
	var gy := roundf(shaker_pos.y - 54.0)
	var gh := 112.0
	var gw := 18.0
	var outer := Rect2(gx, gy, gw, gh)
	draw_pixel_plaque(canvas, outer, Color("141928"), GOLD if active else BRASS_DARK, OUTLINE)

	# 顶部当前工序像素小徽记（吧勺=搅拌，摇壶=摇和；若与目标冲突亮琥珀红警示）
	var icon_box := Rect2(gx - 3.0, gy - 24.0, 24.0, 22.0)
	draw_pixel_plaque(canvas, icon_box, Color("3b1d24") if not method_matches_target else INK, CORAL if not method_matches_target else BRASS, OUTLINE)
	var tool_icon := PixelIcons.Id.SHAKER if method_idx == 1 else PixelIcons.Id.SPOON
	canvas.draw_texture_rect(PixelIcons.tex(tool_icon), Rect2(gx + 1.0, gy - 21.0, 16.0, 16.0), false)

	var inner_top := gy + 4.0
	var inner_h := gh - 8.0
	var g_low := clampf(float(goal_val - 7) / 100.0, 0.0, 1.0)
	var g_high := clampf(float(goal_val + 7) / 100.0, 0.0, 1.0)
	var sweet_y1 := roundf(inner_top + inner_h * (1.0 - g_high))
	var sweet_y2 := roundf(inner_top + inner_h * (1.0 - g_low))
	var sweet_h := maxf(8.0, sweet_y2 - sweet_y1)

	# 金色最佳冰镇时机底座、呼吸流光带与星标框
	var pulse_gold := 0.24 + (0.16 * (0.5 + 0.5 * sin(time * 7.5)) if (active and method_matches_target) else 0.04)
	px_rect(canvas, gx + 4.0, sweet_y1, gw - 8.0, sweet_h, Color(1.0, 0.84, 0.36, pulse_gold))
	if active and method_matches_target:
		var sweep_y := sweet_y1 + fposmod(time * 22.0, maxf(4.0, sweet_h - 2.0))
		px_rect(canvas, gx + 4.0, sweep_y, gw - 8.0, 2.0, Color(1.0, 0.96, 0.72, 0.45))
	var bracket_col := BRASS_LIGHT if (active and method_matches_target and sin(time * 9.0) > 0.0) else GOLD
	px_rect(canvas, gx - 3.0, sweet_y1, gw + 6.0, 2.0, bracket_col)
	px_rect(canvas, gx - 3.0, sweet_y1 + sweet_h - 2.0, gw + 6.0, 2.0, bracket_col)

	var ratio := clampf(meter / 100.0, 0.0, 1.0)
	var in_sweet := absf(meter - float(goal_val)) <= 7.0 and method_matches_target
	var over := meter > float(goal_val + 7)
	if ratio > 0.01:
		var fill_h := roundf(inner_h * ratio)
		var fill_y := inner_top + inner_h - fill_h
		var fill_col := CORAL if not method_matches_target else (GOLD if in_sweet else (CYAN if over else MINT))
		px_rect(canvas, gx + 5.0, fill_y, gw - 10.0, fill_h, fill_col)
		if in_sweet and active and fill_h >= 6.0:
			px_rect(canvas, gx + 7.0, fill_y + 2.0, gw - 14.0, fill_h - 4.0, BRASS_LIGHT)
		px_rect(canvas, gx + 5.0, fill_y, gw - 10.0, 2.0, CREAM)

	canvas.draw_texture_rect(
		PixelIcons.tex(PixelIcons.Id.ALERT if not method_matches_target else PixelIcons.Id.STAR),
		Rect2(gx + gw + 3.0, sweet_y1 + sweet_h * 0.5 - 8.0, 16.0, 16.0),
		false
	)
	if in_sweet and active:
		var font := TavernTheme.pixel_font()
		var tag := Rect2(gx + gw + 20.0, sweet_y1 + sweet_h * 0.5 - 11.0, 48.0, 22.0)
		draw_pixel_plaque(canvas, tag, Color("3c2614"), BRASS_LIGHT, OUTLINE)
		canvas.draw_string(font, Vector2(tag.position.x, tag.position.y + 16.0), "停手!" if click_stop_mode else "松手!", HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 12, GOLD)
		if sin(time * 10.0) > 0.0:
			star(canvas, Vector2(gx + gw + 10.0, sweet_y1 - 6.0), 3.0, BRASS_LIGHT)
			star(canvas, Vector2(gx + gw + 44.0, tag.end.y + 5.0), 2.5, GOLD)
		else:
			star(canvas, Vector2(gx + gw + 26.0, tag.position.y - 5.0), 2.5, GOLD)


static func draw_hover_pill(
	canvas: CanvasItem,
	_font: Font,
	text: String,
	anchor: Vector2,
	pop_scale: float,
	bounds: Vector2,
	below_anchor: bool = false,
	avoid_rects: Array[Rect2] = []
) -> void:
	if text.is_empty() or pop_scale <= 0.02:
		return
	var pfont := TavernTheme.pixel_font()
	var font_size := 12
	var text_size := pfont.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var box_size := Vector2(maxf(56.0, roundf(text_size.x + 22.0)), 26.0)
	var use_below := below_anchor
	var pos := Vector2(
		clampf(anchor.x, box_size.x * 0.5 + 10.0, bounds.x - box_size.x * 0.5 - 10.0),
		clampf(anchor.y, (12.0 if use_below else box_size.y + 12.0), bounds.y - (box_size.y + 10.0 if use_below else 16.0))
	).round()
	var screen_rect := Rect2(
		pos.x - box_size.x * 0.5,
		pos.y + (6.0 if use_below else -box_size.y - 6.0),
		box_size.x,
		box_size.y
	)
	for av: Rect2 in avoid_rects:
		if screen_rect.grow(4.0).intersects(av):
			if not use_below and av.end.y + box_size.y + 16.0 < bounds.y:
				pos.y = clampf(roundf(av.position.y - 6.0), box_size.y + 12.0, bounds.y - 16.0)
				screen_rect.position.y = pos.y - box_size.y - 6.0
			if screen_rect.grow(4.0).intersects(av):
				use_below = true
				pos.y = clampf(roundf(maxf(anchor.y, av.end.y + 4.0)), 12.0, bounds.y - box_size.y - 10.0)
				screen_rect.position.y = pos.y + 6.0
	canvas.draw_set_transform(pos, 0.0, Vector2.ONE * pop_scale)
	if use_below:
		var rect_b := Rect2(-box_size.x * 0.5, 6.0, box_size.x, box_size.y)
		draw_pixel_plaque(canvas, rect_b, INK, GOLD, OUTLINE)
		px_rect(canvas, -2.0, 0.0, 4.0, 3.0, GOLD)
		px_rect(canvas, -4.0, 3.0, 8.0, 3.0, GOLD)
		canvas.draw_string(pfont, Vector2(rect_b.position.x, rect_b.position.y + 18.0), text, HORIZONTAL_ALIGNMENT_CENTER, box_size.x, font_size, CREAM)
	else:
		var rect := Rect2(-box_size.x * 0.5, -box_size.y - 6.0, box_size.x, box_size.y)
		draw_pixel_plaque(canvas, rect, INK, GOLD, OUTLINE)
		px_rect(canvas, -4.0, -6.0, 8.0, 3.0, GOLD)
		px_rect(canvas, -2.0, -3.0, 4.0, 3.0, GOLD)
		canvas.draw_string(pfont, Vector2(rect.position.x, rect.position.y + 18.0), text, HORIZONTAL_ALIGNMENT_CENTER, box_size.x, font_size, CREAM)
	canvas.draw_set_transform(Vector2.ZERO)


static func draw_charge_ring(canvas: CanvasItem, at: Vector2, ratio: float) -> void:
	if ratio <= 0.01:
		return
	var clamped := clampf(ratio, 0.0, 1.0)
	var p := at.round()
	# 12 段像素方块蓄力环，保持像素风纯净度
	var segments := 12
	var lit_count := ceili(clamped * float(segments))
	for i: int in segments:
		var ang := -PI * 0.5 + TAU * float(i) / float(segments)
		var dot := (p + Vector2(cos(ang), sin(ang)) * 18.0).round()
		var lit := i < lit_count
		px_rect(canvas, dot.x - 3.0, dot.y - 3.0, 6.0, 6.0, OUTLINE)
		px_rect(canvas, dot.x - 2.0, dot.y - 2.0, 4.0, 4.0, GOLD.lerp(MINT, clamped) if lit else Color("2a334a"))

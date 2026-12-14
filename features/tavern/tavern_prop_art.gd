extends RefCounted
class_name TavernPropArt

## 赛博拟猫酒馆外场动态像素演出、街边道具贴图、日夜霓虹与桌面交互小图标。
## 道具统一以地面线为基线，全部像素绘制取整对齐，保证任天堂级像素锐利度。

const EDGE: Color = Color("120e24")
const BRASS: Color = TavernTheme.BRASS
const BRASS_DARK: Color = Color("9e5f24")
const CYAN: Color = TavernTheme.CYAN
const NEON_PINK: Color = TavernTheme.NEON_PINK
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
const GLOW: Color = Color(1.0, 0.76, 0.36)
const BACK_BAR: Array[Color] = [
	Color("2cf5ff"), Color("ff459f"), Color("ffb347"), Color("53f6a8"),
	Color("a855f7"), Color("ffe259"), Color("ff6b57"), Color("4ca6ff"),
]
const RUNNER_COLORS: Array[Color] = [Color("1e2c4f"), Color("5c1f4a"), Color("184552"), Color("4a1c5c")]

## 各装饰的可见高度（逻辑像素），用于命中与天际线。
const DECOR_HEIGHT: Dictionary = {
	"camp_flags": 78.0, "barrel": 48.0, "lantern": 86.0, "fern": 52.0, "chalkboard": 58.0,
	"brazier": 62.0, "string_lights": 118.0, "gramophone": 70.0, "steam_boiler": 104.0, "gear_clock": 140.0,
}
const CLEANING_HEIGHT: float = 66.0
const TABLE_SET_HEIGHT: float = 58.0
## 各桌椅外观的椅子和桌子色调。
const LOOK_TINTS: Array = [
	[Color.WHITE, Color.WHITE],
	[Color(0.90, 1.0, 0.98), Color(0.94, 0.98, 1.0)],
	[Color(1.0, 0.90, 0.98), Color(1.0, 0.95, 0.86)],
	[Color(1.0, 0.88, 0.76), Color(0.98, 0.90, 1.0)],
]
static var _halo: GradientTexture2D


static func decor_bounds(id: String, x: float) -> Rect2:
	var half: float = float(TavernCatalog.DECOR[id]["half"])
	var height: float = float(DECOR_HEIGHT.get(id, 60.0))
	var native_size := DECOR_TEXTURES[id].get_size()
	var fitted := (native_size * minf(half * 2.0 / native_size.x, height / native_size.y)).round()
	return Rect2(Vector2(roundf(x - fitted.x * 0.5), TavernLayout.GROUND - fitted.y), fitted)


static func _box(canvas: CanvasItem, rect: Rect2, fill: Color, width: float = 1.0) -> void:
	var r := Rect2(rect.position.round(), rect.size.round())
	canvas.draw_rect(r, fill)
	canvas.draw_rect(r, EDGE, false, width, false)


static func _bloom(canvas: CanvasItem, center: Vector2, size: Vector2, color: Color) -> void:
	if _halo == null:
		_halo = GradientTexture2D.new()
		_halo.width = 64
		_halo.height = 64
		_halo.fill = GradientTexture2D.FILL_RADIAL
		_halo.fill_from = Vector2(0.5, 0.5)
		_halo.fill_to = Vector2(1.0, 0.5)
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
		fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.40), Color(1, 1, 1, 0)])
		_halo.gradient = fade
	canvas.draw_texture_rect(_halo, Rect2((center - size * 0.5).round(), size.round()), false, color)


static func _glow(canvas: CanvasItem, center: Vector2, radius: float, strength: float, tint: Color = GLOW) -> void:
	if strength <= 0.0:
		return
	_bloom(canvas, center, Vector2.ONE * roundf(radius * 2.0), Color(tint, strength * 0.58))


## 吧台内景（画在调酒猫身后）：居中赛博全息调酒屏、双层荧光酒架与暖琥珀酒光，精确对齐新赛博拟猫立面中腔 (x=176..272)。
static func draw_back_bar(canvas: CanvasItem, origin: Vector2, time: float, night: float) -> void:
	canvas.draw_set_transform(origin.round())
	var step_8fps: int = int(floor(time * 8.0))
	# 中央暗壁上的赛博酒馆迷你全息频谱霓虹屏 (x=211..239, y=82..94)
	canvas.draw_rect(Rect2(211, 82, 28, 12), Color("101326"))
	canvas.draw_rect(Rect2(211, 82, 28, 12), Color("36528a"), false, 1.0)
	for bar_i: int in range(6):
		var eq_h: int = 2 + absi(int(round(sin(time * 7.0 + float(bar_i) * 1.3) * 3.5)) + ((step_8fps + bar_i) % 3))
		eq_h = clampi(eq_h, 2, 8)
		var eq_col: Color = CYAN if bar_i % 2 == 0 else NEON_PINK
		canvas.draw_rect(Rect2(214 + bar_i * 4, 92 - eq_h, 2, eq_h), eq_col)
	# 中腔后排精致发光名酒层板 (x=180..270, y=111)
	canvas.draw_rect(Rect2(180, 111, 90, 2), Color("261d42"))
	canvas.draw_rect(Rect2(180, 111, 90, 1), CYAN)
	for i: int in range(8):
		var x: int = 183 + i * 11
		var h: int = 8 + (i * 3) % 4
		var neon_col: Color = BACK_BAR[i % BACK_BAR.size()]
		var bottle_col: Color = neon_col.darkened(0.18 - 0.10 * night)
		canvas.draw_rect(Rect2(x - 1, 111 - h - 4, 8, h + 4), EDGE)
		canvas.draw_rect(Rect2(x + 2, 111 - h - 3, 2, 3), bottle_col.lightened(0.2))
		canvas.draw_rect(Rect2(x, 111 - h, 6, h), bottle_col)
		canvas.draw_rect(Rect2(x + 1, 106, 4, 2), Color("fff6df"))
		if (step_8fps + i * 3) % 14 == 0:
			canvas.draw_rect(Rect2(x + 1, 111 - h + 1, 2, 2), Color.WHITE)
	var glow_power: float = 0.28 + 0.72 * night
	for x: int in [161, 196, 256, 294]:
		var pulse: float = 0.24 + 0.05 * sin(time * 2.4 + float(x))
		_bloom(canvas, Vector2(x, 86), Vector2(60, 68), Color(1.0, 0.62, 0.20, pulse * glow_power))
	if night > 0.0:
		_bloom(canvas, Vector2(69, 106), Vector2(92, 134), Color(1.0, 0.64, 0.22, 0.26 * night))
		_bloom(canvas, Vector2(226, 48), Vector2(210, 40), Color(1.0, 0.24, 0.62, 0.24 * night))
		_bloom(canvas, Vector2(54, 20), Vector2(56, 40), Color(0.17, 0.96, 1.0, 0.26 * night))
		_bloom(canvas, Vector2(300, 20), Vector2(56, 40), Color(1.0, 0.24, 0.62, 0.26 * night))
	canvas.draw_set_transform(Vector2.ZERO)


## 吧台前景与拟猫立面实时像素动态演出（精确对齐新立面屋顶巨型猫耳、NEKO BAR 鸡尾酒杯与猫爪霓虹及吧台前灯带）。
static func draw_bar_lights(canvas: CanvasItem, origin: Vector2, time: float, night: float) -> void:
	canvas.draw_set_transform(origin.round())
	var step_6fps: int = int(floor(time * 6.0))
	var step_10fps: int = int(floor(time * 10.0))
	var neon_boost: float = 0.72 + 0.28 * night

	# 1. 屋顶双侧巨型机械猫耳内腔能量脉冲灯条 (左耳中心 x=54, 右耳中心 x=300)
	var ear_stage: int = step_6fps % 4
	for side: int in [0, 1]:
		var ex: int = 54 if side == 0 else 300
		var ear_col: Color = CYAN if side == 0 else NEON_PINK
		for tier: int in range(3):
			if tier == ear_stage or ear_stage == 3:
				var w: int = 4 + (2 - tier) * 3
				var ey: int = 24 - tier * 4
				canvas.draw_rect(Rect2(ex - w / 2, ey, w, 2), Color(ear_col.lightened(0.32), neon_boost))
		# 屋顶两侧天线顶端信标闪烁 (x=15, y=21 与 x=336, y=18)
		var ax: int = 15 if side == 0 else 336
		var ay: int = 21 if side == 0 else 18
		if (step_6fps + side * 2) % 5 == 0:
			canvas.draw_rect(Rect2(ax - 1, ay - 1, 3, 3), Color.WHITE)
			_glow(canvas, Vector2(ax, ay), 9.0, 0.45 + 0.4 * night, ear_col)

	# 2. NEKO BAR 招牌左侧：霓虹鸡尾酒杯动态上浮气泡 (x=150, y=44)
	var bubble_y: int = 42 - (step_6fps % 5)
	var bubble_x: int = 150 + (-1 if step_6fps % 2 == 0 else 1)
	canvas.draw_rect(Rect2(bubble_x, bubble_y, 2, 2), Color(CYAN, neon_boost))
	canvas.draw_rect(Rect2(153, 40 - ((step_6fps + 2) % 4), 1, 1), Color("fff6b8"))

	# 3. NEKO BAR 招牌右侧：霓虹猫爪呼吸闪光 (x=302, y=47)
	if step_6fps % 3 != 0:
		canvas.draw_rect(Rect2(301, 47, 3, 2), Color( Color.WHITE if step_6fps % 6 == 0 else NEON_PINK.lightened(0.35), neon_boost))

	# 4. 吧台木沿下方电光青追光灯带 (x=134..320, y=130) 与中央发光猫爪核心呼吸光晕 (x=225, y=152)
	var strip_alpha: float = 0.50 + 0.35 * night
	canvas.draw_rect(Rect2(134, 130, 186, 1), Color(CYAN, strip_alpha))
	var chaser_x: int = 136 + ((step_10fps * 7) % 176)
	canvas.draw_rect(Rect2(chaser_x, 130, 8, 1), Color.WHITE)

	var paw_pulse: float = 0.65 + 0.35 * sin(time * 3.2)
	if night > 0.0:
		for x: int in [160, 225, 290]:
			_bloom(canvas, Vector2(x, 132), Vector2(72, 38), Color(0.17, 0.96, 1.0, night * 0.15))
		_glow(canvas, Vector2(225, 152), 22.0, (0.26 + 0.10 * paw_pulse) * night, CYAN)
	canvas.draw_set_transform(Vector2.ZERO)


static func draw_decor(canvas: CanvasItem, id: String, x: float, time: float, night: float) -> void:
	var rect := decor_bounds(id, x)
	_draw_street_prop(canvas, id, rect, time, night)


static func _draw_street_prop(canvas: CanvasItem, id: String, rect: Rect2, time: float, night: float) -> void:
	var ambient := Color.WHITE.lerp(Color("c9d0f0"), night * 0.55)
	var aligned := Rect2(rect.position.round(), rect.size.round())
	canvas.draw_texture_rect(DECOR_TEXTURES[id], aligned, false, ambient)
	var step_6fps: int = int(floor(time * 6.0))
	if night > 0.01 and LAMPS.has(id):
		canvas.draw_texture_rect(LAMPS[id], aligned, false, Color(1, 1, 1, night))
		match id:
			"lantern":
				_lamp(canvas, aligned, Vector2(0.66, 0.36), night, NEON_PINK)
			"string_lights":
				var idx: int = 0
				for lamp: Vector2 in [Vector2(0.18, 0.30), Vector2(0.31, 0.36), Vector2(0.44, 0.40), Vector2(0.57, 0.40), Vector2(0.70, 0.36), Vector2(0.82, 0.30)]:
					_lamp(canvas, aligned, lamp, night * 0.68, CYAN if idx % 2 == 0 else NEON_PINK)
					idx += 1
			"brazier":
				_lamp(canvas, aligned, Vector2(0.50, 0.30), night * (0.80 + 0.15 * sin(time * 4.5)), CYAN)
	# 各赛博拟猫街边装饰的常驻像素微动态
	match id:
		"chalkboard":
			var blink_on: bool = (step_6fps % 4) != 0
			if blink_on:
				var hx := roundf(aligned.position.x + aligned.size.x * 0.5) - 6.0
				var hy := roundf(aligned.position.y + 6.0 - float(step_6fps % 2))
				canvas.draw_rect(Rect2(hx, hy, 12, 2), Color(CYAN, 0.85))
		"gramophone":
			# 赛博黑胶猫音响：跳动音符像素块
			var note_phase: int = (step_6fps + 1) % 6
			var np := (aligned.position + Vector2(aligned.size.x * 0.72 + float(note_phase % 2) * 2.0, 10.0 - float(note_phase) * 2.0)).round()
			canvas.draw_rect(Rect2(np, Vector2(3, 3)), NEON_PINK if note_phase % 2 == 0 else CYAN)
			canvas.draw_rect(Rect2(np + Vector2(2, -3), Vector2(1, 3)), Color.WHITE)
		"steam_boiler":
			# 赛博猫头蒸馏塔：上升霓虹能量气泡
			for b: int in range(2):
				var phase := fposmod(time * 0.7 + float(b) * 0.5, 1.0)
				var bubble := (aligned.position + aligned.size * Vector2(0.52 + sin(phase * TAU) * 0.08, 0.14 - phase * 0.12)).round()
				canvas.draw_rect(Rect2(bubble, Vector2(3, 3)), Color(CYAN, sin(phase * PI) * 0.85))
		"gear_clock":
			# 全息招财猫钟塔：顶部霓虹指针脉冲
			var pulse_col := CYAN if (step_6fps % 2 == 0) else NEON_PINK
			var cp := (aligned.position + Vector2(aligned.size.x * 0.5 - 1.0, aligned.size.y * 0.24)).round()
			canvas.draw_rect(Rect2(cp, Vector2(3, 3)), pulse_col)


static func _lamp(canvas: CanvasItem, rect: Rect2, uv: Vector2, strength: float, tint: Color = GLOW) -> void:
	var point := rect.position + rect.size * uv
	_glow(canvas, point, minf(rect.size.x, rect.size.y) * 0.18, strength, tint)


static func draw_cleaning(canvas: CanvasItem, x: float, time: float = 0.0) -> void:
	var box := Rect2(roundf(x - TavernLayout.CLEAN_HALF), TavernLayout.GROUND - CLEANING_HEIGHT, TavernLayout.CLEAN_HALF * 2.0, CLEANING_HEIGHT)
	canvas.draw_texture_rect(CLEANING_CART, box, false)
	# 猫耳扫地机器人基站扫描指示灯
	var scan: int = int(floor(time * 6.0)) % 6
	var sx: float = box.position.x + 18.0 + float(scan if scan < 4 else 6 - scan) * 5.0
	canvas.draw_rect(Rect2(roundf(sx), box.end.y - 10.0, 4.0, 2.0), CYAN)


## 赛博拟猫露台圆吧桌装饰件：随繁荣度 0..3 解锁霓虹杯垫、荧光猫草微景、等离子能量灯与全息烛台。
static func draw_table_trim(canvas: CanvasItem, x: float, look: int, time: float, night: float) -> void:
	canvas.draw_set_transform(Vector2(roundf(x), TavernLayout.GROUND))
	var runner := RUNNER_COLORS[clampi(look, 0, 3)]
	var accent := CYAN if look % 2 == 0 else NEON_PINK
	canvas.draw_rect(Rect2(-8, -37, 16, 14), runner)
	canvas.draw_rect(Rect2(-8, -24, 16, 2), accent)
	for side: int in [-1, 1]:
		canvas.draw_rect(Rect2(side * 15 - 6, -34, 12, 2), EDGE)
		canvas.draw_rect(Rect2(side * 15 - 5, -35, 10, 2), accent)
	if look >= 2:
		canvas.draw_rect(Rect2(-26, -29, 52, 3), Color("241e42"))
		for rivet: int in range(7):
			var led: Color = CYAN if (rivet + int(floor(time * 4.0))) % 2 == 0 else TavernTheme.GOLD
			canvas.draw_rect(Rect2(-21 + rivet * 7, -29, 2, 2), led)
	canvas.draw_set_transform(Vector2(roundf(x), TavernLayout.GROUND + 4.0))
	if look == 0:
		_glow(canvas, Vector2(0, -45), 16.0, 0.25 + night * 0.55, TavernTheme.GOLD)
		_box(canvas, Rect2(-4, -44, 8, 6), Color("2a2148"))
		canvas.draw_rect(Rect2(-2, -45, 4, 4), TavernTheme.GOLD)
		canvas.draw_rect(Rect2(-1, -47, 2, 3), Color.WHITE)
	elif look == 1:
		_box(canvas, Rect2(-5, -45, 10, 7), Color("29234a"))
		canvas.draw_rect(Rect2(-4, -45, 8, 2), CYAN)
		for offset: int in [-4, 0, 4]:
			canvas.draw_rect(Rect2(offset - 1, -51, 3, 6), TavernTheme.SAGE)
		canvas.draw_rect(Rect2(-2, -53, 4, 3), NEON_PINK)
	elif look == 2:
		_glow(canvas, Vector2(0.0, -46.0), 17.0, 0.35 + night * 0.65, CYAN)
		_box(canvas, Rect2(-4.0, -42.0, 8.0, 3.0), Color("262044"))
		_box(canvas, Rect2(-3.0, -50.0, 6.0, 8.0), Color(0.18, 0.95, 1.0, 0.95))
		canvas.draw_rect(Rect2(-1, -48 - (int(floor(time * 5.0)) % 2), 2, 3), Color.WHITE)
	elif look >= 3:
		_glow(canvas, Vector2(0.0, -50.0), 19.0, 0.4 + night * 0.6, NEON_PINK)
		_box(canvas, Rect2(-4.0, -41.0, 8.0, 3.0), TavernTheme.BRASS)
		_box(canvas, Rect2(-2.0, -49.0, 4.0, 8.0), CREAM)
		var flick: int = -1 if int(floor(time * 8.0)) % 2 == 0 else 1
		canvas.draw_rect(Rect2(-2 + flick, -53, 3, 4), NEON_PINK)
		canvas.draw_rect(Rect2(-1, -52, 2, 2), Color.WHITE)
	canvas.draw_set_transform(Vector2.ZERO)


## 椅面软垫与霓虹边条，画在椅子贴图之上、顾客之下。
static func draw_chair_trim(canvas: CanvasItem, seat_x: float, look: int) -> void:
	if look <= 0:
		return
	var cushion: Color = [Color.WHITE, Color("2e8f9e"), Color("9e2e7e"), Color("6c2bd9")][mini(look, 3)]
	var rim: Color = CYAN if look % 2 == 1 else NEON_PINK
	canvas.draw_set_transform(Vector2(roundf(seat_x), TavernLayout.GROUND))
	_box(canvas, Rect2(-12.0, -27.0, 24.0, 5.0), cushion)
	canvas.draw_rect(Rect2(-11, -23, 22, 1), rim)
	if look >= 3:
		_box(canvas, Rect2(-10, -47, 20, 14), cushion.darkened(0.2))
		canvas.draw_rect(Rect2(-4, -42, 3, 3), TavernTheme.GOLD)
		canvas.draw_rect(Rect2(1, -42, 3, 3), TavernTheme.GOLD)
	canvas.draw_set_transform(Vector2.ZERO)


static func draw_material(canvas: CanvasItem, id: String, center: Vector2, factor: float = 1.0) -> void:
	var index := TavernCatalog.MATERIAL_ORDER.find(id)
	if index < 0:
		return
	var dimensions := (Vector2(20, 20) * factor).round()
	var region := Rect2((index % 3) * 20, (index / 3) * 20, 20, 20)
	canvas.draw_texture_rect_region(INGREDIENTS, Rect2((center - dimensions * 0.5).round(), dimensions), region)


## 一只高辨识度像素鸡尾酒高脚杯。point 为杯底中心。
static func draw_glass(canvas: CanvasItem, point: Vector2, liquid: Color, fill: float, factor: float = 1.0) -> void:
	var base := point.round()
	var rim := Color("eefaff")
	const WIDTHS := [3, 5, 7, 9, 11, 11]
	var filled_rows := roundi(clampf(fill, 0.0, 1.0) * WIDTHS.size())
	for row: int in WIDTHS.size():
		var width: int = WIDTHS[row]
		var left := (base + Vector2(-width * 0.5, -4 - row) * factor).round()
		canvas.draw_rect(Rect2(left, (Vector2(width, 1) * factor).round()), EDGE)
		var color := liquid if row < filled_rows else Color("6b84b8")
		if row == filled_rows - 1:
			color = liquid.lightened(0.38)
		canvas.draw_rect(Rect2(left + Vector2(roundf(factor), 0), (Vector2(width - 2, 1) * factor).round()), color)
	canvas.draw_rect(Rect2((base + Vector2(-5.5, -10) * factor).round(), (Vector2(11, 1) * factor).round()), rim)
	canvas.draw_rect(Rect2((base + Vector2(-0.5, -3) * factor).round(), (Vector2(1, 3) * factor).round()), rim)
	canvas.draw_rect(Rect2((base + Vector2(-3, -1) * factor).round(), (Vector2(6, 1) * factor).round()), rim)


## 赛博全息小蝴蝶（猫咪扑蝶互动玩具）：电光青与霓虹粉像素双翼。
static func draw_butterfly(canvas: CanvasItem, point: Vector2, time: float) -> void:
	var reach := 2.0 + float(2 + (int(floor(time * 12.0)) % 3) * 2)
	var center := point.round()
	for side: float in [-1.0, 1.0]:
		var wing_x := center.x - reach if side < 0 else center.x + 1.0
		canvas.draw_rect(Rect2(wing_x, center.y - 4, reach, 4), CYAN)
		var tip_x := wing_x if side < 0 else wing_x + reach - 2
		canvas.draw_rect(Rect2(tip_x, center.y - 5, 2, 2), Color.WHITE)
		canvas.draw_rect(Rect2(wing_x + (1 if side < 0 else 0), center.y, maxf(1, reach - 1), 2), NEON_PINK)
	canvas.draw_rect(Rect2(center - Vector2(1, 2), Vector2(2, 5)), EDGE)


static func draw_decor_icon(canvas: CanvasItem, id: String, box: Rect2, time: float = 0.0) -> void:
	var native := DECOR_TEXTURES[id].get_size()
	var fitted := (native * minf(box.size.x / native.x, box.size.y / native.y)).round()
	_draw_street_prop(canvas, id, Rect2((box.get_center() - fitted * 0.5).round(), fitted), time, 0.0)

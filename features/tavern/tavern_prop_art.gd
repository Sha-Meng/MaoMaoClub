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


## 吧台内景（画在调酒猫身后）：对齐精绘立面后排双层酒架 (x=184..274, y=95..122)，叠加柔和暖琥珀灯光与瓶身流光点，不遮挡条纹雨篷。
static func draw_back_bar(canvas: CanvasItem, origin: Vector2, time: float, night: float) -> void:
	canvas.draw_set_transform(origin.round())
	var step_8fps: int = int(floor(time * 8.0))
	for i: int in range(8):
		var x: int = 188 + i * 11
		var row_y: int = 102 if i % 2 == 0 else 114
		if (step_8fps + i * 3) % 12 == 0:
			canvas.draw_rect(Rect2(x, row_y, 2, 3), Color(1.0, 0.97, 0.85, 0.85))
	var glow_power: float = 0.28 + 0.72 * night
	for x: int in [164, 202, 252, 292]:
		var pulse: float = 0.20 + 0.04 * sin(time * 2.4 + float(x))
		_bloom(canvas, Vector2(x, 106), Vector2(54, 42), Color(1.0, 0.62, 0.20, pulse * glow_power))
	if night > 0.0:
		_bloom(canvas, Vector2(68, 122), Vector2(84, 118), Color(0.20, 0.92, 1.0, 0.20 * night))
		_bloom(canvas, Vector2(194, 52), Vector2(168, 34), Color(1.0, 0.24, 0.68, 0.22 * night))
		_bloom(canvas, Vector2(52, 28), Vector2(54, 40), Color(0.17, 0.96, 1.0, 0.24 * night))
		_bloom(canvas, Vector2(298, 28), Vector2(54, 40), Color(1.0, 0.24, 0.68, 0.24 * night))
	canvas.draw_set_transform(Vector2.ZERO)


## 吧台前景与拟猫立面实时像素动态演出（精确对齐屋顶装甲猫耳、NEKO BAR 鸡尾酒杯、招财猫霓虹灯与吧台前追光灯带）。
static func draw_bar_lights(
	canvas: CanvasItem,
	origin: Vector2,
	time: float,
	night: float,
	open_for_service: bool = true,
	honored_tavern: bool = false,
	sale_flash: float = 0.0
) -> void:
	canvas.draw_set_transform(origin.round())
	var step_6fps: int = int(floor(time * 6.0))
	var step_10fps: int = int(floor(time * 10.0))
	var neon_boost: float = (0.72 + 0.28 * night) if open_for_service else (0.38 + 0.16 * night)

	# 1. 屋顶双侧装甲猫耳内腔能量脉冲 (左耳中心 x=52, 右耳中心 x=298)
	var ear_stage: int = step_6fps % 4
	for side: int in [0, 1]:
		var ex: int = 52 if side == 0 else 298
		var ear_col: Color = CYAN if side == 0 else NEON_PINK
		for tier: int in range(3):
			if tier == ear_stage or ear_stage == 3:
				var w: int = 4 + (2 - tier) * 2
				var ey: int = 33 - tier * 4
				canvas.draw_rect(Rect2(ex - w / 2, ey, w, 2), Color(ear_col.lightened(0.32), neon_boost))
		var ax: int = 107 if side == 0 else 331
		var ay: int = 13 if side == 0 else 32
		if side == 0 and (step_6fps % 5 == 0):
			canvas.draw_rect(Rect2(ax, ay, 2, 2), Color.WHITE)
			_glow(canvas, Vector2(ax + 1, ay + 1), 7.0, 0.40 + 0.35 * night, CYAN)

	# 1b. 满级/星级名店屋顶双猫耳间烫金星徽 (x=175, y=18，严格落在立面 352x176 之内)
	if honored_tavern:
		var crown_pulse: float = 0.55 + 0.45 * sin(time * 3.0)
		_glow(canvas, Vector2(175, 18), 11.0, (0.24 + 0.34 * night) * crown_pulse, TavernTheme.GOLD)
		canvas.draw_rect(Rect2(172, 15, 7, 7), EDGE)
		canvas.draw_rect(Rect2(173, 16, 5, 5), BRASS)
		canvas.draw_rect(Rect2(172, 17, 7, 3), TavernTheme.GOLD)
		canvas.draw_rect(Rect2(174, 15, 3, 7), TavernTheme.GOLD)
		if step_6fps % 3 != 0:
			canvas.draw_rect(Rect2(175, 18, 1, 1), Color.WHITE)

	# 2. NEKO BAR 招牌右侧：霓虹鸡尾酒杯动态上浮气泡与营业中横招边缘流光
	var bubble_y: int = 49 - (step_6fps % 5)
	var bubble_x: int = 221 + (-1 if step_6fps % 2 == 0 else 1)
	canvas.draw_rect(Rect2(bubble_x, bubble_y, 2, 2), Color(CYAN, neon_boost))
	canvas.draw_rect(Rect2(223, 47 - ((step_6fps + 2) % 4), 1, 1), Color("fff6b8"))
	if open_for_service:
		var glint_x: int = 148 + ((step_10fps * 5) % 68)
		canvas.draw_rect(Rect2(glint_x, 42, 3, 1), Color(Color.WHITE, 0.36 + 0.38 * night))

	# 3. 门右侧招财猫霓虹灯牌呼吸高光 (x=114, y=121)
	if step_6fps % 3 != 0:
		canvas.draw_rect(Rect2(113, 121, 2, 2), Color(Color.WHITE if step_6fps % 6 == 0 else CYAN.lightened(0.35), neon_boost))

	# 4. 吧台木沿下方追光灯带 (x=136..319, y=129)、成交收银暖金双翼脉冲与发光猫爪徽章 (x=227, y=150)
	var flash_ratio: float = clampf(sale_flash / 0.85, 0.0, 1.0)
	var strip_col: Color = CYAN.lerp(TavernTheme.GOLD, flash_ratio * 0.85)
	var strip_alpha: float = 0.52 + 0.35 * night + 0.13 * flash_ratio
	canvas.draw_rect(Rect2(136, 129, 183, 1), Color(strip_col, clampf(strip_alpha, 0.0, 1.0)))
	var chaser_x: int = 138 + ((step_10fps * 7) % 172)
	canvas.draw_rect(Rect2(chaser_x, 129, 8, 1), Color.WHITE)
	if flash_ratio > 0.02:
		var spread: int = roundi((1.0 - flash_ratio) * 82.0)
		var left_w: int = clampi(227 - spread - 5, 136, 309)
		var right_w: int = clampi(227 + spread - 5, 136, 309)
		canvas.draw_rect(Rect2(left_w, 129, 10, 1), Color(TavernTheme.GOLD.lightened(0.38), flash_ratio))
		canvas.draw_rect(Rect2(right_w, 129, 10, 1), Color(TavernTheme.GOLD.lightened(0.38), flash_ratio))

	var paw_pulse: float = 0.65 + 0.35 * sin(time * 3.2)
	if night > 0.0 or flash_ratio > 0.02:
		for x: int in [162, 227, 292]:
			_bloom(canvas, Vector2(x, 131), Vector2(70, 34), Color(strip_col, maxf(night * 0.14, flash_ratio * 0.22)))
		_glow(canvas, Vector2(227, 150), 20.0, (0.24 + 0.10 * paw_pulse) * night + flash_ratio * 0.24, strip_col)
	canvas.draw_set_transform(Vector2.ZERO)


static func draw_decor(canvas: CanvasItem, id: String, x: float, time: float, night: float) -> void:
	var rect := decor_bounds(id, x)
	_draw_street_prop(canvas, id, rect, time, night)


static func has_decor_micro_animation(id: String) -> bool:
	return DECOR_TEXTURES.has(id)


static func _clamped_px(canvas: CanvasItem, bounds: Rect2, pos: Vector2, sz: Vector2, col: Color) -> void:
	var max_x := maxf(bounds.position.x, bounds.end.x - sz.x)
	var max_y := maxf(bounds.position.y, bounds.end.y - sz.y)
	var p := Vector2(clampf(roundf(pos.x), bounds.position.x, max_x), clampf(roundf(pos.y), bounds.position.y, max_y))
	canvas.draw_rect(Rect2(p, sz), col)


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
	# 全部十款赛博拟猫街边装饰的边界内整像素微动态（严格钳制于 aligned 内部，零穿透天际线膨胀）
	match id:
		"camp_flags":
			var flag_idx: int = step_6fps % 4
			for f_i: int in 4:
				var u: float = 0.20 + float(f_i) * 0.20
				var v: float = 0.22 + (0.04 if (f_i == 1 or f_i == 2) else 0.0)
				var lit_f: bool = (f_i == flag_idx)
				var f_col := (CYAN if f_i % 2 == 0 else NEON_PINK)
				_clamped_px(canvas, aligned, aligned.position + aligned.size * Vector2(u, v), Vector2(2, 2), Color(Color.WHITE if lit_f else f_col, 0.88 if lit_f else 0.45))
		"barrel":
			var gauge_col := TavernTheme.GOLD if (step_6fps % 3 != 0) else CYAN
			_clamped_px(canvas, aligned, aligned.position + aligned.size * Vector2(0.50, 0.34), Vector2(2, 2), gauge_col)
			var drop_cyc := fposmod(time * 0.85, 1.0)
			if drop_cyc > 0.55:
				var dy := lerpf(0.52, 0.78, (drop_cyc - 0.55) / 0.45)
				_clamped_px(canvas, aligned, aligned.position + aligned.size * Vector2(0.54, dy), Vector2(2, 2), Color(TavernTheme.GOLD, 0.85))
		"lantern":
			var lan_pulse := 0.55 + 0.45 * sin(time * 3.4)
			_clamped_px(canvas, aligned, aligned.position + aligned.size * Vector2(0.66, 0.34), Vector2(2, 3), Color(Color.WHITE if step_6fps % 4 == 0 else NEON_PINK.lightened(0.3), lan_pulse))
		"fern":
			for sp_i: int in 3:
				var sp_age := fposmod(time * 0.55 + float(sp_i) * 0.33, 1.0)
				var sx_u := 0.30 + float(sp_i) * 0.20 + sin(sp_age * TAU) * 0.04
				var sy_v := lerpf(0.68, 0.20, sp_age)
				var sp_col := TavernTheme.SAGE.lightened(0.35) if sp_i % 2 == 0 else CYAN
				_clamped_px(canvas, aligned, aligned.position + aligned.size * Vector2(sx_u, sy_v), Vector2(2, 2), Color(sp_col, sin(sp_age * PI) * 0.82))
		"chalkboard":
			var blink_on: bool = (step_6fps % 4) != 0
			if blink_on:
				var hx := roundf(aligned.position.x + aligned.size.x * 0.5) - 6.0
				var hy := roundf(aligned.position.y + 6.0)
				_clamped_px(canvas, aligned, Vector2(hx, hy), Vector2(minf(12.0, aligned.size.x - 4.0), 2.0), Color(CYAN, 0.85))
			var scan_v := lerpf(0.28, 0.70, fposmod(time * 0.65, 1.0))
			_clamped_px(canvas, aligned, aligned.position + Vector2(aligned.size.x * 0.26, aligned.size.y * scan_v), Vector2(maxf(4.0, roundf(aligned.size.x * 0.48)), 1.0), Color(NEON_PINK.lightened(0.3), 0.52))
		"brazier":
			for em_i: int in 2:
				var em_age := fposmod(time * 1.15 + float(em_i) * 0.47, 1.0)
				var em_u := 0.44 + float(em_i) * 0.12 + sin(em_age * TAU) * 0.05
				var em_v := lerpf(0.42, 0.12, em_age)
				_clamped_px(canvas, aligned, aligned.position + aligned.size * Vector2(em_u, em_v), Vector2(2, 2), Color(CYAN if em_i == 0 else NEON_PINK, (1.0 - em_age) * 0.88))
		"string_lights":
			var bulbs := [Vector2(0.18, 0.30), Vector2(0.31, 0.36), Vector2(0.44, 0.40), Vector2(0.57, 0.40), Vector2(0.70, 0.36), Vector2(0.82, 0.30)]
			for b_idx: int in bulbs.size():
				if (b_idx + step_6fps) % 3 == 0:
					var b_col := CYAN.lightened(0.35) if b_idx % 2 == 0 else NEON_PINK.lightened(0.35)
					_clamped_px(canvas, aligned, aligned.position + aligned.size * bulbs[b_idx], Vector2(2, 2), Color(b_col, 0.85))
		"gramophone":
			var note_phase: int = (step_6fps + 1) % 6
			var np := (aligned.position + Vector2(aligned.size.x * 0.70 + float(note_phase % 2) * 2.0, 12.0 - float(note_phase) * 1.8)).round()
			_clamped_px(canvas, aligned, np, Vector2(3, 3), NEON_PINK if note_phase % 2 == 0 else CYAN)
			_clamped_px(canvas, aligned, np + Vector2(2, -2), Vector2(1, 3), Color.WHITE)
			_clamped_px(canvas, aligned, aligned.position + aligned.size * Vector2(0.46, 0.56), Vector2(2, 1), TavernTheme.GOLD)
		"steam_boiler":
			for b: int in range(2):
				var phase := fposmod(time * 0.7 + float(b) * 0.5, 1.0)
				var bubble := (aligned.position + aligned.size * Vector2(0.52 + sin(phase * TAU) * 0.08, 0.16 - phase * 0.12)).round()
				_clamped_px(canvas, aligned, bubble, Vector2(3, 3), Color(CYAN if b == 0 else NEON_PINK, sin(phase * PI) * 0.85))
		"gear_clock":
			var pulse_col := CYAN if (step_6fps % 2 == 0) else NEON_PINK
			var cp := (aligned.position + Vector2(aligned.size.x * 0.5 - 1.0, aligned.size.y * 0.24)).round()
			_clamped_px(canvas, aligned, cp, Vector2(3, 3), pulse_col)
			var pend_u := 0.50 + sin(time * 3.1) * 0.07
			_clamped_px(canvas, aligned, aligned.position + aligned.size * Vector2(pend_u, 0.56), Vector2(2, 2), TavernTheme.GOLD)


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


## 赛博拟猫露台圆吧桌装饰件：随外观档位 0..3 呈现精致横向桌垫、双侧响应式杯垫、双人碰杯星芒与像素微景桌灯。
static func draw_table_trim(
	canvas: CanvasItem,
	x: float,
	look: int,
	time: float,
	night: float,
	left_occupied: bool = false,
	right_occupied: bool = false,
	left_vip: bool = false,
	right_vip: bool = false,
	dual_drinking: bool = false
) -> void:
	canvas.draw_set_transform(Vector2(roundf(x), TavernLayout.GROUND))
	var runner := RUNNER_COLORS[clampi(look, 0, 3)]
	var accent := CYAN if look % 2 == 0 else NEON_PINK
	var any_occ: bool = left_occupied or right_occupied
	var any_vip: bool = left_vip or right_vip
	var beat_6fps: int = int(floor(time * 6.0 + x * 0.02))
	if any_occ and night > 0.05:
		var pool_col: Color = TavernTheme.GOLD if any_vip else (GLOW if look == 0 else accent)
		var pool_a: float = (0.12 + 0.04 * float(mini(look, 3))) * night
		canvas.draw_rect(Rect2(-22, -2, 44, 2), Color(pool_col, pool_a))
	# 椭圆桌面中央横向织锦桌旗与金边垂穗
	canvas.draw_rect(Rect2(-12, -35, 24, 4), runner)
	canvas.draw_rect(Rect2(-11, -35, 22, 1), TavernTheme.GOLD if any_vip else accent)
	canvas.draw_rect(Rect2(-3, -31, 6, 4), runner)
	canvas.draw_rect(Rect2(-2, -27, 4, 1), TavernTheme.GOLD)
	for side: int in [-1, 1]:
		var occ: bool = left_occupied if side < 0 else right_occupied
		var is_v: bool = left_vip if side < 0 else right_vip
		var coaster_col: Color = (TavernTheme.GOLD.lightened(0.22) if is_v else accent.lightened(0.30)) if occ else accent.darkened(0.18)
		canvas.draw_rect(Rect2(side * 16 - 5, -34, 10, 2), EDGE)
		canvas.draw_rect(Rect2(side * 16 - 4, -34, 8, 1), coaster_col)
		if occ and (beat_6fps + (0 if side < 0 else 2)) % 4 != 0:
			canvas.draw_rect(Rect2(side * 16 - 1, -35, 2, 1), Color.WHITE if is_v else coaster_col.lightened(0.35))
	if look >= 2:
		for rivet: int in range(5):
			var led: Color = CYAN if (rivet + int(floor(time * 4.0))) % 2 == 0 else TavernTheme.GOLD
			canvas.draw_rect(Rect2(-16 + rivet * 8, -28, 2, 1), led)
	canvas.draw_set_transform(Vector2(roundf(x), TavernLayout.GROUND + 3.0))
	var occ_boost: float = 0.22 if any_occ else 0.0
	if look == 0:
		_glow(canvas, Vector2(0, -43), 14.0, 0.25 + night * 0.55 + occ_boost, TavernTheme.GOLD)
		_box(canvas, Rect2(-4, -41, 8, 5), Color("2a2148"))
		canvas.draw_rect(Rect2(-2, -43, 4, 3), TavernTheme.GOLD)
		canvas.draw_rect(Rect2(-1, -45, 2, 2), Color.WHITE)
	elif look == 1:
		if any_occ or night > 0.2:
			_glow(canvas, Vector2(0, -47), 14.0, (0.18 + night * 0.42) + occ_boost, NEON_PINK if any_occ else CYAN)
		_box(canvas, Rect2(-5, -42, 10, 6), Color("29234a"))
		canvas.draw_rect(Rect2(-4, -42, 8, 1), CYAN)
		for offset: int in [-3, 0, 3]:
			canvas.draw_rect(Rect2(offset - 1, -48, 2, 6), TavernTheme.SAGE)
		canvas.draw_rect(Rect2(-2, -50, 4, 2), NEON_PINK)
	elif look == 2:
		_glow(canvas, Vector2(0.0, -45.0), 16.0, 0.35 + night * 0.65 + occ_boost, CYAN)
		_box(canvas, Rect2(-4.0, -40.0, 8.0, 3.0), BRASS)
		_box(canvas, Rect2(-3.0, -48.0, 6.0, 8.0), Color(0.18, 0.95, 1.0, 0.92))
		canvas.draw_rect(Rect2(-1, -46 - (int(floor(time * 5.0)) % 2), 2, 3), Color.WHITE)
	elif look >= 3:
		_glow(canvas, Vector2(0.0, -48.0), 18.0, 0.4 + night * 0.6 + occ_boost, NEON_PINK)
		_box(canvas, Rect2(-4.0, -40.0, 8.0, 3.0), TavernTheme.BRASS)
		_box(canvas, Rect2(-2.0, -48.0, 4.0, 8.0), CREAM)
		var flick: int = -1 if int(floor(time * 8.0)) % 2 == 0 else 1
		canvas.draw_rect(Rect2(-2 + flick, -52, 3, 4), NEON_PINK)
		canvas.draw_rect(Rect2(-1, -51, 2, 2), Color.WHITE)
	if dual_drinking:
		var toast_step: int = int(floor(time * 5.0 + x * 0.03)) % 5
		if toast_step < 3:
			var sx: int = (toast_step - 1) * 3
			var sy: int = -54 if look < 2 else -59
			var sp_col: Color = TavernTheme.GOLD if any_vip else (CYAN.lightened(0.35) if toast_step == 1 else TavernTheme.GOLD)
			canvas.draw_rect(Rect2(sx - 1, sy, 3, 1), sp_col)
			canvas.draw_rect(Rect2(sx, sy - 1, 1, 3), Color.WHITE)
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

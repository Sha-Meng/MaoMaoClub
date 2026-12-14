extends Node2D
class_name CatBarWorldView

const HALL_LIGHTING: Shader = preload("res://features/cat_bar/hall_lighting.gdshader")
const BOTTLES: Array[Texture2D] = [
	preload("res://assets/cat_bar/ingredients/moon_gin_bottle_generated.png"),
	preload("res://assets/cat_bar/ingredients/dusk_liqueur_bottle_generated.png"),
	preload("res://assets/cat_bar/ingredients/daybreak_white_rum_bottle_generated.png"),
	preload("res://assets/cat_bar/ingredients/sunset_whiskey_bottle_generated.png"),
	preload("res://assets/cat_bar/ingredients/dawn_vodka_bottle_generated.png"),
]
const SHAKER: Texture2D = preload("res://assets/cat_bar/tools/shaker_generated.png")
const GLASS: Texture2D = preload("res://assets/cat_bar/glassware/coupe_glass_generated.png")
const MINT: Texture2D = preload("res://assets/cat_bar/ingredients/catnip_generated.png")
const BOTTLE_HEIGHTS: Array[int] = [42, 38, 40, 38, 42]
const DETAIL_FPS := 12.0
const FADE_SECONDS := 6.0
const STARS: Array[Vector2] = [Vector2(408, 56), Vector2(446, 48), Vector2(486, 62),
	Vector2(522, 52), Vector2(554, 66), Vector2(430, 88), Vector2(538, 92)]

var _lighting := ShaderMaterial.new()
var _night: float = 1.0
var _target: float = 1.0
var _time: float = 0.0
var _booths: Dictionary[StringName, Vector2] = {}
var _business_open: bool = true


func set_booth_positions(booths: Dictionary[StringName, Vector2]) -> void:
	_booths = booths
	queue_redraw()


func set_business_open(active: bool) -> void:
	if _business_open == active:
		return
	_business_open = active
	var artwork := get_node_or_null("../HallBackground/Artwork") as TextureRect
	if artwork != null:
		artwork.self_modulate = Color.WHITE if _business_open else Color(0.76, 0.78, 0.88, 1.0)
	queue_redraw()


func is_business_open() -> bool:
	return _business_open


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_lighting.shader = HALL_LIGHTING
	var artwork := get_node_or_null("../HallBackground/Artwork") as TextureRect
	if artwork != null:
		artwork.material = _lighting
	queue_redraw()


func set_night(active: bool) -> void:
	_target = 1.0 if active else 0.0
	if _time == 0.0:
		_night = _target
		_lighting.set_shader_parameter(&"night", _night)


func advance(delta: float) -> void:
	if delta <= 0.0:
		return
	_time += delta
	_night = move_toward(_night, _target, delta / FADE_SECONDS)
	_lighting.set_shader_parameter(&"night", _night)
	queue_redraw()


func _process(delta: float) -> void:
	# 烛光由着色器连续更新，像素动画只需每秒十二帧。
	var previous_frame := floori(_time * DETAIL_FPS)
	_time += delta
	var elapsed_frames := floori(_time * DETAIL_FPS) - previous_frame
	if elapsed_frames <= 0 or not is_visible_in_tree():
		return
	if _night != _target:
		_night = move_toward(_night, _target, elapsed_frames / (DETAIL_FPS * FADE_SECONDS))
		_lighting.set_shader_parameter(&"night", _night)
	queue_redraw()


func _draw() -> void:
	# 保留演员和研发按钮前方的视野。陈列与摆件不接收输入。
	_draw_shelves()
	_draw_tools()
	_draw_sky()
	_draw_steam()
	for center: Vector2 in _booths.values():
		draw_set_transform(center + Vector2(0, 8), 0.0, Vector2(1, 0.26))
		draw_circle(Vector2.ZERO, 25.0, Color("27133344"))
		draw_set_transform(Vector2.ZERO)


func _draw_shelves() -> void:
	var base_tint := Color.WHITE if _business_open else Color(0.72, 0.74, 0.85, 1.0)
	var tint := base_tint.lerp(Color("ebd8ff"), _night * (0.35 if _business_open else 0.16))
	# 对齐新赛博拟猫大厅左右两侧发光猫耳酒架的三层层板 (x 左: 244..316, x 右: 648..720; y: 108, 144, 180)
	_bottle_row(246, 108, [2, 0, 1, 4], tint)
	_bottle_row(650, 108, [4, 1, 3, 2], tint)
	_bottle_row(246, 144, [0, 4, 3, 1], tint)
	_bottle_row(650, 144, [3, 0, 2, 1], tint)
	_bottle_row(248, 180, [1, 3], tint.darkened(0.08))
	_bottle_row(694, 180, [2, 0], tint.darkened(0.08))
	for i: int in range(2):
		_prop(GLASS, Vector2(294 + i * 22, 180), 26, tint)
		_prop(GLASS, Vector2(650 + i * 22, 180), 26, tint)


func _bottle_row(x: int, y: int, ids: Array[int], tint: Color) -> void:
	for index: int in ids.size():
		var bottle: int = ids[index]
		var h: int = BOTTLE_HEIGHTS[bottle]
		var center := Vector2(x + index * 22, y)
		_prop(BOTTLES[bottle], center + Vector2(0, 2), h, tint)
		var gleam := (1.0 - absf(fposmod(_time + center.x * 0.01 + y, 8.0) - 4.0) * 5.0) if _business_open else 0.0
		if gleam > 0.0:
			draw_rect(Rect2(center - Vector2(5, 19), Vector2(2, 4)), Color(1, 0.93, 0.7, gleam * 0.75))


func _prop(tex: Texture2D, base: Vector2, height: int, tint: Color) -> void:
	var width := roundf(float(height * tex.get_width()) / tex.get_height())
	draw_texture_rect(tex, Rect2(base - Vector2(roundf(width * 0.5), height), Vector2(width, height)), false, tint)


func _draw_tools() -> void:
	var base_tint := Color.WHITE if _business_open else Color(0.75, 0.77, 0.88, 1.0)
	var tint := base_tint.lerp(Color("f4e2ff"), _night * (0.45 if _business_open else 0.18))
	var step_6fps: int = int(floor(_time * 6.0))
	var idx: int = 0
	for rect: Rect2 in [Rect2(204, 236, 144, 14), Rect2(624, 236, 136, 14)]:
		draw_rect(rect.grow(2.0), Color("120e24"))
		draw_rect(rect, Color("1a2040") if _business_open else Color("171929"))
		var rim_col: Color = (TavernTheme.CYAN if (idx + step_6fps) % 2 == 0 else TavernTheme.NEON_PINK) if _business_open else Color("6e553b")
		draw_rect(rect.grow(-2.0), rim_col, false, 1.0)
		idx += 1
	_prop(MINT, Vector2(228, 246), 44, tint)
	_prop(BOTTLES[1], Vector2(264, 245), 54, tint)
	_prop(BOTTLES[0], Vector2(294, 245), 64, tint)
	_prop(BOTTLES[3], Vector2(324, 246), 52, tint)
	_prop(SHAKER, Vector2(652, 245), 62, tint)
	_prop(GLASS, Vector2(698, 244), 46, tint)
	_prop(GLASS, Vector2(736, 244), 46, tint)


func _draw_sky() -> void:
	# 巨型猫头全景拱窗外：赛博都市闪烁霓虹星点与横向穿梭的悬浮车流尾灯。
	for index: int in STARS.size():
		var pulse := 0.5 + 0.5 * sin(_time * 2.6 + index * 7.0)
		var star_col := TavernTheme.CYAN if index % 2 == 0 else TavernTheme.NEON_PINK
		var color := Color(star_col.lightened(0.35), (0.35 + 0.65 * _night) * (0.3 + 0.7 * pulse))
		draw_rect(Rect2(STARS[index], Vector2(2, 2)), color)
		if pulse > 0.88:
			draw_rect(Rect2(STARS[index] - Vector2(0, 2), Vector2(2, 6)), Color(color, 0.45))
			draw_rect(Rect2(STARS[index] - Vector2(2, 0), Vector2(6, 2)), Color(color, 0.45))
	for lane: int in range(3):
		var progress := fposmod(_time * (0.24 + lane * 0.09) + lane * 0.37, 1.0)
		var dir: float = 1.0 if lane % 2 == 0 else -1.0
		var hx: float = lerpf(444.0, 534.0, progress if dir > 0.0 else 1.0 - progress)
		var hy: float = 96.0 + float(lane) * 20.0
		var car_col: Color = TavernTheme.CYAN if dir > 0.0 else TavernTheme.NEON_PINK
		draw_rect(Rect2(Vector2(roundf(hx), hy), Vector2(8, 2)), Color(car_col, 0.75))
		draw_rect(Rect2(Vector2(roundf(hx + (6.0 if dir > 0.0 else 0.0)), hy), Vector2(2, 2)), Color.WHITE)


func _draw_steam() -> void:
	# 右侧赛博猫头蒸馏塔：营业时上升电光青与霓虹粉等离子气泡，停业时降至微弱待机呼吸。
	var bubble_count := 8 if _business_open else 2
	for i: int in range(bubble_count):
		var speed := 0.42 if _business_open else 0.14
		var age := fposmod(_time * speed + i * 0.25, 1.0)
		var x := 882 + (6 if _business_open else 2) * sin(age * TAU + _time * 1.9)
		var center := Vector2(x, 74 - age * (46 if _business_open else 18)).round()
		var col := (TavernTheme.CYAN if i % 2 == 0 else TavernTheme.NEON_PINK) if _business_open else TavernTheme.BRASS
		draw_rect(Rect2(center, Vector2(4, 4)), Color(col.lightened(0.25), (0.55 if _business_open else 0.22) * sin(age * PI)))

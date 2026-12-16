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
const WINDOW_ARCH_X_MIN := 426.0
const WINDOW_ARCH_X_MAX := 538.0
const MONORAIL_PERIOD := 16.0
const MONORAIL_DURATION := 5.2
const SHOOTING_STAR_PERIOD := 11.0
const SHOOTING_STAR_DURATION := 0.75
const STARS: Array[Vector2] = [Vector2(408, 56), Vector2(446, 48), Vector2(486, 62),
	Vector2(522, 52), Vector2(554, 66), Vector2(430, 88), Vector2(538, 92)]

var _lighting := ShaderMaterial.new()
var _night: float = 1.0
var _target: float = 1.0
var _time: float = 0.0
var _booths: Dictionary[StringName, Vector2] = {}
var _business_open: bool = true
var _weather: String = "clear"
var _menu_colors: Array[Color] = [Color("e0a43a")]
var _reputation_rank: int = 0
var _honored_tavern: bool = false
var _stage_mic_unlocked: bool = false
var _bgm_playing: bool = true
var _bgm_track: int = 0
var _bursts: Array[Dictionary] = []


func sync_hall_showcase(colors: Array[Color], rep_rank: int, honored: bool) -> void:
	var next_colors: Array[Color] = colors.duplicate() if not colors.is_empty() else [Color("e0a43a")]
	if _menu_colors == next_colors and _reputation_rank == rep_rank and _honored_tavern == honored:
		return
	_menu_colors = next_colors
	_reputation_rank = rep_rank
	_honored_tavern = honored
	queue_redraw()


func has_golden_trophy() -> bool:
	return _honored_tavern or _reputation_rank > 0


func sync_stage_mic(unlocked: bool) -> void:
	if _stage_mic_unlocked == unlocked:
		return
	_stage_mic_unlocked = unlocked
	queue_redraw()


func has_stage_mic() -> bool:
	return _stage_mic_unlocked


func sync_jukebox_state(playing: bool, track_idx: int) -> void:
	var clamped_t := posmod(track_idx, 3)
	if _bgm_playing == playing and _bgm_track == clamped_t:
		return
	_bgm_playing = playing
	_bgm_track = clamped_t
	queue_redraw()


func is_jukebox_visualizing() -> bool:
	return _business_open and _bgm_playing


func jukebox_visualizer_track() -> int:
	return _bgm_track


func showcase_drink_colors() -> Array[Color]:
	return _menu_colors.duplicate()


func active_burst_count() -> int:
	return _bursts.size()


func spawn_hall_burst(origin: Vector2, kind: String = "heart") -> void:
	var count := 5 if kind == "heart" else 6
	for idx: int in count:
		var spread := float(idx) - float(count - 1) * 0.5
		var col := (TavernTheme.CORAL if idx % 2 == 0 else TavernTheme.GOLD) if kind == "heart" else (
			TavernTheme.GOLD if idx % 2 == 0 else Color.WHITE
		)
		_bursts.append({
			"pos": origin + Vector2(spread * 9.0, -float(idx % 2) * 5.0),
			"vel": Vector2(spread * 11.0, -24.0 - float(idx % 3) * 7.0),
			"left": 0.95,
			"max": 0.95,
			"kind": kind,
			"color": col,
		})
	if _bursts.size() > 24:
		_bursts = _bursts.slice(_bursts.size() - 24)
	queue_redraw()


func set_weather(weather_id: String) -> void:
	if _weather == weather_id:
		return
	_weather = weather_id
	queue_redraw()


func get_weather() -> String:
	return _weather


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


func is_monorail_passing() -> bool:
	return fposmod(_time, MONORAIL_PERIOD) < MONORAIL_DURATION


func monorail_head_x() -> float:
	if not is_monorail_passing():
		return WINDOW_ARCH_X_MIN
	var t_norm := clampf(fposmod(_time, MONORAIL_PERIOD) / MONORAIL_DURATION, 0.0, 1.0)
	return lerpf(WINDOW_ARCH_X_MIN - 14.0, WINDOW_ARCH_X_MAX + 54.0, t_norm)


func is_shooting_star_visible() -> bool:
	return _night > 0.45 and _weather != "rain" and fposmod(_time + 3.4, SHOOTING_STAR_PERIOD) < SHOOTING_STAR_DURATION


func has_counter_shimmer() -> bool:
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
	_step_bursts(delta)
	_night = move_toward(_night, _target, delta / FADE_SECONDS)
	_lighting.set_shader_parameter(&"night", _night)
	queue_redraw()


func _step_bursts(delta: float) -> bool:
	if _bursts.is_empty():
		return false
	for b_idx: int in range(_bursts.size() - 1, -1, -1):
		var b: Dictionary = _bursts[b_idx]
		var next_left := float(b["left"]) - delta
		if next_left <= 0.0:
			_bursts.remove_at(b_idx)
		else:
			b["left"] = next_left
			var vel: Vector2 = b["vel"] as Vector2
			b["pos"] = (b["pos"] as Vector2) + vel * delta
			b["vel"] = Vector2(vel.x * 0.94, vel.y * 0.96)
	return true


func _process(delta: float) -> void:
	var had_bursts := _step_bursts(delta)
	# 烛光由着色器连续更新，像素动画只需每秒十二帧。
	var previous_frame := floori(_time * DETAIL_FPS)
	_time += delta
	var elapsed_frames := floori(_time * DETAIL_FPS) - previous_frame
	if (elapsed_frames <= 0 and not had_bursts) or not is_visible_in_tree():
		return
	if _night != _target and elapsed_frames > 0:
		_night = move_toward(_night, _target, elapsed_frames / (DETAIL_FPS * FADE_SECONDS))
		_lighting.set_shader_parameter(&"night", _night)
	queue_redraw()


func _draw() -> void:
	# 保留演员和研发按钮前方的视野。陈列与摆件不接收输入。
	_draw_shelves()
	_draw_tools()
	_draw_sky()
	_draw_steam()
	_draw_bursts()
	for center: Vector2 in _booths.values():
		draw_set_transform(center + Vector2(0, 8), 0.0, Vector2(1, 0.26))
		draw_circle(Vector2.ZERO, 25.0, Color("27133344"))
		draw_set_transform(Vector2.ZERO)


func _draw_shelves() -> void:
	if not _business_open:
		return
	# 底图已精绘左右四层暖光酒架（x 左: 110..256, x 右: 706..852），此处仅叠加节制的像素瓶身流光点，不压挡霓虹猫头灯。
	for side: int in [0, 1]:
		var base_x: int = 116 if side == 0 else 712
		for row: int in range(3):
			var y: int = 86 + row * 36
			for col: int in range(6):
				var cx := Vector2(base_x + col * 24, y)
				var gleam := 1.0 - absf(fposmod(_time * 1.1 + cx.x * 0.015 + float(row) * 1.7, 9.0) - 4.5) * 4.5
				if gleam > 0.0:
					draw_rect(Rect2(cx, Vector2(2, 4)), Color(1.0, 0.95, 0.78, gleam * 0.72))


func _prop(tex: Texture2D, base: Vector2, height: int, tint: Color) -> void:
	var width := roundf(float(height * tex.get_width()) / tex.get_height())
	draw_texture_rect(tex, Rect2(base - Vector2(roundf(width * 0.5), height), Vector2(width, height)), false, tint)


func _draw_tools() -> void:
	var base_tint := Color.WHITE if _business_open else Color(0.75, 0.77, 0.88, 1.0)
	var tint := base_tint.lerp(Color("f4e2ff"), _night * (0.35 if _business_open else 0.16))
	# 轻巧沥水软垫与适中比例吧台器具陈列（落在桃花心木台面 y=236 上，避开双工位 neko=440 与 worker=546）
	for mat_rect: Rect2 in [Rect2(138, 232, 108, 8), Rect2(704, 232, 92, 8)]:
		draw_rect(mat_rect.grow(1.0), Color("120e24"))
		draw_rect(mat_rect, Color("241822") if _business_open else Color("191620"))
		draw_rect(Rect2(mat_rect.position + Vector2(2, 1), Vector2(mat_rect.size.x - 4, 1)), TavernTheme.BRASS)
	_prop(MINT, Vector2(158, 235), 28, tint)
	_prop(BOTTLES[0], Vector2(190, 235), 40, tint)
	_prop(BOTTLES[3], Vector2(222, 235), 38, tint)
	if has_golden_trophy():
		_draw_golden_trophy(Vector2(256.0, 235.0))
	if has_stage_mic():
		_draw_vintage_stage_mic(Vector2(308.0, 235.0))
	_draw_jukebox_visualizer(Vector2(675.0, 235.0))
	_prop(SHAKER, Vector2(728, 235), 40, tint)
	_prop(GLASS, Vector2(762, 235), 28, tint)
	_prop(GLASS, Vector2(784, 235), 28, tint)
	_draw_counter_shimmer()
	if _business_open and not _menu_colors.is_empty():
		for g_idx: int in 2:
			var gx := 762.0 + float(g_idx) * 22.0
			var g_col: Color = _menu_colors[g_idx % _menu_colors.size()]
			draw_rect(Rect2(Vector2(gx - 6.0, 215.0), Vector2(12.0, 4.0)), Color(g_col, 0.90))
			draw_rect(Rect2(Vector2(gx - 4.0, 219.0), Vector2(8.0, 2.0)), Color(g_col.darkened(0.15), 0.92))
			draw_rect(Rect2(Vector2(gx - 6.0, 214.0), Vector2(12.0, 1.0)), g_col.lightened(0.45))
			var f_age := fposmod(_time * 0.9 + float(g_idx) * 0.45, 1.0)
			var fy := roundf(206.0 - f_age * 7.0)
			var fx := roundf(gx - 1.0 + sin(f_age * TAU) * 1.0)
			draw_rect(Rect2(Vector2(fx, fy), Vector2(2.0, 2.0)), Color(g_col.lightened(0.42), (1.0 - f_age) * 0.72))


func _draw_golden_trophy(base: Vector2) -> void:
	var b := base.round()
	var out := Color("120e24")
	# 像素胡桃木奖杯底座 + 烫金双耳名店金杯
	draw_rect(Rect2(b + Vector2(-8, -6), Vector2(16, 6)), out)
	draw_rect(Rect2(b + Vector2(-6, -5), Vector2(12, 4)), Color("4a271f"))
	draw_rect(Rect2(b + Vector2(-4, -10), Vector2(8, 4)), out)
	draw_rect(Rect2(b + Vector2(-2, -10), Vector2(4, 4)), TavernTheme.BRASS)
	draw_rect(Rect2(b + Vector2(-8, -22), Vector2(16, 12)), out)
	draw_rect(Rect2(b + Vector2(-10, -20), Vector2(20, 6)), out)
	draw_rect(Rect2(b + Vector2(-8, -19), Vector2(16, 4)), TavernTheme.BRASS)
	draw_rect(Rect2(b + Vector2(-6, -21), Vector2(12, 10)), TavernTheme.GOLD)
	draw_rect(Rect2(b + Vector2(-4, -20), Vector2(3, 6)), Color.WHITE)
	var pulse := 0.45 + 0.55 * sin(_time * 3.4)
	if pulse > 0.62:
		draw_rect(Rect2(b + Vector2(6, -26), Vector2(2, 6)), Color(Color.WHITE, pulse))
		draw_rect(Rect2(b + Vector2(4, -24), Vector2(6, 2)), Color(TavernTheme.GOLD, pulse))


func _draw_vintage_stage_mic(base: Vector2) -> void:
	var b := base.round()
	var out := Color("120e24")
	var live := is_jukebox_visualizing()
	var ear_col := (TavernTheme.CYAN if _bgm_track == 0 else (TavernTheme.GOLD if _bgm_track == 1 else TavernTheme.NEON_PINK)) if live else TavernTheme.BRASS
	if live:
		var halo_a := (0.12 + 0.08 * sin(_time * 2.8)) * (0.45 + 0.55 * _night)
		draw_rect(Rect2(b + Vector2(-10, -38), Vector2(20, 38)), Color(ear_col.lightened(0.2), halo_a))
	# 复古黄铜底座与立杆（x = b.x-7..b.x+7, y = b.y-36..b.y）
	draw_rect(Rect2(b + Vector2(-7, -4), Vector2(14, 4)), out)
	draw_rect(Rect2(b + Vector2(-5, -3), Vector2(10, 2)), TavernTheme.BRASS)
	draw_rect(Rect2(b + Vector2(-2, -24), Vector2(4, 20)), out)
	draw_rect(Rect2(b + Vector2(-1, -24), Vector2(2, 20)), TavernTheme.GOLD if live else TavernTheme.BRASS)
	# 银网电容麦头与赛博猫耳灯环
	draw_rect(Rect2(b + Vector2(-5, -34), Vector2(10, 10)), out)
	draw_rect(Rect2(b + Vector2(-6, -37), Vector2(4, 3)), out)
	draw_rect(Rect2(b + Vector2(2, -37), Vector2(4, 3)), out)
	draw_rect(Rect2(b + Vector2(-5, -36), Vector2(2, 2)), ear_col)
	draw_rect(Rect2(b + Vector2(3, -36), Vector2(2, 2)), TavernTheme.NEON_PINK if live else TavernTheme.BRASS)
	draw_rect(Rect2(b + Vector2(-3, -33), Vector2(6, 8)), Color("d8e2f0") if live else Color("96a0b5"))
	draw_rect(Rect2(b + Vector2(-3, -30), Vector2(6, 1)), out)
	draw_rect(Rect2(b + Vector2(-3, -28), Vector2(6, 1)), ear_col)


func _draw_jukebox_visualizer(base: Vector2) -> void:
	var b := base.round()
	var active := is_jukebox_visualizing()
	var out := Color("120e24")
	var frame_col := TavernTheme.BRASS if active else TavernTheme.RIM
	# 赛博猫耳迷你点唱机机身（x = b.x-16..b.x+16, y = b.y-26..b.y）
	draw_rect(Rect2(b + Vector2(-16, -24), Vector2(32, 24)), out)
	draw_rect(Rect2(b + Vector2(-14, -28), Vector2(6, 4)), out)
	draw_rect(Rect2(b + Vector2(8, -28), Vector2(6, 4)), out)
	draw_rect(Rect2(b + Vector2(-12, -26), Vector2(2, 2)), TavernTheme.CYAN if active else frame_col)
	draw_rect(Rect2(b + Vector2(10, -26), Vector2(2, 2)), TavernTheme.NEON_PINK if active else frame_col)
	draw_rect(Rect2(b + Vector2(-14, -22), Vector2(28, 20)), Color("1a1430"))
	draw_rect(Rect2(b + Vector2(-14, -22), Vector2(28, 20)), frame_col, false, 1.0)
	draw_rect(Rect2(b + Vector2(-12, -20), Vector2(24, 14)), Color("0d1022"))
	# 5 段整像素霓虹频谱柱（随三首曲目呈现差异化色彩与波形，静音/歇业回落 2px 待机线）
	var primary_col := TavernTheme.CYAN if _bgm_track == 0 else (TavernTheme.GOLD if _bgm_track == 1 else TavernTheme.SAGE)
	var accent_col := TavernTheme.NEON_PINK if _bgm_track == 0 else (TavernTheme.CORAL if _bgm_track == 1 else TavernTheme.CYAN)
	for bar_i: int in 5:
		var bx := b.x - 11.0 + float(bar_i) * 5.0
		var bar_h := 2.0
		if active:
			var speed := 3.4 if _bgm_track == 0 else (5.2 if _bgm_track == 1 else 4.1)
			var wave := 0.5 + 0.5 * sin(_time * speed + float(bar_i) * (1.15 if _bgm_track != 2 else 1.85))
			bar_h = float(2 + roundi(wave * 5.0) * 2)
		var bar_col := (primary_col if bar_i % 2 == 0 else accent_col) if active else Color("3c4363")
		draw_rect(Rect2(Vector2(bx, b.y - 6.0 - bar_h), Vector2(3.0, bar_h)), bar_col)
		if active and bar_h >= 8.0:
			draw_rect(Rect2(Vector2(bx, b.y - 6.0 - bar_h), Vector2(3.0, 2.0)), Color.WHITE)
	if active:
		var note_age := fposmod(_time * 0.65, 1.0)
		var nx := roundf(b.x - 2.0 + sin(note_age * TAU) * 4.0)
		var ny := roundf(b.y - 30.0 - note_age * 10.0)
		var n_col := Color(primary_col.lightened(0.25), (1.0 - note_age) * 0.85)
		draw_rect(Rect2(Vector2(nx, ny), Vector2(2.0, 6.0)), n_col)
		draw_rect(Rect2(Vector2(nx - 2.0, ny + 4.0), Vector2(4.0, 2.0)), n_col)
		draw_rect(Rect2(Vector2(nx + 2.0, ny), Vector2(2.0, 2.0)), n_col)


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
	_draw_window_monorail_and_meteor()
	# 全景猫头拱窗外实时天气同步（x=414..552, y=50..146）
	if _weather == "rain":
		for r_i: int in 14:
			var r_prog := fposmod(_time * (1.4 + float(r_i % 3) * 0.25) + float(r_i) * 0.19, 1.0)
			var rx := roundf(418.0 + fposmod(float(r_i * 23) + r_prog * 12.0, 128.0))
			var ry := roundf(lerpf(52.0, 142.0, r_prog))
			var r_col := TavernTheme.CYAN.lightened(0.3) if r_i % 3 != 0 else TavernTheme.NEON_PINK.lightened(0.35)
			draw_rect(Rect2(Vector2(rx, ry), Vector2(2.0, 4.0)), Color(r_col, 0.48))
			if r_i % 4 == 0:
				var bead_y := roundf(lerpf(56.0, 144.0, fposmod(_time * 0.22 + float(r_i) * 0.31, 1.0)))
				draw_rect(Rect2(Vector2(426.0 + float(r_i * 8), bead_y), Vector2(2.0, 2.0)), Color(Color.WHITE, 0.55))
	elif _weather == "firefly":
		for f_i: int in 7:
			var phase := _time * (0.7 + float(f_i % 3) * 0.15) + float(f_i * 5)
			var pulse := 0.5 + 0.5 * sin(phase * 2.4)
			var fx := roundf(422.0 + float(f_i * 19) + sin(phase) * 6.0)
			var fy := roundf(62.0 + float((f_i * 29) % 72) + cos(phase * 1.2) * 5.0)
			var f_col := TavernTheme.GOLD if f_i % 2 == 0 else TavernTheme.CYAN
			draw_rect(Rect2(Vector2(fx, fy), Vector2(2.0, 2.0)), Color(f_col.lightened(0.25), 0.35 + 0.55 * pulse))


func _draw_window_monorail_and_meteor() -> void:
	# 远景高架轻轨桥线（严格限制在猫头拱窗净空 x=426..538, y=132）
	var rail_alpha := 0.16 + 0.22 * _night
	draw_rect(Rect2(Vector2(WINDOW_ARCH_X_MIN, 132.0), Vector2(WINDOW_ARCH_X_MAX - WINDOW_ARCH_X_MIN, 1.0)), Color(TavernTheme.CYAN, rail_alpha))
	if is_monorail_passing():
		var head_x := monorail_head_x()
		for car_i: int in 4:
			var car_right := roundf(head_x - float(car_i) * 14.0)
			var car_left := car_right - 12.0
			var clip_l := maxf(WINDOW_ARCH_X_MIN, car_left)
			var clip_r := minf(WINDOW_ARCH_X_MAX, car_right)
			if clip_r - clip_l >= 2.0:
				draw_rect(Rect2(Vector2(clip_l, 127.0), Vector2(clip_r - clip_l, 4.0)), Color("1b2142", 0.92))
				var win_l := maxf(WINDOW_ARCH_X_MIN, car_left + 2.0)
				var win_r := minf(WINDOW_ARCH_X_MAX, car_right - 2.0)
				if win_r - win_l >= 2.0:
					var w_col := TavernTheme.CYAN if car_i == 0 else TavernTheme.GOLD
					draw_rect(Rect2(Vector2(win_l, 128.0), Vector2(win_r - win_l, 2.0)), Color(w_col.lightened(0.2), 0.88))
				if car_i == 0 and car_right >= WINDOW_ARCH_X_MIN + 2.0 and car_right <= WINDOW_ARCH_X_MAX:
					draw_rect(Rect2(Vector2(car_right - 2.0, 128.0), Vector2(2.0, 2.0)), Color.WHITE)
	if is_shooting_star_visible():
		var m_prog := clampf(fposmod(_time + 3.4, SHOOTING_STAR_PERIOD) / SHOOTING_STAR_DURATION, 0.0, 1.0)
		var mx := roundf(lerpf(518.0, 444.0, m_prog))
		var my := roundf(lerpf(56.0, 80.0, m_prog))
		var m_alpha := sin(m_prog * PI) * 0.90
		draw_rect(Rect2(Vector2(mx, my), Vector2(2.0, 2.0)), Color(Color.WHITE, m_alpha))
		draw_rect(Rect2(Vector2(minf(WINDOW_ARCH_X_MAX - 2.0, mx + 3.0), my - 1.0), Vector2(3.0, 2.0)), Color(TavernTheme.CYAN.lightened(0.35), m_alpha * 0.65))
		draw_rect(Rect2(Vector2(minf(WINDOW_ARCH_X_MAX - 2.0, mx + 7.0), my - 2.0), Vector2(2.0, 1.0)), Color(TavernTheme.NEON_PINK.lightened(0.35), m_alpha * 0.42))


func _draw_counter_shimmer() -> void:
	if not _business_open:
		return
	# 左右琥珀桃花心木吧台面（避开中央立牌与双工位 384..580）整像素柔和霓虹倒影
	var lead_col: Color = _menu_colors[0] if not _menu_colors.is_empty() else TavernTheme.GOLD
	var sh_spots: Array[float] = [152.0, 206.0, 286.0, 344.0, 608.0, 650.0, 744.0, 790.0]
	for idx: int in sh_spots.size():
		var wave := 0.5 + 0.5 * sin(_time * 2.1 + float(idx) * 1.35)
		if wave < 0.35:
			continue
		var sx := sh_spots[idx]
		var s_col := (TavernTheme.CYAN if idx % 3 == 1 else lead_col.lightened(0.28))
		var s_alpha := (wave - 0.35) * 0.52 * (0.45 + 0.55 * _night)
		draw_rect(Rect2(Vector2(sx, 237.0), Vector2(6.0 if idx % 2 == 0 else 4.0, 2.0)), Color(s_col, s_alpha))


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


func _draw_bursts() -> void:
	for b: Dictionary in _bursts:
		var p := (b["pos"] as Vector2).round()
		var ratio := clampf(float(b["left"]) / maxf(0.01, float(b["max"])), 0.0, 1.0)
		var col := Color(b["color"] as Color, ratio)
		if str(b["kind"]) == "heart":
			draw_rect(Rect2(p + Vector2(-4, -3), Vector2(3, 2)), col)
			draw_rect(Rect2(p + Vector2(1, -3), Vector2(3, 2)), col)
			draw_rect(Rect2(p + Vector2(-4, -1), Vector2(8, 2)), col)
			draw_rect(Rect2(p + Vector2(-2, 1), Vector2(4, 2)), col)
			draw_rect(Rect2(p + Vector2(-1, 3), Vector2(2, 1)), col)
		else:
			draw_rect(Rect2(p + Vector2(-1, -4), Vector2(2, 8)), col)
			draw_rect(Rect2(p + Vector2(-4, -1), Vector2(8, 2)), col)
			draw_rect(Rect2(p + Vector2(-1, -1), Vector2(2, 2)), Color(Color.WHITE, ratio))

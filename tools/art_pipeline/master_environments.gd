extends SceneTree

## 赛博拟猫四大环境像素母版精修流水线（Godot 4.7.2 无头运行）：
## 1. 读取高精像素原画底图，按各场景精确逻辑坐标契约（门洞、吧台遮挡面、工位锚点、店长猫热区、朋友圈 3:2 裁切框）对齐采样；
## 2. 执行自适应调色板量化去噪、绿幕去溢色抠像、#120E24 1px 硬轮廓描边及整数倍近邻放大，彻底消除 JPEG 噪点与模糊半透明边；
## 3. 同步提取室外立面夜间自发光遮罩 frontage_lights.png。

const OUTLINE := Color("120e24")

var _raw_dir: String = ""


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--raw-dir="):
			_raw_dir = arg.trim_prefix("--raw-dir=").strip_edges().replace("\\", "/")
	if _raw_dir.is_empty():
		push_error("缺少 --raw-dir=<目录> 参数")
		quit(1)
		return

	var ok := true
	ok = _master_outdoor_frontage() and ok
	ok = _master_cat_bar_hall() and ok
	ok = _master_research_counter() and ok
	ok = _master_station_postcard() and ok
	if ok:
		print("环境像素母版精修完成：outdoor_frontage / frontage_lights / cat_bar_hall / research_counter / station_postcard")
		quit(0)
	else:
		quit(1)


func _find_raw_file(prefix: String) -> String:
	var dir := DirAccess.open(_raw_dir)
	if dir == null:
		return ""
	var best := ""
	for f: String in dir.get_files():
		if f.begins_with(prefix) and (f.ends_with(".jpg") or f.ends_with(".png") or f.ends_with(".jpeg")):
			if f > best:
				best = f
	return _raw_dir.path_join(best) if not best.is_empty() else ""


func _sample_box(src: Image, u0: float, v0: float, u1: float, v1: float) -> Color:
	var w := src.get_width()
	var h := src.get_height()
	var x0 := clampi(int(floor(u0 * float(w))), 0, w - 1)
	var x1 := clampi(int(ceil(u1 * float(w))) - 1, x0, w - 1)
	var y0 := clampi(int(floor(v0 * float(h))), 0, h - 1)
	var y1 := clampi(int(ceil(v1 * float(h))) - 1, y0, h - 1)
	# 取盒内中位亮度像素以保留像素硬边、避免双线性糊边与 JPEG 振铃噪点
	var samples: Array[Color] = []
	var step_x := maxi(1, (x1 - x0 + 1) / 3)
	var step_y := maxi(1, (y1 - y0 + 1) / 3)
	var yy := y0
	while yy <= y1:
		var xx := x0
		while xx <= x1:
			samples.append(src.get_pixel(xx, yy))
			xx += step_x
		yy += step_y
	if samples.is_empty():
		return src.get_pixel(clampi((x0 + x1) / 2, 0, w - 1), clampi((y0 + y1) / 2, 0, h - 1))
	samples.sort_custom(func(a: Color, b: Color) -> bool:
		return (a.r * 0.299 + a.g * 0.587 + a.b * 0.114) < (b.r * 0.299 + b.g * 0.587 + b.b * 0.114))
	return samples[samples.size() / 2]


func _quantize_color(c: Color, levels: float = 18.0) -> Color:
	if c.a < 0.5:
		return Color(0, 0, 0, 0)
	var r := roundf(c.r * levels) / levels
	var g := roundf(c.g * levels) / levels
	var b := roundf(c.b * levels) / levels
	# 将极暗色统一吸附至项目标准深紫黑轮廓色 #120e24
	if r + g + b < 0.22:
		return OUTLINE
	return Color(clampf(r, 0.0, 1.0), clampf(g, 0.0, 1.0), clampf(b, 0.0, 1.0), 1.0)


func _despeckle(img: Image) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var out := img.duplicate() as Image
	for y: int in range(1, h - 1):
		for x: int in range(1, w - 1):
			var c := img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var same := 0
			var best_neighbor := c
			var best_dist := 999.0
			var neighbors: Array[Color] = [
				img.get_pixel(x - 1, y),
				img.get_pixel(x + 1, y),
				img.get_pixel(x, y - 1),
				img.get_pixel(x, y + 1),
			]
			for n: Color in neighbors:
				if n.a < 0.5:
					continue
				var d := absf(c.r - n.r) + absf(c.g - n.g) + absf(c.b - n.b)
				if d < 0.11:
					same += 1
				if d < best_dist:
					best_dist = d
					best_neighbor = n
			if same == 0 and best_dist < 0.32:
				out.set_pixel(x, y, best_neighbor)
	return out


func _scale_nearest(src: Image, factor: int) -> Image:
	var w := src.get_width()
	var h := src.get_height()
	var dst := Image.create_empty(w * factor, h * factor, false, Image.FORMAT_RGBA8)
	for y: int in h:
		for x: int in w:
			var col := src.get_pixel(x, y)
			for dy: int in factor:
				for dx: int in factor:
					dst.set_pixel(x * factor + dx, y * factor + dy, col)
	return dst


func _is_chroma_green(c: Color) -> bool:
	return c.g > 0.48 and c.g > c.r * 1.32 and c.g > c.b * 1.28


func _master_outdoor_frontage() -> bool:
	var raw_path := _find_raw_file("raw_outdoor_frontage")
	if raw_path.is_empty():
		push_error("未找到 raw_outdoor_frontage 原图")
		return false
	var src := Image.load_from_file(raw_path)
	if src == null:
		push_error("加载 raw_outdoor_frontage 失败")
		return false

	var tw := 352
	var th := 176
	var img := Image.create_empty(tw, th, false, Image.FORMAT_RGBA8)

	# 水平裁剪 u_x = 0.070..0.940 使左滑门精确落入 DOOR_RECT(40,37,56,136)，右开放吧台落入 x=122..328
	var ux0 := 0.070
	var ux_span := 0.870

	for y: int in th:
		for x: int in tw:
			var u0 := ux0 + (float(x) / float(tw)) * ux_span
			var u1 := ux0 + (float(x + 1) / float(tw)) * ux_span
			var v0 := 0.0
			var v1 := 0.0
			# y < 65（屋顶、猫耳、NEKO BAR 招牌及紫粉横梁）全宽统一线性采样；
			# y >= 65 以 x=129 吧台左立柱为自然分界：左侧滑门与招财猫霓虹灯 100% 原比例竖直不剪切，右侧雨篷与酒架对齐 COUNTER_SURFACE_Y=125
			var v_full_a := 0.035 + (float(y) / float(th)) * (0.916 - 0.035)
			var v_full_b := 0.035 + (float(y + 1) / float(th)) * (0.916 - 0.035)
			if y < 73 or x < 129 or x > 327:
				v0 = v_full_a
				v1 = v_full_b
			elif y < 93:
				var v_split := 0.035 + (73.0 / float(th)) * (0.916 - 0.035)
				v0 = lerpf(v_split, 0.580, float(y - 73) / 20.0)
				v1 = lerpf(v_split, 0.580, float(y + 1 - 73) / 20.0)
			elif y < 124:
				v0 = lerpf(0.580, 0.764, float(y - 93) / 31.0)
				v1 = lerpf(0.580, 0.764, float(y + 1 - 93) / 31.0)
			else:
				v0 = lerpf(0.764, 0.916, float(y - 124) / 52.0)
				v1 = lerpf(0.764, 0.916, float(y + 1 - 124) / 52.0)
			var raw_c := _sample_box(src, u0, v0, u1, v1)
			if _is_chroma_green(raw_c):
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			else:
				# 抑制边缘残余绿溢色
				if raw_c.g > maxf(raw_c.r, raw_c.b) + 0.07:
					raw_c.g = maxf(raw_c.r, raw_c.b)
				img.set_pixel(x, y, _quantize_color(raw_c, 16.0))

	# 清除前吧台木饰面上的高脚凳残影，绘成干净精致的赛博胡桃木+黄铜护脚镶板与发光猫爪徽章 (x=134..322, y=124..175)
	_paint_clean_cyber_counter_front(img)

	# 连通域清理孤立绿幕噪点 + 围绕透明天际线勾勒干净 1px #120E24 轮廓线
	img = _despeckle(img)
	_clean_alpha_islands_and_outline(img)

	# 生成夜间霓虹发光遮罩 frontage_lights.png (352×176)
	var lights := Image.create_empty(tw, th, false, Image.FORMAT_RGBA8)
	for y: int in th:
		for x: int in tw:
			var c := img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var max_c := maxf(c.r, maxf(c.g, c.b))
			var min_c := minf(c.r, minf(c.g, c.b))
			var sat := (max_c - min_c) / maxf(0.001, max_c)
			var is_cyan := c.b > 0.58 and c.g > 0.52 and sat > 0.30
			var is_pink := c.r > 0.62 and c.b > 0.48 and c.r > c.g * 1.25
			var is_amber := (x >= 134 and x <= 322 and y >= 88 and y <= 123 and c.r > 0.68 and c.g > 0.42)
			if is_cyan or is_pink or is_amber:
				lights.set_pixel(x, y, Color(minf(1.0, c.r * 1.12), minf(1.0, c.g * 1.12), minf(1.0, c.b * 1.12), 0.92))

	var p1 := ProjectSettings.globalize_path("res://assets/tavern/outdoor_frontage.png")
	var p2 := ProjectSettings.globalize_path("res://assets/tavern/street_props/frontage_lights.png")
	return img.save_png(p1) == OK and lights.save_png(p2) == OK


func _paint_clean_cyber_counter_front(img: Image) -> void:
	var wood_dark := Color("2b1922")
	var wood_mid := Color("46282a")
	var wood_light := Color("693d34")
	var brass := Color("d49a45")
	var brass_hi := Color("ffe08a")
	var brass_lo := Color("784d22")
	var cyan := Color("35f2ff")
	var cyan_dim := Color("196d8a")
	var slate_base := Color("1c2036")

	# 吧台木台面顶沿 (x=130..325, y=124..129)
	for x: int in range(130, 326):
		img.set_pixel(x, 124, OUTLINE)
		img.set_pixel(x, 125, brass_hi if x % 24 < 20 else brass)
		img.set_pixel(x, 126, wood_light)
		img.set_pixel(x, 127, wood_mid)
		img.set_pixel(x, 128, OUTLINE)
		img.set_pixel(x, 129, cyan if (x >= 136 and x <= 319 and (x - 136) % 46 < 38) else cyan_dim)
		img.set_pixel(x, 130, OUTLINE)

	# 四格胡桃木赛博护板 + 黄铜立柱 + 中央发光猫爪印章 (x=132..323, y=131..175)
	for y: int in range(131, 176):
		for x: int in range(132, 324):
			if y >= 172:
				img.set_pixel(x, y, OUTLINE if y == 175 else slate_base)
			elif y == 168 or y == 169:
				# 连续黄铜踏脚横杆
				img.set_pixel(x, y, brass_hi if y == 168 else brass_lo)
			else:
				img.set_pixel(x, y, wood_dark if (y < 134 or y > 165) else wood_mid)

	var panel_xs: Array[int] = [138, 184, 230, 276]
	for px: int in panel_xs:
		for y: int in range(135, 165):
			for x: int in range(px, px + 40):
				if x == px or x == px + 39 or y == 135 or y == 164:
					img.set_pixel(x, y, OUTLINE)
				elif x == px + 1 or y == 136:
					img.set_pixel(x, y, wood_light)
				elif x == px + 38 or y == 163:
					img.set_pixel(x, y, wood_dark)
				else:
					img.set_pixel(x, y, wood_mid if (y + x / 6) % 5 != 0 else wood_dark.lerp(wood_mid, 0.55))

	# 立柱铆钉
	for post_x: int in [133, 180, 226, 272, 319]:
		for y: int in range(131, 172):
			img.set_pixel(post_x, y, brass_lo)
			img.set_pixel(post_x + 1, y, brass)
			img.set_pixel(post_x + 2, y, wood_dark)
		for ry: int in [135, 163]:
			img.set_pixel(post_x + 1, ry, brass_hi)

	# 中央发光赛博猫肉垫徽章 (中心 x=227, y=150)
	var cx := 227
	var cy := 150
	for dy: int in range(-9, 10):
		for dx: int in range(-9, 10):
			var d2 := dx * dx + dy * dy
			if d2 <= 81 and d2 >= 58:
				img.set_pixel(cx + dx, cy + dy, brass if d2 < 72 else OUTLINE)
			elif d2 < 58:
				img.set_pixel(cx + dx, cy + dy, Color("161a32"))
	# 掌垫与三趾青光像素
	for pt: Vector2i in [
		Vector2i(-1, 2), Vector2i(0, 2), Vector2i(1, 2),
		Vector2i(-2, 3), Vector2i(-1, 3), Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3),
		Vector2i(-2, 4), Vector2i(-1, 4), Vector2i(0, 4), Vector2i(1, 4), Vector2i(2, 4),
		Vector2i(-4, -2), Vector2i(-3, -2), Vector2i(-4, -1),
		Vector2i(0, -4), Vector2i(1, -4), Vector2i(0, -3),
		Vector2i(4, -2), Vector2i(3, -2), Vector2i(4, -1),
	]:
		img.set_pixel(cx + pt.x, cy + pt.y, cyan)


func _clean_alpha_islands_and_outline(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	# 移除小于 5 像素的悬浮孤点
	var copy := img.duplicate() as Image
	for y: int in h:
		for x: int in w:
			if copy.get_pixel(x, y).a < 0.5:
				continue
			var count := 0
			for dy: int in range(-1, 2):
				for dx: int in range(-1, 2):
					if dx == 0 and dy == 0:
						continue
					var nx := x + dx
					var ny := y + dy
					if nx >= 0 and nx < w and ny >= 0 and ny < h and copy.get_pixel(nx, ny).a > 0.5:
						count += 1
			if count <= 1:
				img.set_pixel(x, y, Color(0, 0, 0, 0))

	# 对所有与透明像素相邻的不透明边界统一赋予 1px #120E24 硬描边
	var ref := img.duplicate() as Image
	for y: int in h:
		for x: int in w:
			if ref.get_pixel(x, y).a < 0.5:
				continue
			var touches_air := false
			for offset: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				var nx := x + offset.x
				var ny := y + offset.y
				if nx < 0 or nx >= w or ny < 0:
					if ny < 0:
						touches_air = true
				elif ny < h and ref.get_pixel(nx, ny).a < 0.5:
					touches_air = true
			if touches_air:
				img.set_pixel(x, y, OUTLINE)


func _master_cat_bar_hall() -> bool:
	var raw_path := _find_raw_file("raw_cat_bar_hall")
	if raw_path.is_empty():
		push_error("未找到 raw_cat_bar_hall 原图")
		return false
	var src := Image.load_from_file(raw_path)
	if src == null:
		push_error("加载 raw_cat_bar_hall 失败")
		return false

	var tw := 480
	var th := 270
	var img := Image.create_empty(tw, th, false, Image.FORMAT_RGBA8)
	for y: int in th:
		var v0 := float(y) / float(th)
		var v1 := float(y + 1) / float(th)
		for x: int in tw:
			var u0 := float(x) / float(tw)
			var u1 := float(x + 1) / float(tw)
			img.set_pixel(x, y, _quantize_color(_sample_box(src, u0, v0, u1, v1), 18.0))
	img = _despeckle(img)
	var out_path := ProjectSettings.globalize_path("res://assets/cat_bar/environment/cat_bar_hall_generated.png")
	return img.save_png(out_path) == OK


func _master_research_counter() -> bool:
	var raw_path := _find_raw_file("raw_research_counter")
	if raw_path.is_empty():
		push_error("未找到 raw_research_counter 原图")
		return false
	var src := Image.load_from_file(raw_path)
	if src == null:
		push_error("加载 raw_research_counter 失败")
		return false

	# 先在 418×418 原生整数像素网格对齐采样，再严格 3× 无损近邻放大至 1254×1254（零 Mixel）
	var nw := 418
	var nh := 418
	var native := Image.create_empty(nw, nh, false, Image.FORMAT_RGBA8)
	for ny: int in nh:
		var v0 := 0.0
		var v1 := 0.0
		# ny=167 (src_y=501 -> stage_y=356) 对齐吧台黄铜后沿；店长猫元宝精确落在 stage (800, 292) 热区中心
		if ny <= 167:
			v0 = lerpf(0.045, 0.556, float(ny) / 167.0)
			v1 = lerpf(0.045, 0.556, float(ny + 1) / 167.0)
		else:
			v0 = lerpf(0.556, 0.935, float(ny - 167) / float(nh - 167))
			v1 = lerpf(0.556, 0.935, float(ny + 1 - 167) / float(nh - 167))
		for nx: int in nw:
			var fx0 := float(nx) / float(nw)
			var fx1 := float(nx + 1) / float(nw)
			var shift0 := 0.068 * smoothstep(0.28, 0.64, fx0)
			var shift1 := 0.068 * smoothstep(0.28, 0.64, fx1)
			var u0 := clampf(fx0 + shift0, 0.0, 0.997)
			var u1 := clampf(fx1 + shift1, minf(0.998, u0 + 0.001), 0.999)
			native.set_pixel(nx, ny, _quantize_color(_sample_box(src, u0, v0, u1, v1), 18.0))

	native = _despeckle(native)
	var full := _scale_nearest(native, 3)
	var out_path := ProjectSettings.globalize_path("res://assets/cat_bar/environment/research_counter.png")
	return full.save_png(out_path) == OK


func _master_station_postcard() -> bool:
	var raw_path := _find_raw_file("cyber_neko_station_postcard")
	if raw_path.is_empty():
		push_error("未找到 cyber_neko_station_postcard 原图")
		return false
	var src := Image.load_from_file(raw_path)
	if src == null:
		push_error("加载 cyber_neko_station_postcard 失败")
		return false

	# 截取 16:9 原图中最具叙事张力的 3:1 核心构图带 (v = 0.16..0.76)，使左半 Rect2(4,4,144,96) 同时囊括灯笼站台、发光猫爪牌与夜班列车
	var tw := 300
	var th := 100
	var img := Image.create_empty(tw, th, false, Image.FORMAT_RGBA8)
	for y: int in th:
		var v0 := lerpf(0.16, 0.76, float(y) / float(th))
		var v1 := lerpf(0.16, 0.76, float(y + 1) / float(th))
		for x: int in tw:
			var u0 := float(x) / float(tw)
			var u1 := float(x + 1) / float(tw)
			img.set_pixel(x, y, _quantize_color(_sample_box(src, u0, v0, u1, v1), 18.0))
	img = _despeckle(img)
	var out_path := ProjectSettings.globalize_path("res://assets/cat_bar/ui/station_postcard.png")
	return img.save_png(out_path) == OK

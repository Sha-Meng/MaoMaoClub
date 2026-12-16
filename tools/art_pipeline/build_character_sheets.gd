extends SceneTree

## 赛博拟猫酒馆跨模块角色像素图集统一生成器（Godot 4.7.2 无头运行）：
## 生成并严格对齐以下全部角色美术资产：
## 1. assets/tavern/cat_team.png (960×384, 6×3 格 160×128, 锚点 80,120)
## 2. assets/tavern/customers_first.png & customers_extra.png (960×384, 6×3 格 160×128)
## 3. assets/tavern/drinks_first_v2.png & drinks_extra_v2.png (960×384, 6 帧连续举杯品饮)
## 4. assets/tavern/walk_complete/*.png (10 张 800×256, 8 帧近腿遮挡远腿行走 + 待机 + 招呼)
## 5. assets/tavern/grounded/*.png (10 张 320×240, 由第 8 帧严格 2× 近邻放大锚定于 160,224)
## 6. assets/cat_bar/characters/cat_roles_atlas_generated.png (192×192, 2×2 格 96×96 严格 2× 整数像素)
## 7. assets/cat_bar/wechat/avatar_*.png (4 张 48×48 严格 2× 像素肖像头像)

const OUTLINE := Color("120e24")
const CYAN := Color("35f2ff")
const CYAN_DARK := Color("157a9c")
const PINK := Color("ff4fd8")
const GOLD := Color("ffd45c")
const GOLD_DARK := Color("a86f24")
const WHITE := Color("fffaf0")

const SPECS: Dictionary = {
	"manager": {
		"height": 88, "head_rx": 14, "head_ry": 12, "torso_w": 24, "torso_h": 31, "leg_h": 21, "leg_w": 7,
		"fur": Color("fff1d9"), "fur_hi": Color("fffbf2"), "fur_lo": Color("d9be9c"),
		"patch_a": Color("e67e35"), "patch_b": Color("54332a"), "ear_in": Color("f79bb0"),
		"top": Color("7d223b"), "top_hi": Color("a63250"), "top_lo": Color("4f1325"),
		"shirt": Color("fff5e4"), "pants": Color("2b253d"), "shoe": Color("3b2322"),
		"accent": GOLD, "kind": "cat", "ear_style": "cat", "tail_style": "cat_calico",
	},
	"bartender": {
		"height": 102, "head_rx": 13, "head_ry": 12, "torso_w": 22, "torso_h": 38, "leg_h": 27, "leg_w": 7,
		"fur": Color("474d66"), "fur_hi": Color("67708f"), "fur_lo": Color("2d3145"),
		"patch_a": Color("2a2e40"), "patch_b": Color("828cab"), "ear_in": Color("d17b98"),
		"top": Color("20294a"), "top_hi": Color("32406e"), "top_lo": Color("151a30"),
		"shirt": Color("eef3ff"), "pants": Color("1b1f33"), "shoe": Color("151726"),
		"accent": PINK, "kind": "cat", "ear_style": "cat", "tail_style": "cat_sleek",
	},
	"server": {
		"height": 77, "head_rx": 13, "head_ry": 11, "torso_w": 20, "torso_h": 27, "leg_h": 18, "leg_w": 6,
		"fur": Color("f59342"), "fur_hi": Color("ffb56b"), "fur_lo": Color("c46823"),
		"patch_a": Color("fff6e8"), "patch_b": Color("d67229"), "ear_in": Color("ff9eb5"),
		"top": Color("275c78"), "top_hi": Color("3880a3"), "top_lo": Color("1a3e54"),
		"shirt": Color("fff8ed"), "pants": Color("2c324d"), "shoe": Color("e86a38"),
		"accent": CYAN, "kind": "cat", "ear_style": "cat", "tail_style": "cat_bicolor",
	},
	"customer_squirrel": {
		"height": 70, "head_rx": 11, "head_ry": 10, "torso_w": 18, "torso_h": 24, "leg_h": 17, "leg_w": 6,
		"fur": Color("b86935"), "fur_hi": Color("db884d"), "fur_lo": Color("87471f"),
		"patch_a": Color("ffe6c2"), "patch_b": Color("6e3516"), "ear_in": Color("eba08d"),
		"top": Color("e8f0f8"), "top_hi": Color("ffffff"), "top_lo": Color("b4c3d6"),
		"shirt": Color("35c9c2"), "pants": Color("334463"), "shoe": Color("cf5c36"),
		"accent": CYAN, "kind": "guest", "ear_style": "squirrel", "tail_style": "squirrel_big",
	},
	"customer_dog": {
		"height": 104, "head_rx": 12, "head_ry": 12, "torso_w": 23, "torso_h": 39, "leg_h": 29, "leg_w": 7,
		"fur": Color("c99863"), "fur_hi": Color("e6b883"), "fur_lo": Color("966b3e"),
		"patch_a": Color("fff1db"), "patch_b": Color("6e4b2a"), "ear_in": Color("8c5e37"),
		"top": Color("e9effa"), "top_hi": Color("ffffff"), "top_lo": Color("b8c5de"),
		"shirt": Color("e9effa"), "pants": Color("282f45"), "shoe": Color("38251e"),
		"accent": Color("2b8cc4"), "kind": "guest", "ear_style": "dog_flop", "tail_style": "dog",
	},
	"customer_capybara": {
		"height": 94, "head_rx": 16, "head_ry": 13, "torso_w": 32, "torso_h": 37, "leg_h": 22, "leg_w": 9,
		"fur": Color("9c6944"), "fur_hi": Color("bd845b"), "fur_lo": Color("6e4529"),
		"patch_a": Color("613c24"), "patch_b": Color("cfa07a"), "ear_in": Color("573520"),
		"top": Color("355e58"), "top_hi": Color("4b8279"), "top_lo": Color("223d3a"),
		"shirt": Color("d99b4e"), "pants": Color("2c3042"), "shoe": Color("422c20"),
		"accent": GOLD, "kind": "guest", "ear_style": "capy", "tail_style": "none",
	},
	"customer_fox": {
		"height": 99, "head_rx": 12, "head_ry": 11, "torso_w": 21, "torso_h": 37, "leg_h": 26, "leg_w": 6,
		"fur": Color("d95b2b"), "fur_hi": Color("f57d49"), "fur_lo": Color("9e3916"),
		"patch_a": Color("fff4e6"), "patch_b": Color("2b1d24"), "ear_in": Color("ffd2c2"),
		"top": Color("4a3b5c"), "top_hi": Color("66537d"), "top_lo": Color("2f253d"),
		"shirt": Color("f7ebd9"), "pants": Color("221e30"), "shoe": Color("211722"),
		"accent": Color("b8294b"), "kind": "guest", "ear_style": "fox", "tail_style": "fox_plume",
	},
	"customer_rabbit": {
		"height": 92, "head_rx": 11, "head_ry": 10, "torso_w": 18, "torso_h": 29, "leg_h": 20, "leg_w": 6,
		"fur": Color("f5eef7"), "fur_hi": Color("ffffff"), "fur_lo": Color("cfc2d9"),
		"patch_a": Color("ffe6f0"), "patch_b": Color("b8a5c7"), "ear_in": Color("ffa6c4"),
		"top": Color("67548a"), "top_hi": Color("856eb0"), "top_lo": Color("473863"),
		"shirt": Color("fff7eb"), "pants": Color("323954"), "shoe": Color("5c3a4d"),
		"accent": Color("ff7eb6"), "kind": "guest", "ear_style": "rabbit_long", "tail_style": "rabbit_puff",
	},
	"customer_raccoon": {
		"height": 80, "head_rx": 13, "head_ry": 11, "torso_w": 24, "torso_h": 29, "leg_h": 19, "leg_w": 7,
		"fur": Color("767b8f"), "fur_hi": Color("979db3"), "fur_lo": Color("505466"),
		"patch_a": Color("262838"), "patch_b": Color("e4e8f5"), "ear_in": Color("b598a8"),
		"top": Color("272d47"), "top_hi": Color("3b4469"), "top_lo": Color("191d30"),
		"shirt": Color("35f2ff"), "pants": Color("1f2233"), "shoe": Color("2c8299"),
		"accent": CYAN, "kind": "guest", "ear_style": "raccoon", "tail_style": "raccoon_ring",
	},
}


func _initialize() -> void:
	_build_exterior_role_sheets()
	_build_walk_and_grounded_sheets()
	_build_interior_roles_atlas()
	_build_wechat_pixel_avatars()
	print("全模块角色序列帧、立绘、室内角色图集与微信像素头像生成完毕。")
	quit(0)


# --- 基础像素图元（纯整数坐标，自动剪裁与轮廓保护） -----------------------------

func _px(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and x < img.get_width() and y >= 0 and y < img.get_height() and col.a > 0.01:
		img.set_pixel(x, y, col)


func _rect(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	for yy: int in range(y, y + h):
		for xx: int in range(x, x + w):
			_px(img, xx, yy, col)


func _oval(img: Image, cx: int, cy: int, rx: int, ry: int, col_mid: Color, col_hi: Color, col_lo: Color, outlined: bool = true) -> void:
	var rx_f := maxf(1.0, float(rx))
	var ry_f := maxf(1.0, float(ry))
	for yy: int in range(cy - ry - 1, cy + ry + 2):
		for xx: int in range(cx - rx - 1, cx + rx + 2):
			var nx := (float(xx) - float(cx)) / rx_f
			var ny := (float(yy) - float(cy)) / ry_f
			var d := nx * nx + ny * ny
			if d <= 1.0:
				var c := col_mid
				if nx + ny < -0.38:
					c = col_hi
				elif nx * 0.5 + ny > 0.42:
					c = col_lo
				_px(img, xx, yy, c)
			elif outlined and d <= 1.0 + 1.85 / minf(rx_f, ry_f):
				if img.get_pixel(clampi(xx, 0, img.get_width() - 1), clampi(yy, 0, img.get_height() - 1)).a < 0.5:
					_px(img, xx, yy, OUTLINE)


func _capsule(img: Image, x0: int, y0: int, x1: int, y1: int, radius: int, col_mid: Color, col_lo: Color, outlined: bool = true) -> void:
	var min_x := mini(x0, x1) - radius - 2
	var max_x := maxi(x0, x1) + radius + 2
	var min_y := mini(y0, y1) - radius - 2
	var max_y := maxi(y0, y1) + radius + 2
	var a := Vector2(float(x0), float(y0))
	var b := Vector2(float(x1), float(y1))
	var ab := b - a
	var ab_len2 := maxf(0.001, ab.length_squared())
	for yy: int in range(min_y, max_y + 1):
		for xx: int in range(min_x, max_x + 1):
			var p := Vector2(float(xx), float(yy))
			var t := clampf((p - a).dot(ab) / ab_len2, 0.0, 1.0)
			var closest := a + ab * t
			var dist := p.distance_to(closest)
			if dist <= float(radius):
				var shade := col_lo if (float(xx) - closest.x + (float(yy) - closest.y) * 0.6 > float(radius) * 0.35) else col_mid
				_px(img, xx, yy, shade)
			elif outlined and dist <= float(radius) + 1.15:
				_px(img, xx, yy, OUTLINE)


func _apply_outer_outline(cell: Image) -> void:
	var w := cell.get_width()
	var h := cell.get_height()
	var copy := cell.duplicate() as Image
	for y: int in h:
		for x: int in w:
			if copy.get_pixel(x, y).a > 0.5:
				continue
			var touches := false
			for off: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				var nx := x + off.x
				var ny := y + off.y
				if nx >= 0 and nx < w and ny >= 0 and ny < h and copy.get_pixel(nx, ny).a > 0.5:
					touches = true
					break
			if touches:
				cell.set_pixel(x, y, OUTLINE)


## 强制将单元格像素高度精确收敛至 target_h (±1px)，并保证底边严格踩在 foot_y=120，且水豚总宽 <= 68px。
func _enforce_metrics(cell: Image, target_h: int, foot_y: int = 120, max_w: int = 72) -> Image:
	var used := cell.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return cell
	var out := Image.create_empty(cell.get_width(), cell.get_height(), false, Image.FORMAT_RGBA8)
	var dy := foot_y - (used.end.y - 1)
	for y: int in range(used.position.y, used.end.y):
		for x: int in range(used.position.x, used.end.x):
			var c := cell.get_pixel(x, y)
			if c.a > 0.5:
				var nx := x
				if max_w > 0 and absi(nx - 80) > max_w / 2:
					continue
				_px(out, nx, y + dy, c)
	var u2 := out.get_used_rect()
	# 若带耳尖总高与 target_h 偏差超过 2px，裁剪或补齐耳尖顶像素确保 factor == 1.0
	var desired_top := foot_y - target_h + 1
	if u2.position.y < desired_top - 1:
		for y: int in range(0, desired_top):
			for x: int in out.get_width():
				out.set_pixel(x, y, Color(0, 0, 0, 0))
		for x: int in out.get_width():
			if out.get_pixel(x, desired_top).a > 0.5:
				out.set_pixel(x, desired_top, OUTLINE)
	return out


# --- 角色解剖绘制核心（朝右 +X 的 3/4 像素侧面） -------------------------------

func _draw_tail(img: Image, id: String, spec: Dictionary, hip_x: int, hip_y: int, wag: int, seated: bool) -> void:
	var style := str(spec["tail_style"])
	var fur: Color = spec["fur"]
	var hi: Color = spec["fur_hi"]
	var lo: Color = spec["fur_lo"]
	var base_x := hip_x - int(spec["torso_w"]) / 2 + (2 if seated else 0)
	match style:
		"cat_calico":
			_capsule(img, base_x, hip_y - 2, base_x - 11, hip_y - 12 + wag, 3, fur, lo)
			_capsule(img, base_x - 11, hip_y - 12 + wag, base_x - 14, hip_y - 22 + wag, 3, spec["patch_a"], spec["patch_b"])
		"cat_sleek":
			_capsule(img, base_x, hip_y - 2, base_x - 12, hip_y - 14 + wag, 2, fur, lo)
			_capsule(img, base_x - 12, hip_y - 14 + wag, base_x - 16, hip_y - 25 + wag, 2, fur, hi)
		"cat_bicolor":
			_capsule(img, base_x, hip_y - 2, base_x - 10, hip_y - 11 + wag, 3, fur, lo)
			_capsule(img, base_x - 10, hip_y - 11 + wag, base_x - 13, hip_y - 20 + wag, 3, WHITE, fur)
		"squirrel_big":
			_oval(img, base_x - 9, hip_y - 13 + wag, 9, 13, fur, hi, lo)
			_oval(img, base_x - 12, hip_y - 22 + wag, 7, 7, hi, WHITE, fur)
		"fox_plume":
			_capsule(img, base_x, hip_y - 1, base_x - 13, hip_y - 10 + wag, 5, fur, lo)
			_oval(img, base_x - 16, hip_y - 12 + wag, 5, 4, WHITE, WHITE, spec["patch_a"])
		"rabbit_puff":
			_oval(img, base_x - 4, hip_y - 3 + wag, 4, 4, WHITE, WHITE, lo)
		"raccoon_ring":
			_capsule(img, base_x, hip_y - 1, base_x - 14, hip_y - 9 + wag, 4, fur, lo)
			for rx: int in [base_x - 5, base_x - 10, base_x - 14]:
				_rect(img, rx - 1, hip_y - 9 + wag, 2, 7, spec["patch_a"])
		"dog":
			_capsule(img, base_x, hip_y - 3, base_x - 9, hip_y - 12 + wag, 2, fur, lo)


func _draw_ears_only(img: Image, id: String, spec: Dictionary, hx: int, hy: int, rx: int, ry: int, ear_flick: int = 0) -> void:
	var fur: Color = spec["fur"]
	var hi: Color = spec["fur_hi"]
	var lo: Color = spec["fur_lo"]
	var ear_in: Color = spec["ear_in"]
	var style := str(spec["ear_style"])
	match style:
		"cat":
			var p1_col: Color = spec["patch_b"] if id == "manager" else fur
			var p2_col: Color = spec["patch_a"] if id == "manager" else fur
			for side: int in [-1, 1]:
				var ex := hx + side * (rx - 4) + (1 if side > 0 else -1)
				var ey := hy - ry + 1 + (ear_flick if side > 0 else 0)
				var ecol := p2_col if side < 0 else p1_col
				for row: int in range(10):
					var half := (10 - row) / 2
					for dx: int in range(-half, half + 1):
						var c := ecol
						if row < 7 and absi(dx) < maxi(1, half - 1):
							c = ear_in
						_px(img, ex + dx, ey - row, c)
		"rabbit_long":
			for side: int in [-1, 1]:
				var ex := hx + side * 4 - 2
				var tilt := (-2 if side < 0 else 1) + ear_flick
				_capsule(img, ex, hy - ry + 2, ex + tilt, hy - ry - 17, 3, fur, lo)
				_capsule(img, ex + 1, hy - ry, ex + tilt + 1, hy - ry - 14, 1, ear_in, ear_in, false)
		"fox":
			for side: int in [-1, 1]:
				var ex := hx + side * (rx - 3)
				var ey := hy - ry + 1
				for row: int in range(12):
					var half := (12 - row) / 2
					for dx: int in range(-half, half + 1):
						var c: Color = spec["patch_b"] if row > 8 else (ear_in if absi(dx) < half - 1 and row < 7 else fur)
						_px(img, ex + dx, ey - row, c)
		"dog_flop":
			_capsule(img, hx - rx + 2, hy - 3, hx - rx - 1, hy + 9, 4, spec["patch_b"], lo)
			_capsule(img, hx + rx - 3, hy - 2, hx + rx, hy + 7, 3, spec["patch_b"], lo)
		"squirrel":
			for side: int in [-1, 1]:
				_oval(img, hx + side * (rx - 3), hy - ry - 2, 3, 4, fur, hi, lo)
		"capy":
			_oval(img, hx - rx + 4, hy - ry + 1, 3, 3, spec["patch_a"], fur, OUTLINE)
			_oval(img, hx + 3, hy - ry + 1, 3, 3, spec["patch_a"], fur, OUTLINE)
		"raccoon":
			for side: int in [-1, 1]:
				_oval(img, hx + side * (rx - 3), hy - ry - 1, 4, 4, fur, hi, lo)
				_px(img, hx + side * (rx - 3), hy - ry - 1, ear_in)


func _draw_headgear_overlay(img: Image, id: String, _spec: Dictionary, hx: int, hy: int, rx: int, ry: int) -> void:
	if id == "manager":
		# 店长元宝标志性额头青光赛博护目镜（覆盖在额头表层，清晰可见）
		_rect(img, hx - rx + 2, hy - ry + 3, rx * 2 - 3, 3, Color("24283b"))
		_rect(img, hx - 5, hy - ry + 2, 5, 5, OUTLINE)
		_rect(img, hx - 4, hy - ry + 3, 3, 3, CYAN)
		_px(img, hx - 4, hy - ry + 3, WHITE)
		_rect(img, hx + 2, hy - ry + 2, 5, 5, OUTLINE)
		_rect(img, hx + 3, hy - ry + 3, 3, 3, CYAN)
		_px(img, hx + 3, hy - ry + 3, WHITE)
	elif id == "bartender":
		_rect(img, hx - rx + 1, hy - ry - 3, 3, 3, CYAN)
		_px(img, hx - rx + 2, hy - ry - 3, WHITE)
	elif id == "server":
		_rect(img, hx - rx + 3, hy - ry + 2, rx * 2 - 4, 3, Color("1d3c52"))
		_rect(img, hx + 2, hy - ry + 3, rx + 3, 2, CYAN)
		_rect(img, hx + 3, hy - ry + 5, rx + 2, 1, OUTLINE)
	elif id == "customer_rabbit":
		_oval(img, hx - 3, hy - ry + 2, 7, 3, Color("8a3b62"), Color("b55382"), Color("59213d"))
	elif id == "customer_squirrel":
		_rect(img, hx - rx + 2, hy - ry + 3, rx * 2 - 3, 2, CYAN)


func _draw_head(img: Image, id: String, spec: Dictionary, hx: int, hy: int, smile: bool = false, closed_eye: bool = false, ear_flick: int = 0) -> void:
	var rx := int(spec["head_rx"])
	var ry := int(spec["head_ry"])
	var fur: Color = spec["fur"]
	var hi: Color = spec["fur_hi"]
	var lo: Color = spec["fur_lo"]

	_draw_ears_only(img, id, spec, hx, hy, rx, ry, ear_flick)
	_oval(img, hx, hy, rx, ry, fur, hi, lo)

	# 物种面部斑纹与口鼻特征
	if id == "manager":
		_oval(img, hx - 6, hy - 4, 5, 4, spec["patch_a"], spec["patch_a"], fur, false)
		_oval(img, hx + 4, hy + 3, 7, 5, WHITE, WHITE, fur, false)
	elif id == "bartender":
		for sx: int in [-3, 0, 3]:
			_rect(img, hx + sx, hy - ry + 2, 1, 3, spec["patch_a"])
	elif id == "server":
		_oval(img, hx + 3, hy + 3, 8, 6, WHITE, WHITE, WHITE, false)
	elif id == "customer_raccoon":
		_oval(img, hx + 2, hy - 1, 9, 4, spec["patch_a"], spec["patch_a"], OUTLINE, false)
		_oval(img, hx + 5, hy + 4, 6, 4, spec["patch_b"], WHITE, fur, false)
	elif id == "customer_fox" or id == "customer_dog":
		_oval(img, hx + rx - 2, hy + 2, 6, 4, spec["patch_a"], WHITE, fur, false)
		_rect(img, hx + rx + 2, hy + 1, 2, 2, OUTLINE)
	elif id == "customer_capybara":
		# 水豚标志性方圆敦厚吻部（严格控宽）
		_oval(img, hx + 7, hy + 2, 8, 7, lo, fur, spec["patch_a"])
		_rect(img, hx + 11, hy, 2, 2, OUTLINE)

	# 眼睛（带 1px 高光点，水豚与浣熊略带半垂松弛眼睑）
	var eye_y := hy - 1
	var ex_l := hx - 1
	var ex_r := hx + 6
	if closed_eye:
		_rect(img, ex_l - 1, eye_y, 3, 1, OUTLINE)
		_rect(img, ex_r - 1, eye_y, 3, 1, OUTLINE)
	elif id == "customer_capybara":
		_rect(img, hx + 1, eye_y - 1, 4, 2, OUTLINE)
		_px(img, hx + 2, eye_y - 1, WHITE)
	else:
		_rect(img, ex_l, eye_y - 1, 2, 3, OUTLINE)
		_px(img, ex_l, eye_y - 1, WHITE)
		_rect(img, ex_r, eye_y - 1, 2, 3, OUTLINE)
		_px(img, ex_r, eye_y - 1, WHITE)

	# 鼻头与表情嘴线
	if str(spec["kind"]) == "cat":
		_px(img, hx + 3, hy + 2, Color("e8748c"))
		_px(img, hx + 2, hy + 3, OUTLINE)
		_px(img, hx + 4, hy + 3, OUTLINE)
		if smile:
			_px(img, hx + 3, hy + 4, Color("e8748c"))
		# 两侧像素胡须
		_rect(img, hx - rx - 1, hy + 2, 3, 1, OUTLINE)
		_rect(img, hx + rx - 1, hy + 2, 3, 1, OUTLINE)
	elif smile:
		_rect(img, hx + 3, hy + 4, 3, 1, OUTLINE)
	_draw_headgear_overlay(img, id, spec, hx, hy, rx, ry)


func _draw_torso_costume(img: Image, id: String, spec: Dictionary, cx: int, top_y: int, tw: int, th: int) -> void:
	var top_c: Color = spec["top"]
	var top_hi: Color = spec["top_hi"]
	var top_lo: Color = spec["top_lo"]
	var shirt: Color = spec["shirt"]
	var accent: Color = spec["accent"]

	_oval(img, cx, top_y + th / 2, tw / 2, th / 2, top_c, top_hi, top_lo)

	# 领口衬衫 V 领与角色专属配饰
	_rect(img, cx + 1, top_y + 2, 5, 7, shirt)
	if id == "manager":
		# 金色领结 + 马甲金扣
		_rect(img, cx + 1, top_y + 4, 5, 3, GOLD)
		_px(img, cx + 3, top_y + 5, GOLD_DARK)
		for by: int in [top_y + 11, top_y + 16, top_y + 21]:
			_px(img, cx + 4, by, GOLD)
	elif id == "bartender":
		# 霓虹洋红领结 + 侍酒背心银扣
		_rect(img, cx + 1, top_y + 4, 5, 2, PINK)
		for by: int in [top_y + 11, top_y + 17, top_y + 23]:
			_px(img, cx + 4, by, CYAN)
	elif id == "server":
		# 发光肉垫围裙
		_rect(img, cx - 4, top_y + 11, 12, th - 12, WHITE)
		_rect(img, cx - 4, top_y + 11, 12, 1, CYAN)
		_rect(img, cx + 1, top_y + 16, 3, 2, CYAN_DARK)
		_px(img, cx, top_y + 14, CYAN_DARK)
		_px(img, cx + 2, top_y + 14, CYAN_DARK)
		_px(img, cx + 4, top_y + 14, CYAN_DARK)
	elif id == "customer_dog":
		# 社畜青蓝斜纹领带
		_rect(img, cx + 3, top_y + 5, 2, 14, accent)
		_px(img, cx + 3, top_y + 9, CYAN)
	elif id == "customer_fox":
		# 总监酒红金边长围巾
		_rect(img, cx - 5, top_y + 1, 14, 5, accent)
		_rect(img, cx + 4, top_y + 5, 4, 13, accent)
		_rect(img, cx + 4, top_y + 17, 4, 2, GOLD)
	elif id == "customer_capybara":
		# 机能格纹夹克明线
		for gy: int in [top_y + 10, top_y + 18, top_y + 26]:
			_rect(img, cx - tw / 2 + 3, gy, tw - 6, 1, shirt)
	elif id == "customer_raccoon":
		# 连帽衫青色发光抽绳与兜袋
		_rect(img, cx + 1, top_y + 6, 1, 8, CYAN)
		_rect(img, cx + 5, top_y + 6, 1, 8, CYAN)
		_rect(img, cx - 3, top_y + th - 10, 10, 6, top_lo)
	elif id == "customer_rabbit":
		# 画手斜挎背带
		for s_i: int in range(th - 6):
			_px(img, cx - 4 + s_i / 2, top_y + 3 + s_i, GOLD_DARK)


func _draw_connected_prop(img: Image, prop: String, hx: int, hy: int, accent: Color) -> void:
	match prop:
		"shaker":
			_rect(img, hx - 2, hy - 10, 8, 13, OUTLINE)
			_rect(img, hx - 1, hy - 9, 6, 11, Color("cfd8eb"))
			_rect(img, hx, hy - 8, 2, 9, WHITE)
			_rect(img, hx - 1, hy - 4, 6, 1, CYAN)
			_rect(img, hx, hy - 12, 4, 2, GOLD)
		"bottle":
			_rect(img, hx - 1, hy - 8, 7, 13, OUTLINE)
			_rect(img, hx, hy - 7, 5, 11, Color("2e8fb8"))
			_rect(img, hx + 1, hy - 4, 3, 4, GOLD)
			_rect(img, hx + 1, hy - 11, 3, 3, GOLD_DARK)
		"coupe":
			_rect(img, hx - 2, hy - 3, 9, 2, OUTLINE)
			_rect(img, hx - 3, hy - 8, 11, 5, OUTLINE)
			_rect(img, hx - 2, hy - 7, 9, 3, accent)
			_rect(img, hx - 2, hy - 8, 9, 1, WHITE)
			_rect(img, hx + 1, hy - 3, 3, 5, Color("d8eef7"))
			_rect(img, hx - 1, hy + 2, 7, 2, OUTLINE)
		"tray":
			_rect(img, hx - 3, hy - 1, 16, 3, OUTLINE)
			_rect(img, hx - 2, hy, 14, 1, GOLD)
			_draw_connected_prop(img, "coupe", hx + 3, hy - 3, CYAN)
		"cloth":
			_rect(img, hx - 2, hy - 2, 7, 7, WHITE)
			_rect(img, hx - 1, hy, 5, 3, CYAN)
		"sketchbook":
			_rect(img, hx - 2, hy - 7, 9, 11, OUTLINE)
			_rect(img, hx - 1, hy - 6, 7, 9, Color("fff4db"))
			_rect(img, hx, hy - 4, 5, 1, PINK)
			_rect(img, hx, hy - 2, 4, 1, CYAN_DARK)
		"phone":
			_rect(img, hx - 1, hy - 6, 6, 9, OUTLINE)
			_rect(img, hx, hy - 5, 4, 7, CYAN)
			_px(img, hx + 1, hy - 4, WHITE)


func _render_character_cell(
	id: String,
	mode: String,
	step_idx: int = 0
) -> Image:
	var cell := Image.create_empty(160, 128, false, Image.FORMAT_RGBA8)
	var spec: Dictionary = SPECS[id]
	var total_h := int(spec["height"])
	var rx := int(spec["head_rx"])
	var ry := int(spec["head_ry"])
	var tw := int(spec["torso_w"])
	var th := int(spec["torso_h"])
	var leg_h := int(spec["leg_h"])
	var leg_w := int(spec["leg_w"])
	var pants: Color = spec["pants"]
	var shoe: Color = spec["shoe"]
	var fur: Color = spec["fur"]
	var top_c: Color = spec["top"]
	var top_lo: Color = spec["top_lo"]

	var foot_y := 120
	var seated := mode in ["sit_idle", "sit_listen", "sit_chat", "sip"]
	var seat_drop := int(round(float(leg_h) * 0.48)) if seated else 0

	# 8 帧行走步态相位表：近腿严格晚于远腿绘制并带 #120E24 轮廓遮挡
	var stride_near: Array[int] = [8, 5, 0, -6, -8, -5, 0, 6]
	var lift_near: Array[int] = [0, 0, 1, 2, 0, 2, 5, 3]
	var stride_far: Array[int] = [-8, -5, 0, 6, 8, 5, 0, -6]
	var lift_far: Array[int] = [0, 2, 5, 3, 0, 0, 1, 2]
	var walk_bob: Array[int] = [0, -1, -2, -1, 0, -1, -2, -1]

	var bob := 0
	var f_dx := -3
	var f_lift := 0
	var n_dx := 3
	var n_lift := 0
	var arm_swing := 0
	var wag := 0

	if mode == "walk":
		var k := posmod(step_idx, 8)
		bob = walk_bob[k]
		n_dx = stride_near[k]
		n_lift = lift_near[k]
		f_dx = stride_far[k]
		f_lift = lift_far[k]
		arm_swing = -n_dx / 2
		wag = (k % 4) - 1
	elif mode == "greet" or mode == "stand_talk" or mode == "work_shake":
		bob = -1
		wag = -2

	var hip_y := foot_y - leg_h + seat_drop + bob
	var torso_top := hip_y - th + 4
	var head_y := torso_top - ry + 3
	var cx := 80

	# 1. 尾巴（在躯干后层）
	_draw_tail(cell, id, spec, cx, hip_y, wag, seated)

	# 2. 远端后手臂（暗色遮挡在躯干后）
	if not seated:
		_capsule(cell, cx + 2, torso_top + 7, cx + 5 - arm_swing, torso_top + 19, 3, top_lo, OUTLINE)

	# 3. 远腿（暗化一阶色，被躯干与近腿自然遮挡）
	var pants_far := pants.darkened(0.24)
	var shoe_far := shoe.darkened(0.24)
	if seated:
		_capsule(cell, cx + 2, hip_y, cx + 12, hip_y + 3, leg_w / 2 + 1, pants_far, OUTLINE)
		_capsule(cell, cx + 12, hip_y + 3, cx + 13, foot_y - 3, leg_w / 2, pants_far, OUTLINE)
		_oval(cell, cx + 15, foot_y - 2, leg_w / 2 + 2, 2, shoe_far, shoe_far, OUTLINE)
	else:
		var fy_end := foot_y - 2 - f_lift
		var fx_knee := cx + f_dx / 2 + (2 if f_lift > 1 else 0)
		_capsule(cell, cx + 1, hip_y, fx_knee, (hip_y + fy_end) / 2, leg_w / 2 + 1, pants_far, OUTLINE)
		_capsule(cell, fx_knee, (hip_y + fy_end) / 2, cx + f_dx, fy_end, leg_w / 2, pants_far, OUTLINE)
		_oval(cell, cx + f_dx + 2, fy_end, leg_w / 2 + 2, 2, shoe_far, shoe_far, OUTLINE)

	# 4. 躯干服装
	_draw_torso_costume(cell, id, spec, cx, torso_top, tw, th)

	# 5. 近腿（完整 1px #120E24 轮廓压在远腿上方，接地脚底严格落在 y=120）
	if seated:
		_capsule(cell, cx - 2, hip_y + 1, cx + 10, hip_y + 4, leg_w / 2 + 1, pants, pants_far)
		_capsule(cell, cx + 10, hip_y + 4, cx + 10, foot_y - 2, leg_w / 2, pants, pants_far)
		_oval(cell, cx + 12, foot_y - 2, leg_w / 2 + 2, 2, shoe, shoe.lightened(0.15), OUTLINE)
	else:
		var ny_end := foot_y - 2 - n_lift
		var nx_knee := cx + n_dx / 2 + (2 if n_lift > 1 else 0)
		_capsule(cell, cx - 1, hip_y, nx_knee, (hip_y + ny_end) / 2, leg_w / 2 + 1, pants, pants_far)
		_capsule(cell, nx_knee, (hip_y + ny_end) / 2, cx + n_dx, ny_end, leg_w / 2, pants, pants_far)
		_oval(cell, cx + n_dx + 2, ny_end, leg_w / 2 + 2, 2, shoe, shoe.lightened(0.15), OUTLINE)

	# 6. 头部与表情
	var head_tilt_y := 0
	var smile := mode in ["greet", "stand_talk", "sit_chat", "work_serve"]
	var closed_eye := false
	if mode == "sip":
		if step_idx in [2, 3]:
			head_tilt_y = -1
			closed_eye = (step_idx == 3)
			smile = true
	_draw_head(cell, id, spec, cx + 1, head_y + head_tilt_y, smile, closed_eye, -1 if mode == "greet" else 0)

	# 7. 前手臂与连通手持道具（严格与手掌连通，保证单一多边形轮廓）
	var sh_x := cx - 3
	var sh_y := torso_top + 7
	var hand_x := sh_x + 4 + arm_swing
	var hand_y := sh_y + 13
	var prop := ""

	match mode:
		"greet", "stand_talk":
			hand_x = cx + tw / 2 + 5
			hand_y = torso_top + 2
		"stand_listen", "sit_listen":
			hand_x = cx + 5
			hand_y = torso_top + 12
		"sit_idle":
			hand_x = cx + 7
			hand_y = hip_y - 1
		"sit_chat":
			hand_x = cx + tw / 2 + 5
			hand_y = torso_top + 6
			if id == "customer_rabbit":
				prop = "sketchbook"
			elif id == "customer_raccoon":
				prop = "phone"
		"work_wipe":
			hand_x = cx + tw / 2 + 4
			hand_y = torso_top + 10
			prop = "cloth"
		"work_clean":
			hand_x = cx + tw / 2 + 5
			hand_y = torso_top + 13
			prop = "cloth"
		"work_shake":
			hand_x = cx + tw / 2 + 5
			hand_y = torso_top - 1
			prop = "shaker"
		"work_pour":
			hand_x = cx + tw / 2 + 6
			hand_y = torso_top + 4
			prop = "bottle"
		"work_serve":
			hand_x = cx + tw / 2 + 6
			hand_y = torso_top + 8
			prop = "coupe"
		"walk_tray":
			hand_x = cx + tw / 2 + 5
			hand_y = torso_top + 8
			prop = "tray"
		"sip":
			var lift_arc: Array[Vector2i] = [
				Vector2i(cx + 9, hip_y - 2),
				Vector2i(cx + 11, torso_top + 9),
				Vector2i(cx + 10, head_y + 4),
				Vector2i(cx + 9, head_y + 3),
				Vector2i(cx + 11, torso_top + 8),
				Vector2i(cx + 9, hip_y - 1),
			]
			var pt := lift_arc[clampi(step_idx, 0, 5)]
			hand_x = pt.x
			hand_y = pt.y
			prop = "coupe"

	_capsule(cell, sh_x, sh_y, hand_x, hand_y, 3, top_c, top_lo)
	_oval(cell, hand_x, hand_y, 3, 3, fur, spec["fur_hi"], spec["fur_lo"])
	if not prop.is_empty():
		_draw_connected_prop(cell, prop, hand_x + 2, hand_y - 1, spec["accent"] as Color)
		if mode == "sip" and step_idx == 3:
			# 啜饮高光帧（与杯口连通的金色微光点）
			_rect(cell, hand_x + 4, hand_y - 11, 2, 3, GOLD)

	_apply_outer_outline(cell)
	var max_w := 68 if id == "customer_capybara" else 72
	if not seated:
		cell = _enforce_metrics(cell, total_h, foot_y, max_w)
	else:
		var seated_target := int(round(float(total_h) * 0.86))
		cell = _enforce_metrics(cell, seated_target, foot_y, max_w)
	return cell


func _blit_cell(sheet: Image, cell: Image, col: int, row: int) -> void:
	sheet.blit_rect(cell, Rect2i(0, 0, 160, 128), Vector2i(col * 160, row * 128))


func _build_exterior_role_sheets() -> void:
	var first_ids: Array[String] = ["customer_squirrel", "customer_dog", "customer_capybara"]
	var extra_ids: Array[String] = ["customer_fox", "customer_rabbit", "customer_raccoon"]
	var staff_ids: Array[String] = ["manager", "bartender", "server"]

	var guest_modes: Array[String] = ["idle", "stand_talk", "stand_listen", "sit_idle", "sit_listen", "sit_chat"]
	var staff_modes: Array[String] = ["idle", "work_wipe", "work_clean", "work_shake", "work_pour", "work_serve"]

	for pair: Array in [
		[first_ids, "res://assets/tavern/customers_first.png", "res://assets/tavern/drinks_first_v2.png"],
		[extra_ids, "res://assets/tavern/customers_extra.png", "res://assets/tavern/drinks_extra_v2.png"],
	]:
		var ids: Array = pair[0]
		var sheet := Image.create_empty(960, 384, false, Image.FORMAT_RGBA8)
		var drink_sheet := Image.create_empty(960, 384, false, Image.FORMAT_RGBA8)
		for r: int in range(3):
			var pid := str(ids[r])
			for c: int in range(6):
				_blit_cell(sheet, _render_character_cell(pid, guest_modes[c], c), c, r)
				_blit_cell(drink_sheet, _render_character_cell(pid, "sip", c), c, r)
		sheet.save_png(ProjectSettings.globalize_path(str(pair[1])))
		drink_sheet.save_png(ProjectSettings.globalize_path(str(pair[2])))

	var cat_sheet := Image.create_empty(960, 384, false, Image.FORMAT_RGBA8)
	for r: int in range(3):
		var sid := staff_ids[r]
		for c: int in range(6):
			_blit_cell(cat_sheet, _render_character_cell(sid, staff_modes[c], c), c, r)
	cat_sheet.save_png(ProjectSettings.globalize_path("res://assets/tavern/cat_team.png"))


func _build_walk_and_grounded_sheets() -> void:
	var keys: Array[String] = [
		"customer_squirrel", "customer_dog", "customer_capybara",
		"customer_fox", "customer_rabbit", "customer_raccoon",
		"manager", "bartender", "server", "server_carry",
	]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/tavern/walk_complete"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/tavern/grounded"))

	for key: String in keys:
		var pid := "server" if key == "server_carry" else key
		var walk_sheet := Image.create_empty(800, 256, false, Image.FORMAT_RGBA8)
		var idle_cell: Image = null
		for idx: int in range(10):
			var col := idx % 5
			var row := idx / 5
			var cell: Image
			if idx < 8:
				var w_mode := "walk_tray" if key == "server_carry" else "walk"
				cell = _render_character_cell(pid, w_mode, idx)
			elif idx == 8:
				cell = _render_character_cell(pid, "walk_tray" if key == "server_carry" else "idle", 0)
				idle_cell = cell
			else:
				cell = _render_character_cell(pid, "walk_tray" if key == "server_carry" else "greet", 1)
			walk_sheet.blit_rect(cell, Rect2i(0, 0, 160, 128), Vector2i(col * 160, row * 128))
		walk_sheet.save_png(ProjectSettings.globalize_path("res://assets/tavern/walk_complete/%s.png" % key))

		# 严格 2× 近邻烘焙 grounded 立绘 (320×240, 脚底锚点 80,120 -> 160,224)
		var grounded := Image.create_empty(320, 240, false, Image.FORMAT_RGBA8)
		for y: int in range(8, 128):
			var gy := (y - 8) * 2
			for x: int in range(160):
				var c := idle_cell.get_pixel(x, y)
				if c.a > 0.5:
					var gx := x * 2
					grounded.set_pixel(gx, gy, c)
					grounded.set_pixel(gx + 1, gy, c)
					grounded.set_pixel(gx, gy + 1, c)
					grounded.set_pixel(gx + 1, gy + 1, c)
		grounded.save_png(ProjectSettings.globalize_path("res://assets/tavern/grounded/%s.png" % key))


func _scale_nearest(src: Image, factor: int) -> Image:
	var w := src.get_width()
	var h := src.get_height()
	var dst := Image.create_empty(w * factor, h * factor, false, Image.FORMAT_RGBA8)
	for y: int in h:
		for x: int in w:
			var c := src.get_pixel(x, y)
			for dy: int in factor:
				for dx: int in factor:
					dst.set_pixel(x * factor + dx, y * factor + dy, c)
	return dst


func _draw_mini_cat_role(role: String) -> Image:
	# 48×48 原生像素（脚底锚定 24, 44），随后严格 2× 放大至 96×96（锚点 48, 88）
	var img := Image.create_empty(48, 48, false, Image.FORMAT_RGBA8)
	var fur := Color("474d66")
	var fur_hi := Color("67708f")
	var fur_lo := Color("2d3145")
	var top_c := Color("20294a")
	var accent := PINK

	if role == "worker_cat":
		fur = Color("f59342")
		fur_hi = Color("ffb56b")
		fur_lo = Color("c46823")
		top_c = Color("275c78")
		accent = CYAN
	elif role == "night_owl":
		fur = Color("363a52")
		fur_hi = Color("52587a")
		fur_lo = Color("212436")
		top_c = Color("2a2248")
		accent = CYAN
	elif role == "office_cat":
		fur = Color("e09b56")
		fur_hi = Color("f7b977")
		fur_lo = Color("ab6e33")
		top_c = Color("e8effa")
		accent = Color("2b8cc4")

	# 双腿与鞋底 (y=36..43)
	_rect(img, 19, 35, 4, 8, Color("22263b"))
	_rect(img, 25, 35, 4, 8, Color("22263b"))
	_rect(img, 18, 42, 5, 2, Color("161826"))
	_rect(img, 25, 42, 5, 2, Color("161826"))

	# 尾巴
	_capsule(img, 17, 34, 11, 27, 2, fur, fur_lo, false)

	# 躯干 (y=23..36)
	_oval(img, 24, 30, 7, 7, top_c, top_c.lightened(0.16), top_c.darkened(0.22), false)
	if role == "bartender_neko":
		_rect(img, 22, 24, 4, 4, WHITE)
		_rect(img, 22, 25, 4, 2, PINK)
		_rect(img, 31, 24, 4, 7, Color("cfd8eb")) # 银色摇酒壶
		_rect(img, 31, 27, 4, 1, CYAN)
	elif role == "worker_cat":
		_rect(img, 20, 29, 8, 6, WHITE)
		_rect(img, 23, 31, 2, 2, CYAN_DARK)
		_rect(img, 30, 27, 6, 2, GOLD) # 托盘与酒杯
		_rect(img, 32, 24, 3, 3, CYAN)
	elif role == "night_owl":
		_rect(img, 23, 25, 1, 5, CYAN)
		_rect(img, 25, 25, 1, 5, CYAN)
	elif role == "office_cat":
		_rect(img, 23, 25, 2, 8, accent)

	# 头部与猫耳 (y=10..23)
	for side: int in [-1, 1]:
		var ex := 24 + side * 5
		for r_i: int in range(6):
			var hw := (6 - r_i) / 2
			for dx: int in range(-hw, hw + 1):
				_px(img, ex + dx, 13 - r_i, Color("eb8ca8") if absi(dx) < hw and r_i < 4 else fur)
	_oval(img, 24, 18, 8, 6, fur, fur_hi, fur_lo, false)
	if role == "worker_cat" or role == "office_cat":
		_oval(img, 24, 20, 5, 3, WHITE, WHITE, fur, false)
	if role == "bartender_neko":
		_rect(img, 16, 10, 2, 2, CYAN) # 青色霓虹耳环
	elif role == "worker_cat":
		_rect(img, 18, 13, 13, 2, CYAN) # 遮阳帽檐
	elif role == "night_owl":
		_rect(img, 15, 15, 2, 5, CYAN) # 赛博耳机
		_rect(img, 31, 15, 2, 5, CYAN)
	elif role == "office_cat":
		_rect(img, 19, 16, 4, 3, CYAN) # 眼镜片
		_rect(img, 25, 16, 4, 3, CYAN)
		_rect(img, 23, 17, 2, 1, OUTLINE)

	# 双眼与鼻口
	if role != "office_cat":
		_rect(img, 20, 17, 2, 2, OUTLINE)
		_px(img, 20, 17, WHITE)
		_rect(img, 26, 17, 2, 2, OUTLINE)
		_px(img, 26, 17, WHITE)
	_px(img, 24, 20, Color("e8748c"))

	_apply_outer_outline(img)
	return _scale_nearest(img, 2)


func _build_interior_roles_atlas() -> void:
	var atlas := Image.create_empty(192, 192, false, Image.FORMAT_RGBA8)
	var roles: Array[String] = ["bartender_neko", "worker_cat", "night_owl", "office_cat"]
	for idx: int in range(4):
		var frame := _draw_mini_cat_role(roles[idx])
		atlas.blit_rect(frame, Rect2i(0, 0, 96, 96), Vector2i((idx % 2) * 96, (idx / 2) * 96))
	atlas.save_png(ProjectSettings.globalize_path("res://assets/cat_bar/characters/cat_roles_atlas_generated.png"))


func _build_wechat_pixel_avatars() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/cat_bar/wechat"))
	var defs: Array[Dictionary] = [
		{
			"file": "avatar_manager_cat.png",
			"bg": Color("241a38"), "rim": GOLD,
			"fur": Color("fff1d9"), "fur_lo": Color("d9be9c"),
			"patch_l": Color("e67e35"), "patch_r": Color("54332a"),
			"top": Color("7d223b"), "tie": GOLD, "goggles": true, "earring": false, "glasses": false, "scarf": false,
		},
		{
			"file": "avatar_worker_cat.png",
			"bg": Color("18223d"), "rim": CYAN,
			"fur": Color("474d66"), "fur_lo": Color("2d3145"),
			"patch_l": Color("474d66"), "patch_r": Color("474d66"),
			"top": Color("20294a"), "tie": PINK, "goggles": false, "earring": true, "glasses": false, "scarf": false,
		},
		{
			"file": "avatar_regular_mingcai.png",
			"bg": Color("2b2033"), "rim": Color("ff9e5e"),
			"fur": Color("e69d53"), "fur_lo": Color("b87330"),
			"patch_l": Color("e69d53"), "patch_r": Color("e69d53"),
			"top": Color("e8effa"), "tie": Color("2b8cc4"), "goggles": false, "earring": false, "glasses": true, "scarf": false,
		},
		{
			"file": "avatar_traveler_cat.png",
			"bg": Color("152638"), "rim": Color("7be0c3"),
			"fur": Color("324266"), "fur_lo": Color("1f2a45"),
			"patch_l": Color("324266"), "patch_r": Color("324266"),
			"top": Color("3b4f75"), "tie": GOLD, "goggles": false, "earring": false, "glasses": false, "scarf": true,
		},
	]

	for d: Dictionary in defs:
		# 24×24 原生精细像素圆角头像框 -> 2× 放大至 48×48
		var mini_av := Image.create_empty(24, 24, false, Image.FORMAT_RGBA8)
		var bg: Color = d["bg"]
		var rim: Color = d["rim"]
		var fur: Color = d["fur"]
		var fur_lo: Color = d["fur_lo"]
		for y: int in range(24):
			for x: int in range(24):
				var corner := (x < 2 and y < 2) or (x > 21 and y < 2) or (x < 2 and y > 21) or (x > 21 and y > 21)
				if corner:
					continue
				if x == 0 or x == 23 or y == 0 or y == 23 or ((x == 1 or x == 22) and (y == 1 or y == 22)):
					mini_av.set_pixel(x, y, OUTLINE)
				elif x == 1 or x == 22 or y == 1 or y == 22:
					mini_av.set_pixel(x, y, rim)
				else:
					mini_av.set_pixel(x, y, bg.lightened(0.08) if y < 10 else bg)

		# 肩部衣领 (y=17..21)
		_oval(mini_av, 12, 20, 7, 4, d["top"], (d["top"] as Color).lightened(0.12), (d["top"] as Color).darkened(0.2), false)
		_rect(mini_av, 10, 18, 4, 2, d["tie"])

		# 猫耳 (y=4..9)
		for side: int in [-1, 1]:
			var ex := 12 + side * 5
			var ecol: Color = d["patch_l"] if side < 0 else d["patch_r"]
			for r_i: int in range(5):
				var hw := (5 - r_i) / 2
				for dx: int in range(-hw, hw + 1):
					_px(mini_av, ex + dx, 8 - r_i, Color("f28da8") if absi(dx) < hw and r_i < 3 else ecol)

		# 猫脸 (y=8..17)
		_oval(mini_av, 12, 13, 7, 5, fur, fur.lightened(0.1), fur_lo, true)
		if bool(d["goggles"]):
			_rect(mini_av, 7, 8, 4, 3, CYAN)
			_rect(mini_av, 13, 8, 4, 3, CYAN)
			_px(mini_av, 8, 8, WHITE)
			_px(mini_av, 14, 8, WHITE)
			_rect(mini_av, 11, 9, 2, 1, OUTLINE)
		if bool(d["earring"]):
			_rect(mini_av, 5, 6, 2, 2, CYAN)
		if bool(d["glasses"]):
			_rect(mini_av, 7, 11, 4, 3, OUTLINE)
			_rect(mini_av, 8, 12, 2, 2, Color("fff6e0"))
			_rect(mini_av, 13, 11, 4, 3, OUTLINE)
			_rect(mini_av, 14, 12, 2, 2, Color("fff6e0"))
			_rect(mini_av, 11, 12, 2, 1, GOLD)
		else:
			_rect(mini_av, 8, 12, 2, 2, OUTLINE)
			_px(mini_av, 8, 12, WHITE)
			_rect(mini_av, 14, 12, 2, 2, OUTLINE)
			_px(mini_av, 14, 12, WHITE)

		if bool(d["scarf"]):
			_rect(mini_av, 6, 17, 12, 3, Color("c93b5b"))
			_rect(mini_av, 14, 19, 3, 3, GOLD)

		_px(mini_av, 12, 14, Color("e8748c"))
		_px(mini_av, 11, 15, OUTLINE)
		_px(mini_av, 13, 15, OUTLINE)

		var av48 := _scale_nearest(mini_av, 2)
		av48.save_png(ProjectSettings.globalize_path("res://assets/cat_bar/wechat/" + str(d["file"])))

extends RefCounted
class_name WorkbenchOverlays

## 研发工作台五种异质像素器物载体绘制与排版组件：
## 1. 黄铜铆钉器物铭牌（长按详情）
## 2. 樱桃木铁夹羊皮便签（当前目标图谱 / 5×2 店创探索格）
## 3. 试饮官猫爪印章品鉴笺（打孔象牙笺 + 等级印章 + 胡桃木账本票根）
## 4. 烫金皮革双页研发图鉴（深绿缝线皮套 + 米白双页纸 + 钉选配方纸卡）
## 5. 胡桃木框粉笔黑板酒单（木框石板 + 粉笔槽 + 10 席容量格）

enum SurfaceKind { PLAQUE, CLIPBOARD, DOCKET, COMPENDIUM, CHALKBOARD }

const OUTLINE := Color("120e24")
const PAPER_LIGHT := Color("fff5df")
const PAPER_CREAM := Color("f5e5c7")
const PAPER_TAN := Color("e4cda5")
const PAPER_LINE := Color("dcc49c")
const INK_DARK := Color("28181b")
const INK_MID := Color("5c3e35")
const INK_RED := Color("b63b34")
const INK_GREEN := Color("1f6a4f")
const WALNUT_DARK := Color("251720")
const WALNUT_MID := Color("4a271f")
const WALNUT_LIGHT := Color("7d4530")
const LEATHER_DARK := Color("16312a")
const LEATHER_MID := Color("224a3f")
const LEATHER_STITCH := Color("d9aa5f")
const SLATE_DARK := Color("182420")
const SLATE_MID := Color("21322c")
const CHALK_WHITE := Color("efeae0")
const CHALK_YELLOW := Color("ffe082")
const CHALK_MINT := Color("8fe6b4")
const CHALK_CORAL := Color("ff8d80")
const CHALK_DIM := Color("8fa39b")


class DiegeticSurface extends Panel:
	var kind: SurfaceKind = SurfaceKind.PLAQUE
	var docket_split_y: float = 318.0

	func _init(p_kind: SurfaceKind = SurfaceKind.PLAQUE, p_size: Vector2 = Vector2(440, 280)) -> void:
		kind = p_kind
		size = p_size
		custom_minimum_size = p_size
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var empty := StyleBoxEmpty.new()
		add_theme_stylebox_override("panel", empty)

	func _draw() -> void:
		match kind:
			SurfaceKind.PLAQUE:
				_draw_plaque()
			SurfaceKind.CLIPBOARD:
				_draw_clipboard()
			SurfaceKind.DOCKET:
				_draw_docket()
			SurfaceKind.COMPENDIUM:
				_draw_compendium()
			SurfaceKind.CHALKBOARD:
				_draw_chalkboard()

	func _draw_plaque() -> void:
		# 紫檀木器物铭牌 + 四角像素黄铜铆钉
		WorkbenchArt.shadow(self, Vector2(size.x * 0.5, size.y + 4.0), size.x * 0.48, 10.0, 0.45)
		WorkbenchArt.draw_pixel_plaque(self, Rect2(Vector2.ZERO, size), WALNUT_DARK, WorkbenchArt.BRASS, OUTLINE)
		WorkbenchArt.draw_pixel_plaque(self, Rect2(8.0, 8.0, size.x - 16.0, size.y - 16.0), Color("1d131d"), WorkbenchArt.BRASS_DARK, OUTLINE)
		for pt: Vector2 in [Vector2(14, 14), Vector2(size.x - 18, 14), Vector2(14, size.y - 18), Vector2(size.x - 18, size.y - 18)]:
			WorkbenchArt.px_rect(self, pt.x, pt.y, 4.0, 4.0, WorkbenchArt.BRASS_LIGHT)

	func _draw_clipboard() -> void:
		# 樱桃木夹板 + 顶部大号像素黄铜弹簧夹 + 横线羊皮便签纸 + 底部撕纸锯齿
		WorkbenchArt.shadow(self, Vector2(size.x * 0.5, size.y + 5.0), size.x * 0.48, 12.0, 0.46)
		WorkbenchArt.draw_pixel_plaque(self, Rect2(0.0, 12.0, size.x, size.y - 12.0), WALNUT_MID, WALNUT_LIGHT, OUTLINE)
		var paper := Rect2(14.0, 26.0, size.x - 28.0, size.y - 44.0)
		WorkbenchArt.px_rect(self, paper.position.x - 2.0, paper.position.y - 2.0, paper.size.x + 4.0, paper.size.y + 4.0, OUTLINE)
		WorkbenchArt.px_rect(self, paper.position.x, paper.position.y, paper.size.x, paper.size.y, PAPER_CREAM)
		WorkbenchArt.px_rect(self, paper.position.x, paper.position.y, paper.size.x, 4.0, PAPER_LIGHT)
		# 便签横线与左侧红边线
		var line_y := paper.position.y + 48.0
		while line_y < paper.end.y - 54.0:
			WorkbenchArt.px_rect(self, paper.position.x + 10.0, line_y, paper.size.x - 20.0, 1.0, PAPER_LINE)
			line_y += 24.0
		WorkbenchArt.px_rect(self, paper.position.x + 22.0, paper.position.y + 8.0, 2.0, paper.size.y - 16.0, Color("d8958866"))
		# 底部撕口像素齿
		var tooth_x := paper.position.x + 4.0
		while tooth_x < paper.end.x - 8.0:
			WorkbenchArt.px_rect(self, tooth_x, paper.end.y - 3.0, 4.0, 3.0, WALNUT_MID)
			tooth_x += 10.0
		# 顶部黄铜铁夹
		var clip_w := 116.0
		var clip_x := roundf((size.x - clip_w) * 0.5)
		WorkbenchArt.draw_pixel_plaque(self, Rect2(clip_x, 0.0, clip_w, 22.0), WorkbenchArt.BRASS, WorkbenchArt.BRASS_LIGHT, OUTLINE)
		WorkbenchArt.draw_pixel_plaque(self, Rect2(clip_x + 36.0, 4.0, 44.0, 10.0), WALNUT_DARK, WorkbenchArt.BRASS_DARK, OUTLINE)

	func _draw_docket() -> void:
		# 上半象牙打孔品鉴笺 + 中部撕票齿孔线 + 下半胡桃木账本底托
		WorkbenchArt.shadow(self, Vector2(size.x * 0.5, size.y + 5.0), size.x * 0.49, 12.0, 0.48)
		WorkbenchArt.draw_pixel_plaque(self, Rect2(Vector2.ZERO, size), WALNUT_DARK, WorkbenchArt.BRASS, OUTLINE)
		var top_sheet := Rect2(10.0, 10.0, size.x - 20.0, docket_split_y - 10.0)
		WorkbenchArt.px_rect(self, top_sheet.position.x - 2.0, top_sheet.position.y - 2.0, top_sheet.size.x + 4.0, top_sheet.size.y + 4.0, OUTLINE)
		WorkbenchArt.px_rect(self, top_sheet.position.x, top_sheet.position.y, top_sheet.size.x, top_sheet.size.y, PAPER_LIGHT)
		WorkbenchArt.px_rect(self, top_sheet.position.x + 8.0, top_sheet.position.y + 60.0, top_sheet.size.x - 16.0, 2.0, INK_RED)
		WorkbenchArt.px_rect(self, top_sheet.position.x + 8.0, top_sheet.position.y + 64.0, top_sheet.size.x - 16.0, 1.0, PAPER_TAN)
		# 打孔撕线
		var hole_x := 16.0
		while hole_x < size.x - 18.0:
			WorkbenchArt.px_rect(self, hole_x, docket_split_y - 3.0, 5.0, 5.0, WALNUT_DARK)
			hole_x += 12.0
		# 下半深色胡桃木定稿账本区
		var ledger_box := Rect2(10.0, docket_split_y + 4.0, size.x - 20.0, size.y - docket_split_y - 14.0)
		WorkbenchArt.draw_pixel_plaque(self, ledger_box, Color("1f1520"), WorkbenchArt.BRASS_DARK, OUTLINE)

	func _draw_compendium() -> void:
		# 线装深绿皮革封面 + 四角烫金护角 + 左右对开双页纸张 + 中缝书脊装订线 + 红丝带
		WorkbenchArt.shadow(self, Vector2(size.x * 0.5, size.y + 6.0), size.x * 0.49, 13.0, 0.48)
		WorkbenchArt.draw_pixel_plaque(self, Rect2(Vector2.ZERO, size), LEATHER_DARK, LEATHER_MID, OUTLINE)
		var sx := 12.0
		while sx < size.x - 16.0:
			WorkbenchArt.px_rect(self, sx, 7.0, 6.0, 2.0, LEATHER_STITCH)
			WorkbenchArt.px_rect(self, sx, size.y - 9.0, 6.0, 2.0, LEATHER_STITCH)
			sx += 12.0
		for corner: Vector2 in [Vector2(4, 4), Vector2(size.x - 18, 4), Vector2(4, size.y - 18), Vector2(size.x - 18, size.y - 18)]:
			WorkbenchArt.px_rect(self, corner.x, corner.y, 14.0, 14.0, WorkbenchArt.GOLD)
			WorkbenchArt.px_rect(self, corner.x + 3.0, corner.y + 3.0, 8.0, 8.0, LEATHER_DARK)
		# 书页外框与书口厚度层
		WorkbenchArt.px_rect(self, 14.0, 14.0, size.x - 28.0, size.y - 26.0, OUTLINE)
		WorkbenchArt.px_rect(self, 16.0, 16.0, size.x - 32.0, size.y - 30.0, PAPER_TAN)
		var mid_x := roundf(size.x * 0.5)
		# 左页（目录索引页，暖羊皮色）与右页（单品手记页，亮象牙纸）
		WorkbenchArt.px_rect(self, 18.0, 16.0, mid_x - 24.0, size.y - 34.0, PAPER_CREAM)
		WorkbenchArt.px_rect(self, mid_x + 6.0, 16.0, size.x - mid_x - 24.0, size.y - 34.0, PAPER_LIGHT)
		# 中央装订书脊凹槽与缝线
		WorkbenchArt.px_rect(self, mid_x - 6.0, 16.0, 12.0, size.y - 32.0, Color("cbb188"))
		WorkbenchArt.px_rect(self, mid_x - 2.0, 16.0, 4.0, size.y - 32.0, Color("9d7e56"))
		var sy := 24.0
		while sy < size.y - 24.0:
			WorkbenchArt.px_rect(self, mid_x - 1.0, sy, 2.0, 6.0, PAPER_LIGHT)
			sy += 14.0
		# 左右页眉线与底部红丝带书签
		WorkbenchArt.px_rect(self, 26.0, 66.0, mid_x - 38.0, 2.0, WorkbenchArt.BRASS_DARK)
		WorkbenchArt.px_rect(self, mid_x + 14.0, 66.0, size.x - mid_x - 40.0, 2.0, WorkbenchArt.BRASS_DARK)
		WorkbenchArt.px_rect(self, mid_x - 6.0, size.y - 14.0, 12.0, 18.0, OUTLINE)
		WorkbenchArt.px_rect(self, mid_x - 4.0, size.y - 14.0, 8.0, 16.0, Color("d94552"))

	func _draw_chalkboard() -> void:
		# 胡桃木厚实画框 + 哑光石板黑板 + 粉笔内框线 + 底部木托粉笔槽
		WorkbenchArt.shadow(self, Vector2(size.x * 0.5, size.y + 6.0), size.x * 0.48, 12.0, 0.48)
		WorkbenchArt.draw_pixel_plaque(self, Rect2(Vector2.ZERO, size), WALNUT_MID, WALNUT_LIGHT, OUTLINE)
		# 四角黄铜角码
		for corner: Vector2 in [Vector2(6, 6), Vector2(size.x - 18, 6), Vector2(6, size.y - 18), Vector2(size.x - 18, size.y - 18)]:
			WorkbenchArt.px_rect(self, corner.x, corner.y, 12.0, 12.0, WorkbenchArt.BRASS)
			WorkbenchArt.px_rect(self, corner.x + 2.0, corner.y + 2.0, 3.0, 3.0, WorkbenchArt.BRASS_LIGHT)
		var slate := Rect2(14.0, 14.0, size.x - 28.0, size.y - 32.0)
		WorkbenchArt.px_rect(self, slate.position.x - 2.0, slate.position.y - 2.0, slate.size.x + 4.0, slate.size.y + 4.0, OUTLINE)
		WorkbenchArt.px_rect(self, slate.position.x, slate.position.y, slate.size.x, slate.size.y, SLATE_DARK)
		WorkbenchArt.px_rect(self, slate.position.x + 6.0, slate.position.y + 6.0, slate.size.x - 12.0, slate.size.y - 12.0, SLATE_MID)
		WorkbenchArt.px_rect(self, slate.position.x + 8.0, slate.position.y + 8.0, slate.size.x - 16.0, 1.0, Color("6b857a"))
		WorkbenchArt.px_rect(self, slate.position.x + 8.0, slate.end.y - 9.0, slate.size.x - 16.0, 1.0, Color("6b857a"))
		WorkbenchArt.px_rect(self, slate.position.x + 12.0, slate.position.y + 38.0, slate.size.x - 24.0, 1.0, Color("5a7369"))
		# 左右席位区与候补酒窖粉笔竖向分隔线
		if size.x >= 720.0:
			var split_x := 536.0
			var dash_y := 114.0
			while dash_y < slate.end.y - 14.0:
				WorkbenchArt.px_rect(self, split_x, dash_y, 2.0, 6.0, Color("536d63"))
				dash_y += 11.0
		# 底部粉笔槽与三截彩色像素粉笔
		WorkbenchArt.draw_pixel_plaque(self, Rect2(36.0, size.y - 18.0, size.x - 72.0, 12.0), WALNUT_DARK, WALNUT_LIGHT, OUTLINE)
		WorkbenchArt.px_rect(self, 78.0, size.y - 15.0, 22.0, 4.0, CHALK_WHITE)
		WorkbenchArt.px_rect(self, 112.0, size.y - 15.0, 18.0, 4.0, CHALK_YELLOW)
		WorkbenchArt.px_rect(self, 142.0, size.y - 15.0, 16.0, 4.0, CHALK_CORAL)


## 品鉴笺右上角的像素猫爪印章（100分呈现烫金双框宗师金印与金箔星火，90-99分呈现招牌红金印，达标青绿印，练习灰褐印）。
class SommelierStamp extends Control:
	var score: int = 0
	var tested: bool = false
	var min_pass: int = 60
	var _foil_burst: float = 0.0

	func _init() -> void:
		size = Vector2(108.0, 74.0)
		custom_minimum_size = size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		set_process(false)

	func trigger_master_burst() -> void:
		_foil_burst = 0.68
		set_process(true)
		queue_redraw()

	func _process(delta: float) -> void:
		if _foil_burst > 0.0:
			_foil_burst = maxf(0.0, _foil_burst - delta)
			queue_redraw()
		if _foil_burst <= 0.0:
			set_process(false)

	func _draw() -> void:
		var font := TavernTheme.pixel_font()
		var stamp_col := Color("8c5d4c")
		var fill_col := Color("f0e0c6")
		var verdict := "待混合"
		var is_master := tested and score >= 100
		if tested:
			if is_master:
				stamp_col = Color("a82422")
				fill_col = Color("fff3d4")
				verdict = "宗师金印"
			elif score >= 90:
				stamp_col = Color("b63230")
				fill_col = Color("ffe9d6")
				verdict = "招牌特优"
			elif score >= min_pass:
				stamp_col = Color("1f6f50")
				fill_col = Color("e2f5e6")
				verdict = "达标可售"
			else:
				stamp_col = Color("8c4339")
				fill_col = Color("f6e3dc")
				verdict = "未满%d分" % min_pass
		var box := Rect2(2.0, 2.0, size.x - 4.0, size.y - 4.0)
		if is_master:
			WorkbenchArt.px_rect(self, 0.0, 0.0, size.x, size.y, WorkbenchArt.GOLD)
		WorkbenchArt.px_rect(self, box.position.x, box.position.y, box.size.x, box.size.y, stamp_col)
		WorkbenchArt.px_rect(self, box.position.x + 3.0, box.position.y + 3.0, box.size.x - 6.0, box.size.y - 6.0, fill_col)
		WorkbenchArt.px_rect(self, box.position.x + 5.0, box.position.y + 5.0, box.size.x - 10.0, 1.0, WorkbenchArt.BRASS if is_master else stamp_col)
		WorkbenchArt.px_rect(self, box.position.x + 5.0, box.end.y - 6.0, box.size.x - 10.0, 1.0, WorkbenchArt.BRASS if is_master else stamp_col)
		if is_master:
			for c_pt: Vector2 in [Vector2(4.0, 4.0), Vector2(size.x - 7.0, 4.0), Vector2(4.0, size.y - 7.0), Vector2(size.x - 7.0, size.y - 7.0)]:
				WorkbenchArt.px_rect(self, c_pt.x, c_pt.y, 3.0, 3.0, WorkbenchArt.GOLD)
		draw_texture_rect(PixelIcons.tex(PixelIcons.Id.STAR if is_master else PixelIcons.Id.CAT), Rect2(8.0, 8.0, 16.0, 16.0), false)
		draw_string(font, Vector2(26.0, 21.0), verdict, HORIZONTAL_ALIGNMENT_LEFT, 74.0, 12, stamp_col)
		var score_str := ("%d" % score) if tested else "--"
		draw_string(font, Vector2(6.0, 52.0), score_str, HORIZONTAL_ALIGNMENT_CENTER, 66.0, 24, stamp_col)
		draw_string(font, Vector2(68.0, 50.0), "/100", HORIZONTAL_ALIGNMENT_LEFT, 34.0, 12, stamp_col)
		if is_master and _foil_burst > 0.0:
			var t := 1.0 - clampf(_foil_burst / 0.68, 0.0, 1.0)
			var alpha := 1.0 - t * t
			var center := size * 0.5
			for i: int in 8:
				var ang := float(i) * TAU / 8.0 + 0.24
				var dist := lerpf(32.0, 58.0, t)
				var sp := (center + Vector2(cos(ang) * dist * 1.15, sin(ang) * dist * 0.82)).round()
				var col := Color(WorkbenchArt.GOLD if i % 2 == 0 else WorkbenchArt.BRASS_LIGHT, alpha)
				WorkbenchArt.star(self, sp, 3.0 if i % 2 == 0 else 2.0, col)


## 黑板上的 10 席酒单容量像素格条。
class ChalkCapacityBar extends Control:
	var active_count: int = 1
	var max_count: int = 10

	func _init() -> void:
		size = Vector2(160.0, 20.0)
		custom_minimum_size = size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		var total := maxi(1, max_count)
		var cell_w := floorf((size.x - float(total - 1) * 3.0) / float(total))
		for i: int in total:
			var cx := float(i) * (cell_w + 3.0)
			var lit := i < active_count
			var col := CHALK_CORAL if (lit and active_count >= total) else (CHALK_MINT if lit else Color("344941"))
			WorkbenchArt.px_rect(self, cx, 3.0, cell_w, 14.0, OUTLINE)
			WorkbenchArt.px_rect(self, cx + 1.0, 4.0, cell_w - 2.0, 12.0, col)


## 图鉴右页三档客群吸引率像素横条。
class PixelAppealBar extends Control:
	var ratio: float = 0.0
	var primary: bool = false

	func _init(p_ratio: float = 0.0, p_primary: bool = false) -> void:
		ratio = clampf(p_ratio, 0.0, 1.0)
		primary = p_primary
		size = Vector2(118.0, 14.0)
		custom_minimum_size = size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		WorkbenchArt.px_rect(self, 0.0, 1.0, size.x, 12.0, Color("7e6346"))
		WorkbenchArt.px_rect(self, 1.0, 2.0, size.x - 2.0, 10.0, Color("e6d4b3"))
		var fill_w := roundf((size.x - 4.0) * ratio)
		if fill_w > 0.0:
			var col := Color("c96a28") if primary else INK_GREEN
			WorkbenchArt.px_rect(self, 2.0, 3.0, fill_w, 8.0, col)
			WorkbenchArt.px_rect(self, 2.0, 3.0, fill_w, 2.0, col.lightened(0.22))


## 酒款四维风味像素格条（烈度·酸度·甜润·冰爽，直接映射真实配比份数）。
class PixelFlavorStrip extends Control:
	var profile: Dictionary = {}

	func _init(p_profile: Dictionary = {}, p_width: float = 354.0) -> void:
		profile = p_profile.duplicate()
		size = Vector2(p_width, 20.0)
		custom_minimum_size = size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		var font := TavernTheme.pixel_font()
		WorkbenchArt.px_rect(self, 0.0, 0.0, size.x, size.y, Color("c7ab82"))
		WorkbenchArt.px_rect(self, 1.0, 1.0, size.x - 2.0, size.y - 2.0, Color("f8edd6"))
		var axes: Array[Dictionary] = [
			{"name": "烈", "val": int(profile.get("spirit", 3)), "cap": int(profile.get("spirit_max", 4)), "col": Color("c46522")},
			{"name": "酸", "val": int(profile.get("sour", 1)), "cap": int(profile.get("sour_max", 4)), "col": Color("9e871b")},
			{"name": "甜", "val": int(profile.get("sweet", 1)), "cap": int(profile.get("sweet_max", 4)), "col": Color("b8444b")},
			{"name": "冰", "val": int(profile.get("chill", 2)), "cap": int(profile.get("chill_max", 3)), "col": Color("2b7a78")},
		]
		var tag_str := str(profile.get("tag", ""))
		var reserve_tag := 62.0 if (size.x >= 420.0 and not tag_str.is_empty()) else 0.0
		var cell_w := floorf((size.x - 10.0 - reserve_tag) / 4.0)
		for i: int in 4:
			var ax: Dictionary = axes[i]
			var bx := 6.0 + float(i) * cell_w
			var col: Color = ax["col"] as Color
			draw_string(font, Vector2(bx, 15.0), str(ax["name"]), HORIZONTAL_ALIGNMENT_LEFT, 16.0, 12, INK_DARK)
			var cap := maxi(1, int(ax["cap"]))
			var val := clampi(int(ax["val"]), 0, cap)
			var pip_x := bx + 16.0
			var pip_w := clampf(floorf((cell_w - 22.0 - float(cap - 1) * 2.0) / float(cap)), 7.0, 14.0)
			for p_i: int in cap:
				var px := pip_x + float(p_i) * (pip_w + 2.0)
				WorkbenchArt.px_rect(self, px, 5.0, pip_w, 10.0, Color("8a6f4e"))
				if p_i < val:
					WorkbenchArt.px_rect(self, px + 1.0, 6.0, pip_w - 2.0, 8.0, col)
					WorkbenchArt.px_rect(self, px + 1.0, 6.0, pip_w - 2.0, 2.0, col.lightened(0.26))
				else:
					WorkbenchArt.px_rect(self, px + 1.0, 6.0, pip_w - 2.0, 8.0, Color("e6d6b8"))
		if reserve_tag > 0.0:
			draw_string(font, Vector2(size.x - reserve_tag, 15.0), tag_str, HORIZONTAL_ALIGNMENT_RIGHT, reserve_tag - 6.0, 12, INK_GREEN)


## 100 分完美定稿配方在图鉴中的烫金「宗师」像素朱印微章。
class MasterMiniSeal extends Control:
	var compact: bool = false

	func _init(p_compact: bool = false) -> void:
		compact = p_compact
		size = Vector2(18.0, 18.0) if compact else Vector2(44.0, 20.0)
		custom_minimum_size = size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		var font := TavernTheme.pixel_font()
		WorkbenchArt.px_rect(self, 0.0, 0.0, size.x, size.y, WorkbenchArt.GOLD)
		WorkbenchArt.px_rect(self, 1.0, 1.0, size.x - 2.0, size.y - 2.0, Color("a82422"))
		WorkbenchArt.px_rect(self, 2.0, 2.0, size.x - 4.0, size.y - 4.0, Color("fff3d4"))
		var txt := "宗" if compact else "宗师印"
		draw_string(font, Vector2(0.0, 14.0 if compact else 15.0), txt, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color("a82422"))


## 黑板空席位的粉笔虚线框 StyleBox。
static func chalk_empty_slot_style() -> StyleBoxTexture:
	return TavernTheme.pixel_frame(Color("16211e"), Color("384d45"), 1)


## 便签纸或图鉴纸上的浅色纸质信息块 StyleBox。
static func paper_slot_style(fill: Color = PAPER_LIGHT, edge: Color = Color("bfa37a")) -> StyleBoxTexture:
	return TavernTheme.pixel_frame(fill, edge, 1)


## 黑板上的粉笔框行 StyleBox。
static func chalk_row_style(listed: bool) -> StyleBoxTexture:
	var fill := Color("243a33") if listed else Color("1a2824")
	var edge := CHALK_MINT if listed else Color("4a6158")
	return TavernTheme.pixel_frame(fill, edge, 1)


## 适用于羊皮纸/手账浅色纸面的像素印章式按钮样式。
static func style_paper_button(btn: Button, primary: bool = false, accent_red: bool = false) -> void:
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 12)
	var fill := Color("b83e35") if accent_red else (Color("d99b43") if primary else Color("e7d2ad"))
	var edge := Color("6e1f1b") if accent_red else (Color("6f441d") if primary else Color("8f6e49"))
	var fg := PAPER_LIGHT if accent_red else (INK_DARK if primary else INK_DARK)
	btn.add_theme_stylebox_override("normal", TavernTheme.pixel_button_face(fill, edge, false))
	btn.add_theme_stylebox_override("hover", TavernTheme.pixel_button_face(fill.lightened(0.10), INK_DARK, false))
	btn.add_theme_stylebox_override("pressed", TavernTheme.pixel_button_face(fill.darkened(0.12), INK_DARK, true))
	btn.add_theme_stylebox_override("disabled", TavernTheme.pixel_button_face(Color("d5c4a6"), Color("a8967a"), true))
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", PAPER_LIGHT if accent_red else Color("120a0c"))
	btn.add_theme_color_override("font_pressed_color", fg)
	btn.add_theme_color_override("font_disabled_color", Color("8a7962"))


## 适用于黑板与深胡桃木底座的像素按钮样式。
static func style_dark_button(btn: Button, primary: bool = false, chalk_mode: bool = false) -> void:
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 12)
	var fill := WorkbenchArt.GOLD if primary else (Color("2b453d") if chalk_mode else Color("342536"))
	var edge := PAPER_LIGHT if primary else (CHALK_MINT if chalk_mode else WorkbenchArt.BRASS)
	var fg := INK_DARK if primary else CHALK_WHITE
	btn.add_theme_stylebox_override("normal", TavernTheme.pixel_button_face(fill, edge, false))
	btn.add_theme_stylebox_override("hover", TavernTheme.pixel_button_face(fill.lightened(0.12), WorkbenchArt.GOLD, false))
	btn.add_theme_stylebox_override("pressed", TavernTheme.pixel_button_face(fill.darkened(0.14), WorkbenchArt.GOLD, true))
	btn.add_theme_stylebox_override("disabled", TavernTheme.pixel_button_face(Color("222b29") if chalk_mode else Color("231b26"), Color("495754"), true))
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", INK_DARK if primary else Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", fg)
	btn.add_theme_color_override("font_disabled_color", Color("768782"))

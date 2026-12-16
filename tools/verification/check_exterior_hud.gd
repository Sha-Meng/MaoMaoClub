extends SceneTree

## 外场 HUD 专项独立验证与原生图形实机演练脚本（v6）。
## 特性：
## 1. 仅使用仓库外独立目录中的测试存档（SaveService 真实读写），绝不触碰 user://maomao_club_save.cfg，绝不占用正式单实例端口。
## 2. 覆盖 80%/100%/120% 实际物理窗口渲染（绝不缩放整张大图）、像素级字形笔画完整度对比（80% vs 100% 1:1 点亮像素一致性）、
##    真实物理窗口坐标鼠标点击命中与天际线穿透多边形覆盖核验、三宽(1280/1920/2560)与常见 Windows DPI 工作区五页全矩阵实测。
## 3. 覆盖低/中/高不同累计销量下白天与夜晚单客掉率封顶反例（+22点 / +20点封顶 / +10点封顶）、同级不同物种偏好短板区间与换酒上架前后下限提升反例、
##    杯饰单杯用时与列表基准秒数/在岗昼夜实调秒数一致性、以及任意在售酒离店概率掉料无歧义校验。
## 4. 覆盖高峰期与跨昼夜停业叠层防冲突（v6）：屋顶同义停业横幅/短提示去重、引导手势不压停业木牌、保洁站前驻留各体型猫时「脏杯×N」前景零遮耳与点击命中、
##    气泡像素尾针归属校验、高优入口/小票/浮字禁区避让、同因拒客去重，以及 24 帧连续行走零重叠与零跳层（locked lane/bias/y）采样核验。

const BG_COLOR := Color("0d1021")
const BANNED_SHORTHANDS: Array[String] = [
	"0!",
	"采样中",
	"后三料",
	"建造+",
	"缺料练",
	"入夜(客",
	"员×1",
	"组×1.5",
	"总×2.25",
	"(1/0)",
	"进店0%(1",
	"🔒Lv",
	"保底保留",
	"适合收集稀有原料",
	"全店进店率",
	"调制慢",
	"调制快",
	"樱桃签提速",
	"| 调0.",
	"| 调1.",
	"| 洁0.",
	"| 洁1.",
	"| 魅0.",
	"| 魅1.",
]
const TRIM_PUNCT := "。，、；：！？（）()「」【】·.%+-% "

var _failures: Array[String] = []
var _checks_passed: int = 0
var _out_dir: String = ""
var _screenshots: Array[String] = []
var _crops: Array[String] = []
var _frames: Array[String] = []
var _movie_frames: Array[PackedByteArray] = []
var _stage_bg: ColorRect
var _host: Control
var _world: TavernWorldView
var _hud: HudView
var _sim: TavernSimulation
var _save_service: SaveService


func _initialize() -> void:
	if OS.get_cmdline_user_args().has("--movie-walkthrough"):
		if DisplayServer.get_name() != "headless":
			root.content_scale_size = Vector2i(1920, 280)
			root.size = Vector2i(1920, 280)
		_run_movie_walkthrough.call_deferred()
	else:
		_run.call_deferred()


func _parse_out_dir() -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			return arg.trim_prefix("--out=").strip_edges().replace("\\", "/")
	return ""


func _expect(condition: bool, message: String) -> void:
	if condition:
		_checks_passed += 1
	else:
		_failures.append(message)
		push_error("外场HUD验证失败: " + message)


func _ensure_dir(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path)


func _collect_texts(node: Node, out: PackedStringArray) -> void:
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	if node is Label:
		var t := (node as Label).text.strip_edges()
		if not t.is_empty():
			out.append(t)
	elif node is Button:
		var bt := (node as Button).text.strip_edges()
		if not bt.is_empty():
			out.append(bt)
	for child: Node in node.get_children():
		_collect_texts(child, out)


func _visible_text_blob(node: Node) -> String:
	var arr := PackedStringArray()
	_collect_texts(node, arr)
	return " | ".join(arr)


func _collect_visible_labels(node: Node, out: Array[Label]) -> void:
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	if node is Label:
		out.append(node as Label)
	for child: Node in node.get_children():
		_collect_visible_labels(child, out)


func _collect_gauges(node: Node, out: Array) -> void:
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	if node is HudView.PixelGauge:
		out.append(node)
	for child: Node in node.get_children():
		_collect_gauges(child, out)


func _strip_punct(s: String) -> String:
	var out := ""
	for i: int in s.length():
		var ch := s[i]
		if not TRIM_PUNCT.contains(ch):
			out += ch
	return out


func _assert_typography_and_layout(tag: String) -> void:
	var blob := _visible_text_blob(_hud)
	for bad: String in BANNED_SHORTHANDS:
		_expect(not blob.contains(bad), "%s：界面仍残留禁用简写或不自然表达「%s」 -> %s" % [tag, bad, blob])

	if not _hud.panel_open:
		return

	# 1. 校验顶部固定区(_pinned)决不混入滚动容器、不露半行
	if _hud._pinned != null and _hud._pinned.visible:
		_expect(_hud._pinned.get_parent() != _hud._scroll, tag + "：顶部固定摘要/详情区误放入 ScrollContainer")
		_expect(_hud._scroll.position.y >= _hud._pinned.position.y + _hud._pinned.size.y - 1.0,
			"%s：滚动区遮压顶部固定详情区 (pinned_end=%.1f, scroll_y=%.1f)" % [tag, _hud._pinned.position.y + _hud._pinned.size.y, _hud._scroll.position.y])

	# 2. 校验面板内所有可见标签：单行标签不发生截断，多行短句不出现 1~2 字孤行
	var font: Font = TavernTheme.pixel_font()
	var labels: Array[Label] = []
	_collect_visible_labels(_hud.get_node("TavernPanel"), labels)
	for lbl: Label in labels:
		var txt := lbl.text.strip_edges()
		if txt.is_empty() or lbl.size.x <= 4.0:
			continue
		if lbl.autowrap_mode == TextServer.AUTOWRAP_OFF and not txt.contains("\n"):
			var need_w: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			_expect(need_w <= lbl.size.x + 2.5, "%s：单行标签被截断「%s」(需 %.1fpx > 实宽 %.1fpx)" % [tag, txt, need_w, lbl.size.x])
		else:
			var para := TextParagraph.new()
			para.width = lbl.size.x
			para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND
			para.add_string(txt, font, 12)
			var lc: int = para.get_line_count()
			if lc >= 2:
				var last_range: Vector2i = para.get_line_range(lc - 1)
				var tail_str := txt.substr(last_range.x, last_range.y - last_range.x).strip_edges()
				var core := _strip_punct(tail_str)
				_expect(core.length() == 0 or core.length() >= 3,
					"%s：多行短句出现 1~2 字孤行「%s」(全文：%s, 宽=%.1f)" % [tag, tail_str, txt, lbl.size.x])


func _mount_tavern(saved_snapshot: Dictionary, canvas_width: float = 1920.0, save_file_name: String = "temp_case.cfg") -> void:
	_teardown_tavern()
	var strip_size := Vector2(canvas_width, TavernLayout.HEIGHT)
	if DisplayServer.get_name() != "headless":
		root.unfocusable = true
		root.borderless = true
		root.transparent = false
		root.transparent_bg = false
		root.always_on_top = false
		root.position = Vector2i(-12000, -12000)
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_size = Vector2i(strip_size)
		root.size = Vector2i(strip_size)
		root.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
		root.snap_2d_transforms_to_pixel = true
		root.snap_2d_vertices_to_pixel = true

	_stage_bg = ColorRect.new()
	_stage_bg.name = "PureGameBackdrop"
	_stage_bg.color = BG_COLOR
	_stage_bg.size = strip_size
	_stage_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_stage_bg)

	_host = Control.new()
	_host.name = "ExteriorStage"
	_host.size = strip_size
	_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_host)

	_save_service = SaveService.new()
	var sys_tmp := OS.get_environment("TEMP").replace("\\", "/")
	if sys_tmp.is_empty():
		sys_tmp = "res://.work"
	var base_save_dir := _out_dir.path_join("test_saves") if not _out_dir.is_empty() else sys_tmp.path_join("maomao_hud_headless_saves_%d" % OS.get_process_id())
	_ensure_dir(ProjectSettings.globalize_path(base_save_dir))
	_save_service.save_path = base_save_dir.path_join(save_file_name)
	_expect(_save_service.save_path != SaveService.SAVE_PATH, "测试存档路径意外指向正式存档")
	root.add_child(_save_service)

	_sim = TavernSimulation.new(20261215, TavernLayout.DEFAULT_LEVEL, canvas_width)
	if _sim == null or _sim.progress == null:
		push_error("TavernSimulation 未就绪，中止测试。")
		quit(1)
		return
	_sim.restore(saved_snapshot)
	if not _out_dir.is_empty():
		_expect(_save_service.save_game(_sim.to_snapshot()) == OK, "独立测试档写入失败: " + save_file_name)

	_world = TavernWorldView.new()
	_world.name = "World"
	_world.simulation = _sim
	_world.size = strip_size
	_world.interior_requested.connect(func() -> void: pass)
	_host.add_child(_world)

	_hud = HudView.new()
	_hud.name = "Hud"
	_host.add_child(_hud)
	_hud.configure(_sim, _world)
	_sim.reward_earned.connect(func(c: int, xp: int, pt: Vector2) -> void:
		_world.show_reward(c, xp, pt)
		_hud.pulse_assets())
	_sim.tip_earned.connect(func(c: int, pt: Vector2) -> void:
		_world.show_tip(c, pt)
		_hud.pulse_assets())
	_sim.material_collected.connect(_world.show_material)
	_world.object_clicked.connect(_hud.object_activated)
	_world.selection_changed.connect(_hud.set_selection)
	_hud.layout_edited.connect(func() -> void:
		if not _out_dir.is_empty():
			_save_service.save_game(_sim.to_snapshot()))


func _teardown_tavern() -> void:
	for node: Node in [_host, _stage_bg, _save_service]:
		if is_instance_valid(node):
			node.get_parent().remove_child(node)
			node.free()
	_host = null
	_stage_bg = null
	_world = null
	_hud = null
	_sim = null
	_save_service = null


func _window_canvas_xform() -> Transform2D:
	return root.get_final_transform()


func _ctrl_canvas_rect(ctrl: Control) -> Rect2:
	return Rect2(ctrl.position, ctrl.size * ctrl.scale)


func _ctrl_screen_rect(ctrl: Control) -> Rect2:
	var xform: Transform2D = _window_canvas_xform() * ctrl.get_global_transform_with_canvas()
	var p0: Vector2 = xform * Vector2.ZERO
	var p1: Vector2 = xform * ctrl.size
	return Rect2(p0, p1 - p0)


func _resize_stage(canvas_width: float, physical_scale: float = 1.0) -> void:
	var strip_size := Vector2(canvas_width, TavernLayout.HEIGHT)
	_sim.display_scale = physical_scale
	if DisplayServer.get_name() != "headless":
		root.content_scale_size = Vector2i(strip_size.round())
		root.size = Vector2i(roundi(canvas_width * physical_scale), roundi(TavernLayout.HEIGHT * physical_scale))
	_stage_bg.size = strip_size
	_host.size = strip_size
	_sim.set_canvas_width(canvas_width)
	_world.set_canvas_width(canvas_width)
	_hud.set_canvas_width(canvas_width)
	_hud.refresh()


func _apply_strip_geometry(usable_rect: Rect2i, pref: float) -> Dictionary:
	var geom: Dictionary = DesktopWindowController.strip_geometry(usable_rect, pref)
	var rect: Rect2i = geom["rect"]
	var canvas: Vector2 = geom["canvas"]
	_sim.display_scale = pref
	if DisplayServer.get_name() != "headless":
		root.content_scale_size = Vector2i(canvas.round())
		root.size = rect.size
	_stage_bg.size = canvas
	_host.size = canvas
	_sim.set_canvas_width(canvas.x)
	_world.set_canvas_width(canvas.x)
	_hud.set_canvas_width(canvas.x)
	_hud.refresh()
	return geom


func _capture_crop_png(rel_path: String, region: Rect2i) -> void:
	if DisplayServer.get_name() == "headless" or _out_dir.is_empty():
		return
	var img: Image = root.get_texture().get_image()
	if img == null:
		return
	var bounded := region.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	_expect(bounded.size.x > 8 and bounded.size.y > 8, "1:1 局部裁切区域无效: %s (%s)" % [rel_path, region])
	if bounded.size.x <= 8 or bounded.size.y <= 8:
		return
	var sub: Image = img.get_region(bounded)
	var full_path := _out_dir.path_join(rel_path)
	_ensure_dir(full_path.get_base_dir())
	var err := sub.save_png(full_path)
	_expect(err == OK, "保存 1:1 原始像素局部图失败: " + full_path)
	_crops.append(full_path)


func _count_foreground_pixels(img: Image, rect: Rect2i, bg_ref: Color, threshold: float = 0.24) -> int:
	var bounded := rect.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	var lit: int = 0
	for y: int in range(bounded.position.y, bounded.end.y):
		for x: int in range(bounded.position.x, bounded.end.x):
			var c: Color = img.get_pixel(x, y)
			var dist: float = absf(c.r - bg_ref.r) + absf(c.g - bg_ref.g) + absf(c.b - bg_ref.b)
			if dist >= threshold:
				lit += 1
	return lit


func _find_label_with_prefix(parent: Node, prefix: String) -> Label:
	var labels: Array[Label] = []
	_collect_visible_labels(parent, labels)
	for lbl: Label in labels:
		if lbl.text.strip_edges().begins_with(prefix):
			return lbl
	return null


func _click_control_via_window_input(ctrl: Control, tag: String) -> void:
	_expect(ctrl != null and ctrl.is_visible_in_tree(), tag + "：待点击控件不可见")
	if ctrl == null:
		return
	if DisplayServer.get_name() == "headless":
		if ctrl is BaseButton:
			(ctrl as BaseButton).pressed.emit()
		await _settle_frames(2)
		return
	var s_rect: Rect2 = _ctrl_screen_rect(ctrl)
	var win_bounds := Rect2(Vector2.ZERO, Vector2(root.size))
	_expect(win_bounds.encloses(s_rect.grow(-0.5)), "%s：控件超出物理窗口边界被裁切 (%s vs %s)" % [tag, s_rect, win_bounds])
	var phys_pt: Vector2 = s_rect.get_center().round()
	var inv_win_xform: Transform2D = _window_canvas_xform().affine_inverse()
	var canvas_pt: Vector2 = inv_win_xform * phys_pt
	root.notification(Viewport.NOTIFICATION_VP_MOUSE_ENTER)
	for item: Node in _hud.find_children("*", "BaseButton", true, false):
		var btn := item as BaseButton
		if btn != null and btn.is_visible_in_tree():
			var local_pt: Vector2 = btn.get_global_transform_with_canvas().affine_inverse() * canvas_pt
			var inside: bool = Rect2(Vector2.ZERO, btn.size).has_point(local_pt)
			if inside != btn.is_hovered():
				btn.notification(Control.NOTIFICATION_MOUSE_ENTER if inside else Control.NOTIFICATION_MOUSE_EXIT)
	var motion := InputEventMouseMotion.new()
	motion.position = canvas_pt
	motion.global_position = canvas_pt
	root.push_input(motion, true)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	press.pressed = true
	press.position = canvas_pt
	press.global_position = canvas_pt
	root.push_input(press, true)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.button_mask = 0
	release.pressed = false
	release.position = canvas_pt
	release.global_position = canvas_pt
	root.push_input(release, true)
	await _settle_frames(2)


func _assert_skyline_and_physical_bounds(tag: String) -> void:
	var rects: Array[Rect2] = _world.interaction_rects()
	rects.append_array(_hud.interaction_rects())
	var poly: PackedVector2Array = DesktopWindowController.skyline(rects, _hud.size)
	_expect(poly.size() >= 4, tag + "：天际线穿透多边形顶点异常")
	var panel := _hud.get_node("TavernPanel") as PanelContainer
	var bench := _hud.get_node("OpenWorkshop") as Button
	if _hud.panel_open:
		var pr := _ctrl_canvas_rect(panel)
		_expect(Geometry2D.is_point_in_polygon(pr.get_center(), poly), tag + "：面板中心未落入天际线可交互多边形")
		_expect(Geometry2D.is_point_in_polygon(Vector2(pr.end.x - 4.0, pr.position.y + 8.0), poly), tag + "：面板右上角关闭键未落入天际线多边形")
		_expect(Geometry2D.is_point_in_polygon(Vector2(pr.end.x - 4.0, pr.end.y - 6.0), poly), tag + "：面板右下角按钮区未落入天际线多边形")
	if bench.visible:
		var br := _ctrl_canvas_rect(bench)
		_expect(Geometry2D.is_point_in_polygon(br.get_center(), poly), tag + "：研发木招未落入天际线多边形")
	if DisplayServer.get_name() != "headless":
		var img: Image = root.get_texture().get_image()
		_expect(img != null and img.get_size() == root.size,
			"%s：实际帧缓冲尺寸(%s)与物理窗口尺寸(%s)不一致" % [tag, img.get_size() if img else Vector2i.ZERO, root.size])
		var win_rect := Rect2(Vector2.ZERO, Vector2(root.size))
		if _hud.panel_open:
			var ps := _ctrl_screen_rect(panel)
			_expect(win_rect.encloses(ps.grow(-0.5)), "%s：面板物理像素矩形被窗口裁切 (%s vs %s)" % [tag, ps, win_rect])
		if bench.visible:
			var bs := _ctrl_screen_rect(bench)
			_expect(win_rect.encloses(bs.grow(-0.5)), "%s：研发招牌物理像素矩形被窗口裁切 (%s vs %s)" % [tag, bs, win_rect])


func _settle_frames(count: int = 2) -> void:
	for _i: int in count:
		await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw


func _capture_png(rel_path: String, is_sequence_frame: bool = false) -> void:
	await _settle_frames(2)
	if DisplayServer.get_name() == "headless" or _out_dir.is_empty():
		return
	var full_path := _out_dir.path_join(rel_path)
	_ensure_dir(full_path.get_base_dir())
	var img: Image = root.get_texture().get_image()
	_expect(img != null and img.get_width() > 0 and img.get_height() > 0, "抓取视口图像为空: " + rel_path)
	if img != null:
		var err := img.save_png(full_path)
		_expect(err == OK, "保存 PNG 失败: " + full_path)
		if is_sequence_frame:
			_frames.append(full_path)
		else:
			_screenshots.append(full_path)


func _assert_no_receipt_or_hint_occlusion(tag: String, require_active_receipt: bool = false) -> void:
	_hud.refresh()
	var receipts: Array[Rect2] = _world.active_receipt_rects()
	if require_active_receipt:
		_expect(not receipts.is_empty(), tag + "：预期应有在场收银/满堂彩小票，实际为空")
	var canvas_rect := Rect2(Vector2.ZERO, _hud.size)
	var door_rect: Rect2 = _world.object_bounds(TavernWorldView.INTERIOR_DOOR)
	var shop_rect: Rect2 = _world.object_bounds(TavernWorldView.SHOP)
	var clean_rect: Rect2 = _world.object_bounds(TavernWorldView.CLEANING)
	var bench := _hud.get_node("OpenWorkshop") as Button
	var plate := _hud.get_node("AssetPlate") as PanelContainer
	var banner := _hud.get_node("TutorialBanner") as PanelContainer
	var toast := _hud.get_node("Toast") as PanelContainer
	var panel := _hud.get_node("TavernPanel") as PanelContainer
	for idx: int in receipts.size():
		var r_rect: Rect2 = receipts[idx]
		_expect(canvas_rect.encloses(r_rect), "%s：小票#%d 超出画布边界被裁切 (%s vs %s)" % [tag, idx, r_rect, canvas_rect])
		_expect(not r_rect.intersects(door_rect), "%s：小票#%d 遮挡左侧客门 (%s)" % [tag, idx, r_rect])
		_expect(not r_rect.intersects(shop_rect), "%s：小票#%d 压上店铺立面 (%s)" % [tag, idx, r_rect])
		_expect(not r_rect.intersects(clean_rect), "%s：小票#%d 遮挡保洁站 (%s)" % [tag, idx, r_rect])
		if bench.visible:
			_expect(not r_rect.intersects(_ctrl_canvas_rect(bench)), "%s：小票#%d 与研发招牌重叠 (%s)" % [tag, idx, r_rect])
		if plate.visible:
			_expect(not r_rect.intersects(_ctrl_canvas_rect(plate)), "%s：小票#%d 与资产牌重叠 (%s)" % [tag, idx, r_rect])
		if banner.visible:
			_expect(not r_rect.intersects(_ctrl_canvas_rect(banner)), "%s：小票#%d 与引导横幅重叠 (%s)" % [tag, idx, r_rect])
		if toast.visible:
			_expect(not r_rect.intersects(_ctrl_canvas_rect(toast)), "%s：小票#%d 与顶部短提示重叠 (%s)" % [tag, idx, r_rect])
		if _hud.panel_open:
			var panel_rect := _ctrl_canvas_rect(panel)
			_expect(not r_rect.intersects(panel_rect), "%s：经营面板遮挡小票#%d (%s vs %s)" % [tag, idx, r_rect, panel_rect])
		for prev_i: int in idx:
			_expect(not r_rect.intersects(receipts[prev_i]), "%s：多张小票互相重叠 (%s vs %s)" % [tag, r_rect, receipts[prev_i]])

	# 校验拖拽工位浮牌不超出画布、不互相重叠、不被右停靠面板遮挡
	var hint_rects: Array[Rect2] = _world.active_station_hint_rects()
	for h_i: int in hint_rects.size():
		var h_rect: Rect2 = hint_rects[h_i]
		_expect(canvas_rect.encloses(h_rect), "%s：工位提示牌#%d 超出画布被裁切 (%s)" % [tag, h_i, h_rect])
		for prev_h: int in h_i:
			_expect(not h_rect.intersects(hint_rects[prev_h]), "%s：工位提示牌互相重叠 (%s vs %s)" % [tag, h_rect, hint_rects[prev_h]])

	# 校验场上价格/小费/掉落浮字不超出画布且不被右停靠面板裁切
	var float_rects: Array[Rect2] = _world.active_floater_rects()
	for f_i: int in float_rects.size():
		var f_rect: Rect2 = float_rects[f_i]
		_expect(canvas_rect.encloses(f_rect), "%s：场上价格/小费浮字#%d 超出画布被裁切 (%s)" % [tag, f_i, f_rect])
		if _hud.panel_open:
			var p_rect := _ctrl_canvas_rect(panel)
			_expect(not f_rect.intersects(p_rect), "%s：右停靠面板遮挡场上价格浮字#%d (%s vs %s)" % [tag, f_i, f_rect, p_rect])

	# 校验服务窗停业木牌不被引导手势图标压住，且屋顶绝不叠挂两条同义停业横条
	var service_signs: Array[Rect2] = _world.active_service_sign_rects()
	if _hud._pointer_cue != null and _hud._pointer_cue.visible:
		var cue_rect := _ctrl_canvas_rect(_hud._pointer_cue)
		for s_i: int in service_signs.size():
			_expect(not cue_rect.intersects(service_signs[s_i]),
				"%s：引导手势压住服务窗停业木牌#%d (%s vs %s)" % [tag, s_i, cue_rect, service_signs[s_i]])
	if banner.visible and toast.visible and _hud._is_hard_closed():
		_expect(not ExteriorHudPresenter.is_synonymous_closed_notice(_hud._toast_label.text, _sim),
			"%s：屋顶同时叠挂了停业补救横幅与同义停业短提示「%s」" % [tag, _hud._toast_label.text])

	# 校验「脏杯×N」前景徽标不超出画布、不与小票/面板/门牌冲突，且底边严格高于保洁站前驻留猫咪的耳尖
	var clean_alert_r: Rect2 = _world.active_cleaning_alert_rect()
	if clean_alert_r.size.x > 0.0:
		_expect(canvas_rect.encloses(clean_alert_r), "%s：脏杯提醒徽标超出画布 (%s)" % [tag, clean_alert_r])
		if _hud.panel_open:
			_expect(not clean_alert_r.intersects(_ctrl_canvas_rect(panel)), "%s：经营面板遮挡脏杯提醒徽标 (%s)" % [tag, clean_alert_r])
		for r_i: int in receipts.size():
			_expect(not clean_alert_r.intersects(receipts[r_i]), "%s：收银小票与脏杯提醒徽标重叠 (%s vs %s)" % [tag, clean_alert_r, receipts[r_i]])
		var clean_x: float = _sim.layout.clean_x()
		for p_val: Variant in _sim.people.values():
			var cat_p := p_val as TavernPerson
			if cat_p != null and cat_p.is_cat() and not cat_p.dragging and cat_p.landing <= 0.0 and not _world._behind_counter(cat_p):
				if absf(cat_p.position.x - clean_x) < 38.0:
					var cat_b: Rect2 = _world.person_bounds(cat_p)
					_expect(clean_alert_r.end.y <= cat_b.position.y + 0.5,
						"%s：脏杯提醒徽标被保洁站前猫咪(%s)耳尖遮挡或盖脸 (badge=%s vs cat=%s)" % [tag, cat_p.display_name(), clean_alert_r, cat_b])

	# 校验所有可见对白气泡：拖拽期让位、不出界、不互盖、尾针直指说话人头部、不遮挡任何高优入口与关键读数、同因不重复刷屏
	var bubble_entries: Array[Dictionary] = _world.active_bubble_entries()
	if _world._dragged_cat() != null:
		_expect(bubble_entries.is_empty(), tag + "：拖拽猫咪排班期间未隐藏场内闲聊气泡")
	var seen_reasons: Dictionary = {}
	var door_sign_r: Rect2 = _world.active_door_sign_rect()
	var lamp_strip_r: Rect2 = _world.active_lamp_strip_rect()
	for b_i: int in bubble_entries.size():
		var b_item: Dictionary = bubble_entries[b_i]
		var b_rect: Rect2 = b_item["rect"] as Rect2
		var b_person: TavernPerson = b_item["person"] as TavernPerson
		var b_hx: float = float(b_item["head_x"])
		var b_reason: String = str(b_item["reason_key"])
		_expect(canvas_rect.encloses(b_rect), "%s：气泡#%d(%s) 超出画布边界 (%s vs %s)" % [tag, b_i, b_person.speech, b_rect, canvas_rect])
		_expect(b_hx >= b_rect.position.x + 6.0 and b_hx <= b_rect.end.x - 6.0,
			"%s：气泡#%d(%s) 偏离说话人头部，无法辨认说话人 (head_x=%.1f, rect=%s)" % [tag, b_i, b_person.speech, b_hx, b_rect])
		if not b_reason.is_empty():
			_expect(not seen_reasons.has(b_reason), "%s：同屏重复出现多条同一原因(%s)的气泡" % [tag, b_reason])
			seen_reasons[b_reason] = true
		for prev_b: int in b_i:
			var prev_br: Rect2 = bubble_entries[prev_b]["rect"] as Rect2
			_expect(not b_rect.intersects(prev_br), "%s：气泡#%d 与气泡#%d 互相遮盖 (%s vs %s)" % [tag, b_i, prev_b, b_rect, prev_br])
		if _hud.panel_open:
			_expect(not b_rect.intersects(_ctrl_canvas_rect(panel)), "%s：气泡#%d 压上经营面板 (%s)" % [tag, b_i, b_rect])
		if bench.visible:
			_expect(not b_rect.intersects(_ctrl_canvas_rect(bench)), "%s：气泡#%d 遮挡研发招牌 (%s)" % [tag, b_i, b_rect])
		if plate.visible:
			_expect(not b_rect.intersects(_ctrl_canvas_rect(plate)), "%s：气泡#%d 遮挡资产牌 (%s)" % [tag, b_i, b_rect])
		if banner.visible:
			_expect(not b_rect.intersects(_ctrl_canvas_rect(banner)), "%s：气泡#%d 遮挡屋顶引导横幅 (%s)" % [tag, b_i, b_rect])
		if toast.visible:
			_expect(not b_rect.intersects(_ctrl_canvas_rect(toast)), "%s：气泡#%d 遮挡顶部短提示 (%s)" % [tag, b_i, b_rect])
		if _hud._pointer_cue != null and _hud._pointer_cue.visible:
			_expect(not b_rect.intersects(_ctrl_canvas_rect(_hud._pointer_cue)), "%s：气泡#%d 遮挡引导手势 (%s)" % [tag, b_i, b_rect])
		for r_i2: int in receipts.size():
			_expect(not b_rect.intersects(receipts[r_i2]), "%s：气泡#%d 遮挡收银/满堂彩小票#%d (%s vs %s)" % [tag, b_i, r_i2, b_rect, receipts[r_i2]])
		for f_i2: int in float_rects.size():
			_expect(not b_rect.intersects(float_rects[f_i2]), "%s：气泡#%d 遮挡小费/掉料浮字#%d (%s)" % [tag, b_i, f_i2, b_rect])
		for s_i2: int in service_signs.size():
			_expect(not b_rect.intersects(service_signs[s_i2]), "%s：气泡#%d 遮挡服务窗停业木牌 (%s)" % [tag, b_i, b_rect])
		if clean_alert_r.size.x > 0.0:
			_expect(not b_rect.intersects(clean_alert_r), "%s：气泡#%d 遮挡脏杯提醒徽标 (%s)" % [tag, b_i, b_rect])
		if door_sign_r.size.x > 0.0:
			_expect(not b_rect.intersects(door_sign_r), "%s：气泡#%d 遮挡进店门牌 (%s)" % [tag, b_i, b_rect])
		if lamp_strip_r.size.x > 0.0:
			_expect(not b_rect.intersects(lamp_strip_r), "%s：气泡#%d 遮挡门楣满堂彩五灯 (%s)" % [tag, b_i, b_rect])


func _assert_no_entrance_occlusion(tag: String, require_active_receipt: bool = false) -> void:
	_hud.refresh()
	_assert_typography_and_layout(tag)
	var door_rect: Rect2 = _world.object_bounds(TavernWorldView.INTERIOR_DOOR)
	var shop_rect: Rect2 = _world.object_bounds(TavernWorldView.SHOP)
	var clean_rect: Rect2 = _world.object_bounds(TavernWorldView.CLEANING)
	var bench_ctrl := _hud.get_node("OpenWorkshop") as Button
	var bench_rect: Rect2 = _ctrl_canvas_rect(bench_ctrl)
	var plate := _hud.get_node("AssetPlate") as PanelContainer
	if plate.visible:
		var plate_rect := _ctrl_canvas_rect(plate)
		_expect(not bench_rect.intersects(plate_rect), tag + "：研发招牌未避让资产牌")
		_expect(not plate_rect.intersects(door_rect), tag + "：资产牌遮挡客门")
	var banner := _hud.get_node("TutorialBanner") as PanelContainer
	if banner.visible:
		var banner_rect := _ctrl_canvas_rect(banner)
		_expect(not banner_rect.intersects(bench_rect), tag + "：引导横幅遮挡研发招牌")
		_expect(not banner_rect.intersects(door_rect), tag + "：引导横幅遮挡客门")
	var toast := _hud.get_node("Toast") as PanelContainer
	if toast.visible:
		var toast_rect := _ctrl_canvas_rect(toast)
		_expect(not toast_rect.intersects(bench_rect), tag + "：顶部短提示遮挡研发招牌")
		if _hud.panel_open:
			_expect(not toast_rect.intersects(_ctrl_canvas_rect(_hud.get_node("TavernPanel") as Control)), tag + "：顶部短提示与经营面板重叠")
	if _hud.panel_open:
		var panel := _hud.get_node("TavernPanel") as PanelContainer
		var panel_rect := _ctrl_canvas_rect(panel)
		_expect(not panel_rect.intersects(door_rect), tag + "：经营面板遮挡左侧客门")
		_expect(not panel_rect.intersects(shop_rect), tag + "：经营面板遮挡吧台服务窗")
		_expect(not panel_rect.intersects(clean_rect), tag + "：经营面板遮挡保洁站")
		_expect(not panel_rect.intersects(bench_rect), tag + "：经营面板遮挡独立研发招牌")
		_expect(panel.size.x <= HudView.PANEL_SIZE.x + 2.0, tag + "：经营面板被子控件撑宽 (%s)" % [panel.size])
		_expect(Rect2(Vector2.ZERO, _hud.size).encloses(panel_rect.grow(-0.5)),
			"%s：经营面板超出画布四边 (%s vs %s)" % [tag, panel_rect, _hud.size])
	_assert_no_receipt_or_hint_occlusion(tag, require_active_receipt)
	_assert_skyline_and_physical_bounds(tag)


func _stats_plank_gauges() -> Array:
	var gauges: Array = []
	if _hud != null and _hud._content != null:
		_collect_gauges(_hud._content, gauges)
	return gauges


func _assert_stats_bottom_row_pinned_and_visible(tag: String) -> void:
	_expect(_hud._pinned_bottom != null and _hud._pinned_bottom.visible, tag + "：经营页固定底栏 PinnedBottom 未显示")
	if _hud._pinned_bottom != null:
		_expect(_hud._pinned_bottom.get_parent() != _hud._scroll, tag + "：经营页固定底栏误放入 ScrollContainer")
	var ratio_lbl := _find_label_with_prefix(_hud._pinned_bottom, "画面比例") if _hud._pinned_bottom != null else null
	_expect(ratio_lbl != null and ratio_lbl.is_visible_in_tree(), tag + "：经营页固定底栏缺少「画面比例」标签")
	if DisplayServer.get_name() != "headless":
		var panel_sr := _ctrl_screen_rect(_hud.get_node("TavernPanel") as Control)
		var scroll_sr := _ctrl_screen_rect(_hud._scroll)
		var win_sr := Rect2(Vector2.ZERO, Vector2(root.size))
		if ratio_lbl != null:
			var r_sr := _ctrl_screen_rect(ratio_lbl)
			_expect(r_sr.position.y >= scroll_sr.end.y - 0.5 and r_sr.end.y <= panel_sr.end.y - 1.5 and win_sr.encloses(r_sr),
				"%s：经营页「画面比例」文字未完整固定在面板底栏内 (%s vs panel=%s)" % [tag, r_sr, panel_sr])
		for b_name: String in ["Scale0", "Scale1", "Scale2", "PeekMode", "Minimize", "Quit"]:
			var b_ctrl := _hud.find_child(b_name, true, false) as Control
			_expect(b_ctrl != null and b_ctrl.is_visible_in_tree(), "%s：经营页缺少按钮 %s" % [tag, b_name])
			if b_ctrl != null:
				_expect(not _hud._scroll.is_ancestor_of(b_ctrl), "%s：按钮 %s 仍在滚动容器内" % [tag, b_name])
				var b_sr := _ctrl_screen_rect(b_ctrl)
				_expect(b_sr.position.y >= scroll_sr.end.y - 0.5,
					"%s：滚动区遮压底部固定按钮 %s (btn_y=%.1f < scroll_end=%.1f)" % [tag, b_name, b_sr.position.y, scroll_sr.end.y])
				_expect(b_sr.end.y <= panel_sr.end.y - 1.5 and b_sr.end.y <= win_sr.end.y - 1.5 and panel_sr.grow(-0.5).encloses(b_sr),
					"%s：经营页底部按钮 %s 下缘被面板或窗口裁切 (btn=%s, panel=%s, win=%s)" % [tag, b_name, b_sr, panel_sr, win_sr])


func _make_lv5_closed_snapshot() -> Dictionary:
	var builder := TavernSimulation.new(77)
	builder.progress.coins = 860
	builder.progress.business_xp = 1120
	builder.progress.served_total = 78
	builder.progress.tutorial_step = 5
	builder.progress.recipes.assign(["camp_ale", "pine_lager", "goji_tonic", "pepper_mule", "overtime_fizz", "forest_sour", "campfire_old"])
	builder.progress.menu.assign(["overtime_fizz", "forest_sour", "campfire_old"])
	var extra_cat := TavernCat.from_data({
		"uid": 4, "name": "团子", "body": "bartender", "tint": 2, "rarity": 1,
		"craft": 1.65, "tidy": 0.95, "charm": 1.20, "works": 28, "station": ""
	})
	builder.progress.cats.append(extra_cat)
	builder.progress.next_cat_uid = 5
	for cat: TavernCat in builder.progress.cats:
		if cat.station.begins_with("bar"):
			cat.station = ""
	builder.buy_table_set()
	builder.buy_decor("camp_flags")
	builder.buy_decor("lantern")
	builder.buy_decor("chalkboard")
	return builder.to_snapshot()


func _make_lv5_material_gap_snapshot() -> Dictionary:
	var builder := TavernSimulation.new(99)
	builder.progress.coins = 940
	builder.progress.business_xp = 1280
	builder.progress.served_total = 165
	builder.progress.tutorial_step = 5
	builder.progress.materials = {
		"pine_bark": 1248,
		"goji": 1186,
		"black_pepper": 1094,
		"mint_leaf": 0,
		"coffee_bean": 0,
		"smoked_plum": 0,
	}
	builder.progress.recipes.assign(["camp_ale", "pine_lager", "goji_tonic", "pepper_mule", "overtime_fizz", "forest_sour", "campfire_old"])
	builder.progress.menu.assign(["camp_ale", "pine_lager", "goji_tonic", "overtime_fizz"])
	builder.progress.decor_owned.assign(["camp_flags"])
	builder.layout.decor.clear()
	builder.layout.place_decor("camp_flags")
	builder.progress.prosperity = builder.layout.prosperity() # 恰好繁荣 6
	builder.assign_cat(builder.progress.cats[0].uid, "bar_1")
	return builder.to_snapshot()


func _make_extreme_20cats_10drinks_longname_snapshot() -> Dictionary:
	var builder := TavernSimulation.new(888)
	builder.progress.coins = 3600
	builder.progress.business_xp = 1450
	builder.progress.served_total = 210
	builder.progress.tutorial_step = 5
	builder.progress.recipes.assign(TavernCatalog.DRINK_ORDER.duplicate())
	builder.progress.menu.clear()
	var custom_titles := {
		"camp_ale": "老营地琥珀鲜麦啤",
		"plum_whisky": "午夜烟熏梅子老冰",
		"brass_steam": "皇家黄铜蒸汽特调",
		"coral_sail": "珊瑚海风琥珀晚霞",
	}
	for idx: int in TavernCatalog.DRINK_ORDER.size():
		var d_id: String = TavernCatalog.DRINK_ORDER[idx]
		if builder.progress.menu.size() < TavernCatalog.MENU_LIMIT and d_id != "coral_sail":
			builder.progress.menu.append(d_id)
		if custom_titles.has(d_id) and DrinkTrial.TARGETS.has(d_id):
			var base: Array = DrinkTrial.TARGETS[d_id]
			builder.progress.formulas[d_id] = {
				"spirit": base[0],
				"doses": [base[1], base[2], base[3], base[4]],
				"method": base[5],
				"garnish": 1 if d_id == "plum_whisky" else 2,
				"strength": 50,
				"quality": 92,
				"title": str(custom_titles[d_id]),
			}
	var long_cat_names: Array[String] = [
		"皇家橘子奶盖猫", "乌龙椰果布丁", "冰镇芝麻汤圆", "焦糖玛奇朵喵", "深海鳕鱼花卷",
		"蜜桃气泡麻薯", "炭烤栗子可乐", "桂花酒酿米粒", "薄荷巧克力豆", "金汤肥牛饺子",
		"铜锣烧小煤球", "蒸汽发条螺丝", "芝士海盐奶盖", "抹茶红豆雪糕", "香草奶油馒头",
		"琥珀松仁年糕", "晚霞珊瑚橘猫",
	]
	builder.progress.cats[0].name = "皇家橘子奶盖猫"
	builder.progress.cats[0].station = "bar_0"
	builder.progress.cats[1].name = "深海鳕鱼汤圆猫"
	builder.progress.cats[1].station = "bar_1"
	for extra_i: int in range(builder.progress.cats.size(), TavernCatalog.MAX_CATS):
		var uid_val: int = extra_i + 1
		var nm: String = long_cat_names[(extra_i - 3) % long_cat_names.size()]
		if extra_i == TavernCatalog.MAX_CATS - 1:
			nm = "压轴焦糖布丁猫"
		builder.progress.cats.append(TavernCat.from_data({
			"uid": uid_val,
			"name": nm,
			"body": TavernCatalog.CAT_BODIES[extra_i % 3],
			"tint": extra_i % TavernCatalog.CAT_TINTS.size(),
			"rarity": mini(2, extra_i % 3),
			"craft": 1.15 + float(extra_i % 5) * 0.12,
			"tidy": 0.95 + float(extra_i % 4) * 0.10,
			"charm": 1.25 + float(extra_i % 3) * 0.15,
			"works": 30,
			"station": "",
		}))
	builder.progress.next_cat_uid = TavernCatalog.MAX_CATS + 1
	builder.buy_table_set()
	builder.buy_decor("camp_flags")
	builder.buy_decor("lantern")
	builder.buy_decor("chalkboard")
	builder.buy_decor("string_lights")
	return builder.to_snapshot()


func _make_peak_3cats_snapshot(clean_staffed: bool = true) -> Dictionary:
	var snap: Dictionary = _make_extreme_20cats_10drinks_longname_snapshot()
	var builder := TavernSimulation.new(889)
	builder.restore(snap)
	builder.progress.cats.resize(3)
	builder.progress.cats[0].station = "bar_0"
	builder.progress.cats[1].station = "bar_1"
	builder.progress.cats[2].station = "clean_0" if clean_staffed else ""
	return builder.to_snapshot()


func _run() -> void:
	_out_dir = _parse_out_dir()
	if not _out_dir.is_empty():
		_ensure_dir(_out_dir)
		_ensure_dir(_out_dir.path_join("screenshots"))
		_ensure_dir(_out_dir.path_join("crops"))
		_ensure_dir(_out_dir.path_join("frames"))
		_ensure_dir(_out_dir.path_join("test_saves"))

	var host_screens: Array[Dictionary] = []
	if DisplayServer.get_name() != "headless":
		for s_idx: int in DisplayServer.get_screen_count():
			host_screens.append({
				"screen_index": s_idx,
				"physical_size": str(DisplayServer.screen_get_size(s_idx)),
				"usable_rect": str(DisplayServer.screen_get_usable_rect(s_idx)),
				"dpi": DisplayServer.screen_get_dpi(s_idx),
				"os_scale": DisplayServer.screen_get_scale(s_idx),
			})

	var report := {
		"version": "v7",
		"engine": Engine.get_version_info(),
		"display_driver": DisplayServer.get_name(),
		"video_adapter": RenderingServer.get_video_adapter_name(),
		"official_save_untouched": SaveService.SAVE_PATH,
		"host_display_environment": {
			"screen_count": host_screens.size(),
			"screens": host_screens,
			"test_scope_honest_note": "单窗口离屏原生 OpenGL 实际窗口帧缓冲实测：逐档修改根 Window 物理像素尺寸与 content_scale_size 并抓取真实 GPU 渲染帧，未跨多物理显示器搬移实机任务栏窗口，未改动操作系统全局 DPI。",
		},
		"scenarios": {},
	}

	# =========================================================================
	# 演练 1：5级店停业识别 -> 去重候选与岗位能力直读 -> 复开与首单后即刻回归顺畅 + 08/09进度条准确比例
	# =========================================================================
	await _mount_tavern(_make_lv5_closed_snapshot(), 1920.0, "01_lv5_closed_to_reopen.cfg")
	_sim.spawn_passerby("customer_squirrel").position.x = _sim.layout.decision_x() + 18.0
	_sim.spawn_passerby("customer_dog").position.x = _sim.layout.decision_x() + 72.0
	_sim.spawn_passerby("customer_rabbit").position.x = _sim.layout.decision_x() + 126.0
	for _s: int in 35:
		_sim.advance(0.2)
	for _p: int in 4:
		var p := _sim.spawn_passerby()
		p.position.x = _sim.layout.decision_x() + 6.0
		_sim.advance(1.0)
	_hud.refresh()

	var diag_closed := ExteriorHudPresenter.diagnose_business(_sim)
	_expect(_sim.open_bar_slots() == 0 and int(_sim.progress.summary()["coins"]) == 0, "5级停业档初始状态不符")
	_expect(str(diag_closed["state"]) == "no_bartender", "未识别无调酒停业状态")
	_assert_no_entrance_occlusion("1920停业街面")
	await _capture_png("screenshots/01_lv5_closed_street.png")
	await _capture_png("frames/reopen_00_closed_street.png", true)

	_hud.show_tab("经营")
	await _settle_frames(2)
	var stats_blob := _visible_text_blob(_hud.get_node("TavernPanel"))
	_expect(not (_hud.get_node("TutorialBanner") as PanelContainer).visible, "展开面板时屋顶停业横幅未自动收起")
	_expect(stats_blob.contains("两个调酒窗均无猫猫值守") and stats_blob.contains("去安排调酒猫"), "经营页未用自然中文说明双调酒窗无人与下一步: " + stats_blob)
	_assert_no_entrance_occlusion("1920经营页")
	await _capture_png("screenshots/02_lv5_closed_business_tab.png")
	await _capture_png("frames/reopen_01_business_diagnosis.png", true)

	var diag_btn := _hud.find_child("DiagAction", true, false) as Button
	_expect(diag_btn != null and diag_btn.visible, "经营页缺少直达修复键")
	diag_btn.pressed.emit()
	await _settle_frames(2)
	_expect(_hud._tab == "猫猫", "经营页修复键未跳入猫猫页")
	var quick_b0 := _hud.find_child("QuickAssign_bar_0", true, false) as Button
	var quick_b1 := _hud.find_child("QuickAssign_bar_1", true, false) as Button
	_expect(quick_b0 != null and quick_b1 != null and quick_b0.text != quick_b1.text,
		"两个空调酒窗未去重推荐不同候选猫 (%s vs %s)" % [quick_b0.text if quick_b0 else "", quick_b1.text if quick_b1 else ""])
	_hud._focus_cat_uid = 4 # 聚焦团子
	_hud.refresh()
	await _settle_frames(2)
	var cats_blob := _visible_text_blob(_hud.get_node("TavernPanel"))
	_expect(cats_blob.contains("1号调酒窗·空缺") and cats_blob.contains("2号调酒窗·空缺"), "猫猫页未清晰展示两个空缺调酒窗: " + cats_blob)
	_expect(cats_blob.contains("调酒") and cats_blob.contains("保洁") and cats_blob.contains("魅力") and cats_blob.contains("(出杯)"),
		"猫猫页未直读展示调酒/保洁/魅力岗位含义: " + cats_blob)
	_expect(cats_blob.contains("派上调酒窗即可恢复迎客"), "猫猫页详情条未说明派猫恢复迎客结果: " + cats_blob)
	_assert_no_entrance_occlusion("1920猫猫页停业")
	await _capture_png("screenshots/03_lv5_closed_cats_empty_slots.png")
	await _capture_png("frames/reopen_02_cats_empty_slots.png", true)

	quick_b0 = _hud.find_child("QuickAssign_bar_0", true, false) as Button
	quick_b0.pressed.emit()
	await _settle_frames(2)
	_expect(_sim.open_bar_slots() == 1, "一键派猫后调酒窗未开启")
	var reopened_cats_blob := _visible_text_blob(_hud.get_node("TavernPanel"))
	_expect(reopened_cats_blob.contains("唯一在岗调酒猫") and reopened_cats_blob.contains("暂停接单"),
		"唯一在岗调酒猫撤离警告缺失: " + reopened_cats_blob)
	_expect(_hud._toasts.size() == 1 and _hud._toast_left <= HudView.SHIFT_TOAST_SECONDS, "排班短提示时长未收紧至 2.4 秒内")
	_assert_no_entrance_occlusion("1920派首猫复开")
	await _capture_png("screenshots/04_lv5_reopened_cats_feedback.png")
	await _capture_png("frames/reopen_03_assigned_first_bar.png", true)

	var amo_b1 := _hud.find_child("Cat2_bar_1", true, false) as Button
	_expect(amo_b1 != null and not amo_b1.disabled, "2号调酒窗按钮不可用")
	amo_b1.pressed.emit()
	await _settle_frames(2)
	_expect(_sim.open_bar_slots() == 2, "2号调酒窗未补满")
	await _capture_png("frames/reopen_04_both_bars_staffed.png", true)

	_hud.show_tab("经营")
	await _settle_frames(2)
	var reopen_stats_blob := _visible_text_blob(_hud.get_node("TavernPanel"))
	_expect(reopen_stats_blob.contains("调酒猫已到岗") and reopen_stats_blob.contains("在岗 2/2 窗"),
		"复开后首单前经营页未进入短暂到岗承接态: " + reopen_stats_blob)
	_assert_no_entrance_occlusion("1920复开待首单")
	await _capture_png("screenshots/05_lv5_reopened_warming_stats.png")
	await _capture_png("frames/reopen_05_business_reopened_warming.png", true)

	_hud.set_panel_open(false)
	var coins_before_reopen_sale: int = _sim.progress.coins
	var guest := _sim.spawn_passerby("customer_rabbit")
	guest.position.x = _sim.layout.decision_x() + 14.0
	for frame_idx: int in range(6, 18):
		_sim.advance(1.15)
		_world._process(0.16)
		_hud._process(0.16)
		await _capture_png("frames/reopen_%02d_live_recovery.png" % frame_idx, true)

	var guard_ticks := 0
	while _sim.progress.coins <= coins_before_reopen_sale and guard_ticks < 200:
		_sim.advance(0.25)
		_world._process(0.1)
		_hud._process(0.1)
		guard_ticks += 1
	_expect(_sim.progress.coins > coins_before_reopen_sale, "复开后路人未进店产生实际收入")
	_expect(not _hud._awaiting_reopen_sale, "复开首单成交后 _awaiting_reopen_sale 未立即结束")
	_assert_no_entrance_occlusion("1920复开首单小票", true)
	await _capture_png("screenshots/06_lv5_reopened_sale_receipt.png")
	await _capture_png("frames/reopen_18_sale_settled.png", true)

	_hud.show_tab("经营")
	await _settle_frames(2)
	var post_sale_blob := _visible_text_blob(_hud.get_node("TavernPanel"))
	_expect(post_sale_blob.contains("营业顺畅") and not post_sale_blob.contains("调酒猫已到岗") and not post_sale_blob.contains("已复开"),
		"复开首单成交后经营页仍滞留复工提示: " + post_sale_blob)
	_assert_no_entrance_occlusion("1920复开后常态经营页")
	await _capture_png("screenshots/07_lv5_reopened_confirmed_stats.png")
	await _capture_png("frames/reopen_19_business_confirmed.png", true)

	# 08：零桌停业 —— 重点核验座位=0 时进度条严格为 0.0（无历史残影红条！）
	for sid: String in _sim.layout.set_ids():
		for s_i: int in 2:
			_sim.layout.seat("%s:%d" % [sid, s_i])["occupant"] = ""
		_sim.store_table_set(sid)
	_hud.refresh()
	await _settle_frames(2)
	var gauges_08 := _stats_plank_gauges()
	var ratio_08: float = (gauges_08[2] as HudView.PixelGauge).ratio if gauges_08.size() >= 3 else -1.0
	_expect(gauges_08.size() == 3 and is_equal_approx(ratio_08, 0.0),
		"08号零桌状态座位进度条仍残留非零填充: ratio=%s" % [ratio_08])
	_assert_no_entrance_occlusion("1920零桌诊断08")
	await _capture_png("screenshots/08_diagnosis_no_table.png")

	# 09：全脏占用 2/2 座 —— 重点核验座位进度条严格为 1.0（100% 满条，不再似空条！）
	var placed_set := _sim.place_table_set()
	_sim.unassign_cat(_sim.station_cat("clean_0").cat.uid)
	_sim.layout.seat(placed_set + ":0")["dirty"] = true
	_sim.layout.seat(placed_set + ":0")["cup"] = "empty"
	_sim.layout.seat(placed_set + ":1")["dirty"] = true
	_sim.layout.seat(placed_set + ":1")["cup"] = "empty"
	_hud._awaiting_reopen_sale = false
	_hud._reopen_wait_left = 0.0
	_hud.refresh()
	await _settle_frames(2)
	var gauges_09 := _stats_plank_gauges()
	var ratio_09: float = (gauges_09[2] as HudView.PixelGauge).ratio if gauges_09.size() >= 3 else -1.0
	_expect(gauges_09.size() == 3 and is_equal_approx(ratio_09, 1.0),
		"09号全脏占用(2/2座)座位进度条未绘制 100%% 满条: ratio=%s" % [ratio_09])
	_assert_no_entrance_occlusion("1920脏座诊断09")
	await _capture_png("screenshots/09_diagnosis_dirty_seats.png")

	report["scenarios"]["lv5_closed_to_reopen"] = {
		"coins_before": coins_before_reopen_sale,
		"coins_after": _sim.progress.coins,
		"no_table_seat_bar_ratio": ratio_08,
		"all_dirty_seat_bar_ratio": ratio_09,
	}

	# =========================================================================
	# 演练 2：满级繁荣6缺料 -> 建造顶栏固定不露半行、去除行内与按钮双写价格 -> 酒单选中加班续命水详情固定完整不截断
	# =========================================================================
	await _mount_tavern(_make_lv5_material_gap_snapshot(), 1920.0, "02_lv5_material_gap.cfg")
	_hud.show_tab("研发")
	await _settle_frames(2)
	_hud._focus_research_drink = "mint_breeze"
	_hud.refresh()
	await _settle_frames(2)
	var res_blob := _visible_text_blob(_hud.get_node("TavernPanel"))
	_expect(res_blob.contains("1248") and res_blob.contains("当前繁荣 6，还差 19 繁荣")
		and res_blob.contains("去布置") and res_blob.contains("喝任意酒离店有85%概率掉"),
		"研发页未用自然中文明确写出还差 19 繁荣、去布置及喝任意酒离店概率掉料: " + res_blob)
	_assert_no_entrance_occlusion("1920研发缺料页10")
	await _capture_png("screenshots/10_material_gap_research_tab.png")

	# 11：去布置 -> 滚动陈设列表到全息特调牌，验证顶栏完全固定不露半行，且可买项不双写价格
	var gap_jump := _hud.find_child("ResearchLinkJump", true, false) as Button
	_hud._focus_decor_id = "chalkboard"
	gap_jump.pressed.emit()
	await _settle_frames(2)
	_hud._scroll.scroll_vertical = 84
	await _settle_frames(2)
	var build_blob := _visible_text_blob(_hud.get_node("TavernPanel"))
	_expect(build_blob.contains("街景繁荣 6/25（还差 19 繁荣）") and build_blob.contains("偶访围巾狐狸"),
		"建造页未完整展示顶栏 6/25 还差 19 繁荣及狐狸偶访口径: " + build_blob)
	_expect(not build_blob.contains("170金 | 繁荣+24 | 购买 170金"), "建造页可买陈设仍存在行内与按钮双写价格: " + build_blob)
	_assert_no_entrance_occlusion("1920建造门槛前11")
	await _capture_png("screenshots/11_material_gap_build_milestone.png")

	# 12：购买全息特调牌跨过25门槛 -> 验证滚动位置保持且顶栏不露半行
	var buy_chalk := _hud.find_child("Decor_chalkboard", true, false) as Button
	buy_chalk.pressed.emit()
	await _settle_frames(2)
	var fox_w2: int = int(TavernCatalog.SPECIES["customer_fox"]["weights"][2])
	var build_after_blob := _visible_text_blob(_hud.get_node("TavernPanel"))
	_expect(build_after_blob.contains("街景繁荣 30/95（还差 65 繁荣）") and build_after_blob.contains("围巾狐狸升常客(%d%%，可掉烟熏梅)" % fox_w2),
		"建造页跨过 25 门槛后未更新 95 狐狸常客目标: " + build_after_blob)
	_expect(_hud._scroll.scroll_vertical >= 40, "建造页点击下部陈设操作后列表意外跳回首行")
	_assert_no_entrance_occlusion("1920建造跨25后12")
	await _capture_png("screenshots/12_build_after_reaching_25.png")

	# 13：切到酒单页并选中下部“加班续命水”且滚动列表 —— 验证详情固定在顶部完整可见、绝不随列表滚出或截断！
	_sim.progress.formulas["overtime_fizz"] = {"quality": 88, "garnish": 1}
	_sim.progress.changed.emit()
	_hud._focus_menu_drink = "overtime_fizz"
	_hud.show_tab("酒单")
	await _settle_frames(2)
	_hud._scroll.scroll_vertical = 72
	await _settle_frames(2)
	var g1_name: String = DrinkTrial.GARNISHES[1]
	var g1_ap: int = roundi(TavernCatalog.GARNISH_APPEAL_BONUS[1] * 100.0)
	var g1_tm: int = roundi((TavernCatalog.GARNISH_TIME_FACTOR[1] - 1.0) * 100.0)
	var expected_g1 := "配%s(吸引+%d个百分点，用时+%d%%)" % [g1_name, g1_ap, g1_tm]
	var pinned_13_blob := _visible_text_blob(_hud._pinned)
	var menu_13_blob := _visible_text_blob(_hud.get_node("TavernPanel"))
	_expect(pinned_13_blob.contains("「加班续命水」88分") and pinned_13_blob.contains(expected_g1)
		and pinned_13_blob.contains("基准12.8秒→实调")
		and pinned_13_blob.contains("对该客吸引+12点·付价+20%")
		and not pinned_13_blob.contains("掉枸杞")
		and pinned_13_blob.contains("本酒吸引：员工客")
		and pinned_13_blob.contains("空座接单时进店意愿：员工客")
		and pinned_13_blob.contains("~")
		and pinned_13_blob.contains("偶访,满95繁荣常驻")
		and menu_13_blob.contains("基准12.8秒"),
		"13号图顶部详情未准确呈现单杯用时、基准/实调秒数、同级物种意愿区间与无歧义偏好: " + pinned_13_blob)
	_assert_no_entrance_occlusion("1920酒单固定详情13")
	await _capture_png("screenshots/13_menu_tab_patron_preference.png")

	# =========================================================================
	# 演练 3：14自然中文“唯一在售/不可下架”、16直读“调酒/保洁/魅力”与招募说明、17桌椅说明不截断、18座位1/4有25%条且分清待统计
	# =========================================================================
	var edge_builder := TavernSimulation.new(314)
	edge_builder.progress.coins = 45
	edge_builder.progress.business_xp = 20
	edge_builder.progress.tutorial_step = 5
	await _mount_tavern(edge_builder.to_snapshot(), 1920.0, "03_edge_predictions.cfg")

	# 14：唯一在售 + 不可下架（取代不自然的“保底保留”）
	_hud.show_tab("酒单")
	await _settle_frames(2)
	var last_btn := _hud.find_child("Menu_camp_ale", true, false) as Button
	var menu14_blob := _visible_text_blob(_hud.get_node("TavernPanel"))
	_expect(last_btn != null and last_btn.disabled and last_btn.text == "不可下架"
		and menu14_blob.contains("唯一在售")
		and menu14_blob.contains("基准7.0秒→实调5.6秒")
		and menu14_blob.contains("满25繁荣来")
		and menu14_blob.contains("满25偶访"),
		"14号最后一款酒未完整呈现唯一在售、基准7.0秒→实调5.6秒及未到访门槛: " + menu14_blob)
	_assert_no_entrance_occlusion("1920唯一在售14")
	await _capture_png("screenshots/14_edge_menu_last_one.png")

	# 15：满10款菜单滚动到底点选未上架“珊瑚帆”查看固定详情与“酒单已满”
	for d_id: String in DrinkTrial.HOUSE:
		_sim.progress.recipes.append(d_id)
		if _sim.progress.menu.size() < TavernCatalog.MENU_LIMIT:
			_sim.progress.menu.append(d_id)
	_sim.progress.changed.emit()
	await _settle_frames(2)
	_hud._scroll.scroll_vertical = 260
	await _settle_frames(2)
	var before_pick_scroll: int = _hud._scroll.scroll_vertical
	_hud._focus_menu_drink = "coral_sail"
	_hud._dirty = true
	_hud.refresh()
	await _settle_frames(2)
	_expect(_hud._scroll.scroll_vertical == before_pick_scroll and before_pick_scroll > 80,
		"15号在列表底部点选酒款后滚动条意外跳回首行 (%d -> %d)" % [before_pick_scroll, _hud._scroll.scroll_vertical])
	var full_btn := _hud.find_child("Menu_coral_sail", true, false) as Button
	_expect(full_btn != null and full_btn.disabled and full_btn.text == "酒单已满", "满10款菜单未标明酒单已满")
	var auto_inf_btn := _hud.find_child("AutoInfuseToggle", true, false) as Button
	var inf_focus_btn := _hud.find_child("InfuseFocused", true, false) as Button
	_expect(auto_inf_btn != null and inf_focus_btn != null, "酒单页缺少余料自动精酿开关或手动精酿升星按钮")
	_sim.progress.add_material("black_pepper", 4)
	_hud._dirty = true
	_hud.refresh()
	await _settle_frames(1)
	inf_focus_btn = _hud.find_child("InfuseFocused", true, false) as Button
	_expect(inf_focus_btn != null and not inf_focus_btn.disabled, "余料充足时选中酒款的精酿按钮未解锁可点")
	inf_focus_btn.pressed.emit()
	await _settle_frames(2)
	_expect(_sim.progress.infusion_stars("coral_sail") == 1 and _visible_text_blob(_hud._pinned).contains("精酿1星"), "点击精酿按钮后酒单详情未同步 1 星加成")
	_assert_no_entrance_occlusion("1920满10款菜单15")
	await _capture_png("screenshots/15_edge_menu_full_10.png")

	# 16：直读“调酒/保洁/魅力”与岗位说明 + “招募新猫60金(下次110)” + “还差 15金”
	_hud.show_tab("猫猫")
	await _settle_frames(2)
	var lock_b1 := _hud.find_child("Cat1_bar_1", true, false) as Button
	var rec_btn := _hud.find_child("Recruit", true, false) as Button
	var cats_edge_blob := _visible_text_blob(_hud.get_node("TavernPanel"))
	_expect(lock_b1 != null and lock_b1.disabled and lock_b1.text == "2级开" and cats_edge_blob.contains("2级开放"),
		"1级未标明 2级开放: " + cats_edge_blob)
	_expect(cats_edge_blob.contains("调酒0.90") and cats_edge_blob.contains("保洁0.80") and cats_edge_blob.contains("魅力1.50"),
		"16号猫行未直读写出调酒/保洁/魅力: " + cats_edge_blob)
	var expected_gacha_note := "招募%d金(下次%d)" % [TavernCatalog.gacha_cost(0), TavernCatalog.gacha_cost(1)]
	_expect(rec_btn != null and rec_btn.disabled and rec_btn.text == "还差 15金" and cats_edge_blob.contains(expected_gacha_note),
		"16号招募区未直读说明招募新猫费用与下次涨价: " + cats_edge_blob)
	_assert_no_entrance_occlusion("1920猫猫直读与招募16")
	await _capture_png("screenshots/16_edge_cats_lock_and_recruit_cost.png")

	# 17：桌椅外观说明绝不截断 + 可买陈设去除行内双写价格 + 客人就座中
	var diner := _sim.spawn_passerby("customer_squirrel")
	_expect(_sim.admit(diner).is_empty(), "测试顾客未能进店占座")
	var occupied_set_id: String = _sim.layout.seat_set(diner.seat_id)
	_hud.selected_id = occupied_set_id
	_hud.show_tab("建造")
	await _settle_frames(2)
	var store_btn := _hud.find_child("StoreTableSet", true, false) as Button
	var cycle_btn := _hud.find_child("CycleLook", true, false) as Button
	var build_edge_blob := _visible_text_blob(_hud.get_node("TavernPanel"))
	_expect(store_btn != null and store_btn.disabled and store_btn.text == "客人就座中", "有人占座时收桌键未标明客人就座中")
	_expect(cycle_btn != null and cycle_btn.disabled and cycle_btn.text == "满25繁荣换装", "0繁荣时换装键未标明满25繁荣换装")
	_expect(build_edge_blob.contains("桌椅外观：霓虹吧台椅（基础款）"), "17号桌椅外观说明不完整: " + build_edge_blob)
	_expect(not build_edge_blob.contains("30金 | 繁荣+6 | 购买 30金"), "17号可买陈设仍双写30金价格: " + build_edge_blob)
	_assert_no_entrance_occlusion("1920建造不截断无双写17")
	await _capture_png("screenshots/17_edge_build_occupied_and_locks.png")

	# 18：1/4座进度条准确绘制 25% + 分清待统计与实际值 + 白天新经济口径
	_sim.day_clock = TavernSimulation.NIGHT + 120.0
	_hud.show_tab("经营")
	await _settle_frames(2)
	var gauges_18 := _stats_plank_gauges()
	_expect(gauges_18.size() == 3 and is_equal_approx((gauges_18[0] as HudView.PixelGauge).ratio, 0.0)
		and is_equal_approx((gauges_18[1] as HudView.PixelGauge).ratio, 0.0)
		and is_equal_approx((gauges_18[2] as HudView.PixelGauge).ratio, 0.25),
		"18号进度条比例与实际值/待统计态不符: ratios=[%.2f, %.2f, %.2f]" % [
			(gauges_18[0] as HudView.PixelGauge).ratio,
			(gauges_18[1] as HudView.PixelGauge).ratio,
			(gauges_18[2] as HudView.PixelGauge).ratio,
		])
	var daytime_blob := _visible_text_blob(_hud.get_node("TavernPanel"))
	var traffic_pct: int = roundi(TavernSimulation.DAY_TRAFFIC * 100.0)
	var time_save_pct: int = roundi((1.0 - 1.0 / TavernCatalog.DAY_CRAFT_BONUS) * 100.0)
	_expect(daytime_blob.contains("满5人统计比例") and daytime_blob.contains("忙碌度待统计") and daytime_blob.contains("当前就座 1/4 座"),
		"18号未清晰区分实际值与暂未统计态: " + daytime_blob)
	_expect(daytime_blob.contains("白天清闲时段 · 客流约为夜晚四成")
		and daytime_blob.contains("当前单客离店掉率 57%（夜晚 35%，高 22 个百分点）")
		and not daytime_blob.contains("封顶")
		and daytime_blob.contains("单杯调酒省时 %d%%" % time_save_pct)
		and daytime_blob.contains("客流%d%%·单客掉率57%%/夜35%%·调酒省时%d%%" % [traffic_pct, time_save_pct])
		and not daytime_blob.contains("适合收集稀有原料"),
		"18号低销量档未如实展示 35%→57%(高22个百分点) 与单杯省时15%: " + daytime_blob)
	_assert_no_entrance_occlusion("1920白天与进度条18")
	var quit_box := {"err": ERR_UNCONFIGURED}
	_hud.quit_requested.connect(func() -> void:
		quit_box["err"] = _save_service.save_game(_sim.to_snapshot()), CONNECT_ONE_SHOT)
	await _capture_png("screenshots/18_edge_daytime_and_save_quit.png")
	var quit_btn := _hud.find_child("Quit", true, false) as Button
	quit_btn.pressed.emit()
	_expect(int(quit_box["err"]) == OK, "点击保存退出未成功触发独立测试存档保存")

	# =========================================================================
	# 演练 4：开张/首杯/满堂彩指引 + 1280/120%/100%/80%/2560 全档位满堂彩小票零遮挡
	# =========================================================================
	await _mount_tavern({}, 1920.0, "04_opening_and_scales.cfg")
	_hud.refresh()
	_assert_no_entrance_occlusion("开张1920")
	await _capture_png("screenshots/19_guide_opening_auto_serve.png")

	while _sim.progress.served_total < 1 and _sim.clock < 15.0:
		_sim.advance(0.1)
	_hud.refresh()
	_assert_no_entrance_occlusion("首杯后1920")
	await _capture_png("screenshots/20_guide_after_first_cup.png")

	_sim.progress.recipes.append("pine_lager")
	_sim.progress.menu.append("pine_lager")
	_sim.progress.add_coins(60)
	_sim.buy_decor("camp_flags")
	while _sim.progress.served_total < 4 and _sim.clock < 200.0:
		_sim.advance(0.25)
	_hud.refresh()
	_assert_no_entrance_occlusion("满堂彩4/5杯1920")
	await _capture_png("screenshots/21_guide_full_house_4_of_5.png")

	while _sim.progress.served_total < 5 and _sim.clock < 260.0:
		_sim.advance(0.1)
	_hud.refresh()
	_assert_no_entrance_occlusion("满堂彩5灯与小票1920", true)
	await _capture_png("screenshots/22_full_house_5_lamps_quiet_ambient.png")

	_expect(_sim.begin_drag("cat_1", false), "无法拖起待机猫元宝")
	_sim.drag_to(Vector2(_sim.layout.station_x("bar_0"), TavernLayout.GROUND - 28.0))
	_hud.refresh()
	_world.queue_redraw()
	_assert_no_receipt_or_hint_occlusion("1920拖猫浮牌23")
	await _capture_png("screenshots/23_drag_cat_station_swap_hints.png")
	_sim.drag_to(Vector2(_sim.layout.cat_spot_x(0), TavernLayout.GROUND))
	_sim.end_drag()

	_hud.pulse_assets()
	_hud.show_tab("猫猫")

	_resize_stage(1280.0, 1.0)
	await _settle_frames(2)
	_assert_no_entrance_occlusion("窄画布1280含满堂彩小票", true)
	await _capture_png("screenshots/24_layout_narrow_1280_right_dock.png")

	var usable_1080p := Rect2i(0, 0, 1920, 1040)
	var geom_120 := _apply_strip_geometry(usable_1080p, 1.2)
	await _settle_frames(2)
	_expect((geom_120["rect"] as Rect2i).end.y == usable_1080p.end.y, "120% 条带窗口未严格贴底")
	_assert_no_entrance_occlusion("120%缩放(1600逻辑宽/1920x336物理窗口)含满堂彩小票", true)
	await _capture_png("screenshots/25_scale_120_percent.png")

	var geom_100 := _apply_strip_geometry(usable_1080p, 1.0)
	await _settle_frames(2)
	_expect((geom_100["rect"] as Rect2i).end.y == usable_1080p.end.y, "100% 条带窗口未严格贴底")
	_assert_no_entrance_occlusion("100%缩放(1920逻辑宽/1920x280物理窗口)含满堂彩小票", true)
	await _capture_png("screenshots/26_scale_100_percent.png")

	# 采集 100% 原生 1:1 窗口下关键中文字形与角色物理像素基准
	var ref_100_metrics := {}
	var cat_phys_h_100: float = 0.0
	if DisplayServer.get_name() != "headless":
		var img_100: Image = root.get_texture().get_image()
		var cat1_p := _sim.people.get("cat_1") as TavernPerson
		if cat1_p != null:
			var cb100 := _world.person_bounds(cat1_p)
			var c_xform100: Transform2D = _window_canvas_xform() * _world.get_global_transform_with_canvas()
			cat_phys_h_100 = (c_xform100 * cb100.end - c_xform100 * cb100.position).y
		var probes_100 := {
			"craft_label": _find_label_with_prefix(_hud._content, "调酒"),
			"tidy_label": _find_label_with_prefix(_hud._content, "保洁"),
			"charm_label": _find_label_with_prefix(_hud._content, "魅力"),
			"recruit_btn": _hud.find_child("Recruit", true, false) as Control,
			"plate_coin": _hud._plate_coin as Control,
			"bench_btn": _hud.get_node("OpenWorkshop") as Control,
		}
		for p_key: String in probes_100:
			var c_node := probes_100[p_key] as Control
			_expect(c_node != null, "100% 字形基准缺少控件: " + p_key)
			if c_node != null:
				var sr := Rect2i(_ctrl_screen_rect(c_node).position.round(), _ctrl_screen_rect(c_node).size.round())
				var bg_c := TavernTheme.GOLD if p_key == "recruit_btn" else TavernTheme.PANEL
				if p_key == "plate_coin":
					bg_c = TavernTheme.DEEP
				ref_100_metrics[p_key] = {
					"size": sr.size,
					"lit": _count_foreground_pixels(img_100, sr, bg_c),
				}

	var geom_80 := _apply_strip_geometry(usable_1080p, 0.8)
	await _settle_frames(2)
	_expect((geom_80["rect"] as Rect2i).end.y == usable_1080p.end.y, "80% 条带窗口未严格贴底")
	_assert_no_entrance_occlusion("80%缩放(2400逻辑宽/1920x224物理窗口)含满堂彩小票", true)
	await _capture_png("screenshots/27_scale_80_percent.png")

	# 像素级逐控件比对 80% 实际窗口(1920x224) 与 100% 实际窗口(1920x280) 的字形笔画点亮像素数与角色 80% 世界尺寸
	var glyph_parity_report := {}
	if DisplayServer.get_name() != "headless":
		var img_80: Image = root.get_texture().get_image()
		_expect(img_80.get_size() == Vector2i(1920, 224), "27号图未在真实 1920x224 物理窗口渲染: %s" % [img_80.get_size()])
		var cat1_p80 := _sim.people.get("cat_1") as TavernPerson
		if cat1_p80 != null and cat_phys_h_100 > 1.0:
			var cb80 := _world.person_bounds(cat1_p80)
			var c_xform80: Transform2D = _window_canvas_xform() * _world.get_global_transform_with_canvas()
			var cat_phys_h_80: float = (c_xform80 * cb80.end - c_xform80 * cb80.position).y
			var world_ratio: float = cat_phys_h_80 / cat_phys_h_100
			_expect(absf(world_ratio - 0.8) <= 0.03,
				"80%% 档角色世界物理高度比例偏离 0.80 (100%%=%.1fpx, 80%%=%.1fpx, ratio=%.3f)" % [cat_phys_h_100, cat_phys_h_80, world_ratio])
			glyph_parity_report["world_character_height_100_px"] = cat_phys_h_100
			glyph_parity_report["world_character_height_80_px"] = cat_phys_h_80
			glyph_parity_report["world_character_scale_ratio"] = world_ratio
		var probes_80 := {
			"craft_label": _find_label_with_prefix(_hud._content, "调酒"),
			"tidy_label": _find_label_with_prefix(_hud._content, "保洁"),
			"charm_label": _find_label_with_prefix(_hud._content, "魅力"),
			"recruit_btn": _hud.find_child("Recruit", true, false) as Control,
			"plate_coin": _hud._plate_coin as Control,
			"bench_btn": _hud.get_node("OpenWorkshop") as Control,
		}
		for p_key: String in probes_80:
			var c80 := probes_80[p_key] as Control
			if c80 != null and ref_100_metrics.has(p_key):
				var sr80 := Rect2i(_ctrl_screen_rect(c80).position.round(), _ctrl_screen_rect(c80).size.round())
				var sz100: Vector2i = ref_100_metrics[p_key]["size"]
				var lit100: int = int(ref_100_metrics[p_key]["lit"])
				var bg_c := TavernTheme.GOLD if p_key == "recruit_btn" else TavernTheme.PANEL
				if p_key == "plate_coin":
					bg_c = TavernTheme.DEEP
				var lit80: int = _count_foreground_pixels(img_80, sr80, bg_c)
				var lit_ratio: float = float(lit80) / float(maxi(1, lit100))
				_expect(absi(sr80.size.x - sz100.x) <= 2 and absi(sr80.size.y - sz100.y) <= 2,
					"80%% 档控件 %s 物理像素尺寸未保持 1:1 (%s vs 100%% %s)" % [p_key, sr80.size, sz100])
				_expect(lit_ratio >= 0.94 and lit_ratio <= 1.06,
					"80%% 档控件 %s 字形前景像素数异常，疑似丢笔画 (80%%=%d vs 100%%=%d, ratio=%.3f)" % [p_key, lit80, lit100, lit_ratio])
				glyph_parity_report[p_key] = {
					"phys_size_100": str(sz100),
					"phys_size_80": str(sr80.size),
					"lit_pixels_100": lit100,
					"lit_pixels_80": lit80,
					"stroke_pixel_parity": lit_ratio,
				}
		var panel_sr27 := _ctrl_screen_rect(_hud.get_node("TavernPanel") as Control)
		_capture_crop_png("crops/crop_27_80pct_cats_skills_buttons_1to1.png",
			Rect2i(panel_sr27.position.round(), panel_sr27.size.round()).grow(2))
		var plate_sr27 := _ctrl_screen_rect(_hud.get_node("AssetPlate") as Control)
		var bench_sr27 := _ctrl_screen_rect(_hud.get_node("OpenWorkshop") as Control)
		var world_xform27: Transform2D = _window_canvas_xform() * _world.get_global_transform_with_canvas()
		var rec_union := plate_sr27.merge(bench_sr27)
		var toast_27 := _hud.get_node("Toast") as Control
		if toast_27 != null and toast_27.visible:
			rec_union = rec_union.merge(_ctrl_screen_rect(toast_27))
		for rr: Rect2 in _world.active_receipt_rects():
			rec_union = rec_union.merge(Rect2(world_xform27 * rr.position, (world_xform27 * rr.end) - (world_xform27 * rr.position)))
		_capture_crop_png("crops/crop_27_80pct_plate_bench_receipt_1to1.png",
			Rect2i(rec_union.position.round(), rec_union.size.round()).grow(6))
	report["scenarios"]["glyph_legibility_80_vs_100"] = glyph_parity_report

	_resize_stage(2560.0, 1.0)
	_world.show_reward(26, 12, _sim.layout.shop_bounds().get_center())
	await _settle_frames(2)
	_assert_no_entrance_occlusion("宽画布2560双小票", true)
	await _capture_png("screenshots/28_layout_wide_2560.png")

	# =========================================================================
	# 演练 5（v3 新增极端压测）：长名/20猫/10酒滚动到底可选、能看、能操作且不跳回首行 + 1280右停靠价格与工位提示零裁切 + 80%档压测
	# =========================================================================
	await _mount_tavern(_make_extreme_20cats_10drinks_longname_snapshot(), 1920.0, "05_extreme_20cats_10drinks_scroll.cfg")

	# 29：10款在售 + 8字自定义长名 -> 滚动到酒单最底部第21款「珊瑚海风琥珀晚霞」，点选看全后果，下架一款后直接在底部点「上架」且不跳回首行！
	_hud.show_tab("酒单")
	await _settle_frames(2)
	_hud._scroll.scroll_vertical = 9999
	await _settle_frames(2)
	var bottom_menu_scroll: int = _hud._scroll.scroll_vertical
	_expect(bottom_menu_scroll > 180, "酒单 21 款列表未能滚动到底部: scroll=%d" % bottom_menu_scroll)
	_hud._focus_menu_drink = "coral_sail"
	_hud._dirty = true
	_hud.refresh()
	await _settle_frames(2)
	_expect(_hud._scroll.scroll_vertical == bottom_menu_scroll, "酒单滚动到底点选末行后意外跳回首行")
	# 先腾出1个酒单名额，再在底部直接点击末行「珊瑚海风琥珀晚霞」的上架键，验证点击操作后仍停留在底部！
	_sim.progress.set_on_menu("pine_lager", false)
	await _settle_frames(2)
	_hud._scroll.scroll_vertical = 9999
	await _settle_frames(2)
	var pre_act_scroll: int = _hud._scroll.scroll_vertical
	var bottom_menu_btn := _hud.find_child("Menu_coral_sail", true, false) as Button
	_expect(bottom_menu_btn != null and not bottom_menu_btn.disabled and bottom_menu_btn.text == "上架", "底部末行酒款上架键不可操作")
	bottom_menu_btn.pressed.emit()
	await _settle_frames(2)
	_expect("coral_sail" in _sim.progress.menu and _hud._focus_menu_drink == "coral_sail", "底部末行酒款点击上架未生效")
	_expect(_hud._scroll.scroll_vertical >= pre_act_scroll - 8, "底部末行酒款点击上架后滚动条跳回首行 (%d -> %d)" % [pre_act_scroll, _hud._scroll.scroll_vertical])
	var pinned_29 := _visible_text_blob(_hud._pinned)
	var coral_score: int = _sim.progress.rating("coral_sail")
	_expect(pinned_29.contains("「珊瑚海风琥珀晚霞」%d分" % coral_score)
		and pinned_29.contains("配樱桃签(用时-20%，吸引-7个百分点)")
		and pinned_29.contains("基准6.4秒→实调")
		and not pinned_29.contains("掉黑胡椒")
		and pinned_29.contains("本酒吸引：员工客")
		and pinned_29.contains("空座接单时进店意愿："),
		"29号底部选中 8 字长名酒款后顶部详情未准确展示单杯用时、基准/实调秒数与空座进店意愿: " + pinned_29)
	_assert_no_entrance_occlusion("1920酒单10酒长名滚到底操作29")
	await _capture_png("screenshots/29_scroll_bottom_10_drinks_long_names.png")

	# 30：20只猫满名册（含7字长猫名与溢出伴坐小费） -> 滚动到最底部第20只猫「压轴焦糖布丁猫」，点选看全岗位后果，并直接点「2号」派岗不跳回首行！
	_hud.show_tab("猫猫")
	await _settle_frames(2)
	_hud._scroll.scroll_vertical = 9999
	await _settle_frames(2)
	var bottom_cat_scroll: int = _hud._scroll.scroll_vertical
	_expect(bottom_cat_scroll > 260, "20只猫名册未能滚动到底部: scroll=%d" % bottom_cat_scroll)
	_hud._focus_cat_uid = 20
	_hud._dirty = true
	_hud.refresh()
	await _settle_frames(2)
	_expect(_hud._scroll.scroll_vertical == bottom_cat_scroll, "20猫名册滚动到底点选第20只猫后意外跳回首行")
	var cat20_b1 := _hud.find_child("Cat20_bar_1", true, false) as Button
	_expect(cat20_b1 != null and not cat20_b1.disabled, "底部第20只猫的 2号调酒窗按钮不可操作")
	cat20_b1.pressed.emit()
	await _settle_frames(2)
	_expect(_sim.station_cat("bar_1") != null and _sim.station_cat("bar_1").cat.uid == 20, "底部第20只猫点击派往 2号调酒窗未生效")
	_expect(_hud._scroll.scroll_vertical >= bottom_cat_scroll - 12, "底部第20只猫派岗后滚动条跳回首行 (%d -> %d)" % [bottom_cat_scroll, _hud._scroll.scroll_vertical])
	var pinned_30 := _visible_text_blob(_hud._pinned)
	_expect(pinned_30.contains("压轴焦糖布丁猫") and pinned_30.contains("伴坐小费+") and pinned_30.contains("名册已满"),
		"20猫满编顶部未完整显示第20只猫详情、魅力溢出小费与名册已满: " + pinned_30)
	_assert_no_entrance_occlusion("1920满20猫滚到底派岗30")
	await _capture_png("screenshots/30_scroll_bottom_20_cats_long_names.png")

	# 31：1280 窄屏右停靠 —— 同时检验面板内底部长名价格、左侧满堂彩赠料小票、以及右侧桌位飞出的小费价格浮字均不裁切！
	_resize_stage(1280.0, 1.0)
	_world.show_reward(58, 22, _sim.layout.shop_bounds().get_center())
	_world._sales.add_bonus(58, "smoked_plum", 2, _sim.layout.shop_bounds().get_center())
	_world.show_tip(18, Vector2(1268.0, 218.0))
	_world.show_tip(11, Vector2(960.0, 224.0))
	_hud.show_tab("酒单")
	await _settle_frames(2)
	_hud._scroll.scroll_vertical = 9999
	await _settle_frames(2)
	_expect(_hud._dock_right, "1280 窄屏未触发右停靠")
	_assert_no_entrance_occlusion("1280窄屏右停靠价格与浮字零裁切31", true)
	await _capture_png("screenshots/31_narrow_1280_right_dock_prices_no_clip.png")

	# 32：1280 窄屏下拖拽猫排班 —— 检验在岗长猫名（「皇家橘子奶盖猫」「压轴焦糖布丁猫」）工位提示框自动加宽分列、零重叠、零裁切！
	_expect(_sim.begin_drag("cat_3", false), "1280窄屏无法拖起猫猫")
	_sim.drag_to(Vector2(_sim.layout.station_x("bar_1"), TavernLayout.GROUND - 28.0))
	_hud.refresh()
	_world.queue_redraw()
	await _settle_frames(2)
	var hints_32: Array[Rect2] = _world.active_station_hint_rects()
	_expect(hints_32.size() == 3, "拖拽猫猫未生成 3 个工位提示框")
	_assert_no_receipt_or_hint_occlusion("1280窄屏长名工位提示零裁切32")
	await _capture_png("screenshots/32_narrow_1280_drag_long_station_hints.png")
	_sim.drag_to(Vector2(_sim.layout.cat_spot_x(0), TavernLayout.GROUND))
	_sim.end_drag()

	# 33：80% 缩放（1920x224 实际物理窗口 / 2400 逻辑宽）高销量档（served_total=210）：核验夜85%→白天95%封顶（高10个百分点，绝非+22点！）
	_sim.day_clock = TavernSimulation.NIGHT + 180.0
	_apply_strip_geometry(Rect2i(0, 0, 1920, 1040), 0.8)
	_hud.show_tab("经营")
	await _settle_frames(2)
	var day80_blob := _visible_text_blob(_hud.get_node("TavernPanel"))
	var day80_traffic_pct: int = roundi(TavernSimulation.DAY_TRAFFIC * 100.0)
	_expect(day80_blob.contains("白天清闲时段 · 客流约为夜晚四成")
		and day80_blob.contains("当前单客离店掉率 95%封顶（夜晚 85%，高 10 个百分点）")
		and day80_blob.contains("单杯调酒省时 15%")
		and day80_blob.contains("客流%d%%·单客掉率95%%/夜85%%·调酒省时15%%" % day80_traffic_pct)
		and not day80_blob.contains("22 个百分点")
		and not day80_blob.contains("+22")
		and not day80_blob.contains("适合收集稀有原料"),
		"33号高销量(210杯) 80% 缩放白天诊断未如实体现 85%→95%封顶(高10个百分点): " + day80_blob)
	_expect(_hud._scroll.scroll_vertical == 0, "33号经营页首屏不应发生初始滚动")
	_assert_stats_bottom_row_pinned_and_visible("33号80%缩放经营页固定底栏")
	_assert_no_entrance_occlusion("80%缩放白天清闲经营页33")
	await _capture_png("screenshots/33_scale_80_midgame_daytime_rules.png")
	if DisplayServer.get_name() != "headless":
		var panel_sr33 := _ctrl_screen_rect(_hud.get_node("TavernPanel") as Control)
		_capture_crop_png("crops/crop_33_80pct_daytime_and_scale_row_1to1.png",
			Rect2i(panel_sr33.position.round(), panel_sr33.size.round()).grow(2))

	# 真实物理窗口坐标鼠标点击闭环：80% 点击 120% -> 120% 点击 100% -> 100% 点击 80% -> 80% 点击独立研发招牌与建造页底部购买
	var scale_signal_log: Array[float] = []
	var scale_cb := func(val: float) -> void: scale_signal_log.append(val)
	_hud.scale_requested.connect(scale_cb)
	await _click_control_via_window_input(_hud.find_child("Scale2", true, false) as Control, "80%窗口真实鼠标点击120%按钮")
	_expect(not scale_signal_log.is_empty() and is_equal_approx(scale_signal_log.back(), 1.2), "80% 物理窗口点击 120% 按钮未命中")
	_apply_strip_geometry(Rect2i(0, 0, 1920, 1040), 1.2)
	await _settle_frames(2)
	await _click_control_via_window_input(_hud.find_child("Scale1", true, false) as Control, "120%窗口真实鼠标点击100%按钮")
	_expect(scale_signal_log.size() >= 2 and is_equal_approx(scale_signal_log.back(), 1.0), "120% 物理窗口点击 100% 按钮未命中")
	_apply_strip_geometry(Rect2i(0, 0, 1920, 1040), 1.0)
	await _settle_frames(2)
	await _click_control_via_window_input(_hud.find_child("Scale0", true, false) as Control, "100%窗口真实鼠标点击80%按钮")
	_expect(scale_signal_log.size() >= 3 and is_equal_approx(scale_signal_log.back(), 0.8), "100% 物理窗口点击 80% 按钮未命中")
	_hud.scale_requested.disconnect(scale_cb)
	_apply_strip_geometry(Rect2i(0, 0, 1920, 1040), 0.8)
	await _settle_frames(2)

	var workshop_hits := {"count": 0}
	var ws_cb := func(_t: String) -> void: workshop_hits["count"] = int(workshop_hits["count"]) + 1
	_hud.research_requested.connect(ws_cb)
	await _click_control_via_window_input(_hud.get_node("OpenWorkshop") as Control, "80%窗口真实鼠标点击独立研发木招")
	_hud.research_requested.disconnect(ws_cb)
	_expect(int(workshop_hits["count"]) == 1, "80% 物理窗口点击独立研发木招未命中")

	await _click_control_via_window_input(_hud.find_child("Tab建造", true, false) as Control, "80%窗口真实鼠标点击建造页签")
	_expect(_hud._tab == "建造", "80% 物理窗口点击建造页签未切换")
	_hud._scroll.scroll_vertical = 9999
	await _settle_frames(2)
	var bottom_build_scroll: int = _hud._scroll.scroll_vertical
	_expect(bottom_build_scroll > 100, "建造陈设列表未滚到底部")
	_hud._focus_decor_id = "gear_clock"
	_hud._dirty = true
	_hud.refresh()
	await _settle_frames(2)
	_expect(_hud._scroll.scroll_vertical == bottom_build_scroll, "80%缩放建造页滚到底点选末行后跳回首行")
	var clock_btn := _hud.find_child("Decor_gear_clock", true, false) as Button
	_expect(clock_btn != null and not clock_btn.disabled and clock_btn.text == "购买 600金", "底部招财猫钟塔购买键状态异常")
	await _click_control_via_window_input(clock_btn, "80%窗口真实鼠标点击底部购买600金")
	_expect(_sim.layout.decor.has("gear_clock") and _hud._scroll.scroll_vertical >= bottom_build_scroll - 8,
		"80%缩放建造页真实鼠标点击底部购买招财猫钟塔后未生效或滚动跳回首行")
	_assert_no_entrance_occlusion("80%缩放建造滚到底购买34")
	await _capture_png("screenshots/34_scale_80_build_scroll_bottom_buy.png")
	if DisplayServer.get_name() != "headless":
		var panel_sr34 := _ctrl_screen_rect(_hud.get_node("TavernPanel") as Control)
		_capture_crop_png("crops/crop_34_80pct_build_bottom_prices_1to1.png",
			Rect2i(panel_sr34.position.round(), panel_sr34.size.round()).grow(2))

	# =========================================================================
	# 演练 6（v4 新增）：三宽（1280 / 1920 / 2560）与常见 Windows DPI（100% / 125% / 150%）× 80%/100%/120% 实际窗口矩阵核查
	# =========================================================================
	var matrix_cases := [
		{"id": "1080p_dpi100_HiDPI", "usable": Rect2i(0, 0, 1920, 1040), "scales": [0.8, 1.0, 1.2]},
		{"id": "1080p_dpi125_HiDPI_taskbar60", "usable": Rect2i(0, 0, 1920, 1020), "scales": [0.8, 1.0, 1.2]},
		{"id": "1080p_dpi150_HiDPI_taskbar72", "usable": Rect2i(0, 0, 1920, 1008), "scales": [0.8, 1.0, 1.2]},
		{"id": "1080p_dpi125_DWM_1536x824", "usable": Rect2i(0, 0, 1536, 824), "scales": [0.8, 1.0, 1.2], "shot_100": "screenshots/35_dpi125_dwm_1536x224_scale100.png"},
		{"id": "720p_or_1080p_dpi150_DWM_1280x680", "usable": Rect2i(0, 0, 1280, 680), "scales": [0.8, 1.0, 1.2]},
		{"id": "2K_2560x1440_dpi100_HiDPI", "usable": Rect2i(0, 0, 2560, 1392), "scales": [0.8, 1.0, 1.2], "shot_80": "screenshots/36_2k_2560x299_scale80.png"},
		{"id": "2K_dpi125_DWM_2048x1104", "usable": Rect2i(0, 0, 2048, 1104), "scales": [0.8, 1.0, 1.2], "shot_80": "screenshots/37_2k_dpi125_dwm_2048x239_scale80.png"},
	]
	var matrix_results: Array[Dictionary] = []
	_world.show_reward(58, 22, _sim.layout.shop_bounds().get_center())
	_world._sales.add_bonus(58, "smoked_plum", 2, _sim.layout.shop_bounds().get_center())
	for m_case: Dictionary in matrix_cases:
		var u_rect: Rect2i = m_case["usable"]
		var s_list: Array = m_case["scales"]
		for s_val: float in s_list:
			var g_info := _apply_strip_geometry(u_rect, s_val)
			var req_rect: Rect2i = g_info["rect"]
			await _settle_frames(2)
			_expect(req_rect.end.y == u_rect.end.y and req_rect.size.x == u_rect.size.x,
				"%s @ %d%% 条带未贴合工作区底部 (%s vs %s)" % [m_case["id"], roundi(s_val * 100.0), req_rect, u_rect])
			for check_tab: String in ["酒单", "研发", "猫猫", "建造", "经营"]:
				_hud.show_tab(check_tab)
				await _settle_frames(1)
				_assert_no_entrance_occlusion("%s@%d%%_%s" % [m_case["id"], roundi(s_val * 100.0), check_tab], true)
			if is_equal_approx(s_val, 1.0) and m_case.has("shot_100"):
				_hud.show_tab("猫猫")
				await _capture_png(str(m_case["shot_100"]))
			elif is_equal_approx(s_val, 0.8) and m_case.has("shot_80"):
				_hud.show_tab("猫猫")
				await _capture_png(str(m_case["shot_80"]))
			var actual_win := root.size if DisplayServer.get_name() != "headless" else req_rect.size
			var fb_sz := root.get_texture().get_image().get_size() if DisplayServer.get_name() != "headless" else req_rect.size
			matrix_results.append({
				"profile": str(m_case["id"]),
				"usable_rect": str(u_rect),
				"display_scale_pref": s_val,
				"requested_window_size": str(req_rect.size),
				"actual_window_size": str(actual_win),
				"framebuffer_size": str(fb_sz),
				"logical_canvas_size": str(g_info["canvas"]),
				"hud_counter_scale": str((_hud.get_node("TavernPanel") as Control).scale),
				"os_clamped": actual_win != req_rect.size,
			})
	# 同时记录三种显式标准宽度 1280 / 1920 / 2560 @ 1.0 物理窗口核验
	for explicit_w: float in [1280.0, 1920.0, 2560.0]:
		_sim.display_scale = 1.0
		_resize_stage(explicit_w, 1.0)
		await _settle_frames(2)
		_hud.show_tab("猫猫")
		await _settle_frames(1)
		_assert_no_entrance_occlusion("显式三宽核验_%d" % roundi(explicit_w), true)
		var aw := root.size if DisplayServer.get_name() != "headless" else Vector2i(roundi(explicit_w), 280)
		matrix_results.append({
			"profile": "explicit_width_%d_1to1" % roundi(explicit_w),
			"usable_rect": "explicit",
			"display_scale_pref": 1.0,
			"requested_window_size": "%dx280" % roundi(explicit_w),
			"actual_window_size": str(aw),
			"framebuffer_size": str(root.get_texture().get_image().get_size() if DisplayServer.get_name() != "headless" else aw),
			"logical_canvas_size": "(%d, 280)" % roundi(explicit_w),
			"hud_counter_scale": str((_hud.get_node("TavernPanel") as Control).scale),
			"os_clamped": aw != Vector2i(roundi(explicit_w), 280),
		})
	report["tested_display_matrix"] = matrix_results

	# =========================================================================
	# 演练 7（v5 新增反例与决策口径回归）：
	# 7A. 不同销量（0 / 50 / 95 / 100 / 125 / 250 杯）昼夜掉率与封顶差值（+22 / +20封顶 / +10封顶）逐档验证 + 80% 中销量实拍(38)
	# 7B. 同级不同物种偏好短板反例（仅上架兔子酒时组长客显示 62%~74% 而非虚高 74%）、未上架酒换酒预览（62%→76%）、
	#     真实点击上架后下限提升（74%~76%）、基准秒数 vs 在岗/昼夜/双窗/停业实调秒数联动 + 80%(39) 与 1280 窄屏右停靠(40)实拍
	# =========================================================================
	var drop_curve_cases := [
		{"served": 0, "night": 35, "day": 57, "delta": 22, "capped": false},
		{"served": 50, "night": 55, "day": 77, "delta": 22, "capped": false},
		{"served": 95, "night": 73, "day": 95, "delta": 22, "capped": true},
		{"served": 100, "night": 75, "day": 95, "delta": 20, "capped": true},
		{"served": 125, "night": 85, "day": 95, "delta": 10, "capped": true},
		{"served": 250, "night": 85, "day": 95, "delta": 10, "capped": true},
	]
	var drop_curve_verified: Array[Dictionary] = []
	_sim.day_clock = TavernSimulation.NIGHT + 150.0
	_apply_strip_geometry(Rect2i(0, 0, 1920, 1040), 0.8)
	_hud.show_tab("经营")
	for dc: Dictionary in drop_curve_cases:
		_sim.progress.served_total = int(dc["served"])
		_sim.progress.changed.emit()
		_hud.refresh()
		await _settle_frames(2)
		var dm_blob := _visible_text_blob(_hud.get_node("TavernPanel"))
		var exp_cap_str := "封顶" if bool(dc["capped"]) else ""
		var exp_detail_sub := "当前单客离店掉率 %d%%%s（夜晚 %d%%，高 %d 个百分点）" % [
			int(dc["day"]), exp_cap_str, int(dc["night"]), int(dc["delta"])
		]
		var exp_bar_sub := "单客掉率%d%%/夜%d%%" % [int(dc["day"]), int(dc["night"])]
		_expect(dm_blob.contains(exp_detail_sub) and dm_blob.contains(exp_bar_sub),
			"销量=%d 杯时白天掉率详情或底栏与真实公式不符 (期望 %s & %s): %s" % [int(dc["served"]), exp_detail_sub, exp_bar_sub, dm_blob])
		if int(dc["served"]) == 100:
			_assert_no_entrance_occlusion("80%中销量100杯掉率封顶差20点_38")
			await _capture_png("screenshots/38_counterexample_mid_sales_100_day_cap_80pct.png")
			if DisplayServer.get_name() != "headless":
				var ps38 := _ctrl_screen_rect(_hud.get_node("TavernPanel") as Control)
				_capture_crop_png("crops/crop_38_80pct_mid_sales_drop_cap_1to1.png",
					Rect2i(ps38.position.round(), ps38.size.round()).grow(2))
		drop_curve_verified.append({
			"served_total": int(dc["served"]),
			"night_drop_pct": int(dc["night"]),
			"day_drop_pct": int(dc["day"]),
			"delta_points": int(dc["delta"]),
			"day_capped": bool(dc["capped"]),
		})

	# 7B：构造同级偏好不对称反例（3级店，繁荣30，菜单已上架画手兔子偏爱「薄荷晚风」，未上架连帽浣熊偏爱「深夜冷萃」）
	var asym_builder := TavernSimulation.new(505)
	asym_builder.progress.coins = 520
	asym_builder.progress.business_xp = 540 # 4级
	asym_builder.progress.served_total = 60
	asym_builder.progress.tutorial_step = 5
	asym_builder.progress.recipes.assign(["camp_ale", "overtime_fizz", "mint_breeze", "midnight_brew"])
	asym_builder.progress.menu.assign(["camp_ale", "overtime_fizz", "mint_breeze"])
	asym_builder.buy_decor("camp_flags")
	asym_builder.buy_decor("chalkboard") # 繁荣 6 + 24 = 30 (>=25，兔子与浣熊均已到访，狐狸偶访)
	await _mount_tavern(asym_builder.to_snapshot(), 1920.0, "07_counterexample_same_tier_gap.cfg")

	var charm_7b: float = _sim.charm_bonus()
	var rabbit_before: int = roundi(_sim.progress.entry_chance(1, "customer_rabbit", charm_7b) * 100.0)
	var raccoon_before: int = roundi(_sim.progress.entry_chance(1, "customer_raccoon", charm_7b) * 100.0)
	_expect(rabbit_before > raccoon_before + 8,
		"同级物种偏好反例初始状态未形成差距: rabbit=%d%% vs raccoon=%d%%" % [rabbit_before, raccoon_before])

	# 切换到 80% 物理窗口 (1920x224)，在酒单选中未上架的「深夜冷萃」，验证：
	# 1) 空座接单时进店意愿如实暴露组长客区间 `%d%%~%d%%`（而非只报最高值 rabbit_before！）
	# 2) 选中未上架「深夜冷萃」直接预览「上架该客意愿 %d%%→%d%%」
	_apply_strip_geometry(Rect2i(0, 0, 1920, 1040), 0.8)
	_hud._focus_menu_drink = "midnight_brew"
	_hud.show_tab("酒单")
	await _settle_frames(2)
	_hud._scroll.scroll_vertical = 9999
	await _settle_frames(2)
	var before_swap_blob := _visible_text_blob(_hud._pinned)
	var exp_tier1_gap := "组长客%d%%~%d%%" % [raccoon_before, rabbit_before]
	_expect(before_swap_blob.contains(exp_tier1_gap),
		"39号反例：同级仅兔子有偏爱酒时未暴露组长客区间 %s: %s" % [exp_tier1_gap, before_swap_blob])
	_expect(before_swap_blob.contains("连帽浣熊偏爱(付价+20%%，上架该客意愿%d%%→" % raccoon_before),
		"39号反例：选中未上架深夜冷萃时未预览连帽浣熊进店意愿提升: " + before_swap_blob)
	_expect(before_swap_blob.contains("基准13.0秒→实调10.4秒"),
		"39号反例：单猫(阿墨1.25x)夜间未准确显示 基准13.0秒→实调10.4秒: " + before_swap_blob)
	_assert_no_entrance_occlusion("80%同级偏好短板换酒前39")
	await _capture_png("screenshots/39_counterexample_tier_gap_before_swap_80pct.png")
	if DisplayServer.get_name() != "headless":
		var ps39 := _ctrl_screen_rect(_hud.get_node("TavernPanel") as Control)
		_capture_crop_png("crops/crop_39_80pct_tier_gap_before_swap_1to1.png",
			Rect2i(ps39.position.round(), ps39.size.round()).grow(2))

	# 在 80% 物理窗口下真实鼠标点击「深夜冷萃」的「上架」键，验证上架后组长客区间下限立刻从 raccoon_before 跃升至 rabbit_before！
	var list_brew_btn := _hud.find_child("Menu_midnight_brew", true, false) as Button
	_expect(list_brew_btn != null and not list_brew_btn.disabled and list_brew_btn.text == "上架", "深夜冷萃上架按钮不可用")
	await _click_control_via_window_input(list_brew_btn, "80%窗口真实鼠标点击上架深夜冷萃")
	_expect("midnight_brew" in _sim.progress.menu, "80% 物理窗口点击上架深夜冷萃未生效")
	var raccoon_after: int = roundi(_sim.progress.entry_chance(1, "customer_raccoon", _sim.charm_bonus()) * 100.0)
	var after_swap_blob := _visible_text_blob(_hud._pinned)
	var exp_tier1_after := "组长客%d%%~%d%%" % [mini(rabbit_before, raccoon_after), maxi(rabbit_before, raccoon_after)]
	_expect(raccoon_after > raccoon_before + 10 and after_swap_blob.contains(exp_tier1_after),
		"上架深夜冷萃后组长客下限未提升至 %s: %s" % [exp_tier1_after, after_swap_blob])

	# 核验「基准秒数 vs 在岗调酒猫 & 昼夜实调秒数」四态精确联动（夜间单猫 / 白天单猫 / 夜间异速双猫 / 停业无猫）
	_sim.day_clock = TavernSimulation.NIGHT + 60.0
	_hud.refresh()
	await _settle_frames(1)
	_expect(_visible_text_blob(_hud._pinned).contains("基准13.0秒→白天实调8.8秒"),
		"切到白天后实调秒数未按 13.0/(1.25*1.18)=8.8秒 更新: " + _visible_text_blob(_hud._pinned))

	_sim.day_clock = 120.0 # 回到夜晚，派元宝(craft=0.90)上 2号窗，形成 1.25x 与 0.90x 异速双调酒窗 -> 10.4~14.4秒
	_sim.assign_cat(1, "bar_1")
	_hud.refresh()
	await _settle_frames(1)
	_expect(_visible_text_blob(_hud._pinned).contains("基准13.0秒→实调10.4~14.4秒"),
		"异速双调酒猫(1.25x & 0.90x)未显示实调区间 10.4~14.4秒: " + _visible_text_blob(_hud._pinned))

	_sim.unassign_cat(1)
	_sim.unassign_cat(2)
	_hud.refresh()
	await _settle_frames(1)
	_expect(_visible_text_blob(_hud._pinned).contains("基准13.0秒(当前无调酒猫)"),
		"全部调酒窗撤空后未提示 基准13.0秒(当前无调酒猫): " + _visible_text_blob(_hud._pinned))
	_sim.assign_cat(2, "bar_0") # 恢复阿墨值守 1号窗

	# 40：切换到 1280x280 窄屏右停靠（带左侧满堂彩赠料小票），验证换酒后完整文案、价格与小票在窄屏下零裁切可读
	_resize_stage(1280.0, 1.0)
	_world.show_reward(38, 19, _sim.layout.shop_bounds().get_center())
	_world._sales.add_bonus(38, "coffee_bean", 1, _sim.layout.shop_bounds().get_center())
	_hud.show_tab("酒单")
	await _settle_frames(2)
	_expect(_hud._dock_right, "40号 1280 窄屏未触发右停靠")
	_assert_no_entrance_occlusion("1280窄屏右停靠同级换酒提升后40", true)
	await _capture_png("screenshots/40_counterexample_tier_gap_after_swap_narrow1280.png")

	report["scenarios"]["v5_decision_metrics_counterexamples"] = {
		"daytime_drop_curve": drop_curve_verified,
		"tier1_rabbit_before_pct": rabbit_before,
		"tier1_raccoon_before_pct": raccoon_before,
		"tier1_raccoon_after_listing_midnight_brew_pct": raccoon_after,
		"tier1_range_before": exp_tier1_gap,
		"tier1_range_after": exp_tier1_after,
	}

	# =========================================================================
	# 演练 8（v6 新增高峰期同框冲突重现与连续动作零跳层采样）：
	# 41. 重现 01：无调酒猫跨入夜晚（触发“入夜了，吧台还没猫当班，暂不迎客”）+ 待机猫与领带狗同位说话 -> 仅单一停业补救条、手势不压木牌、气泡单因不互盖
	# 42. 重现 02：无餐桌跨入夜晚 + 画手兔子拒客与待机猫同框 -> 单一停业补救条、「停业·无餐桌」木牌零遮挡
	# 43. 重现 04：脏杯×4 + 保洁猫(小满)及高个调酒猫(102px)站立于保洁车正前方 -> 前景徽标稳居猫耳上方零遮挡且可直接点击命中保洁站
	# 44. 重现 03/05/06 高峰期同框 + 连续 24 帧行走采样：双吧台点单 + 双桌闲聊 + 满堂彩/普通双小票 + 研发招牌 + 4 位路人横穿招牌与小票区，逐帧核验零重叠与零跳层(lane/bias/y 锁定不变)
	# 45. 80% 实际物理窗口(1920x224) 高峰多气泡+小票+研发招牌防撞与 1:1 笔画可读
	# 46. 1280 窄屏右停靠 + 左移满堂彩小票 + 脏杯×3 + 多角色气泡防撞
	# =========================================================================

	# 41：重现 01（停业跨夜双提示 + 猫与领带狗同位气泡互盖 + 手势盖「打烊·缺调酒」木牌）
	await _mount_tavern(_make_lv5_closed_snapshot(), 1920.0, "08_v6_repro_01_closed_nightfall.cfg")
	_sim.auto_spawn = false
	_sim.day_clock = TavernSimulation.CYCLE - 0.15
	_sim.advance(0.30) # 真实跨越白昼->入夜边界，触发 simulation.notice("入夜了，吧台还没猫当班，暂不迎客")
	var shop_41: Rect2 = _sim.layout.shop_bounds()
	var cat_41 := _sim.people.get("cat_1") as TavernPerson
	if cat_41 != null:
		cat_41.position = Vector2(shop_41.position.x + 132.0, TavernLayout.GROUND)
		cat_41.walking = false
		cat_41.say("店里正歇着，我也偷个懒喵。", 3.0)
	var dog_41 := _sim.spawn_passerby("customer_dog")
	dog_41.position = Vector2(shop_41.position.x + 154.0, TavernLayout.GROUND)
	dog_41.target = Vector2(-60.0, TavernLayout.GROUND)
	dog_41.walking = true
	dog_41.facing = -1.0
	dog_41.decided = true
	dog_41.say("窗口挂着歇业牌，下次来。", 3.0)
	_world._process(0.05)
	_hud._process(0.05)
	_hud.refresh()
	await _settle_frames(2)
	var banner_41 := _hud.get_node("TutorialBanner") as PanelContainer
	var toast_41 := _hud.get_node("Toast") as PanelContainer
	_expect(banner_41.visible and not toast_41.visible,
		"41号重现01：停业跨夜仍同时显示了屋顶补救横幅与同义入夜 Toast (%s)" % [_hud._toast_label.text if toast_41.visible else ""])
	var bubbles_41: Array[Dictionary] = _world.active_bubble_entries()
	_expect(bubbles_41.size() == 1 and str((bubbles_41[0]["person"] as TavernPerson).speech) == "窗口挂着歇业牌，下次来。",
		"41号重现01：同位待机猫与拒客领带狗未按优先级去重保留唯一拒客气泡 (count=%d)" % bubbles_41.size())
	_assert_no_entrance_occlusion("v6重现01停业跨夜零双挂零互盖_41")
	await _capture_png("screenshots/41_repro_01_closed_nightfall_no_double_notice_or_bubble_clash.png")
	if DisplayServer.get_name() != "headless":
		var crop_r41 := Rect2i(roundi(shop_41.position.x - 40.0), 0, 520, 280)
		_capture_crop_png("crops/crop_41_repro_01_nightfall_clean_sign_and_single_bubble_1to1.png", crop_r41)

	# 42：重现 02（无餐桌跨夜 + 引导手势不压「停业·无餐桌」木牌 + 单因气泡）
	_sim.assign_cat(2, "bar_0")
	for sid_42: String in _sim.layout.set_ids():
		_sim.store_table_set(sid_42)
	_sim.day_clock = TavernSimulation.CYCLE - 0.15
	_sim.advance(0.30) # 真实触发“入夜了，露台还没摆桌椅，暂不迎客”
	if cat_41 != null:
		cat_41.position = Vector2(shop_41.position.x + 128.0, TavernLayout.GROUND)
		cat_41.walking = false
		cat_41.say("店里正歇着，我也偷个懒喵。", 3.0)
	dog_41.speech = ""
	var rab_42 := _sim.spawn_passerby("customer_rabbit")
	rab_42.position = Vector2(shop_41.position.x + 168.0, TavernLayout.GROUND)
	rab_42.target = Vector2(-60.0, TavernLayout.GROUND)
	rab_42.walking = true
	rab_42.facing = -1.0
	rab_42.decided = true
	rab_42.say("露台没摆桌椅呀，下次来。", 3.0)
	_world._process(0.05)
	_hud._process(0.05)
	_hud.refresh()
	await _settle_frames(2)
	_expect(banner_41.visible and not toast_41.visible, "42号重现02：无餐桌跨夜出现双条同义停业横幅")
	_expect(_world.active_service_sign_rects().size() == 1, "42号重现02：未挂出停业·无餐桌木牌")
	var bubbles_42: Array[Dictionary] = _world.active_bubble_entries()
	_expect(bubbles_42.size() == 1 and str((bubbles_42[0]["person"] as TavernPerson).speech) == "露台没摆桌椅呀，下次来。",
		"42号重现02：无餐桌拒客气泡与待机猫歇业气泡未按优先级去重保留唯一拒客气泡")
	_assert_no_entrance_occlusion("v6重现02无桌跨夜木牌净空_42")
	await _capture_png("screenshots/42_repro_02_closed_no_table_nightfall_clean_sign.png")

	# 43：重现 04（脏杯×4 + 保洁猫小满与 102px 高个调酒猫团子同时站在保洁站前，验证猫耳零遮挡且点击徽标直接跳猫猫页）
	var t_a43 := _sim.place_table_set()
	var t_b43 := _sim.place_table_set()
	var clean_holder_43 := _sim.station_cat("clean_0")
	if clean_holder_43 != null:
		_sim.unassign_cat(clean_holder_43.cat.uid)
	for t_id43: String in [t_a43, t_b43]:
		for s_idx43: int in 2:
			var seat_d43: Dictionary = _sim.layout.seat("%s:%d" % [t_id43, s_idx43])
			seat_d43["occupant"] = ""
			seat_d43["dirty"] = true
			seat_d43["cup"] = "empty"
	_sim.people.erase(dog_41.id)
	_sim.people.erase(rab_42.id)
	if cat_41 != null:
		cat_41.speech = ""
		cat_41.position = Vector2(shop_41.position.x + 96.0, TavernLayout.GROUND)
	var xiaoman_43 := _sim.people.get("cat_3") as TavernPerson
	var tuanzi_43 := _sim.people.get("cat_4") as TavernPerson # bartender 体型，身高 102px
	var clean_x43: float = _sim.layout.clean_x()
	if xiaoman_43 != null:
		xiaoman_43.position = Vector2(clean_x43 - 4.0, TavernLayout.GROUND)
		xiaoman_43.walking = false
		xiaoman_43.speech = ""
	if tuanzi_43 != null:
		tuanzi_43.position = Vector2(clean_x43 + 18.0, TavernLayout.GROUND)
		tuanzi_43.walking = false
		tuanzi_43.speech = ""
	var sq_43 := _sim.spawn_passerby("customer_squirrel")
	sq_43.position = Vector2(shop_41.position.x + 218.0, TavernLayout.GROUND)
	sq_43.target = Vector2(-60.0, TavernLayout.GROUND)
	sq_43.walking = true
	sq_43.facing = -1.0
	sq_43.decided = true
	sq_43.say("空位还没收拾出来，先走了。", 3.0)
	_hud.set_panel_open(false)
	_world._process(0.05)
	_hud._process(0.05)
	_hud.refresh()
	await _settle_frames(2)
	var dirty_badge_43: Rect2 = _world.active_cleaning_alert_rect()
	_expect(dirty_badge_43.size.x >= 60.0, "43号重现04：未显示脏杯×4前景提醒徽标")
	if xiaoman_43 != null:
		_expect(dirty_badge_43.end.y <= _world.person_bounds(xiaoman_43).position.y,
			"43号重现04：脏杯×4 徽标未高于保洁猫小满耳尖 (%s vs %s)" % [dirty_badge_43, _world.person_bounds(xiaoman_43)])
	if tuanzi_43 != null:
		_expect(dirty_badge_43.end.y <= _world.person_bounds(tuanzi_43).position.y,
			"43号重现04：脏杯×4 徽标未高于 102px 调酒猫团子耳尖 (%s vs %s)" % [dirty_badge_43, _world.person_bounds(tuanzi_43)])
	_expect(_world.hit_test(dirty_badge_43.get_center()) == TavernWorldView.CLEANING, "点击脏杯×4 徽标未命中 CLEANING")
	_assert_no_entrance_occlusion("v6重现04脏杯×4前景高于猫耳_43")
	await _capture_png("screenshots/43_repro_04_dirty_cups_badge_above_cat_ears.png")
	if DisplayServer.get_name() != "headless":
		var crop_r43 := Rect2i(roundi(clean_x43 - 76.0), 110, 380, 170)
		_capture_crop_png("crops/crop_43_repro_04_dirty_cups_above_cat_ears_1to1.png", crop_r43)

	# 44：重现 03/05/06 高峰期吧台双窗点单 + 露台双桌闲聊 + 满堂彩/普通双小票 + 资产牌 + 研发招牌 + 4 路人连续 24 帧横穿采样
	await _mount_tavern(_make_peak_3cats_snapshot(true), 1920.0, "09_v6_peak_crowded_motion.cfg")
	_sim.auto_spawn = false
	_sim.day_clock = 90.0 # 夜晚高峰
	_hud.set_panel_open(false)
	_hud.pulse_assets()
	var shop_44: Rect2 = _sim.layout.shop_bounds()
	_world.show_reward(38, 14, shop_44.get_center())
	_world.show_reward(76, 24, shop_44.get_center())
	_world._sales.add_bonus(38, "smoked_plum", 1, shop_44.get_center())
	_world.show_tip(14, Vector2(shop_44.end.x + 220.0, 214.0))

	# 布置双吧台点单顾客（高优 Priority=3，相距仅 64px）
	var ord_a := _sim.spawn_passerby("customer_dog")
	ord_a.state = "waiting"
	ord_a.decided = true
	ord_a.walking = false
	ord_a.position = Vector2(_sim.layout.order_x(0), TavernLayout.GROUND)
	ord_a.drink_id = "overtime_fizz"
	ord_a.mix_seconds = 99.0
	ord_a.say("小猫师傅，加班续命水。", 5.5)

	var ord_b := _sim.spawn_passerby("customer_fox")
	ord_b.state = "waiting"
	ord_b.decided = true
	ord_b.walking = false
	ord_b.position = Vector2(_sim.layout.order_x(1), TavernLayout.GROUND)
	ord_b.drink_id = "plum_whisky"
	ord_b.mix_seconds = 99.0
	ord_b.say("麻烦来杯午夜烟熏梅子老冰。", 5.5)

	# 布置露台就座闲聊顾客（低优 Priority=1）
	var all_seats_44: Array[String] = _sim.layout.seat_ids()
	if all_seats_44.size() >= 2:
		var diner_a := _sim.spawn_passerby("customer_rabbit")
		diner_a.state = "drinking"
		diner_a.action = "chat"
		diner_a.decided = true
		diner_a.walking = false
		diner_a.seat_id = all_seats_44[0]
		diner_a.position = _sim.layout.seat_position(all_seats_44[0])
		_sim.layout.seat(all_seats_44[0])["occupant"] = diner_a.id
		diner_a.say("薄荷叶衬着琥珀光，真上镜。", 5.0)

		var diner_b := _sim.spawn_passerby("customer_raccoon")
		diner_b.state = "drinking"
		diner_b.action = "chat"
		diner_b.decided = true
		diner_b.walking = false
		diner_b.seat_id = all_seats_44[1]
		diner_b.position = _sim.layout.seat_position(all_seats_44[1])
		_sim.layout.seat(all_seats_44[1])["occupant"] = diner_b.id
		diner_b.say("冷萃酒香混着烘焙豆味，地道。", 5.0)

	# 布置 4 位高个/中个路人依次从研发招牌与双小票右侧向左横穿整个门前冲突带（含两条同因满座拒客 + 两条夜街闲聊）
	var walkers_44: Array[TavernPerson] = []
	var walker_specs := [
		{"sp": "customer_dog", "x": shop_44.end.x + 42.0, "line": "满座啦，下回早点来。"},
		{"sp": "customer_fox", "x": shop_44.end.x + 118.0, "line": "位子都坐满了，改天再喝。"},
		{"sp": "customer_rabbit", "x": shop_44.end.x + 196.0, "line": "夜街的青粉霓虹像水彩晕染。"},
		{"sp": "customer_raccoon", "x": shop_44.end.x + 280.0, "line": "深夜街面空旷，脚步声都清脆。"},
	]
	for w_spec: Dictionary in walker_specs:
		var wp := _sim.spawn_passerby(str(w_spec["sp"]))
		wp.state = "passing"
		wp.decided = true
		wp.position = Vector2(float(w_spec["x"]), TavernLayout.GROUND)
		wp.target = Vector2(-80.0, TavernLayout.GROUND)
		wp.say(str(w_spec["line"]), 5.2)
		walkers_44.append(wp)

	var slot_history: Dictionary = {}
	var lane_jumps: int = 0
	var bias_jumps: int = 0
	var y_jumps: int = 0
	var max_concurrent_seen: int = 0
	var click_override_verified: bool = false

	for step_i: int in 24:
		var dt_step: float = 0.14
		_sim.clock += dt_step
		for p_any: Variant in _sim.people.values():
			var tp := p_any as TavernPerson
			if tp == null:
				continue
			tp.animation_time += dt_step
			tp.action_time += dt_step
			if tp.speech_left > 0.0:
				tp.speech_left = maxf(0.0, tp.speech_left - dt_step)
				if tp.speech_left == 0.0:
					tp.speech = ""
		for wp_move: TavernPerson in walkers_44:
			wp_move.walk_to(Vector2(-80.0, TavernLayout.GROUND), dt_step)
		# 在第 12 帧模拟新成交一单弹出新收据，检验行进中气泡面对突发新小票依然零遮挡且绝不跳层；第 14 帧模拟玩家主动点击吧台猫，验证最高优即时回应
		if step_i == 12:
			_world.show_reward(44, 16, shop_44.get_center())
		if step_i == 14:
			var clicked_cat := _sim.people.get("cat_1") as TavernPerson
			if clicked_cat != null:
				clicked_cat.set_action("react_click")
				clicked_cat.say("吧台交给我盯紧喵！", 2.4)
		_hud.pulse_assets()
		_world._process(dt_step)
		_hud._process(dt_step)
		_hud.refresh()
		await _settle_frames(2)

		var vis_now: Array[Dictionary] = _world.active_bubble_entries()
		max_concurrent_seen = maxi(max_concurrent_seen, vis_now.size())
		_expect(vis_now.size() <= 4, "高峰第%d帧并发气泡超过上限: %d" % [step_i, vis_now.size()])
		if step_i == 14:
			for ve: Dictionary in vis_now:
				if (ve["person"] as TavernPerson).id == "cat_1":
					click_override_verified = true
			_expect(click_override_verified, "第14帧玩家点击猫咪后未立即显示最高优先级回应气泡")

		for ve2: Dictionary in vis_now:
			var u_key: String = str(ve2["key"])
			var u_lane: int = int(ve2["lane"])
			var u_bias: float = float(ve2["bias"])
			var u_y: float = (ve2["rect"] as Rect2).position.y
			if not slot_history.has(u_key):
				slot_history[u_key] = {"lane": u_lane, "bias": u_bias, "y": u_y, "frames": 1}
			else:
				var prev_rec: Dictionary = slot_history[u_key]
				if int(prev_rec["lane"]) != u_lane:
					lane_jumps += 1
				if not is_equal_approx(float(prev_rec["bias"]), u_bias):
					bias_jumps += 1
				if absf(float(prev_rec["y"]) - u_y) > 0.6:
					y_jumps += 1
				prev_rec["frames"] = int(prev_rec["frames"]) + 1

		_assert_no_entrance_occlusion("v6高峰连续行走采样帧_%02d" % step_i, true)
		await _capture_png("frames/peak_motion_%02d.png" % step_i, true)
		if step_i == 8:
			await _capture_png("screenshots/44_peak_crowded_bar_receipts_and_passersby.png")
			if DisplayServer.get_name() != "headless":
				var crop_r44 := Rect2i(roundi(shop_44.position.x + 80.0), 0, 560, 280)
				_capture_crop_png("crops/crop_44_peak_bar_and_receipts_speaker_tails_1to1.png", crop_r44)

	_expect(lane_jumps == 0 and bias_jumps == 0 and y_jumps == 0,
		"24帧连续动作采样检测到气泡跳位: lane_jumps=%d, bias_jumps=%d, y_jumps=%d" % [lane_jumps, bias_jumps, y_jumps])

	# 45：80% 实际物理窗口（1920x224 / 2400 逻辑宽）高峰多气泡 + 满堂彩小票 + 研发招牌 + 资产牌防撞实拍
	_apply_strip_geometry(Rect2i(0, 0, 1920, 1040), 0.8)
	var shop_45: Rect2 = _sim.layout.shop_bounds()
	_world.show_reward(38, 14, shop_45.get_center())
	_world.show_reward(76, 24, shop_45.get_center())
	_world._sales.add_bonus(38, "smoked_plum", 1, shop_45.get_center())
	ord_a.position = Vector2(_sim.layout.order_x(0), TavernLayout.GROUND)
	ord_a.say("小猫师傅，加班续命水。", 3.0)
	ord_b.position = Vector2(_sim.layout.order_x(1), TavernLayout.GROUND)
	ord_b.say("麻烦来杯午夜烟熏梅子老冰。", 3.0)
	walkers_44[0].position = Vector2(shop_45.end.x + 36.0, TavernLayout.GROUND)
	walkers_44[0].say("满座啦，下回早点来。", 3.0)
	walkers_44[2].position = Vector2(shop_45.end.x + 104.0, TavernLayout.GROUND)
	walkers_44[2].say("夜街的青粉霓虹像水彩晕染。", 3.0)
	_hud.pulse_assets()
	_world._process(0.05)
	_hud._process(0.05)
	_hud.refresh()
	await _settle_frames(2)
	_assert_no_entrance_occlusion("v6高峰80%物理窗口防遮挡_45", true)
	await _capture_png("screenshots/45_peak_crowded_80pct_scale.png")
	if DisplayServer.get_name() != "headless":
		var world_xform45: Transform2D = _window_canvas_xform() * _world.get_global_transform_with_canvas()
		var p0_45: Vector2 = world_xform45 * Vector2(shop_45.position.x + 90.0, 0.0)
		var p1_45: Vector2 = world_xform45 * Vector2(shop_45.end.x + 260.0, 280.0)
		_capture_crop_png("crops/crop_45_peak_80pct_scale_1to1.png", Rect2i(p0_45.round(), (p1_45 - p0_45).round()))

	# 46：1280x280 窄屏右停靠面板 + 左移满堂彩小票 + 脏杯×3（保洁猫驻留保洁站前） + 吧台点单气泡同框零冲突
	_resize_stage(1280.0, 1.0)
	var clean_cat_46 := _sim.station_cat("clean_0")
	if clean_cat_46 != null:
		_sim.unassign_cat(clean_cat_46.cat.uid)
		clean_cat_46.position = Vector2(_sim.layout.clean_x(), TavernLayout.GROUND)
		clean_cat_46.walking = false
		clean_cat_46.speech = ""
	var seats_46: Array[String] = _sim.layout.seat_ids()
	for s_i46: int in mini(3, seats_46.size()):
		var sd46: Dictionary = _sim.layout.seat(seats_46[s_i46])
		sd46["occupant"] = ""
		sd46["dirty"] = true
		sd46["cup"] = "empty"
	var shop_46: Rect2 = _sim.layout.shop_bounds()
	_world.show_reward(56, 20, shop_46.get_center())
	_world._sales.add_bonus(56, "coffee_bean", 1, shop_46.get_center())
	ord_a.position = Vector2(_sim.layout.order_x(0), TavernLayout.GROUND)
	ord_a.say("小猫师傅，加班续命水。", 3.0)
	ord_b.position = Vector2(_sim.layout.order_x(1), TavernLayout.GROUND)
	ord_b.say("就点老营地琥珀鲜麦啤吧。", 3.0)
	walkers_44[0].position = Vector2(shop_46.position.x + 88.0, TavernLayout.GROUND)
	walkers_44[0].say("桌上空杯还没收，下回吧。", 3.0)
	_hud.show_tab("经营")
	_world._process(0.05)
	_hud._process(0.05)
	_hud.refresh()
	await _settle_frames(2)
	_expect(_hud._dock_right, "46号 1280 窄屏未触发右停靠")
	_expect(_world.active_cleaning_alert_rect().size.x >= 60.0, "46号 1280 窄屏未显示脏杯×3 徽标")
	_assert_no_entrance_occlusion("v6高峰1280窄屏右停靠同框防遮挡_46", true)
	await _capture_png("screenshots/46_peak_crowded_narrow_1280_right_dock.png")

	report["scenarios"]["v6_peak_overlay_collision_and_anti_jitter"] = {
		"repro_01_single_closed_strip_and_bubble": true,
		"repro_02_no_table_sign_clear_of_pointer": true,
		"repro_04_dirty_cups_above_102px_cat_ears": true,
		"continuous_motion_frames_sampled": 24,
		"max_concurrent_bubbles_seen": max_concurrent_seen,
		"lane_jumps": lane_jumps,
		"bias_jumps": bias_jumps,
		"y_jumps": y_jumps,
		"player_click_priority_override_verified": click_override_verified,
		"scale_80pct_and_narrow_1280_verified": true,
	}

	# =========================================================================
	# 演练 9（v7 新增 1280×680 低高度工作区 80%/100%/120% 实机像素笔画 1:1 校验与五页全操作闭环）：
	# 对应 E2E 实拍 05_lowres_1280_scale80_counter_scaled_ui.png (1280×149 物理像素) 与 06_lowres_1280_scale120.png (1280×224)
	# =========================================================================
	await _mount_tavern({}, 1920.0, "10_v7_lowres_1280x680_glyph_parity.cfg")
	_sim.auto_spawn = false
	_sim.progress.coins = 5148
	_sim.progress.business_xp = 1280
	_sim.progress.served_total = 165
	_sim.progress.tutorial_step = 5
	_sim.progress.materials = {
		"pine_bark": 1248, "goji": 860, "black_pepper": 640,
		"mint_leaf": 0, "coffee_bean": 0, "smoked_plum": 0,
	}
	_sim.progress.recipes.assign(["camp_ale", "pine_lager", "goji_tonic", "pepper_mule", "overtime_fizz", "mint_breeze", "midnight_brew"])
	_sim.progress.menu.assign(["camp_ale", "overtime_fizz", "mint_breeze"])
	_sim.buy_table_set()
	_sim.buy_decor("camp_flags")
	_sim.assign_cat(1, "bar_1")
	_hud.pulse_assets()

	# 先在 1920×1040 @ 100% (1920×280 1:1 基准窗口) 采集关键金额、岗位属性与动作按钮的点亮前景像素数
	var usable_1280_low := Rect2i(0, 0, 1280, 680)
	_apply_strip_geometry(Rect2i(0, 0, 1920, 1040), 1.0)
	_hud.show_tab("猫猫")
	await _settle_frames(2)
	var lowres_ref_100 := {}
	if DisplayServer.get_name() != "headless":
		var img_base100: Image = root.get_texture().get_image()
		var base_probes := {
			"wallet_5148": _hud._wallet as Control,
			"plate_coin_5148": _hud._plate_coin as Control,
			"craft_label": _find_label_with_prefix(_hud._content, "调酒"),
			"tidy_label": _find_label_with_prefix(_hud._content, "保洁"),
			"charm_label": _find_label_with_prefix(_hud._content, "魅力"),
			"recruit_btn": _hud.find_child("Recruit", true, false) as Control,
			"bench_btn": _hud.get_node("OpenWorkshop") as Control,
		}
		for pk: String in base_probes:
			var cn := base_probes[pk] as Control
			_expect(cn != null, "1920×280 基准缺少控件: " + pk)
			if cn != null:
				var sr0 := Rect2i(_ctrl_screen_rect(cn).position.round(), _ctrl_screen_rect(cn).size.round())
				var bg0 := TavernTheme.GOLD if pk == "recruit_btn" else (TavernTheme.DEEP if pk == "plate_coin_5148" else TavernTheme.PANEL)
				lowres_ref_100[pk] = {"size": sr0.size, "lit": _count_foreground_pixels(img_base100, sr0, bg0)}

	# 切换到 1280×680 工作区 @ 80%（实际物理窗口 1280×149，逻辑画布 2400×280，ui_scale ≈ 1.875×1.879）
	var geom_low80 := _apply_strip_geometry(usable_1280_low, 0.8)
	await _settle_frames(2)
	_expect((geom_low80["rect"] as Rect2i).size == Vector2i(1280, 149),
		"1280×680 @ 80%% 条带尺寸应保持 1280×149，实际为 %s" % [(geom_low80["rect"] as Rect2i).size])
	if DisplayServer.get_name() != "headless":
		_expect(_hud._ultra_compact_panel, "1280×149 物理高度未启用超矮条带紧凑账本模式")

	# 48：猫猫页 —— 像素级逐控件比对 1280×149 物理窗口与 1920×280 100% 窗口的前景笔画像素一致性（杜绝 0.75x 断笔！）
	_hud.show_tab("猫猫")
	_hud.pulse_assets()
	_world.show_reward(46, 18, _sim.layout.shop_bounds().get_center())
	_world._sales.add_bonus(46, "goji", 1, _sim.layout.shop_bounds().get_center())
	await _settle_frames(2)
	if DisplayServer.get_name() != "headless":
		_expect(_ctrl_screen_rect(_hud._scroll).size.y >= 42.0,
			"1280×149 猫猫页列表可视物理高度不足 42px: %.1f" % _ctrl_screen_rect(_hud._scroll).size.y)
	_assert_no_entrance_occlusion("1280x149_80%猫猫页与左叠满堂彩小票_48", true)
	await _capture_png("screenshots/48_lowres_1280x149_scale80_cats_tab.png")

	var lowres_80_parity := {}
	if DisplayServer.get_name() != "headless":
		var img_low80: Image = root.get_texture().get_image()
		_expect(img_low80.get_size() == Vector2i(1280, 149), "48号图未在真实 1280×149 物理窗口渲染: %s" % [img_low80.get_size()])
		var low_probes := {
			"wallet_5148": _hud._wallet as Control,
			"plate_coin_5148": _hud._plate_coin as Control,
			"craft_label": _find_label_with_prefix(_hud._content, "调酒"),
			"tidy_label": _find_label_with_prefix(_hud._content, "保洁"),
			"charm_label": _find_label_with_prefix(_hud._content, "魅力"),
			"recruit_btn": _hud.find_child("Recruit", true, false) as Control,
			"bench_btn": _hud.get_node("OpenWorkshop") as Control,
		}
		for pk2: String in low_probes:
			var c_low := low_probes[pk2] as Control
			if c_low != null and lowres_ref_100.has(pk2):
				var sr_low := Rect2i(_ctrl_screen_rect(c_low).position.round(), _ctrl_screen_rect(c_low).size.round())
				var sz_ref: Vector2i = lowres_ref_100[pk2]["size"]
				var lit_ref: int = int(lowres_ref_100[pk2]["lit"])
				var bg_low := TavernTheme.GOLD if pk2 == "recruit_btn" else (TavernTheme.DEEP if pk2 == "plate_coin_5148" else TavernTheme.PANEL)
				var lit_low: int = _count_foreground_pixels(img_low80, sr_low, bg_low)
				var parity_r: float = float(lit_low) / float(maxi(1, lit_ref))
				_expect(absi(sr_low.size.x - sz_ref.x) <= 2 and absi(sr_low.size.y - sz_ref.y) <= 3,
					"1280×149 (80%%) 控件 %s 物理像素尺寸未保持 1:1 (%s vs 基准 %s)" % [pk2, sr_low.size, sz_ref])
				_expect(parity_r >= 0.94 and parity_r <= 1.06,
					"1280×149 (80%%) 控件 %s 字形笔画像素数丢失 (149px=%d vs 280px=%d, parity=%.3f)" % [pk2, lit_low, lit_ref, parity_r])
				lowres_80_parity[pk2] = {
					"phys_size_1920x280": str(sz_ref),
					"phys_size_1280x149": str(sr_low.size),
					"lit_pixels_1920x280": lit_ref,
					"lit_pixels_1280x149": lit_low,
					"stroke_pixel_parity": parity_r,
				}
		var ps48 := _ctrl_screen_rect(_hud.get_node("TavernPanel") as Control)
		_capture_crop_png("crops/crop_48_lowres_1280x149_cats_skills_1to1.png",
			Rect2i(ps48.position.round(), ps48.size.round()).grow(1))

	# 47：经营页（直接对应 E2E 实拍 05_lowres_1280_scale80_counter_scaled_ui.png 场景！常态首屏零滚动，底部 80%/100%/120%/最小化/保存退出 整行含按钮下缘固定完整可见）
	_hud.show_tab("经营")
	_hud.pulse_assets()
	await _settle_frames(2)
	_expect(_hud._scroll.scroll_vertical == 0, "1280×149 经营页初始不应滚动")
	_assert_stats_bottom_row_pinned_and_visible("1280x149_80%常态经营页_47")
	_assert_no_entrance_occlusion("1280x149_80%经营页_47", true)
	await _capture_png("screenshots/47_lowres_1280x149_scale80_business_tab.png")
	if DisplayServer.get_name() != "headless":
		var ps47 := _ctrl_screen_rect(_hud.get_node("TavernPanel") as Control)
		_capture_crop_png("crops/crop_47_lowres_1280x149_business_1to1.png",
			Rect2i(ps47.position.round(), ps47.size.round()).grow(1))

	# 55：在 1280×149 下切换为较长多行告警/白天说明态并滚动内容区，验证仅上方告警与统计区可滚，底部比例与退出整行依然固定完整可见
	_sim.day_clock = TavernSimulation.NIGHT + 120.0
	_hud.refresh()
	await _settle_frames(2)
	_hud._scroll.scroll_vertical = 9999
	await _settle_frames(2)
	_assert_stats_bottom_row_pinned_and_visible("1280x149_80%长说明滚动态经营页_55")
	_assert_no_entrance_occlusion("1280x149_80%长说明滚动态经营页_55")
	await _capture_png("screenshots/55_lowres_1280x149_scale80_business_long_alert_scroll.png")
	_sim.day_clock = 90.0
	_hud._scroll.scroll_vertical = 0
	_hud.refresh()
	await _settle_frames(2)

	# 核验在 1280×149 (80%) 窗口下直接用真实物理鼠标点击固定底栏「120%」按钮，能准确切回 1280×224 (120%)，再切回 80% 继续后续四页验证
	var lowres_scale_events: Array[float] = []
	var lowres_scale_cb := func(val: float) -> void:
		lowres_scale_events.append(val)
		_apply_strip_geometry(usable_1280_low, val)
	_hud.scale_requested.connect(lowres_scale_cb)
	await _click_control_via_window_input(_hud.find_child("Scale2", true, false) as Control, "1280×149(80%)真实鼠标点击固定底栏120%切回1280×224")
	_expect(not lowres_scale_events.is_empty() and is_equal_approx(lowres_scale_events.back(), 1.2) and is_equal_approx(_sim.display_scale, 1.2),
		"1280×149(80%) 点击固定底栏 120% 按钮未能切回 1.2 档")
	if DisplayServer.get_name() != "headless":
		_expect(root.size == Vector2i(1280, 224), "从 1280×149 点击 120%% 后物理窗口未变为 1280×224 (实际=%s)" % [root.size])
	_assert_stats_bottom_row_pinned_and_visible("从80%点击切回120%后经营页_1280x224")
	_assert_no_entrance_occlusion("从80%点击切回120%后经营页_1280x224")
	await _capture_png("screenshots/56_lowres_1280_clicked_80_back_to_120.png")
	await _click_control_via_window_input(_hud.find_child("Scale0", true, false) as Control, "1280×224(120%)真实鼠标点击80%切回1280×149")
	_expect(lowres_scale_events.size() >= 2 and is_equal_approx(lowres_scale_events.back(), 0.8), "从 120% 点击切回 80% 未命中")
	_hud.scale_requested.disconnect(lowres_scale_cb)
	await _settle_frames(2)

	# 49：酒单页 —— 1280×149 下真实鼠标点击切页、滚到底点选未上架「深夜冷萃」看全固定详情并真实鼠标点击「上架」
	await _click_control_via_window_input(_hud.find_child("Tab酒单", true, false) as Control, "1280×149点击酒单页签")
	_expect(_hud._tab == "酒单", "1280×149 点击酒单页签未生效")
	if DisplayServer.get_name() != "headless":
		_expect(_ctrl_screen_rect(_hud._scroll).size.y >= 54.0,
			"1280×149 酒单页列表可视物理高度不足 54px: %.1f" % _ctrl_screen_rect(_hud._scroll).size.y)
	_hud._focus_menu_drink = "midnight_brew"
	_hud._dirty = true
	_hud.refresh()
	await _settle_frames(2)
	_hud._scroll.scroll_vertical = 9999
	await _settle_frames(2)
	var brew_btn49 := _hud.find_child("Menu_midnight_brew", true, false) as Button
	_expect(brew_btn49 != null and brew_btn49.text == "上架", "1280×149 酒单末行深夜冷萃上架键异常")
	await _click_control_via_window_input(brew_btn49, "1280×149真实鼠标点击上架深夜冷萃")
	_expect("midnight_brew" in _sim.progress.menu, "1280×149 真实鼠标点击上架深夜冷萃未生效")
	_assert_no_entrance_occlusion("1280x149_80%酒单滚到底上架_49")
	await _capture_png("screenshots/49_lowres_1280x149_scale80_menu_scroll_operate.png")

	# 50：研发页 —— 1280×149 下核验 6 种原料库存数字、去布置按钮与配方缺口详情清晰可读无裁切
	await _click_control_via_window_input(_hud.find_child("Tab研发", true, false) as Control, "1280×149点击研发页签")
	_expect(_hud._tab == "研发", "1280×149 点击研发页签未生效")
	if DisplayServer.get_name() != "headless":
		_expect(_ctrl_screen_rect(_hud._scroll).size.y >= 48.0,
			"1280×149 研发页列表可视物理高度不足 48px: %.1f" % _ctrl_screen_rect(_hud._scroll).size.y)
	_assert_no_entrance_occlusion("1280x149_80%研发页_50")
	await _capture_png("screenshots/50_lowres_1280x149_scale80_research_tab.png")

	# 51：建造页 —— 1280×149 下真实鼠标点击「收起餐桌」→「摆出库存桌」闭环
	await _click_control_via_window_input(_hud.find_child("Tab建造", true, false) as Control, "1280×149点击建造页签")
	_expect(_hud._tab == "建造", "1280×149 点击建造页签未生效")
	if DisplayServer.get_name() != "headless":
		_expect(_ctrl_screen_rect(_hud._scroll).size.y >= 44.0,
			"1280×149 建造页列表可视物理高度不足 44px: %.1f" % _ctrl_screen_rect(_hud._scroll).size.y)
	var tables_before51: int = _sim.layout.sets.size()
	await _click_control_via_window_input(_hud.find_child("StoreTableSet", true, false) as Control, "1280×149点击收起餐桌")
	_expect(_sim.layout.sets.size() == tables_before51 - 1 and _sim.stored_table_sets() == 1, "1280×149 点击收起餐桌未生效")
	_assert_no_entrance_occlusion("1280x149_80%建造收桌后显示摆出库存桌_51")
	await _capture_png("screenshots/51_lowres_1280x149_scale80_build_store_restore.png")
	await _click_control_via_window_input(_hud.find_child("PlaceTableSet", true, false) as Control, "1280×149点击摆出库存桌")
	_expect(_sim.layout.sets.size() == tables_before51 and _sim.stored_table_sets() == 0, "1280×149 点击摆出库存桌未恢复")

	# 52 & 53：1280×680 @ 100%（实际物理窗口 1280×187，ui_scale ≈ 1.50）全五页防遮挡与原生截图
	var geom_low100 := _apply_strip_geometry(usable_1280_low, 1.0)
	await _settle_frames(2)
	_expect((geom_low100["rect"] as Rect2i).size == Vector2i(1280, 187),
		"1280×680 @ 100%% 条带尺寸应为 1280×187，实际为 %s" % [(geom_low100["rect"] as Rect2i).size])
	_world.show_reward(52, 20, _sim.layout.shop_bounds().get_center())
	_world._sales.add_bonus(52, "pine_bark", 1, _sim.layout.shop_bounds().get_center())
	_hud.pulse_assets()
	for t_check100: String in ["酒单", "研发", "猫猫", "建造", "经营"]:
		_hud.show_tab(t_check100)
		await _settle_frames(2)
		_assert_no_entrance_occlusion("1280x187_100%%_%s" % t_check100, true)
		if t_check100 == "猫猫":
			await _capture_png("screenshots/53_lowres_1280x187_scale100_cats_tab.png")
		elif t_check100 == "经营":
			await _capture_png("screenshots/52_lowres_1280x187_scale100_business_and_receipt.png")

	# 54：1280×680 @ 120%（实际物理窗口 1280×224，对应 E2E 06_lowres_1280_scale120.png）全五页防遮挡与原生截图
	var geom_low120 := _apply_strip_geometry(usable_1280_low, 1.2)
	await _settle_frames(2)
	_expect((geom_low120["rect"] as Rect2i).size == Vector2i(1280, 224),
		"1280×680 @ 120%% 条带尺寸应为 1280×224，实际为 %s" % [(geom_low120["rect"] as Rect2i).size])
	_hud.pulse_assets()
	for t_check120: String in ["酒单", "研发", "猫猫", "建造", "经营"]:
		_hud.show_tab(t_check120)
		await _settle_frames(2)
		_assert_no_entrance_occlusion("1280x224_120%%_%s" % t_check120, true)
		if t_check120 == "经营":
			await _capture_png("screenshots/54_lowres_1280x224_scale120_business_and_receipt.png")

	report["scenarios"]["v7_lowres_1280x680_all_scales_glyph_parity"] = {
		"window_80pct": "1280x149",
		"window_100pct": "1280x187",
		"window_120pct": "1280x224",
		"stroke_parity_1280x149_vs_1920x280": lowres_80_parity,
	}

	# M16: 猫咪荣誉领圈佩饰解锁、一键换装持久化、零单行截断与天际线零膨胀校验
	await _mount_tavern({}, 1920.0, "keepsake_check.cfg")
	await _settle_frames(2)
	_expect(_sim.progress.unlocked_keepsake_ids() == ["none", "brass_bell"],
		"初始新档应默认解锁素雅原装与黄铜铃铛两款佩饰")
	_sim.progress.business_xp = 1200
	_sim.progress.demo_cleared = true
	_sim.progress.vip_wishes["vip_mingcai"] = true
	_sim.progress.vip_wishes["vip_aling"] = true
	_expect(_sim.progress.unlocked_keepsake_ids() == TavernCatalog.CAT_KEEPSAKE_ORDER,
		"满级且达成2位熟客心愿后应解锁全部 5 款猫咪领圈佩饰")
	_hud.set_panel_open(false)
	await _settle_frames(1)
	var base_rects: Array[Rect2] = _world.interaction_rects()
	for kid: String in TavernCatalog.CAT_KEEPSAKE_ORDER:
		_sim.progress.cats[0].keepsake = kid
		_world.queue_redraw()
		await _settle_frames(1)
		_expect(_world.interaction_rects() == base_rects,
			"佩戴猫咪领圈佩饰(%s)不得引起桌面鼠标穿透天际线膨胀" % kid)
	_sim.progress.cats[0].keepsake = "none"
	_hud.show_tab("猫猫")
	await _settle_frames(2)
	var focus_uid: int = _hud._focus_cat_uid
	var focus_cat := _sim.progress.cat_by_uid(focus_uid)
	var ks_btn := _hud.find_child("CatKeepsakeCycle", true, false) as Button
	_expect(focus_cat != null and ks_btn != null and ks_btn.visible and ks_btn.text == "佩饰:素雅",
		"标准高度猫猫页缺少佩饰切换按钮或初始文案异常")
	if ks_btn != null and focus_cat != null:
		for expected_kid: String in ["brass_bell", "neon_bow", "emerald_clover", "master_star"]:
			ks_btn.pressed.emit()
			await _settle_frames(1)
			_expect(focus_cat.keepsake == expected_kid, "佩饰按钮循环切换顺序异常: " + focus_cat.keepsake)
			_assert_typography_and_layout("cat_keepsake_" + expected_kid)
	var ks_snap := _sim.to_snapshot()
	var ks_restored := TavernSimulation.new(20261215, TavernLayout.DEFAULT_LEVEL, 1920.0)
	ks_restored.restore(ks_snap)
	_expect(ks_restored.progress.cat_by_uid(focus_uid).keepsake == "master_star", "猫咪领圈佩饰存档恢复不一致")

	# M18: 桌面快捷热键（F8 窥屏 / M 记忆档位静音 / 1-5 切页）与荣誉册畅销招牌榜 Top 3 校验
	_sim.progress.set_sfx_mode(TavernProgress.SFX_SOFT)
	_expect(_hud.handle_hotkey(KEY_F1) and not _hud._toasts.is_empty() and str(_hud._toasts.back()).contains("快捷键"), "快捷键 F1 未弹出外场快捷键速查提示")
	_expect(_hud.handle_hotkey(KEY_M) and _sim.progress.is_audio_muted(), "快捷键 M 未能一键静音")
	_expect(_hud.handle_hotkey(KEY_M) and _sim.progress.sfx_mode == TavernProgress.SFX_SOFT, "再次按 M 未恢复静音前的轻柔档位")
	_expect(_hud.handle_hotkey(KEY_1) and _hud._tab == "酒单", "快捷键 1 未切换至酒单页")
	_expect(_hud.handle_hotkey(KEY_5) and _hud._tab == "经营", "快捷键 5 未切换至经营页")
	_expect(_hud.handle_hotkey(KEY_F8) and _hud.peek_mode and not _world.visible, "快捷键 F8 未进入桌面窥屏模式")
	_expect(not _hud.handle_hotkey(KEY_R), "桌面窥屏模式下不应误响应 R 开启工作台")
	_expect(_hud.handle_hotkey(KEY_F8) and not _hud.peek_mode and _world.visible, "再次按 F8 未退出桌面窥屏模式")
	var pre_hk_track := _sim.progress.bgm_track
	var pre_hk_weather := _sim.progress.weather_mode
	var hk_ws_hits: Array[String] = []
	var hk_ws_cb := func(did: String) -> void: hk_ws_hits.append(did)
	_hud.research_requested.connect(hk_ws_cb)
	_expect(_hud.handle_hotkey(KEY_R) and hk_ws_hits.size() == 1, "外场快捷键 R 未请求开启调酒研发台")
	_hud.research_requested.disconnect(hk_ws_cb)
	_expect(_hud.handle_hotkey(KEY_J) and _sim.progress.bgm_track != pre_hk_track, "外场快捷键 J 未切换点唱机曲目")
	_expect(_hud.handle_hotkey(KEY_W) and _sim.progress.weather_mode != pre_hk_weather, "外场快捷键 W 未轮换街区天气偏好")
	_sim.progress.set_weather_mode(pre_hk_weather)

	_sim.progress.recipes.append_array(["pine_lager", "brass_steam"])
	_sim.progress.formulas["brass_steam"] = {"quality": 100, "garnish": 0, "title": "黄铜蒸汽特调"}
	_sim.progress.infusions["brass_steam"] = 3
	_sim.progress.drink_sales = {"camp_ale": 18, "pine_lager": 42, "brass_steam": 95}
	_sim.progress.served_total = 155
	_hud.show_tab("经营")
	await _settle_frames(2)
	var honors_btn := _hud.find_child("OpenHonorsView", true, false) as Button
	if honors_btn != null:
		honors_btn.pressed.emit()
	await _settle_frames(2)
	var top1_row := _hud.find_child("TopDrinkRow_1", true, false)
	var top3_row := _hud.find_child("TopDrinkRow_3", true, false)
	var copy_card_btn := _hud.find_child("CopyTavernCard", true, false) as Button
	var honors_blob := _visible_text_blob(_hud)
	_expect(top1_row != null and top3_row != null and copy_card_btn != null and honors_blob.contains("第1名 黄铜蒸汽特调·宗师·★★★") and honors_blob.contains("已售95杯"),
		"荣誉册畅销招牌榜 Top 3 排序或宗师/精酿标签展示异常: " + honors_blob)
	if copy_card_btn != null:
		copy_card_btn.pressed.emit()
	var copied_card := _hud.last_copied_business_card()
	_expect(copied_card.contains("【猫猫酒馆 · 街角夜巷名片】") and copied_card.contains("黄铜蒸汽特调（★★★·宗师印）") and copied_card.contains("155 杯"),
		"一键复制酒馆名片内容未如实汇总头牌招牌酒星级宗师印与累计奉客数: " + copied_card)
	_assert_typography_and_layout("honors_top3_bestsellers")

	# M20: 离线挂机交班收益核算（歇业零收益反例 + 正常营业 2 小时交班账单展示与领取防重发）
	for c_off: TavernCat in _sim.progress.cats:
		if not c_off.station.is_empty():
			_sim.unassign_cat(c_off.uid)
	_expect(_sim.evaluate_offline_shift(10000, 17200).is_empty() and not _sim.progress.has_offline_report(),
		"无调酒猫歇业状态下不应凭空生成离线挂机收益")
	_sim.assign_cat(_sim.progress.cats[1].uid, "bar_0")
	var off_rep := _sim.evaluate_offline_shift(10000, 17200) # 离线 2 小时（7200s）
	_expect(_sim.progress.has_offline_report() and int(off_rep.get("coins", 0)) > 0 and int(off_rep.get("cups", 0)) > 0,
		"正常在岗营业离线 2 小时未生成店长交班简报")
	await _settle_frames(2)
	var off_row_ctrl := _hud.find_child("OfflineReportRow", true, false)
	var claim_off_btn := _hud.find_child("ClaimOfflineReport", true, false) as Button
	_expect(off_row_ctrl != null and claim_off_btn != null and _visible_text_blob(_hud).contains("离线交班（2小时"),
		"荣誉册未置顶展示 2 小时离线交班账单")
	_assert_typography_and_layout("honors_offline_shift_report")
	var coins_pre_off: int = _sim.progress.coins
	var xp_pre_off: int = _sim.progress.business_xp
	var served_pre_off: int = _sim.progress.served_total
	if claim_off_btn != null:
		claim_off_btn.pressed.emit()
	await _settle_frames(2)
	_expect(not _sim.progress.has_offline_report() and _sim.progress.coins == coins_pre_off + int(off_rep["coins"]) and _sim.progress.business_xp == xp_pre_off + int(off_rep["xp"]) and _sim.progress.served_total == served_pre_off + int(off_rep["cups"]),
		"领取离线交班账单后金币、经营值或累计出杯入账不准确")
	_expect(not bool(_sim.progress.claim_offline_report().get("claimed", false)),
		"已领取的离线交班账单被重复发放")

	# M21: 桌面番茄专注伴工钟（F9 切换、荣誉册控制行零截断、窥屏胶囊 <=260px 联动及满钟全员呼噜犒劳）
	_expect(_hud.handle_hotkey(KEY_F9) and _sim.progress.is_focus_active() and _sim.progress.focus_target_minutes == 25,
		"快捷键 F9 未开启 25 分钟伴工专注钟")
	await _settle_frames(2)
	_assert_typography_and_layout("honors_focus_timer_active")
	_hud.set_peek_mode(true)
	await _settle_frames(2)
	var peek_f_rects: Array[Rect2] = _hud.interaction_rects()
	var peek_pill_ctrl := _hud.find_child("PeekRestorePill", true, false)
	_expect(peek_f_rects.size() == 1 and peek_f_rects[0].size.x <= 260.0 and _visible_text_blob(peek_pill_ctrl).contains("专注25:00"),
		"窥屏胶囊未显示专注倒计时或宽度越出 260px: %s" % [peek_f_rects])
	_hud.set_peek_mode(false)
	await _settle_frames(1)
	for c_it: TavernCat in _sim.progress.cats:
		c_it.purr_left = 0.0
	var pre_focus_coins: int = _sim.progress.coins
	var focus_done_signals: Array[int] = []
	_sim.focus_session_completed.connect(func(mins: int, rew: int) -> void: focus_done_signals.append(mins * 100 + rew))
	_sim.progress.focus_left = 1.2
	_sim.advance(1.5)
	_expect(not _sim.progress.is_focus_active() and _sim.progress.focus_sessions_completed == 1 and _sim.progress.coins >= pre_focus_coins + 25 and focus_done_signals == [2525],
		"25 分钟专注满钟后未准确发放 +25 茶歇礼金或未发射信号")
	for c_it2: TavernCat in _sim.progress.cats:
		_expect(c_it2.is_purring(), "专注满钟后全店猫咪未进入呼噜好心情鼓舞态: " + c_it2.name)

	# M23: 十款赛博街景装饰全覆盖微动态与天际线零膨胀核验
	_hud.set_panel_open(false)
	for dec_id: String in TavernCatalog.DECOR_ORDER:
		_expect(TavernPropArt.has_decor_micro_animation(dec_id), "街景装饰缺少微动态支持: " + dec_id)
		if dec_id not in _sim.progress.decor_owned:
			_sim.progress.decor_owned.append(dec_id)
		if not _sim.layout.decor.has(dec_id):
			_sim.place_decor(dec_id)
	await _settle_frames(1)
	var dec_rects_t0: Array[Rect2] = []
	for dec_id2: String in _sim.layout.decor:
		dec_rects_t0.append(_world.object_bounds(dec_id2))
	_sim.clock += 3.7
	_world.queue_redraw()
	await _settle_frames(2)
	var dec_rects_t1: Array[Rect2] = []
	for dec_id3: String in _sim.layout.decor:
		dec_rects_t1.append(_world.object_bounds(dec_id3))
	_expect(dec_rects_t0.size() == TavernCatalog.DECOR_ORDER.size() and dec_rects_t0 == dec_rects_t1,
		"十款街景装饰动态推进过程中包围盒或天际线发生漂移膨胀")

	# M27: 当班猫全员呼噜协奏彩蛋 + 雨夜过客防雨霓虹/寒夜呵气细节与天际线零膨胀校验
	for c_reset: TavernCat in _sim.progress.cats:
		c_reset.purr_left = 0.0
	_sim.assign_cat(_sim.progress.cats[1].uid, "bar_0")
	_sim.assign_cat(_sim.progress.cats[2].uid, "clean_0")
	_expect(_sim.on_duty_cat_count() >= 2 and not _sim.is_purr_choir_active(), "未顺毛前不应激活全员呼噜协奏")
	var choir_events: Array[int] = []
	_sim.purr_choir_triggered.connect(func(cnt: int, _pt: Vector2) -> void: choir_events.append(cnt))
	_sim.click_person(_sim.progress.cats[1].person_id())
	_expect(not _sim.is_purr_choir_active() and choir_events.is_empty(), "仅单只当班猫呼噜时不应提前触发全员呼噜协奏")
	_sim.click_person(_sim.progress.cats[2].person_id())
	_expect(_sim.is_purr_choir_active() and choir_events == [_sim.on_duty_cat_count()],
		"全部当班猫呼噜时未准确触发一次全员呼噜协奏: %s" % [choir_events])
	_sim.click_person(_sim.progress.cats[2].person_id())
	_expect(choir_events.size() == 1, "已处于全员呼噜协奏时重复点击不应重复刷屏触发")

	_sim.auto_spawn = false
	var rain_guest := _sim.spawn_passerby("customer_rabbit")
	rain_guest.position = Vector2(_sim.layout.shop_bounds().end.x + 84.0, TavernLayout.GROUND)
	rain_guest.walking = false
	_sim.day_clock = TavernSimulation.NIGHT + 120.0 # 白天晴朗
	_sim.progress.set_weather_mode(TavernProgress.WEATHER_CLEAR)
	_world._process(6.5)
	await _settle_frames(1)
	_expect(not _world.has_guest_weather_detail(rain_guest), "白天晴朗状态下不应启用雨夜顾客微细节")
	var guest_rects_clear: Array[Rect2] = _world.interaction_rects()
	_sim.day_clock = 180.0 # 夜晚
	_sim.progress.set_weather_mode(TavernProgress.WEATHER_RAIN)
	_world._process(6.5)
	await _settle_frames(1)
	_expect(_world.has_guest_weather_detail(rain_guest), "微雨夜晚状态下未启用街面顾客防雨/寒夜微细节")
	_expect(_world.interaction_rects() == guest_rects_clear, "启用雨夜顾客微细节与全员呼噜音符后桌面穿透天际线发生膨胀")

	# M32: 猫咪名册「一键最优排班」与「两班倒轮换」（含 F7 热键与零误停业不变量）校验
	_sim.progress.add_coins(900)
	for _r_i: int in 4:
		_sim.recruit()
	_expect(_sim.progress.cats.size() >= 7, "测试两班轮换前招募替补猫数量不足")
	var rng_pre_roster: int = _sim.rng.state
	_hud.show_tab("猫猫")
	await _settle_frames(2)
	var best_roster_btn := _hud.find_child("AutoBestRoster", true, false) as Button
	var rot_roster_btn := _hud.find_child("RotateShiftRoster", true, false) as Button
	_expect(best_roster_btn != null and rot_roster_btn != null and not rot_roster_btn.disabled,
		"猫猫页缺少最优排班或两班轮换操作栏")
	_hud._scroll.scroll_vertical = 9999
	await _settle_frames(2)
	_assert_typography_and_layout("smart_auto_roster_bar")
	if best_roster_btn != null:
		best_roster_btn.pressed.emit()
	await _settle_frames(2)
	var b0_best := _sim.station_cat("bar_0")
	var b1_best := _sim.station_cat("bar_1")
	var cl_best := _sim.station_cat("clean_0")
	_expect(b0_best != null and b1_best != null and cl_best != null and _sim.open_bar_slots() == 2,
		"一键最优排班后未排满双调酒窗与保洁位")
	for c_chk: TavernCat in _sim.progress.cats:
		if c_chk.station.is_empty():
			_expect(b0_best.cat.work_speed("craft") >= c_chk.work_speed("craft") - 0.001 and b1_best.cat.work_speed("craft") >= c_chk.work_speed("craft") - 0.001,
				"一键最优排班遗漏了更高调酒效率的待机猫: " + c_chk.name)
	var prev_duty_ids: Array[int] = [b0_best.cat.uid, b1_best.cat.uid, cl_best.cat.uid]
	_expect(_hud.handle_hotkey(KEY_F7), "F7 热键未能触发两班轮换")
	await _settle_frames(2)
	var b0_rot := _sim.station_cat("bar_0")
	var b1_rot := _sim.station_cat("bar_1")
	var cl_rot := _sim.station_cat("clean_0")
	_expect(b0_rot != null and b1_rot != null and cl_rot != null and _sim.open_bar_slots() == 2,
		"两班轮换后出现工位空缺")
	_expect(b0_rot.cat.uid not in prev_duty_ids and b1_rot.cat.uid not in prev_duty_ids and cl_rot.cat.uid not in prev_duty_ids,
		"拥有充足替补猫时两班轮换未能将原三名当班猫全部轮休替下")
	_expect(_sim.rng.state == rng_pre_roster and _sim.validate_invariants().is_empty(),
		"智能排班或两班轮换消耗了主随机流或破坏了工位不变量")

	# M34: 外场酒单页「一键智能配单（分层物种全覆盖+剔除低价稀释款）」与零随机流偏移校验
	var rng_pre_smart_menu: int = _sim.rng.state
	for full_did: String in TavernCatalog.DRINK_ORDER:
		if not _sim.progress.recipes.has(full_did):
			_sim.progress.recipes.append(full_did)
	_sim.progress.menu.assign(["camp_ale", "moonlit_meow", "orchard_mist", "dawn_rain"])
	var pre_avg_t0: float = _sim.progress.expected_ticket(0)
	var pre_avg_t2: float = _sim.progress.expected_ticket(2)
	_hud.show_tab("酒单")
	await _settle_frames(2)
	_hud._scroll.scroll_vertical = 9999
	await _settle_frames(2)
	_assert_typography_and_layout("smart_menu_optimize_bar")
	var smart_menu_btn := _hud.find_child("SmartMenuOptimize", true, false) as Button
	_expect(smart_menu_btn != null and not smart_menu_btn.disabled, "解锁多款配方后酒单页缺少可点击的智能配单按钮")
	if smart_menu_btn != null:
		smart_menu_btn.pressed.emit()
	await _settle_frames(2)
	_expect("camp_ale" not in _sim.progress.menu and "brass_steam" in _sim.progress.menu and "plum_whisky" in _sim.progress.menu,
		"智能配单未能剔除营地麦酒并纳入高单价压轴酒款: %s" % [_sim.progress.menu])
	var smart_cov: Dictionary = {}
	for sm_id: String in _sim.progress.menu:
		var sm_fav := str(TavernCatalog.drink(sm_id).get("favorite", ""))
		if not sm_fav.is_empty():
			smart_cov[sm_fav] = true
	_expect(smart_cov.size() == TavernCatalog.SPECIES_ORDER.size(),
		"全配方解锁后智能配单未覆盖全部 6 类顾客物种偏好: %d/6" % smart_cov.size())
	_expect(_sim.progress.expected_ticket(0) > pre_avg_t0 + 4.0 and _sim.progress.expected_ticket(2) > pre_avg_t2 + 20.0,
		"智能配单未显著提升员工客与总监客期望均单 (%.1f->%.1f, %.1f->%.1f)" % [
			pre_avg_t0, _sim.progress.expected_ticket(0), pre_avg_t2, _sim.progress.expected_ticket(2)
		])
	_expect(_sim.rng.state == rng_pre_smart_menu, "智能配单意外消耗了主经济随机流")

	# M36: 外场街区熟客进店金铃信号与荣誉册「心愿收集线索」四态导引及零单行截断校验
	var rng_pre_vip_guide: int = _sim.rng.state
	_sim.progress.vip_wishes.clear()
	_sim.progress.recipes.erase("pine_lager")
	_sim.progress.menu.erase("pine_lager")
	var g_res := _sim.progress.next_vip_collection_guide()
	_expect(str(g_res["jump_tab"]) == "研发" and str(g_res["text"]).contains("明财"),
		"未解锁心愿酒时熟客收集导引未指向研发页: %s" % [g_res])
	_sim.progress.recipes.append("pine_lager")
	g_res = _sim.progress.next_vip_collection_guide()
	_expect(str(g_res["jump_tab"]) == "酒单" and str(g_res["text"]).contains("上架"),
		"已解锁未上架心愿酒时熟客收集导引未指向酒单页: %s" % [g_res])
	_hud.show_tab("经营")
	await _settle_frames(1)
	var open_h_btn := _hud.find_child("OpenHonorsView", true, false) as Button
	if open_h_btn != null:
		open_h_btn.pressed.emit()
	await _settle_frames(2)
	_hud._scroll.scroll_vertical = 220
	await _settle_frames(2)
	_assert_typography_and_layout("vip_dossier_guide_row")
	var vip_jump_btn := _hud.find_child("VipGuideJump", true, false) as Button
	_expect(vip_jump_btn != null and vip_jump_btn.visible and vip_jump_btn.text == "去上架",
		"荣誉册熟客心愿导引行未显示可点击的去上架按钮")
	if vip_jump_btn != null:
		vip_jump_btn.pressed.emit()
	await _settle_frames(2)
	_expect(_hud._tab == "酒单", "点击荣誉册熟客导引按钮未跳转至酒单页")
	for vid_all: String in TavernCatalog.VIP_ORDER:
		_sim.progress.vip_wishes[vid_all] = true
	var g_done := _sim.progress.next_vip_collection_guide()
	_expect(bool(g_done["all_done"]) and str(g_done["jump_tab"]).is_empty(),
		"六大熟客心愿全达成后未切换为全满贯导引态")
	var vip_arrivals: Array[String] = []
	_sim.vip_guest_arrived.connect(func(v_id: String, _p_id: String, _pt: Vector2) -> void: vip_arrivals.append(v_id))
	for pid_clr: String in _sim.people.keys():
		var p_clr := _sim.people[pid_clr] as TavernPerson
		if p_clr != null and not p_clr.is_cat():
			if not p_clr.seat_id.is_empty():
				_sim.layout.seat(p_clr.seat_id)["occupant"] = ""
			_sim.people.erase(pid_clr)
	_sim.queue.clear()
	for s_clr_id: String in _sim.layout.seat_ids():
		_sim.layout.seat(s_clr_id)["occupant"] = ""
		_sim.layout.seat(s_clr_id)["dirty"] = false
		_sim.layout.seat(s_clr_id)["cup"] = ""
	var vip_guest := _sim.spawn_vip_guest("vip_feifei")
	_expect(vip_guest != null and _sim.admit(vip_guest).is_empty() and vip_arrivals == ["vip_feifei"],
		"具名街区熟客进店排队时未准确发射 vip_guest_arrived 信号: %s" % [vip_arrivals])
	_expect(_sim.rng.state == rng_pre_vip_guide, "熟客进店信号与荣誉册线索导引意外消耗了主经济随机流")

	# M42: 猫咪熟练度晋升星火信号与 Lv.5 首席猫匠轮廓内金星微芒（零天际线膨胀）校验
	var test_cat_p := _sim.people.get(_sim.progress.cats[0].person_id()) as TavernPerson
	_expect(test_cat_p != null, "缺少首只测试猫咪演员")
	if test_cat_p != null:
		test_cat_p.cat.works = 5 # Lv.1，再工作 1 次升 Lv.2 (6 * 1 * 1 = 6)
		_expect(test_cat_p.cat.level() == 1 and not _world.has_master_cat_glint(test_cat_p),
			"Lv.1 猫咪不应提前显示满级首席猫匠金星微芒")
		var rects_before_lv5: Array[Rect2] = _world.interaction_rects()
		var cat_lv_events: Array[int] = []
		_sim.cat_leveled_up.connect(func(_uid: int, n_lv: int, _pt: Vector2) -> void: cat_lv_events.append(n_lv))
		_sim._cat_worked(test_cat_p)
		_expect(test_cat_p.cat.level() == 2 and cat_lv_events == [2],
			"猫咪跨越熟练度门槛时未准确发射 cat_leveled_up 信号: %s" % [cat_lv_events])
		test_cat_p.cat.works = 95 # Lv.4，再工作 1 次升 Lv.5 (6 * 4 * 4 = 96)
		_sim._cat_worked(test_cat_p)
		test_cat_p.speech = ""
		test_cat_p.speech_left = 0.0
		_world.queue_redraw()
		await _settle_frames(1)
		_expect(test_cat_p.cat.level() == 5 and cat_lv_events == [2, 5] and _world.has_master_cat_glint(test_cat_p),
			"猫咪升至 Lv.5 后未触发满级信号或未激活首席猫匠金星微芒")
		_expect(_world.interaction_rects() == rects_before_lv5,
			"激活 Lv.5 首席猫匠金星微芒后外场桌面穿透天际线发生膨胀")

	# M44: 外场建造页「一键置办（自动扩桌与购摆可负担陈设，严格保留既有餐桌外观）」与零随机流偏移校验
	var rng_pre_expand: int = _sim.rng.state
	for d_clr: String in _sim.layout.decor.keys():
		_sim.store_decor(d_clr)
	_sim.progress.decor_owned.assign(["camp_flags"])
	var exist_sets: Array[String] = _sim.layout.set_ids()
	if not exist_sets.is_empty():
		_sim.layout.sets[exist_sets[0]]["look"] = 0
	_sim.progress.coins = 5000
	_hud.show_tab("建造")
	await _settle_frames(2)
	_hud._scroll.scroll_vertical = 9999
	await _settle_frames(2)
	_assert_typography_and_layout("smart_build_expand_bar")
	var auto_exp_btn := _hud.find_child("AutoExpandBuild", true, false) as Button
	_expect(auto_exp_btn != null and not auto_exp_btn.disabled, "金币充足且有未购陈设时建造页一键置办按钮未启用")
	if auto_exp_btn != null:
		auto_exp_btn.pressed.emit()
	await _settle_frames(2)
	_expect(_sim.layout.decor.size() == TavernCatalog.DECOR_ORDER.size() and _sim.layout.sets.size() == _sim.progress.max_table_sets(),
		"一键置办未能将当前等级可购餐桌与 10 款陈设全部置办上场")
	if not exist_sets.is_empty():
		_expect(int(_sim.layout.sets[exist_sets[0]]["look"]) == 0, "一键置办擅自篡改了场上既有餐桌的玩家自选外观")
	_expect(_sim.rng.state == rng_pre_expand, "一键置办意外消耗了主经济随机流")

	# M46: 外场研发页底部「图鉴与宗师收集进度栏 + 冲刺宗师一键直达」与 20 款宗师满贯锁定校验
	var rng_pre_mastery_bar: int = _sim.rng.state
	_hud.show_tab("研发")
	await _settle_frames(2)
	_hud._scroll.scroll_vertical = 9999
	await _settle_frames(2)
	_assert_typography_and_layout("research_mastery_bar")
	var next_m_btn := _hud.find_child("NextMasteryJump", true, false) as Button
	var m_lbl := _hud.find_child("ResearchMasteryLabel", true, false) as Label
	_expect(next_m_btn != null and not next_m_btn.disabled and next_m_btn.text == "冲刺宗师" and m_lbl != null and m_lbl.text.contains("宗师印"),
		"外场研发页底部未展示可点击的冲刺宗师入口")
	var requested_mastery_ids: Array[String] = []
	var mastery_cb := func(did: String) -> void: requested_mastery_ids.append(did)
	_hud.research_requested.connect(mastery_cb)
	if next_m_btn != null:
		next_m_btn.pressed.emit()
	_hud.research_requested.disconnect(mastery_cb)
	_expect(requested_mastery_ids.size() == 1 and not requested_mastery_ids[0].is_empty(),
		"点击研发页冲刺宗师未携带下一款待冲刺目标配方请求开启工作台: %s" % [requested_mastery_ids])
	for did_m: String in TavernCatalog.DRINK_ORDER:
		if did_m != TavernCatalog.BASE_DRINK:
			if did_m not in _sim.progress.recipes:
				_sim.progress.recipes.append(did_m)
			_sim.progress.formulas[did_m] = {"quality": 100}
	_hud.refresh()
	await _settle_frames(2)
	_assert_typography_and_layout("research_mastery_grand_slam")
	_expect(next_m_btn != null and next_m_btn.disabled and next_m_btn.text == "宗师满贯" and m_lbl != null and m_lbl.text == "图鉴 20/20 · 宗师印 20/20",
		"20 款可调配酒全满 100 分后研发页底部未切换为宗师满贯锁定态: " + (m_lbl.text if m_lbl != null else "null"))
	_expect(_sim.rng.state == rng_pre_mastery_bar, "研发页宗师收集冲刺栏意外消耗了主经济随机流")

	_teardown_tavern()

	report["scenarios"]["extreme_scroll_and_narrow"] = {
		"menu_bottom_scroll_preserved": bottom_menu_scroll,
		"cats_20_bottom_scroll_preserved": bottom_cat_scroll,
		"build_bottom_scroll_preserved": bottom_build_scroll,
		"narrow_1280_station_hints_count": hints_32.size(),
	}
	report["checks_passed"] = _checks_passed
	report["failures"] = _failures
	report["screenshot_count"] = _screenshots.size()
	report["crop_count"] = _crops.size()
	report["sequence_frame_count"] = _frames.size()
	report["screenshots"] = _screenshots
	report["crops"] = _crops
	report["frames"] = _frames

	if not _out_dir.is_empty():
		var json_path := _out_dir.path_join("verification_report.json")
		var jf := FileAccess.open(json_path, FileAccess.WRITE)
		if jf != null:
			jf.store_string(JSON.stringify(report, "\t"))
			jf.close()

	if _out_dir.is_empty():
		var sys_tmp2 := OS.get_environment("TEMP").replace("\\", "/")
		if sys_tmp2.is_empty():
			sys_tmp2 = ProjectSettings.globalize_path("res://.work")
		var tmp_dir := sys_tmp2.path_join("maomao_hud_headless_saves_%d" % OS.get_process_id())
		if DirAccess.dir_exists_absolute(tmp_dir):
			for f: String in DirAccess.get_files_at(tmp_dir):
				DirAccess.remove_absolute(tmp_dir.path_join(f))
			DirAccess.remove_absolute(tmp_dir)

	if _failures.is_empty():
		print("通过：外场 HUD v7 专项验证共 %d 项断言全部成功（截图 %d 张，1:1局部原图 %d 张，连续帧 %d 帧）。" % [
			_checks_passed, _screenshots.size(), _crops.size(), _frames.size()
		])
	quit(0 if _failures.is_empty() else 1)


func _step_movie_frames(frames: int, sim_dt: float = 0.08) -> void:
	for _i: int in frames:
		if _sim != null and sim_dt > 0.0:
			_sim.advance(sim_dt)
		if _world != null:
			_world._process(1.0 / 15.0)
		if _hud != null:
			_hud._process(1.0 / 15.0)
		await process_frame
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			var frame_img: Image = root.get_texture().get_image()
			if frame_img != null and frame_img.get_width() == 1920 and frame_img.get_height() == 280:
				_movie_frames.append(frame_img.save_jpg_to_buffer(0.94))


static func _store_fcc(f: FileAccess, tag: String) -> void:
	f.store_buffer(tag.to_ascii_buffer().slice(0, 4))


static func _write_mjpeg_avi(path: String, frames_jpg: Array[PackedByteArray], width: int, height: int, fps: int) -> Error:
	if frames_jpg.is_empty():
		return ERR_INVALID_DATA
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	var frame_count: int = frames_jpg.size()
	var max_buf: int = 0
	var movi_payload: int = 0
	for jpg: PackedByteArray in frames_jpg:
		max_buf = maxi(max_buf, jpg.size())
		movi_payload += 8 + jpg.size() + (jpg.size() % 2)
	var movi_list_size: int = 4 + movi_payload
	var idx1_size: int = 16 * frame_count
	var riff_size: int = 4 + 200 + (8 + movi_list_size) + (8 + idx1_size)

	_store_fcc(f, "RIFF")
	f.store_32(riff_size)
	_store_fcc(f, "AVI ")

	_store_fcc(f, "LIST")
	f.store_32(192)
	_store_fcc(f, "hdrl")

	_store_fcc(f, "avih")
	f.store_32(56)
	f.store_32(int(round(1000000.0 / float(fps))))
	f.store_32(max_buf * fps)
	f.store_32(0)
	f.store_32(0x10)
	f.store_32(frame_count)
	f.store_32(0)
	f.store_32(1)
	f.store_32(max_buf)
	f.store_32(width)
	f.store_32(height)
	for _r: int in 4:
		f.store_32(0)

	_store_fcc(f, "LIST")
	f.store_32(116)
	_store_fcc(f, "strl")

	_store_fcc(f, "strh")
	f.store_32(56)
	_store_fcc(f, "vids")
	_store_fcc(f, "MJPG")
	f.store_32(0)
	f.store_16(0)
	f.store_16(0)
	f.store_32(0)
	f.store_32(1)
	f.store_32(fps)
	f.store_32(0)
	f.store_32(frame_count)
	f.store_32(max_buf)
	f.store_32(9500)
	f.store_32(0)
	f.store_16(0)
	f.store_16(0)
	f.store_16(width)
	f.store_16(height)

	_store_fcc(f, "strf")
	f.store_32(40)
	f.store_32(40)
	f.store_32(width)
	f.store_32(height)
	f.store_16(1)
	f.store_16(24)
	_store_fcc(f, "MJPG")
	f.store_32(width * height * 3)
	f.store_32(0)
	f.store_32(0)
	f.store_32(0)
	f.store_32(0)

	_store_fcc(f, "LIST")
	f.store_32(movi_list_size)
	_store_fcc(f, "movi")
	var offsets: Array[int] = []
	var cur_offset: int = 4
	for jpg: PackedByteArray in frames_jpg:
		offsets.append(cur_offset)
		_store_fcc(f, "00dc")
		f.store_32(jpg.size())
		f.store_buffer(jpg)
		if jpg.size() % 2 == 1:
			f.store_8(0)
		cur_offset += 8 + jpg.size() + (jpg.size() % 2)

	_store_fcc(f, "idx1")
	f.store_32(idx1_size)
	for i: int in frame_count:
		_store_fcc(f, "00dc")
		f.store_32(0x10)
		f.store_32(offsets[i])
		f.store_32(frames_jpg[i].size())
	f.close()
	return OK


## 固定 1920×280 1:1 原生图形连续演练纯游戏短视频 v3（含停业复开、缺料跨门槛、以及 20猫/10酒滚动到底点选与操作不跳回首行演示）。
func _run_movie_walkthrough() -> void:
	_out_dir = _parse_out_dir()
	await _mount_tavern(_make_lv5_closed_snapshot(), 1920.0, "movie_lv5_reopen.cfg")
	for k: int in 4:
		var passer := _sim.spawn_passerby(TavernCatalog.SPECIES_ORDER[k])
		passer.position.x = _sim.layout.decision_x() + 18.0 + float(k) * 52.0
	await _step_movie_frames(24, 0.14)

	_hud.show_tab("经营")
	await _step_movie_frames(22, 0.08)

	var diag_btn := _hud.find_child("DiagAction", true, false) as Button
	if diag_btn != null:
		diag_btn.pressed.emit()
	await _step_movie_frames(20, 0.06)

	var q0 := _hud.find_child("QuickAssign_bar_0", true, false) as Button
	if q0 != null:
		q0.pressed.emit()
	await _step_movie_frames(15, 0.08)
	var b1 := _hud.find_child("Cat2_bar_1", true, false) as Button
	if b1 != null:
		b1.pressed.emit()
	await _step_movie_frames(15, 0.08)

	_hud.set_panel_open(false)
	var vip := _sim.spawn_passerby("customer_rabbit")
	vip.position.x = _sim.layout.decision_x() + 10.0
	var before_coins: int = _sim.progress.coins
	var waited := 0
	while _sim.progress.coins <= before_coins and waited < 85:
		await _step_movie_frames(1, 0.24)
		waited += 1
	await _step_movie_frames(16, 0.10)

	_hud.show_tab("经营")
	await _step_movie_frames(18, 0.06)

	# 演示 20只猫 + 10款长名酒列表：平滑滚动到底部、选中末行看全固定详情、直接在底部点击上架/派岗且不跳回首行！
	await _mount_tavern(_make_extreme_20cats_10drinks_longname_snapshot(), 1920.0, "movie_extreme_scroll.cfg")
	_sim.progress.set_on_menu("pine_lager", false)
	_hud.show_tab("酒单")
	await _step_movie_frames(12, 0.05)
	for s_step: int in 6:
		_hud._scroll.scroll_vertical = (s_step + 1) * 55
		await _step_movie_frames(3, 0.04)
	_hud._focus_menu_drink = "coral_sail"
	_hud._dirty = true
	await _step_movie_frames(18, 0.05)
	var m_btn := _hud.find_child("Menu_coral_sail", true, false) as Button
	if m_btn != null:
		m_btn.pressed.emit()
	await _step_movie_frames(18, 0.05)

	_hud.show_tab("猫猫")
	await _step_movie_frames(12, 0.05)
	for c_step: int in 8:
		_hud._scroll.scroll_vertical = (c_step + 1) * 65
		await _step_movie_frames(3, 0.04)
	_hud._focus_cat_uid = 20
	_hud._dirty = true
	await _step_movie_frames(18, 0.05)
	var c20_btn := _hud.find_child("Cat20_bar_1", true, false) as Button
	if c20_btn != null:
		c20_btn.pressed.emit()
	await _step_movie_frames(22, 0.05)

	# 演示 v6 高峰期吧台双点单 + 满堂彩双小票 + 研发招牌 + 路人连续走过防遮挡与零跳层
	await _mount_tavern(_make_peak_3cats_snapshot(false), 1920.0, "movie_peak_bubbles.cfg")
	_sim.auto_spawn = false
	_hud.set_panel_open(false)
	var mv_clean_cat := _sim.people.get("cat_3") as TavernPerson
	if mv_clean_cat != null:
		mv_clean_cat.position = Vector2(_sim.layout.clean_x(), TavernLayout.GROUND)
		mv_clean_cat.walking = false
	for mv_sid: String in _sim.layout.seat_ids():
		_sim.layout.seat(mv_sid)["dirty"] = true
		_sim.layout.seat(mv_sid)["cup"] = "empty"
	var mv_shop: Rect2 = _sim.layout.shop_bounds()
	_world.show_reward(38, 14, mv_shop.get_center())
	_world.show_reward(76, 24, mv_shop.get_center())
	_world._sales.add_bonus(38, "smoked_plum", 1, mv_shop.get_center())
	var mv_o0 := _sim.spawn_passerby("customer_dog")
	mv_o0.state = "waiting"
	mv_o0.decided = true
	mv_o0.position = Vector2(_sim.layout.order_x(0), TavernLayout.GROUND)
	mv_o0.mix_seconds = 99.0
	mv_o0.say("小猫师傅，加班续命水。", 4.5)
	var mv_o1 := _sim.spawn_passerby("customer_fox")
	mv_o1.state = "waiting"
	mv_o1.decided = true
	mv_o1.position = Vector2(_sim.layout.order_x(1), TavernLayout.GROUND)
	mv_o1.mix_seconds = 99.0
	mv_o1.say("麻烦来杯午夜烟熏梅子老冰。", 4.5)
	var mv_p0 := _sim.spawn_passerby("customer_rabbit")
	mv_p0.position = Vector2(mv_shop.end.x + 80.0, TavernLayout.GROUND)
	mv_p0.decided = true
	mv_p0.say("空位还没收拾出来，先走了。", 4.5)
	var mv_p1 := _sim.spawn_passerby("customer_raccoon")
	mv_p1.position = Vector2(mv_shop.end.x + 170.0, TavernLayout.GROUND)
	mv_p1.decided = true
	mv_p1.say("夜街的青粉霓虹像水彩晕染。", 4.5)
	await _step_movie_frames(32, 0.10)

	_teardown_tavern()
	if not _out_dir.is_empty() and not _movie_frames.is_empty():
		var vid_dir := _out_dir.path_join("videos")
		_ensure_dir(vid_dir)
		var avi_path := vid_dir.path_join("lv5_reopen_five_tabs_and_scroll_1920x280_v6.avi")
		var w_err := _write_mjpeg_avi(avi_path, _movie_frames, 1920, 280, 15)
		if w_err != OK:
			push_error("写入 1920x280 AVI 失败: " + error_string(w_err))
			quit(1)
			return
		print("通过：1920×280 1:1 原生图形短视频 v6 已写入 %s（共 %d 帧 @ 15 FPS）。" % [avi_path, _movie_frames.size()])
	quit(0)

extends SceneTree

## 默认无窗口回归。使用普通渲染器并追加 -- --capture 或 -- --capture-dir=<绝对目录>
## 可使用独立临时存档输出从空台起步、误操作补救、同分换饰账本对齐到满单腾位上架的纯游戏实机画面。
var failures: Array[String] = []
var win: Window
var bench: DrinkWorkshop
var saves: int = 0
var _capture_dir: String = ""
var _record_continuous: bool = false
var _alt_backdrop_path: String = ""
var _seq_index: int = 0
var _cont_index: int = 0
var _temp_save_service: SaveService
var _temp_ledger: TavernProgress


func _initialize() -> void:
	_parse_args()
	_run.call_deferred()


func _parse_args() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="):
			_capture_dir = arg.trim_prefix("--capture-dir=").strip_edges()
		elif arg == "--capture" and _capture_dir.is_empty():
			_capture_dir = ProjectSettings.globalize_path("res://.work")
		elif arg == "--record-continuous":
			_record_continuous = true
		elif arg.begins_with("--alt-backdrop="):
			_alt_backdrop_path = arg.trim_prefix("--alt-backdrop=").strip_edges()
		elif arg.begins_with("--head-backdrop="):
			_alt_backdrop_path = arg.trim_prefix("--head-backdrop=").strip_edges()


func _expect(condition: bool, issue: String) -> void:
	if not condition:
		failures.append(issue)
		push_error(issue)


func _save() -> Error:
	saves += 1
	if _temp_save_service != null and _temp_ledger != null:
		var payload := {
			"coins": _temp_ledger.coins,
			"business_xp": _temp_ledger.business_xp,
			"served_customers_total": _temp_ledger.served_total,
			"tavern": {"progress": _temp_ledger.to_data()},
		}
		return _temp_save_service.save_game(payload)
	return OK


func _domain() -> void:
	var progress := TavernProgress.new()
	var trial := DrinkTrial.new()
	trial.choose("pine_lager")
	trial.strength = trial.goal()
	_expect(not progress.publish(trial, "", true), "缺原料却能定稿")
	progress.add_material("pine_bark", 4)
	trial.strength = 99
	_expect(not progress.publish(trial, "", true) and progress.materials.pine_bark == 4, "低分试饮消耗材料")
	trial.strength = trial.goal() + 24
	_expect(progress.publish(trial, "第一版", false) and progress.menu.size() == 1, "仅存配方失败")
	var low := progress.sale_price("pine_lager", 0, "")
	_expect(not progress.publish(trial, "重复", true), "同成绩重复结算")
	trial.strength = trial.goal()
	_expect(progress.publish(trial, "改良版", true) and progress.sale_price("pine_lager", 0, "") > low, "改良未影响售价")
	_expect(progress.materials.pine_bark == 2 and progress.served_total == 0 and progress.coins == 0, "定稿重复扣料或产生订单")
	var base_time := progress.mix_seconds("pine_lager")
	var base_appeal := progress.menu_appeal(0, "")
	var base_price := progress.list_price("pine_lager")

	# 核对四步顺时序剂量线索与百分点/相对变化区分
	var golden_steps := DrinkTrial.describe_target_steps("golden_tide")
	_expect(golden_steps.size() == 4, "目标便签应为四步顺时序线索")
	_expect(str(golden_steps[2]["step"]).contains("老冰") and not str(golden_steps[2]["hint"]).contains("停手"), "冰量栏不应混入混合停手文案")
	_expect(str(golden_steps[3]["step"]).contains("混合") and str(golden_steps[3]["hint"]).contains("松手") and str(golden_steps[3]["hint"]).contains("点停"), "第四步应同时说明拖拽松手与点击停手")

	# 全矩阵核验过早 / 金星 / 过头 × 搅拌 / 摇和 × 点击控时 / 拖拽按住 的品鉴诊断（零格式化异常、零串词）
	for d_id: String in ["pine_lager", "golden_tide"]:
		for by_click: bool in [false, true]:
			var probe_t := DrinkTrial.new()
			probe_t.choose(d_id)
			probe_t.doses.assign(probe_t.target().slice(1, 5))
			probe_t.last_mix_by_click = by_click
			# 1) 过早停手（欠混）
			probe_t.strength = maxi(8, probe_t.goal() - 22)
			var d_early := probe_t.diagnostics()
			_expect(d_early.size() == 1 and str(d_early[0]["text"]).contains("未到金星区") and not str(d_early[0]["text"]).is_empty(), "欠混诊断缺失: " + d_id)
			_expect(not probe_t.feedback().is_empty(), "欠混反馈为空: " + d_id)
			# 2) 金星最佳区间
			probe_t.strength = probe_t.goal()
			_expect(probe_t.diagnostics().is_empty() and probe_t.quality() == 100, "金星最佳区间不应产生错误诊断: " + d_id)
			# 3) 过久停手（过头化水，例如 strength=100 得 55 分）
			probe_t.strength = 100
			var d_late := probe_t.diagnostics()
			_expect(d_late.size() == 1 and str(d_late[0]["text"]).contains("超过金星区"), "过混化水诊断缺失或格式化失败: " + d_id)
			if by_click:
				_expect(str(d_late[0]["text"]).contains("再点停手") and not str(d_late[0]["text"]).contains("松手"), "点击控时过混诊断不应提示松手: " + str(d_late[0]["text"]))
			else:
				_expect(str(d_late[0]["text"]).contains("松手"), "拖拽混合过混诊断应提示松手: " + str(d_late[0]["text"]))
	_expect(DrinkTrial.describe_garnish_detail(1).contains("个百分点") and DrinkTrial.describe_garnish_detail(2).contains("个百分点"), "杯饰吸引变化未标注为百分点")
	_expect(DrinkTrial.primary_customer_tier("golden_tide") == 2 and DrinkTrial.primary_customer_tier("brass_steam") == 2, "主力客群档位判定未对齐偏爱物种或吸引峰值")
	var fox_preview := DrinkTrial.preview_with_ledger("golden_tide", 100, 2, -1)
	var fox_probe := TavernProgress.new()
	fox_probe.recipes.append("golden_tide")
	fox_probe.formulas["golden_tide"] = {"doses": [3, 3, 2, 2], "strength": 66, "quality": 100, "garnish": 2, "title": ""}
	_expect(int(fox_preview["target_sale_price"]) == fox_probe.sale_price("golden_tide", 2, "customer_fox"), "偏爱狐狸实付价与真实账本不一致")
	_expect(is_equal_approx(float(fox_preview["primary_attraction"]), fox_probe.attraction("golden_tide", 2)), "总监级吸引率与真实账本不一致")
	trial.garnish = 1
	var mint_preview := DrinkTrial.preview_with_ledger("pine_lager", trial.quality(), 1, 0)
	_expect(progress.publish(trial, "改良版", true) and progress.materials.pine_bark == 2, "同分换杯饰不应消耗材料")
	_expect(progress.mix_seconds("pine_lager") > base_time and progress.menu_appeal(0, "") > base_appeal, "薄荷未增强吸引力或增加耗时")
	_expect(progress.list_price("pine_lager") == int(mint_preview["price"]), "薄荷预计标价与真实账本不一致")
	_expect(is_equal_approx(progress.mix_seconds("pine_lager"), float(mint_preview["mix_seconds"])), "薄荷预计耗时与真实账本不一致")
	_expect(is_equal_approx(progress.attraction("pine_lager", 0), float(mint_preview["attraction"])), "薄荷预计吸引力与真实账本不一致")

	trial.garnish = 2
	var cherry_preview := DrinkTrial.preview_with_ledger("pine_lager", trial.quality(), 2, 0)
	_expect(progress.publish(trial, "改良版", true) and progress.mix_seconds("pine_lager") < base_time, "樱桃未加快制作")
	_expect(progress.list_price("pine_lager") == int(cherry_preview["price"]), "樱桃预计标价与真实账本不一致")
	if TavernCatalog.GARNISH_PRICE_FACTOR[2] > 1.0001:
		_expect(progress.list_price("pine_lager") > base_price, "樱桃快出溢价未在账本生效")
	_expect(is_equal_approx(progress.mix_seconds("pine_lager"), float(cherry_preview["mix_seconds"])), "樱桃预计耗时与真实账本不一致")
	_expect(is_equal_approx(progress.attraction("pine_lager", 0), float(cherry_preview["attraction"])), "樱桃预计吸引力与真实账本不一致")

	trial.choose("brass_steam")
	trial.doses.assign(trial.target().slice(1, 5))
	trial.strength = trial.goal()
	for key: String in TavernCatalog.MATERIAL_ORDER:
		progress.add_material(key, 100)
	_expect(not progress.publish(trial, "", true), "等级未到却能定稿")
	progress.business_xp = TavernCatalog.LEVEL_XP[TavernCatalog.MAX_LEVEL - 1] + 40
	for id: String in DrinkTrial.TARGETS:
		trial.choose(id)
		trial.doses.assign(trial.target().slice(1, 5))
		trial.strength = trial.goal()
		_expect(trial.quality() == 100 and trial.drink_id() == id, id + " 完美配比不可达")
		if id != "pine_lager":
			_expect(progress.publish(trial, "", true), "定稿失败 " + id)
	_expect(progress.recipes.size() == TavernCatalog.DRINK_ORDER.size() and progress.menu.size() == TavernCatalog.MENU_LIMIT, "菜单已满时未收录余下配方")
	_expect(not progress.set_on_menu("brass_steam", true), "超出菜单容量")
	var data := progress.to_data()
	var restored := TavernProgress.new()
	restored.restore({"business_xp": progress.business_xp}, data)
	_expect(progress.formulas == restored.formulas and progress.menu == restored.menu, "读档后配方数据不同")
	data.formulas.pine_lager.doses = [100, null]
	data.formulas.island_post.strength = -1
	restored.restore({}, data)
	_expect(restored.rating("pine_lager") == 0 and restored.rating("island_post") == 0, "坏配方未过滤")


func _move(point: Vector2, mask: int = 0, relative: Vector2 = Vector2.ZERO) -> void:
	win.notification(Viewport.NOTIFICATION_VP_MOUSE_ENTER)
	for item: Node in bench.find_children("*", "Button", true, false):
		var button := item as Button
		if button.is_visible_in_tree():
			var inside := button.get_global_rect().has_point(point)
			if inside != button.is_hovered():
				button.notification(Control.NOTIFICATION_MOUSE_ENTER if inside else Control.NOTIFICATION_MOUSE_EXIT)
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	motion.relative = relative
	motion.button_mask = mask
	win.push_input(motion, true)


func _button(point: Vector2, down: bool, btn_idx: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var mask := MOUSE_BUTTON_MASK_LEFT if btn_idx == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT
	_move(point, 0 if down else mask)
	var click := InputEventMouseButton.new()
	click.position = point
	click.global_position = point
	click.button_index = btn_idx
	click.button_mask = mask if down else 0
	click.pressed = down
	win.push_input(click, true)


func _click(point: Vector2) -> void:
	_button(point, true)
	_button(point, false)


func _drag(from: Vector2, to: Vector2, steps: int = 6) -> void:
	_button(from, true)
	var prev := from
	for s: int in range(1, steps + 1):
		var cur := from.lerp(to, float(s) / float(steps))
		_move(cur, MOUSE_BUTTON_MASK_LEFT, cur - prev)
		prev = cur
	_button(to, false)


## 零中间移动事件的原始窗口鼠标按键注入（local_coords=false 走真实 Window 缩放变换，不附带合成 MouseMotion）。
func _raw_window_button(window_pt: Vector2, down: bool, local_coords: bool = false, btn_idx: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	win.notification(Viewport.NOTIFICATION_VP_MOUSE_ENTER)
	var mask := MOUSE_BUTTON_MASK_LEFT if btn_idx == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT
	var click := InputEventMouseButton.new()
	click.position = window_pt
	click.global_position = window_pt
	click.button_index = btn_idx
	click.button_mask = mask if down else 0
	click.pressed = down
	win.push_input(click, local_coords)


## 模拟桌面自动化工具压缩全部中间移动事件（起点按下 -> 0 个 MouseMotion -> 终点直接松开）。
func _raw_sparse_drag(from_pt: Vector2, to_pt: Vector2, local_coords: bool = false) -> void:
	_raw_window_button(from_pt, true, local_coords)
	await process_frame
	_raw_window_button(to_pt, false, local_coords)
	await process_frame


func _load_real_backdrop_file(path: String) -> Texture2D:
	if path.is_empty() or not FileAccess.file_exists(path):
		return null
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)


## 针对真实背景纹理（当前工程默认 WorkbenchArt.BACKDROP 或显式传入的真实对比图）执行热区、无空白、比例与零遮挡核验，并按实际尺寸命名截图。
func _verify_real_backdrop_scene(role_tag: String, tex_w: int, tex_h: int, idx_bench: String, idx_taste: String) -> void:
	var is_660 := tex_w < 960
	var expected_cat_x := 905.0 if is_660 else 800.0
	var spec_label := "660_1to1_square_pixel" if (tex_w == 660 and tex_h == 660) else (
		"1254" if (tex_w == 1254 and tex_h == 1254) else ("%dx%d" % [tex_w, tex_h])
	)
	_expect(
		bench.stage.is_using_square_660_backdrop() == is_660 and is_equal_approx(bench.stage.item_center(&"calico_cat").x, expected_cat_x),
		"%s 背景(%dx%d)三花猫热区坐标不符: actual_x=%.1f" % [role_tag, tex_w, tex_h, bench.stage.item_center(&"calico_cat").x]
	)
	bench.select_project("pine_lager")
	bench.stage.queue_redraw()
	await process_frame
	await process_frame
	_click(bench.stage.item_center(&"calico_cat"))
	await process_frame
	var bench_suffix := "workbench" if is_660 else "target_workbench"
	await _snap_frame("%s_%s_%s_%s" % [idx_bench, role_tag, spec_label, bench_suffix])
	if _capture_enabled():
		var shot := win.get_texture().get_image()
		var tr_px := shot.get_pixel(1020, 120)
		var cat_px := shot.get_pixel(roundi(expected_cat_x), 300)
		_expect(tr_px.a > 0.98 and (tr_px.r + tr_px.g + tr_px.b) > 0.08, "%s 背景(%dx%d)右上角出现空白未铺满: %s" % [role_tag, tex_w, tex_h, str(tr_px)])
		_expect(cat_px.a > 0.98 and (cat_px.r + cat_px.g + cat_px.b) > 0.20, "%s 背景(%dx%d)右侧三花猫像素异常: %s" % [role_tag, tex_w, tex_h, str(cat_px)])
		if tex_w == 660 and tex_h == 660:
			# 核验 660 原图窗外圆月（x=796..864, y=48..116）保持 1:1 方正圆弧比例，未被横向拉伸变形
			var min_mx := 9999
			var max_mx := -1
			var min_my := 9999
			var max_my := -1
			for my: int in range(48, 116):
				for mx: int in range(796, 864):
					var mp := shot.get_pixel(mx, my)
					if (mp.r + mp.g + mp.b) > 2.15:
						min_mx = mini(min_mx, mx)
						max_mx = maxi(max_mx, mx)
						min_my = mini(min_my, my)
						max_my = maxi(max_my, my)
			var moon_w := max_mx - min_mx + 1
			var moon_h := max_my - min_my + 1
			_expect(moon_w >= 26 and moon_h >= 26 and absi(moon_w - moon_h) <= 6, "%s 660×660 背景月牙比例被拉伸变形: %dx%d" % [role_tag, moon_w, moon_h])
	bench.stage.load_formula_to_workbench([3, 1, 1, 2], 0, 0, 1, false, "")
	bench.trial.strength = bench.trial.goal()
	bench.stage.cup_poured = true
	bench.open_tasting()
	await create_timer(0.26).timeout
	await _snap_frame("%s_%s_%s_tasting_no_cat_occlusion" % [idx_taste, role_tag, spec_label])
	bench.close_overlay()
	await process_frame


func _press_key(keycode: Key, ctrl: bool = false) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.ctrl_pressed = ctrl
	ev.pressed = true
	win.push_input(ev, true)


func _capture_enabled() -> bool:
	return DisplayServer.get_name() != "headless" and not _capture_dir.is_empty()


func _ensure_capture_dirs() -> void:
	if not _capture_enabled():
		return
	if _capture_dir == ProjectSettings.globalize_path("res://.work"):
		DirAccess.make_dir_recursive_absolute(_capture_dir)
		return
	DirAccess.make_dir_recursive_absolute(_capture_dir.path_join("keyframes"))
	DirAccess.make_dir_recursive_absolute(_capture_dir.path_join("frames"))
	DirAccess.make_dir_recursive_absolute(_capture_dir.path_join("temp_save"))
	if _record_continuous:
		DirAccess.make_dir_recursive_absolute(_capture_dir.path_join("continuous_frames"))


const CLASSIC_ALIASES: Dictionary = {
	"01_empty_novice_free_start": "start",
	"02_hover_name_only": "hover",
	"03_long_press_inspect_plaque": "inspect",
	"11_shake_sealed_frost_best_timing": "shake",
	"13_tasting_100_same_score_garnish_swap": "taste",
	"16_leather_compendium_book": "catalog",
	"17_walnut_chalkboard_menu": "menu",
}


func _snap_frame(tag: String = "") -> void:
	if not _capture_enabled() or not is_instance_valid(win):
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var img := win.get_texture().get_image()
	_seq_index += 1
	var is_default_work := (_capture_dir == ProjectSettings.globalize_path("res://.work"))
	if not is_default_work:
		var seq_path := _capture_dir.path_join("frames/frame_%03d.png" % _seq_index)
		_expect(img.save_png(seq_path) == OK, "保存连续帧失败: " + seq_path)
	if not tag.is_empty():
		var key_path := _capture_dir.path_join("keyframes/%s.png" % tag)
		if is_default_work:
			key_path = _capture_dir.path_join("research_%s.png" % tag)
			if CLASSIC_ALIASES.has(tag):
				var alias_path := _capture_dir.path_join("research_%s.png" % str(CLASSIC_ALIASES[tag]))
				_expect(img.save_png(alias_path) == OK, "保存兼容状态截图失败: " + alias_path)
		_expect(img.save_png(key_path) == OK, "保存关键帧失败: " + key_path)


func _shake_until_goal(keyframe_tag: String = "") -> void:
	var center: Vector2 = bench.stage.item_center(&"shaker")
	_button(center, true)
	var start: Vector2 = center + Vector2(24.0, -12.0)
	_move(start, MOUSE_BUTTON_MASK_LEFT, Vector2(24.0, -12.0))
	_expect(bench.stage.mixing, "封盖拖动未进入摇杯混合状态")
	var prev: Vector2 = start
	var dir := 1.0
	var guard := 0
	while bench.stage.mixing and bench.stage.meter < float(bench.trial.goal() - 2) and guard < 160:
		guard += 1
		dir = -dir if guard % 3 == 0 else dir
		var nxt: Vector2 = center + Vector2(46.0 * dir, -26.0 * dir)
		_move(nxt, MOUSE_BUTTON_MASK_LEFT, nxt - prev)
		prev = nxt
		await process_frame
		if _capture_enabled() and guard % 14 == 0:
			await _snap_frame()
	if not keyframe_tag.is_empty():
		await _snap_frame(keyframe_tag)
	_button(prev, false)
	_expect(not bench.stage.mixing and bench.trial.strength >= 0, "松开摇杯未完成融合")


func _stir_until_goal(keyframe_tag: String = "") -> void:
	var spoon: Vector2 = bench.stage.item_center(&"bar_spoon")
	var shaker: Vector2 = bench.stage.item_center(&"shaker")
	_button(spoon, true)
	_move(shaker, MOUSE_BUTTON_MASK_LEFT, shaker - spoon)
	var prev: Vector2 = shaker
	var guard := 0
	while bench.stage.meter < float(bench.trial.goal() - 2) and guard < 160:
		guard += 1
		var phase := float(guard) * 0.65
		var nxt: Vector2 = shaker + Vector2(sin(phase) * 28.0, cos(phase) * 10.0)
		_move(nxt, MOUSE_BUTTON_MASK_LEFT, nxt - prev)
		prev = nxt
		await process_frame
		if _capture_enabled() and guard % 14 == 0:
			await _snap_frame()
	if not keyframe_tag.is_empty():
		await _snap_frame(keyframe_tag)
	_button(prev, false)
	_expect(bench.trial.method == 0 and bench.trial.strength >= 0, "长柄吧勺搅拌未生效")


func _open_offscreen_workshop(ledger: TavernProgress, target: String = "") -> void:
	win = DrinkWorkshop.open(root, ledger, _save, target)
	if DisplayServer.get_name() != "headless":
		win.unfocusable = true
		win.position = Vector2i(-8000, -8000)
	bench = win.get_node("Workbench") as DrinkWorkshop
	await process_frame
	await process_frame


func _run() -> void:
	Engine.max_fps = 60
	_ensure_capture_dirs()
	_domain()
	for issue: String in CatBarAssetValidator.new().validate():
		_expect(false, issue)
	root.position = Vector2i(-8000, -8000)

	var ledger := TavernProgress.new()
	_temp_ledger = ledger
	if _capture_enabled() and _capture_dir != ProjectSettings.globalize_path("res://.work"):
		_temp_save_service = SaveService.new()
		_temp_save_service.save_path = _capture_dir.path_join("temp_save/workshop_acceptance_save.cfg")
		_expect(_save() == OK, "独立临时存档初始化失败")
		saves = 0

	await _open_offscreen_workshop(ledger)
	_expect(win == DrinkWorkshop.open(root, ledger, _save), "同一入口出现多个研发台")
	_expect(bench.trial.is_empty_cup() and bench.active_overlay_name() == &"none", "工作台未以静息空壶启动")
	_expect(bench.stage.is_novice_guide_active() and bench.stage.current_pipeline_step() == 0, "首次开张未启用新手工序引导")
	await _snap_frame("01_empty_novice_free_start")

	# 1. 悬停只显示名称，快速点击 <0.16s 不误弹详情
	var whiskey: Vector2 = bench.stage.item_center(&"spirit_2")
	_move(whiskey)
	await create_timer(0.14).timeout
	_expect(bench.stage.hovered_item_name() == "落日威士忌" and bench.active_overlay_name() == &"none", "悬停未仅显示名称")
	await _snap_frame("02_hover_name_only")
	_click(whiskey)
	await process_frame
	_expect(bench.active_overlay_name() == &"none", "快速单击酒瓶误触发了长按详情卡")

	# 2. 长按弹出黄铜器物铭牌，点击外部关闭
	_button(whiskey, true)
	await create_timer(0.50).timeout
	_button(whiskey, false)
	_expect(bench.active_overlay_name() == &"inspect" and bench.inspected_item_id() == &"spirit_2", "长按未弹出器物铭牌")
	await create_timer(0.22).timeout
	await _snap_frame("03_long_press_inspect_plaque")
	_click(Vector2(24.0, 24.0))
	await process_frame
	_expect(bench.active_overlay_name() == &"none", "点击外部未关闭器物铭牌")

	# 3. 自由试调铁夹便签 5×2 店创探索格 -> 点选钉选「金色潮汐」目标
	_click(bench.stage.item_center(&"recipe_ticket"))
	await create_timer(0.22).timeout
	_expect(bench.active_overlay_name() == &"ticket", "铁夹便签未打开")
	await _snap_frame("04_free_trial_clipboard_matrix")
	var pin_golden := bench.find_child("PinHouse_golden_tide", true, false) as Button
	_expect(pin_golden != null, "自由便签缺少 5×2 店创探索格")
	_click(pin_golden.get_global_rect().get_center())
	await process_frame
	_expect(bench.trial.has_explicit_target() and bench.trial.drink_id() == "golden_tide", "便签未钉选店创目标")
	await _snap_frame("05_target_pinned_workbench")

	_click(bench.stage.item_center(&"recipe_ticket"))
	await create_timer(0.22).timeout
	await _snap_frame("06_target_clipboard_blueprint")
	bench.close_overlay()
	await process_frame

	# 4. 误操作防呆验证：空壶敲铃、空壶扣盖拒绝、错往高脚杯倒酒、选错基酒与退料小勺单步撤回
	var shaker: Vector2 = bench.stage.item_center(&"shaker")
	var coupe: Vector2 = bench.stage.item_center(&"coupe_glass")
	var lid: Vector2 = bench.stage.item_center(&"shaker_lid")
	var gin: Vector2 = bench.stage.item_center(&"spirit_0")

	_click(bench.stage.item_center(&"service_bell"))
	await process_frame
	_expect(not bench.stage.cup_poured and bench.active_overlay_name() == &"none", "空壶敲铃不应出杯或弹出品鉴")
	_drag(lid, shaker)
	_expect(not bench.stage.is_sealed(), "空壶不应允许扣死摇杯盖")
	_drag(whiskey, coupe)
	_expect(bench.trial.doses[0] == 0, "往高脚杯直接拖基酒不应绕过调酒壶入账")

	# 故意选错基酒（目标金色潮汐需落日威士忌，故意倒入月光金酒）：验证工序轨阻断在步骤0警示态，绝不打勾推进到步骤1
	_drag(gin, shaker)
	_expect(bench.trial.drink_id() == "golden_tide" and bench.trial.doses[0] == 1 and bench.trial.spirit == 0, "选错基酒时篡改了已钉选目标")
	_expect(bench.stage.has_wrong_spirit_error() and bench.stage.current_pipeline_step() == 0 and bench.stage.current_pipeline_error_step() == 0, "选错基酒未阻断工序轨打勾推进")
	await create_timer(0.12).timeout
	await _snap_frame("07_misop_wrong_spirit_and_undo")
	# 点退料小勺单步撤回错误基酒，验证错误状态解除
	_click(bench.stage.item_center(&"undo_scoop"))
	_expect(bench.trial.doses[0] == 0 and bench.trial.spirit == 2 and not bench.stage.has_wrong_spirit_error() and bench.stage.current_pipeline_error_step() == -1, "退料小勺未能单步撤回选错的基酒并解除警示")

	# 5. 剂量感知与单次拖放确定性：一次拖放恒计1份、长按悬停绝不偷跑连倒、松手零名签遮挡、移开取消记0份、量酒器精量
	var jigger: Vector2 = bench.stage.item_center(&"jigger")
	var lemon: Vector2 = bench.stage.item_center(&"lemon_juice")
	var syrup: Vector2 = bench.stage.item_center(&"simple_syrup")
	var ice: Vector2 = bench.stage.item_center(&"ice_bucket")

	_drag(whiskey, shaker)
	_expect(bench.trial.doses[0] == 1 and bench.stage.hovered_item_name() == "", "松手投料后不应原地弹出『雪克调酒壶』名签遮挡剂量")
	_expect(bench.stage.current_pipeline_step() == 0 and bench.stage.next_recommended_prop_id() == &"spirit_2", "基酒仅1/3份时不应提前给1.投料打勾或催促混合")
	_drag(whiskey, jigger)
	_expect(bench.stage.is_jigger_filled(), "量酒器未承接基酒")

	# 按住酒瓶在壶口悬停长达 1.30s（远超旧 0.55s+0.62s 连倒阈值）：验证按住期间绝不偷跑入账，松手后精确只加 1 份
	_button(whiskey, true)
	_move(shaker + Vector2(0.0, -40.0), MOUSE_BUTTON_MASK_LEFT, shaker - whiskey)
	await create_timer(1.30).timeout
	_expect(bench.trial.doses[0] == 1, "悬停壶口瞄准期间不应自动连倒偷跑剂量: " + str(bench.trial.doses))
	await _snap_frame("08_hold_pour_collar_and_jigger")
	_button(shaker + Vector2(0.0, -40.0), false)
	_expect(bench.trial.doses[0] == 2 and bench.stage.hovered_item_name() == "", "长按瞄准松手后应精确只记1份且不弹悬停名签")

	# 拖入壶口倾斜预览后再移出有效区松手：验证精确记 0 份
	_button(whiskey, true)
	_move(shaker + Vector2(0.0, -36.0), MOUSE_BUTTON_MASK_LEFT, shaker - whiskey)
	await process_frame
	_move(Vector2(280.0, 220.0), MOUSE_BUTTON_MASK_LEFT, Vector2(280.0, 220.0) - (shaker + Vector2(0.0, -36.0)))
	_button(Vector2(280.0, 220.0), false)
	_expect(bench.trial.doses[0] == 2, "移出倾倒区松手不应误记剂量")

	_drag(jigger, shaker)
	_expect(bench.trial.spirit == 2 and bench.trial.doses[0] == 3, "基酒倾倒与量酒器转倒剂量不符: " + str(bench.trial.doses))

	# 故意先做一杯少柠少糖的自定义配比杯 [3, 1, 1, 2]（目标为 [3, 3, 2, 2]），验证配料未齐也不锁死主动混合，并测多倒 Ctrl+Z 撤回
	_drag(lemon, shaker)
	_drag(syrup, shaker)
	_drag(syrup, shaker)
	_expect(bench.trial.doses[2] == 2, "第二份糖浆未计入")
	_press_key(KEY_Z, true)
	await process_frame
	_expect(bench.trial.doses[2] == 1, "Ctrl+Z 未撤回多倒的一份糖浆")
	_drag(ice, shaker)
	_drag(ice, shaker)
	_expect(not bench.stage.are_target_ingredients_met() and bench.stage.current_pipeline_step() == 0, "柠檬与糖浆未达目标量时1.投料应保持未打勾")

	# 未混合时敲铃：给出提示且不弹出弹窗
	_click(bench.stage.item_center(&"service_bell"))
	await create_timer(0.10).timeout
	_expect(not bench.stage.cup_poured and bench.active_overlay_name() == &"none", "未混合敲铃误触发品鉴")
	await _snap_frame("09_misop_unmixed_bell_cue")

	# 6. 扣盖摇和中途窗口失焦回滚测试 -> 再正式摇至金星最佳时机 -> 低分品鉴「留底继续微调」升至 100 分
	_drag(lid, shaker)
	_expect(bench.stage.is_sealed() and bench.trial.method == 1, "摇杯盖封盖未生效")
	_button(shaker, true)
	_move(shaker + Vector2(32.0, -16.0), MOUSE_BUTTON_MASK_LEFT, Vector2(32.0, -16.0))
	_move(shaker + Vector2(-32.0, 16.0), MOUSE_BUTTON_MASK_LEFT, Vector2(-64.0, 32.0))
	_expect(bench.stage.mixing and bench.stage.meter > 0.5, "摇杯未开始推进进度")
	bench._on_window_focus_exited()
	_expect(not bench.stage.mixing and bench.trial.strength < 0 and is_equal_approx(bench.stage.meter, 0.0), "窗口失焦未回滚半次摇杯状态")

	# 正式摇至最佳时机出杯：此时配比为 [3, 1, 1, 2] -> 低于满分的 72 分？(45ml, 5ml, 5ml -> 差2柠1糖: 100 - 16 - 8 - 4 = 72 分；为了测 <60 分低分建议，再少 1 块冰或先测 <60 分！)
	# 先撤回重做或直接让本杯少加辅料测 <60 分：开盖再加 1 份基酒成 [4, 0, 0, 0] 测低分！
	# 此处 [3, 1, 1, 2] 摇偏浅/过久即可得 <60 分（例如停在早段 meter=15 -> 72 - 45 = 27 分 < 60 分！）
	_button(shaker, true)
	var prev_pt := shaker + Vector2(24.0, -10.0)
	_move(prev_pt, MOUSE_BUTTON_MASK_LEFT, Vector2(24.0, -10.0))
	var early_guard := 0
	while bench.stage.mixing and bench.stage.meter < 14.0 and early_guard < 40:
		early_guard += 1
		var npt := shaker + Vector2(34.0 * (-1.0 if early_guard % 2 == 0 else 1.0), -14.0)
		_move(npt, MOUSE_BUTTON_MASK_LEFT, npt - prev_pt)
		prev_pt = npt
		await process_frame
	_button(prev_pt, false)
	_expect(bench.trial.quality() < DrinkTrial.MIN_QUALITY, "欠混少料试验应低于定稿线")
	_click(coupe)
	await create_timer(1.16).timeout
	_expect(bench.active_overlay_name() == &"tasting", "出杯后未自动展开品鉴笺")
	_expect(not bench._taste_price_val.text.contains("实付") and not bench._taste_price_val.text.contains("付款") and bench._taste_price_val.text.contains("暂不可售"), "未满60分失败杯不应写出顾客实付价: " + bench._taste_price_val.text)
	await _snap_frame("12_tasting_low_score_executable")
	var publish_btn := bench.find_child("Publish", true, false) as Button
	_expect(publish_btn.disabled, "低分品鉴不应允许定稿")

	# 点击「留底继续微调」，补齐 +10 ml 柠檬与 +5 ml 糖浆成 [3, 3, 2, 2]，扣盖摇至最佳时机拿 100 分！
	var tweak_btn := bench.find_child("KeepAndTweak", true, false) as Button
	_click(tweak_btn.get_global_rect().get_center())
	await process_frame
	_expect(bench.active_overlay_name() == &"none" and bench.trial.doses == [3, 1, 1, 2] and not bench.stage.is_sealed(), "留底微调未保留壶内原有配料")
	_drag(lemon, shaker)
	_drag(lemon, shaker)
	_drag(syrup, shaker)
	_expect(bench.trial.doses == [3, 3, 2, 2], "留底微调补加辅料后剂量不符")
	_drag(lid, shaker)
	await _shake_until_goal("11_shake_sealed_frost_best_timing")
	_expect(bench.trial.quality() == 100, "补料重摇后未达满分: %d" % bench.trial.quality())
	for b: Variant in bench.stage._badges:
		_expect(not str(b.text).contains("%"), "摇和停手浮标仍输出易与评分混淆的百分比: " + str(b.text))
	_expect(ledger.recipes.size() == 1 and saves == 0, "未定稿前不应修改进度或存档")

	# 7. 出杯 -> 拖放薄荷杯饰 -> 按出品铜铃品鉴 -> 命名「暮金海岸」定稿上架 -> 同分换樱桃签核对真实账本一致性
	_click(coupe)
	await create_timer(0.95).timeout
	bench.close_overlay()
	await process_frame
	_drag(bench.stage.item_center(&"garnish_1"), coupe)
	_expect(bench.trial.garnish == 1, "拖拽杯饰到品鉴杯未生效")
	_click(bench.stage.item_center(&"service_bell"))
	await create_timer(0.24).timeout
	_expect(bench.active_overlay_name() == &"tasting", "出品铜铃未唤起品鉴笺")
	_expect(bench.stage.active_badge_count() == 0, "展开品鉴笺时未清理台面旧杯饰浮标")

	var mint_ui_preview := bench.preview_business_metrics()
	_expect(int(mint_ui_preview["primary_tier"]) == 2 and bench._taste_appeal_val.text.begins_with("总监基础吸引"), "偏爱围巾狐狸的酒款未优先展示总监基础吸引: " + bench._taste_appeal_val.text)
	_expect(bench._taste_appeal_val.text.contains("围巾狐狸含偏好") and bench._taste_appeal_val.text.contains("员工") and bench._taste_appeal_val.text.contains("组长"), "品鉴笺未写清含偏好吸引及员工/组长全称: " + bench._taste_appeal_val.text)
	_expect(bench._taste_price_val.text.contains("围巾狐狸付款"), "达标品鉴未展示偏爱客围巾狐狸付款价: " + bench._taste_price_val.text)
	var name_edit := bench.find_child("DrinkName", true, false) as LineEdit
	name_edit.text = "暮金海岸"
	publish_btn = bench.find_child("Publish", true, false) as Button
	_click(publish_btn.get_global_rect().get_center())
	_expect(ledger.menu.has("golden_tide") and saves == 1 and ledger.drink_name("golden_tide") == "暮金海岸", "定稿上架未生效")
	_expect(ledger.garnish("golden_tide") == 1, "薄荷杯饰未保存")
	_expect(ledger.list_price("golden_tide") == int(mint_ui_preview["price"]), "品鉴笺薄荷预计标价与定稿后账本不一致")
	_expect(ledger.sale_price("golden_tide", 2, "customer_fox") == int(mint_ui_preview["target_sale_price"]), "品鉴笺薄荷狐狸实付价与账本不一致")
	_expect(is_equal_approx(ledger.mix_seconds("golden_tide"), float(mint_ui_preview["mix_seconds"])), "品鉴笺薄荷预计耗时与定稿后账本不一致")
	_expect(is_equal_approx(ledger.attraction("golden_tide", 2), float(mint_ui_preview["primary_attraction"])), "品鉴笺薄荷总监客吸引率与定稿后账本不一致")
	_expect(str(TavernCatalog.drink("golden_tide")["favorite"]) == str(mint_ui_preview["favorite_id"]), "品鉴笺偏好物种与目录不一致")

	# 重复点击不重复写盘；同分在品鉴笺切换为樱桃签（Garnish2），核对无旧薄荷浮标残留、百分点文案及真实账本一致性
	_click(publish_btn.get_global_rect().get_center())
	_expect(saves == 1, "同分同杯饰不应重复提交")
	var cherry_btn := bench.find_child("Garnish2", true, false) as Button
	_click(cherry_btn.get_global_rect().get_center())
	await process_frame
	_expect(bench.stage.active_badge_count() == 0, "切换樱桃签后后台仍残留旧浮标")
	_expect(bench._taste_garnish_desc.text.contains("个百分点"), "品鉴笺杯饰说明未区分百分点")
	var cherry_ui_preview := bench.preview_business_metrics()
	await _snap_frame("13_tasting_100_same_score_garnish_swap")
	_expect(not publish_btn.disabled, "同分切换新杯饰应允许免费更新")
	_click(publish_btn.get_global_rect().get_center())
	_expect(saves == 2 and ledger.garnish("golden_tide") == 2, "同分换樱桃签定稿失败")
	_expect(ledger.list_price("golden_tide") == int(cherry_ui_preview["price"]), "同分换樱桃签后预计标价与真实账本不一致")
	_expect(ledger.sale_price("golden_tide", 2, "customer_fox") == int(cherry_ui_preview["target_sale_price"]), "同分换樱桃签后狐狸实付价与真实账本不一致")
	_expect(is_equal_approx(ledger.mix_seconds("golden_tide"), float(cherry_ui_preview["mix_seconds"])), "同分换樱桃签后预计耗时与真实账本不一致")
	_expect(is_equal_approx(ledger.attraction("golden_tide", 2), float(cherry_ui_preview["primary_attraction"])), "同分换樱桃签后总监客吸引率与真实账本不一致")
	bench.close_overlay()
	await process_frame
	_expect(bench.stage.active_badge_count() == 0, "关闭品鉴笺后过期提示残留")

	# 8. 粉笔黑板今日菜单下架初始麦酒 & 验证留1保底
	_click(bench.stage.item_center(&"menu_board"))
	await create_timer(0.22).timeout
	_expect(bench.active_overlay_name() == &"menu", "今日菜单立牌未打开")
	var camp_btn := bench.find_child("Menu_camp_ale", true, false) as Button
	_click(camp_btn.get_global_rect().get_center())
	_expect(ledger.menu == ["golden_tide"], "下架旧酒失败")
	var sole_btn := bench.find_child("Menu_golden_tide", true, false) as Button
	_expect(sole_btn != null and sole_btn.disabled and sole_btn.text == "留1保底", "仅剩1款在售酒时未锁定留1保底")
	bench.close_overlay()
	await process_frame

	# 9. 双页皮革研发图鉴手账 -> 核验 20+1 口径与零浮标透出 -> 选松香拉格 -> 用错工序阻断核验 -> 改吧勺搅拌救杯 -> 缺料与来料定稿
	_click(bench.stage.item_center(&"recipe_book"))
	await create_timer(0.22).timeout
	_expect(bench.active_overlay_name() == &"book" and bench.stage.active_badge_count() == 0, "双页研发图鉴未正常展开或后台透出旧浮标")
	_expect(bench._book_summary.text.contains("/20") and bench._book_summary.text.contains("/21") and bench._book_summary.text.contains("营地麦酒"), "图鉴未解释 20 款调酒配方与 21 款总图鉴关系")
	for btn_node: Node in bench._book_card.find_children("Trial_*", "Button", true, false):
		var btxt := (btn_node as Button).text
		_expect(btxt != "上台" and not btxt.ends_with("练"), "图鉴按钮仍含生硬简写: " + btxt)
	var pin_focus_btn := bench.find_child("BookPinFocus", true, false) as Button
	_expect(pin_focus_btn != null and not pin_focus_btn.text.contains("钉选") and not pin_focus_btn.text.contains("上台"), "图鉴主按钮仍含钉选/上台字样: " + (pin_focus_btn.text if pin_focus_btn != null else ""))
	await _snap_frame("16_leather_compendium_book")
	var pine_btn := bench.find_child("Trial_pine_lager", true, false) as Button
	_click(pine_btn.get_global_rect().get_center())
	await process_frame
	_expect(bench.trial.project == "pine_lager" and bench.active_overlay_name() == &"none", "图鉴未开启松香拉格试调")

	# 复现并核验真人桌面「松香拉格」全套顺逆向场景：抓瓶颈高处连续拖同一瓶、15ml不提前打勾不催搅拌、过量退1份、点击量取转倒、达标回退
	var gin_neck := Vector2(92.0, 266.0)
	var high_mouth := Vector2(548.0, 296.0)
	_expect(bench.stage.current_pipeline_step() == 0 and bench.stage.next_recommended_prop_id() == &"spirit_0", "松香拉格开局未指向月光金酒")

	# 第 1 次抓瓶颈高处拖入（15/45ml）：严禁弹「雪克调酒壶」遮挡，严禁给 1.投料 打勾，严禁提前催促吧勺搅拌
	_drag(gin_neck, high_mouth)
	_expect(bench.trial.doses == [1, 0, 0, 0] and bench.stage.hovered_item_name() == "", "松香拉格首次抓瓶颈高空倾倒未计入或被名签遮挡")
	_expect(bench.stage.current_pipeline_step() == 0 and bench.stage.next_recommended_prop_id() == &"spirit_0", "仅15/45ml基酒时不应给1.投料打勾或跳去催吧勺搅拌")
	await _snap_frame("08b_pine_lager_15ml_deficit_no_occlusion")

	# 紧接着在弹簧回弹途中连续第 2、3 次抓同一瓶月光金酒高处倾倒：次次必达
	_drag(gin_neck, high_mouth)
	_expect(bench.trial.doses == [2, 0, 0, 0] and bench.stage.current_pipeline_step() == 0 and bench.stage.next_recommended_prop_id() == &"spirit_0", "连续第二次拖同一瓶月光金酒未生效")
	_drag(gin_neck, high_mouth)
	_expect(bench.trial.doses == [3, 0, 0, 0] and bench.stage.current_pipeline_step() == 0 and bench.stage.next_recommended_prop_id() == &"lemon_juice", "基酒满45ml后未转向下一缺量柠檬汁")

	# 故意过量拖第 4 次基酒（60/45ml）-> 验证超量标识与「退1份」回退到 45ml
	_drag(gin_neck, high_mouth)
	_expect(bench.trial.doses == [4, 0, 0, 0] and bench.stage.first_excess_target_slot() == 0, "过量第4份基酒未识别超量状态")
	_click(bench.stage.item_center(&"undo_scoop"))
	_expect(bench.trial.doses == [3, 0, 0, 0] and bench.stage.first_excess_target_slot() == -1, "过量后点退1份未能回到45ml标准量")

	# 单击柠檬汁瓶身量入量酒器 -> 引导切向双头量酒器 -> 单击量酒器注入调酒壶
	_click(lemon)
	_expect(bench.stage.is_jigger_filled() and bench.trial.doses == [3, 0, 0, 0] and bench.stage.next_recommended_prop_id() == &"jigger", "单击柠檬汁未安全量入量酒器并引导转倒")
	_click(jigger)
	_expect(not bench.stage.is_jigger_filled() and bench.trial.doses == [3, 1, 0, 0] and bench.stage.next_recommended_prop_id() == &"simple_syrup", "单击已满量酒器未能注入柠檬汁并推进到糖浆")

	_drag(syrup, shaker)
	_expect(bench.trial.doses == [3, 1, 1, 0] and bench.stage.current_pipeline_step() == 0 and bench.stage.next_recommended_prop_id() == &"ice_bucket", "加完糖浆后未推进到老冰缺量")
	_drag(ice, high_mouth)
	_expect(bench.trial.doses == [3, 1, 1, 1] and bench.stage.current_pipeline_step() == 0 and bench.stage.next_recommended_prop_id() == &"ice_bucket", "老冰仅1/2块时不应提前完成1.投料")
	_drag(ice, high_mouth)
	_expect(bench.trial.doses == [3, 1, 1, 2] and bench.stage.are_target_ingredients_met() and bench.stage.current_pipeline_step() == 1 and bench.stage.next_recommended_prop_id() == &"bar_spoon", "四项配料集齐后未将1.投料打勾并引导吧勺搅拌")

	# 达标态逆向点「退1份」取出1块老冰：1.投料必须撤回打勾并重指冰桶，补回第2块老冰后恢复达标
	_click(bench.stage.item_center(&"undo_scoop"))
	_expect(bench.trial.doses == [3, 1, 1, 1] and bench.stage.current_pipeline_step() == 0 and bench.stage.next_recommended_prop_id() == &"ice_bucket", "从达标态退1份后工序轨未撤回1.投料打勾")
	_drag(ice, high_mouth)
	_expect(bench.trial.doses == [3, 1, 1, 2] and bench.stage.current_pipeline_step() == 1, "补回第2块老冰后未恢复2.混合步骤")

	# 故意先误扣摇杯盖：验证步骤 2 阻断在错误态，随后从壶顶拔开杯盖改用长柄吧勺开口搅拌救杯
	_drag(lid, shaker)
	_expect(bench.stage.is_sealed() and bench.stage.has_wrong_method_error() and bench.stage.current_pipeline_error_step() == 1, "误扣摇杯盖未触发步骤2工序纠错阻断")
	_drag(bench.stage.item_center(&"shaker_lid"), Vector2(684.0, 596.0))
	_expect(not bench.stage.is_sealed() and not bench.stage.has_wrong_method_error(), "从壶顶拔开摇杯盖失败或未解除错误阻断")
	await _stir_until_goal("10_stir_clear_vortex_best_timing")
	_expect(bench.trial.quality() == 100, "换回吧勺搅拌后松香拉格未达满分")

	_click(coupe)
	await create_timer(1.16).timeout
	_expect(bench._taste_gate_label.text.contains("材料不足"), "缺料品鉴未显示材料不足与差额说明: " + bench._taste_gate_label.text)
	await _snap_frame("14_tasting_missing_material_and_level_lock")
	publish_btn = bench.find_child("Publish", true, false) as Button
	_click(publish_btn.get_global_rect().get_center())
	_expect(not ledger.recipes.has("pine_lager"), "缺少材料时意外解锁")
	ledger.add_material("pine_bark", 2)
	await process_frame
	_click(publish_btn.get_global_rect().get_center())
	_expect(ledger.recipes.has("pine_lager") and ledger.materials.pine_bark == 0, "营业入库后未允许定稿扣料")

	# 逆向场景核验：从便签「按最佳记录备料」恢复已存配比，验证开壶就绪且可直接退1份再补回
	bench.open_ticket()
	await process_frame
	var recover_ticket_btn := bench.find_child("RecoverBest", true, false) as Button
	_expect(recover_ticket_btn != null and not recover_ticket_btn.disabled, "已有最佳记录时便签未启用按最佳记录备料")
	_click(recover_ticket_btn.get_global_rect().get_center())
	await process_frame
	_expect(bench.active_overlay_name() == &"none" and bench.trial.doses == [3, 1, 1, 2] and not bench.stage.is_sealed() and bench.stage.can_undo(), "按最佳记录备料后未保持开壶可撤回微调态")
	_click(bench.stage.item_center(&"undo_scoop"))
	_expect(bench.trial.doses == [3, 1, 1, 1] and bench.stage.current_pipeline_step() == 0, "从最佳记录备料后退1份未生效")
	bench.stage.reset_workbench(false)
	await process_frame

	# 9A-v5. 1242×759 (1.15x) 真实窗口物理坐标 + 零中间移动事件稀疏拖放 + 跨窗口防误触 + 慢启动长按转拖拽回归
	var saved_win_size := win.size
	win.size = Vector2i(1242, 759)
	await process_frame
	await process_frame
	bench.select_project("pine_lager")
	await process_frame
	# 对应真实桌面 1244×790 窗口（1242×759 客户区，31px 标题栏）：
	# 月光金酒(107,416)->客户区(106,385)，柠檬(107,599)->(106,568)，糖浆->(216,568)，冰桶(151,712)->(150,681)，量酒器->(449,610)，壶口(625,550)->(624,519)
	var cli_gin := Vector2(106.0, 385.0)
	var cli_lemon := Vector2(106.0, 568.0)
	var cli_syrup := Vector2(216.0, 568.0)
	var cli_ice := Vector2(150.0, 681.0)
	var cli_jigger := Vector2(449.0, 610.0)
	var cli_shaker := Vector2(624.0, 519.0)

	await _raw_sparse_drag(cli_gin, cli_shaker, false)
	_expect(bench.trial.doses == [1, 0, 0, 0], "1.15x窗口零中间移动事件拖月光金酒入壶未生效: " + str(bench.trial.doses))
	await _raw_sparse_drag(cli_gin, cli_shaker, false)
	_expect(bench.trial.doses == [2, 0, 0, 0], "1.15x窗口连续第二次稀疏拖月光金酒入壶未生效")
	await _raw_sparse_drag(cli_gin, cli_jigger, false)
	_expect(bench.stage.is_jigger_filled(), "1.15x窗口稀疏拖酒瓶入量酒器未生效")
	await _raw_sparse_drag(cli_jigger, cli_shaker, false)
	_expect(bench.trial.doses == [3, 0, 0, 0] and not bench.stage.is_jigger_filled(), "1.15x窗口稀疏拖量酒器入壶未生效")
	await _raw_sparse_drag(cli_lemon, cli_shaker, false)
	_expect(bench.trial.doses == [3, 1, 0, 0], "1.15x窗口稀疏拖柠檬汁入壶未生效")
	await _raw_sparse_drag(cli_ice, cli_shaker, false)
	await _raw_sparse_drag(cli_ice, cli_shaker, false)
	_expect(bench.trial.doses == [3, 1, 0, 2], "1.15x窗口稀疏拖冰桶入壶未生效: " + str(bench.trial.doses))

	# 跨窗口防误触：无前置按下的孤立松开、窗外按下窗内松开、窗内按下拖出窗外松开，均不得误入账
	_raw_window_button(cli_shaker, false, false)
	await process_frame
	_expect(bench.trial.doses == [3, 1, 0, 2], "孤立的窗内鼠标松开误触发了投料")
	await _raw_sparse_drag(Vector2(-32.0, 385.0), cli_shaker, false)
	_expect(bench.trial.doses == [3, 1, 0, 2], "从窗口外拖入壶口松手误触发了跨窗口投料")
	await _raw_sparse_drag(cli_syrup, Vector2(1290.0, 519.0), false)
	_expect(bench.trial.doses == [3, 1, 0, 2] and not bench.stage.has_active_gesture(), "从窗内拖出窗口外松手未安全取消")

	# 慢启动拖拽（按住 >0.45s 弹出铭牌后直接稀疏松手到壶口）应自动收起铭牌并完成投料；原地长按松手则保留铭牌
	_raw_window_button(cli_syrup, true, false)
	await create_timer(0.54).timeout
	_expect(bench.active_overlay_name() == &"inspect", "1.15x窗口按住糖浆未在0.45s后弹出铭牌")
	_raw_window_button(cli_shaker, false, false)
	await process_frame
	_expect(bench.active_overlay_name() == &"none" and bench.trial.doses == [3, 1, 1, 2], "长按慢启动后移至壶口松手未能完成糖浆投料: " + str(bench.trial.doses))

	_raw_window_button(cli_gin, true, false)
	await create_timer(0.52).timeout
	_raw_window_button(cli_gin, false, false)
	await process_frame
	_expect(bench.active_overlay_name() == &"inspect", "原地长按松手后器物铭牌意外关闭")
	bench.close_overlay()
	win.size = saved_win_size
	await process_frame
	await process_frame

	# 9A2-v5. 全点击无拖拽调酒闭环（含同瓶再次单击直接入壶、改点他瓶安全换量、点量酒器/调酒壶转倒） + 手动控时停手技巧验证
	bench.select_project("pine_lager")
	await process_frame
	var spoon: Vector2 = bench.stage.item_center(&"bar_spoon")
	_click(gin)
	_expect(bench.stage.is_jigger_filled() and bench.trial.doses == [0, 0, 0, 0], "首次单击基酒瓶应先量入量酒器")
	_click(gin)
	_expect(not bench.stage.is_jigger_filled() and bench.trial.doses == [1, 0, 0, 0], "量酒器已装同种基酒时再次单击该酒瓶应注入调酒壶")
	_click(gin)
	_click(jigger)
	_click(gin)
	_click(shaker)
	# 先误点一次糖浆再改点柠檬汁：验证改点不同酒瓶只安全替换量酒器而不误入壶，随后再点柠檬汁入壶
	_click(syrup)
	_click(lemon)
	_expect(bench.stage.is_jigger_filled() and bench.trial.doses == [3, 0, 0, 0], "改点另一液体瓶应仅安全替换量酒器内容")
	_click(lemon)
	_expect(not bench.stage.is_jigger_filled() and bench.trial.doses == [3, 1, 0, 0], "再次单击柠檬汁瓶未能将已量取的柠檬汁转倒入壶")
	_click(syrup)
	_click(syrup)
	_click(ice)
	_click(ice)
	_expect(bench.trial.doses == [3, 1, 1, 2] and bench.stage.are_target_ingredients_met(), "全点击投料（含同瓶连点入壶、单击冰桶加冰与单击调酒壶接量酒器）未集齐松香拉格配比: " + str(bench.trial.doses))

	# 复现实机阻断场景：单击长柄吧勺持续搅拌到过头（meter=100 自动停手得 55 分）-> 点酒杯自动滤酒期间不催点铃 -> 自动开笺瞬间防误关 -> 后台连续成交入账零报错 -> 留底继续微调复测
	_click(spoon)
	_expect(bench.stage.is_click_timing_mix_active(), "单击长柄吧勺未启动自动旋搅控时")
	var over_stir_guard := 0
	while bench.stage.is_click_timing_mix_active() and over_stir_guard < 260:
		over_stir_guard += 1
		await process_frame
	_expect(not bench.stage.is_click_timing_mix_active() and bench.trial.strength == 100 and bench.trial.quality() == 55, "单击吧勺持续到过头未稳定结算为55分: %d" % bench.trial.quality())

	_click(coupe)
	await create_timer(0.20).timeout
	var transit_plaque := bench.stage._build_dosage_plaque_data({})
	_expect(bench.stage.is_auto_tasting_pending() and str(transit_plaque["line2"]).contains("即将自动展开品鉴笺") and not str(transit_plaque["line2"]).contains("铜铃"), "自动入杯过渡期不应催促点铜铃: " + str(transit_plaque["line2"]))
	await create_timer(0.45).timeout
	transit_plaque = bench.stage._build_dosage_plaque_data({})
	_expect(bench.stage.is_auto_tasting_pending() and not str(transit_plaque["line2"]).contains("铜铃"), "入杯后0.3s自动开笺前仍不应催点铜铃: " + str(transit_plaque["line2"]))
	await create_timer(0.30).timeout
	_expect(bench.active_overlay_name() == &"tasting", "自动入杯结束后未自动展开品鉴笺")
	# 模拟玩家在自动展开品鉴笺瞬间顺手点在右侧铜铃位置：保护窗内绝不误关品鉴笺
	_click(bench.stage.item_center(&"service_bell"))
	await process_frame
	_expect(bench.active_overlay_name() == &"tasting", "品鉴笺刚自动展开时顺手点右侧误关了品鉴笺")

	# 核对 55 分点击过混诊断文案（不含“松手”，明确写“再点停手”）并在品鉴开启期间连续触发后台营业入账
	var over_diag_lbl := bench._taste_diag_box.get_child(0).get_child(1) as Label
	_expect(over_diag_lbl != null and over_diag_lbl.text.contains("超过金星区") and over_diag_lbl.text.contains("再点停手") and not over_diag_lbl.text.contains("松手"), "点击过混55分品鉴诊断文案不准确: " + (over_diag_lbl.text if over_diag_lbl != null else "null"))
	ledger.add_coins(16)
	ledger.add_material("pine_bark", 1)
	ledger.record_sale(10, "camp_ale")
	ledger.add_material("pine_bark", -1)
	await process_frame
	over_diag_lbl = bench._taste_diag_box.get_child(0).get_child(1) as Label
	_expect(bench.active_overlay_name() == &"tasting" and over_diag_lbl != null and over_diag_lbl.text.contains("再点停手"), "品鉴停留期间后台收入更新导致诊断刷新异常")
	await _snap_frame("12b_click_overstir_55_tasting_no_error")

	# 点击「留底继续微调」复测：先测过早点击停手开品鉴笺，再留底微调在金星最佳区间点击停手得 100 分
	tweak_btn = bench.find_child("KeepAndTweak", true, false) as Button
	_click(tweak_btn.get_global_rect().get_center())
	await process_frame
	_expect(bench.active_overlay_name() == &"none" and bench.trial.doses == [3, 1, 1, 2], "55分过混后留底继续微调未恢复壶内配比")

	_click(spoon)
	_expect(bench.stage.is_click_timing_mix_active(), "留底微调后单击长柄吧勺未启动自动旋搅")
	var click_stir_guard := 0
	while bench.stage.is_click_timing_mix_active() and bench.stage.meter < 16.0 and click_stir_guard < 90:
		click_stir_guard += 1
		await process_frame
	_click(shaker)
	_expect(not bench.stage.is_click_timing_mix_active() and bench.trial.strength >= 14 and bench.trial.quality() < 100, "过早点击停手不应获得自动满分: %d" % bench.trial.quality())
	bench.stage.cup_poured = true
	bench.open_tasting()
	await process_frame
	var early_diag_lbl := bench._taste_diag_box.get_child(0).get_child(1) as Label
	_expect(early_diag_lbl != null and early_diag_lbl.text.contains("未到金星区"), "点击欠混品鉴诊断未提示未到金星区")
	tweak_btn = bench.find_child("KeepAndTweak", true, false) as Button
	_click(tweak_btn.get_global_rect().get_center())
	await process_frame

	# 再次单击吧勺旋搅至壶右金星最佳区间手动点击停手 -> 精确获得 100 分且无文字重叠
	_click(spoon)
	_expect(bench.stage.is_click_timing_mix_active() and bench.stage.current_pipeline_step() == 1, "再次单击吧勺未继续旋搅或工序轨未回到2.混合")
	click_stir_guard = 0
	while bench.stage.is_click_timing_mix_active() and bench.stage.meter < float(bench.trial.goal() - 2) and click_stir_guard < 160:
		click_stir_guard += 1
		await process_frame
	_expect(bench.stage.hovered_item_name() == "", "点击控时搅拌期间不应叠加悬停名签")
	await _snap_frame("10b_click_only_stir_timing_gold_star")
	_click(shaker)
	_expect(not bench.stage.is_click_timing_mix_active() and bench.trial.quality() == 100, "金星区间点击停手未达100分: %d" % bench.trial.quality())
	_click(bench.stage.item_center(&"garnish_0"))
	_click(coupe)
	await create_timer(1.35).timeout
	_expect(bench.active_overlay_name() == &"tasting" and bench.trial.quality() == 100, "全点击路径出杯后未展开满分品鉴笺")
	# 超过 0.42s 防误关保护期后，点击遮罩空白处应正常收起品鉴笺
	_click(Vector2(966.0, 522.0))
	await process_frame
	_expect(bench.active_overlay_name() == &"none", "保护期结束后点击遮罩外部未能正常收起品鉴笺")

	# 验证封盖摇和的全点击过久化水 vs 拖拽摇和过久化水：两者开品鉴笺+后台入账均零报错且停手措辞严格区分
	bench.select_project("golden_tide")
	bench.stage.load_formula_to_workbench([3, 3, 2, 2], 2, 1, 0, false, "")
	_click(lid)
	_expect(bench.stage.is_sealed(), "单击摇杯盖未能封紧调酒壶")
	_click(shaker)
	_expect(bench.stage.is_click_timing_mix_active() and bench.stage.mixing, "单击已封盖调酒壶未启动控时摇和")
	var over_shake_guard := 0
	while bench.stage.is_click_timing_mix_active() and bench.stage.meter < float(bench.trial.goal() + 20) and over_shake_guard < 240:
		over_shake_guard += 1
		await process_frame
	_click(shaker)
	_expect(not bench.stage.is_click_timing_mix_active() and bench.trial.quality() < 100, "点击摇和超过金星区过久停手应体现化水扣分: %d" % bench.trial.quality())
	bench.stage.cup_poured = true
	bench.open_tasting()
	ledger.add_coins(12)
	await process_frame
	var shake_click_lbl := bench._taste_diag_box.get_child(0).get_child(1) as Label
	_expect(shake_click_lbl != null and shake_click_lbl.text.contains("再点停手") and not shake_click_lbl.text.contains("松手"), "点击摇和过混诊断误提示松手: " + (shake_click_lbl.text if shake_click_lbl != null else "null"))
	bench.close_overlay()

	bench.trial.last_mix_by_click = false
	bench.trial.strength = 100
	bench.stage.cup_poured = true
	bench.open_tasting()
	await process_frame
	var shake_drag_lbl := bench._taste_diag_box.get_child(0).get_child(1) as Label
	_expect(shake_drag_lbl != null and shake_drag_lbl.text.contains("松手"), "拖拽摇和过混诊断未提示松手: " + (shake_drag_lbl.text if shake_drag_lbl != null else "null"))
	bench.close_overlay()
	bench.stage.reset_workbench(false)
	await process_frame

	# 9A3-v7. 按当前工程真实默认背景规格自适应核验与准确命名（绝不将几何模拟占位图输出为截图）
	var def_tex := WorkbenchArt.BACKDROP
	_expect(def_tex != null and def_tex.get_width() > 0 and def_tex.get_height() > 0, "工程默认研发背景纹理缺失")
	var def_w := def_tex.get_width() if def_tex != null else 0
	var def_h := def_tex.get_height() if def_tex != null else 0
	var def_is_660 := def_w < 960
	var def_cat_x := 905.0 if def_is_660 else 800.0
	bench.stage.backdrop_override = null
	await _verify_real_backdrop_scene("default", def_w, def_h, "19", "20")

	# 另一尺寸规格的内存级热区切换与复位自检（纯逻辑校验，严禁输出任何色块占位假截图）
	var other_dim := 1254 if def_is_660 else 660
	var other_expected_660 := not def_is_660
	var other_cat_x := 905.0 if other_expected_660 else 800.0
	var probe_img := Image.create(other_dim, other_dim, false, Image.FORMAT_RGBA8)
	bench.stage.backdrop_override = ImageTexture.create_from_image(probe_img)
	_expect(
		bench.stage.is_using_square_660_backdrop() == other_expected_660 and is_equal_approx(bench.stage.item_center(&"calico_cat").x, other_cat_x),
		"切换另一背景规格(%dx%d)时三花猫热区未同步切换" % [other_dim, other_dim]
	)
	bench.stage.backdrop_override = null
	_expect(
		bench.stage.is_using_square_660_backdrop() == def_is_660 and is_equal_approx(bench.stage.item_center(&"calico_cat").x, def_cat_x),
		"清空 backdrop_override 后三花猫热区未复位至当前工程默认背景(%dx%d)坐标" % [def_w, def_h]
	)

	# 若命令行显式传入另一真实背景 PNG（--alt-backdrop 或 --head-backdrop），加载真实素材做双背景同轮截图核验
	if not _alt_backdrop_path.is_empty():
		var alt_tex := _load_real_backdrop_file(_alt_backdrop_path)
		_expect(alt_tex != null, "显式传入的对比背景文件无法读取: " + _alt_backdrop_path)
		if alt_tex != null:
			bench.stage.backdrop_override = alt_tex
			await _verify_real_backdrop_scene("alt", alt_tex.get_width(), alt_tex.get_height(), "21", "22")
			bench.stage.backdrop_override = null
			_expect(
				bench.stage.is_using_square_660_backdrop() == def_is_660 and is_equal_approx(bench.stage.item_center(&"calico_cat").x, def_cat_x),
				"退出真实对比背景后三花猫热区未复位至当前工程默认背景(%dx%d)坐标" % [def_w, def_h]
			)
	bench.stage.reset_workbench(false)
	await process_frame

	# 9B. 等级未到预习态核验（Lv.1 预习 Lv.5 黄铜蒸汽特调：有材料也提示等级未到，免费练习不扣料）
	ledger.add_material("smoked_plum", 4)
	ledger.add_material("mint_leaf", 4)
	ledger.add_material("pine_bark", 6)
	bench.select_project("brass_steam")
	bench.stage.load_formula_to_workbench([3, 2, 3, 1], 2, 1, 0)
	bench.trial.strength = bench.trial.goal()
	bench.stage.cup_poured = true
	bench.open_tasting()
	await create_timer(0.24).timeout
	publish_btn = bench.find_child("Publish", true, false) as Button
	_expect(publish_btn.disabled and bench._taste_gate_label.text.contains("等级未到"), "等级未到预习未明确提示等级门槛: " + bench._taste_gate_label.text)
	await _snap_frame("14b_tasting_level_locked_practice")
	bench.close_overlay()
	await process_frame

	# 10. 今日酒单满 10 款时：研发第 11 款新品 -> 只存配方 -> 一键跳转粉笔黑板酒单腾位并上架
	for hid: String in DrinkTrial.HOUSE:
		if not ledger.recipes.has(hid):
			ledger.recipes.append(hid)
			var h_ideal: Array = DrinkTrial.TARGETS[hid]
			ledger.formulas[hid] = {
				"doses": h_ideal.slice(1, 5),
				"strength": (44 if int(h_ideal[5]) == 0 else 64) + int(h_ideal[1]) * 4 - int(h_ideal[4]) * 5,
				"quality": 86,
				"garnish": 0,
				"title": "",
			}
		if ledger.menu.size() < TavernCatalog.MENU_LIMIT and hid not in ledger.menu:
			ledger.menu.append(hid)
	_expect(ledger.menu.size() == TavernCatalog.MENU_LIMIT, "未能构造满10款菜单场景")
	ledger.add_material("goji", 2)
	bench.select_project("goji_tonic")
	bench.stage.load_formula_to_workbench([2, 3, 0, 2], 1, 1, 0)
	bench.trial.strength = bench.trial.goal()
	bench.stage.cup_poured = true
	bench.open_tasting()
	await create_timer(0.20).timeout
	publish_btn = bench.find_child("Publish", true, false) as Button
	var record_btn := bench.find_child("Record", true, false) as Button
	var jump_menu_btn := bench.find_child("OpenMenuFromTaste", true, false) as Button
	_expect(publish_btn.disabled and not record_btn.disabled and jump_menu_btn.visible, "菜单满10款时未开放只存配方与跳转腾位")
	_expect(bench._taste_gate_label.text.contains("菜单已满") and bench._taste_gate_label.text.contains("暂不扣料"), "满10款菜单时品鉴未写清是否扣料与保留进度: " + bench._taste_gate_label.text)
	await _snap_frame("15_tasting_menu_full_record_first")

	# 路径 A：未定稿先点「先去酒单腾空位」，验证暂不扣料、保留 100 分杯中成果，并可点「← 回品鉴笺」无损返回
	_click(jump_menu_btn.get_global_rect().get_center())
	await create_timer(0.18).timeout
	_expect(bench.active_overlay_name() == &"menu" and int(ledger.materials.get("goji", 0)) == 2 and not ledger.is_unlocked("goji_tonic"), "未定稿先去腾位误扣了材料")
	var back_taste_btn := bench.find_child("BackToTasting", true, false) as Button
	_expect(back_taste_btn != null and back_taste_btn.visible, "酒单缺少一键回品鉴笺按钮")
	_click(back_taste_btn.get_global_rect().get_center())
	await create_timer(0.18).timeout
	_expect(bench.active_overlay_name() == &"tasting" and bench.trial.quality() == 100, "从酒单返回品鉴笺丢失了 100 分试调进度")

	# 路径 B：点击「只存配方」一次性扣料存入图鉴 -> 点「去今日酒单上架 →」在双区黑板腾位并上架
	_click(record_btn.get_global_rect().get_center())
	_expect(ledger.recipes.has("goji_tonic") and int(ledger.materials.get("goji", 0)) == 0 and "goji_tonic" not in ledger.menu, "满菜单时只存配方未扣料收录")
	_click(jump_menu_btn.get_global_rect().get_center())
	await create_timer(0.22).timeout
	_expect(bench.active_overlay_name() == &"menu", "一键去酒单上架未打开粉笔酒单")
	_expect(not bench._menu_rule_hint.text.contains("上方") and not bench._menu_rule_hint.text.contains("底下"), "酒单操作文案仍含错误方位词: " + bench._menu_rule_hint.text)
	_expect(not bench._menu_active_header.text.contains("席") and not bench._menu_active_header.text.contains("同屏") and not bench._menu_summary.text.contains("席"), "酒单仍混用座位席位或开发词: " + bench._menu_active_header.text)
	_expect(bench._menu_ticket_strip.text.contains("员工客") and bench._menu_ticket_strip.text.contains("组长客") and bench._menu_ticket_strip.text.contains("总监客"), "酒单顶栏未展开员工客/组长客/总监客: " + bench._menu_ticket_strip.text)
	_expect(bench._menu_drink_origin_tag("camp_ale") == "开张自带" and bench._menu_drink_origin_tag("coral_sail") != "开张自带" and bench._menu_drink_origin_tag("coral_sail") != "自带基础款", "非营地麦酒误标为自带款")
	await _snap_frame("17_walnut_chalkboard_menu")
	var drop_btn := bench.find_child("Menu_moonlit_meow", true, false) as Button
	_click(drop_btn.get_global_rect().get_center())
	await process_frame
	await process_frame
	var add_goji_btn := bench.find_child("Menu_goji_tonic", true, false) as Button
	_click(add_goji_btn.get_global_rect().get_center())
	await process_frame
	_expect("goji_tonic" in ledger.menu and ledger.menu.size() == TavernCatalog.MENU_LIMIT, "腾位后上架新品失败")

	# 10B. 内外场精酿星级（★1–★3）、累计销量、四维风味图谱与 100 分宗师金印收集核验
	var pine_prof := DrinkTrial.flavor_profile("pine_lager")
	var amber_prof := DrinkTrial.flavor_profile("sunset_amber")
	_expect(int(pine_prof["spirit"]) == 3 and int(pine_prof["sour"]) == 1 and int(pine_prof["sweet"]) == 1 and int(pine_prof["chill"]) == 2,
		"松香拉格四维风味图谱未对齐权威目标配比: %s" % [pine_prof])
	_expect(int(amber_prof["spirit"]) == 4 and int(amber_prof["sour"]) == 0 and str(amber_prof["tag"]) == "醇烈厚韵",
		"落日琥珀四维风味图谱与风味标签异常: %s" % [amber_prof])
	ledger.infusions["pine_lager"] = 2
	ledger.drink_sales["pine_lager"] = 14
	bench.open_menu()
	await process_frame
	_expect(bench._menu_drink_origin_tag("pine_lager").contains("★2"), "粉笔黑板酒单未直显已精酿酒款星级")
	bench.select_project("pine_lager")
	bench.open_ticket()
	await process_frame
	var ticket_f_strip := bench.find_child("TicketFlavorStrip", true, false) as WorkbenchOverlays.PixelFlavorStrip
	_expect(ticket_f_strip != null and int(ticket_f_strip.profile.get("spirit", -1)) == 3, "铁夹便签未挂载四维像素风味图谱")
	bench.open_book()
	await process_frame
	_expect(ledger.mastered_recipe_count() >= 3 and bench._book_summary.text.contains("宗师%d印" % ledger.mastered_recipe_count()),
		"研发图鉴顶栏未汇总100分宗师金印数: " + bench._book_summary.text)
	_expect(bench._book_summary.text.contains("精酿2★"), "研发图鉴顶栏未汇总精酿总星数: " + bench._book_summary.text)
	_expect(bench.find_child("RowMasterSeal_pine_lager", true, false) != null and bench.find_child("BookMasterSeal", true, false) != null,
		"100分完美定稿配方在图鉴目录或详情页未加盖烫金宗师微章")
	var book_f_strip := bench.find_child("BookFlavorStrip", true, false) as WorkbenchOverlays.PixelFlavorStrip
	_expect(book_f_strip != null and int(book_f_strip.profile.get("chill", -1)) == 2, "研发图鉴右页未挂载四维像素风味图谱")
	var detail_found_star := false
	for d_lbl_node: Node in bench._book_detail_holder.find_children("*", "Label", true, false):
		var dtxt := (d_lbl_node as Label).text
		if dtxt.contains("精酿2星") and dtxt.contains("售 14 杯"):
			detail_found_star = true
		if dtxt.contains("当前标价"):
			_expect(dtxt.contains("%d金" % ledger.list_price("pine_lager")), "图鉴右页未计入精酿2星标价加成: " + dtxt)
	_expect(detail_found_star, "图鉴右页未同步显示精酿2星与累计销量")
	var trend_id := ledger.trending_drink_id()
	_expect(not trend_id.is_empty() and trend_id != TavernCatalog.BASE_DRINK and TavernCatalog.DRINKS.has(trend_id),
		"街坊热搜推荐酒款 ID 非法: " + trend_id)
	var next_unm_btn := bench.find_child("BookNextUnmastered", true, false) as Button
	_expect(next_unm_btn != null and not next_unm_btn.disabled and next_unm_btn.text.begins_with("下一杯冲宗师："),
		"图鉴右页缺少下一杯冲宗师快捷导引按钮")
	var focus_before_jump := bench._book_focus_id
	if next_unm_btn != null:
		next_unm_btn.pressed.emit()
	await process_frame
	_expect(bench._book_focus_id != focus_before_jump and ledger.rating(bench._book_focus_id) < 100,
		"点击下一杯冲宗师未跳转至未满 100 分的配方: %s -> %s" % [focus_before_jump, bench._book_focus_id])
	var full_master_prog := TavernProgress.new()
	for did_m: String in TavernCatalog.DRINK_ORDER:
		if did_m == TavernCatalog.BASE_DRINK:
			continue
		if not full_master_prog.recipes.has(did_m):
			full_master_prog.recipes.append(did_m)
		full_master_prog.formulas[did_m] = {"quality": 100, "garnish": 0}
	_expect(full_master_prog.next_unmastered_drink_id("pine_lager") == "", "20款调酒配方全满100分后 next_unmastered_drink_id 应返回空串")
	var book_tab0 := bench.find_child("BookTab_0", true, false) as Button
	var book_tab1 := bench.find_child("BookTab_1", true, false) as Button
	var book_tab2 := bench.find_child("BookTab_2", true, false) as Button
	_expect(book_tab0 != null and book_tab0.text.contains("/20") and book_tab1 != null and book_tab1.text.contains("10/10") and book_tab2 != null and book_tab2.text.contains("/10"),
		"研发图鉴分类筛选页签未实时显示各分类已录数量")
	# M28: 图鉴手账右页一键上下架切换与满10款一键跳粉笔黑板校验
	bench._set_book_focus("moonlit_meow")
	await process_frame
	var b_menu_jump := bench.find_child("BookMenuToggle", true, false) as Button
	_expect(b_menu_jump != null and b_menu_jump.text == "去酒单腾位 →", "菜单满10款时未上架已录酒款在图鉴右页未显示去酒单腾位: " + (b_menu_jump.text if b_menu_jump != null else "null"))
	if b_menu_jump != null:
		b_menu_jump.pressed.emit()
	await process_frame
	_expect(bench.active_overlay_name() == &"menu", "点击图鉴右页去酒单腾位未切换至粉笔黑板今日酒单")
	bench.open_book()
	bench._set_book_focus("goji_tonic")
	await process_frame
	var b_unlist_btn := bench.find_child("BookMenuToggle", true, false) as Button
	_expect(b_unlist_btn != null and not b_unlist_btn.disabled and b_unlist_btn.text == "从酒单下架", "在售已录酒款在图鉴右页未提供从酒单下架按钮")
	if b_unlist_btn != null:
		b_unlist_btn.pressed.emit()
	await process_frame
	_expect("goji_tonic" not in ledger.menu and ledger.menu.size() == TavernCatalog.MENU_LIMIT - 1, "图鉴右页一键从酒单下架未生效")
	var b_relist_btn := bench.find_child("BookMenuToggle", true, false) as Button
	_expect(b_relist_btn != null and not b_relist_btn.disabled and b_relist_btn.text == "一键上架", "腾出空位后图鉴右页未切换为一键上架")
	if b_relist_btn != null:
		b_relist_btn.pressed.emit()
	await process_frame
	_expect("goji_tonic" in ledger.menu and ledger.menu.size() == TavernCatalog.MENU_LIMIT, "图鉴右页一键上架未生效")
	# M38: 图鉴右页「按记录备料」一键装填历史最佳剂量并保持开壶可微调态校验
	var b_load_best := bench.find_child("BookLoadBest", true, false) as Button
	_expect(b_load_best != null and not b_load_best.disabled and b_load_best.text == "按记录备料", "已录配方在图鉴右页缺少按记录备料按钮")
	if b_load_best != null:
		b_load_best.pressed.emit()
	await process_frame
	_expect(bench.active_overlay_name() == &"none" and bench.trial.drink_id() == "goji_tonic" and bench.trial.doses == [2, 3, 0, 2] and not bench.stage.is_sealed() and bench.stage.can_undo(),
		"图鉴右页按记录备料未能将枸杞养生啤最佳配比装入开壶可撤回态: %s" % [bench.trial.doses])
	bench.select_project("pine_lager")
	bench.stage.reset_workbench(false)
	await process_frame
	# M34: 粉笔黑板今日酒单「智能配单」按钮与 100 分宗师标签校验
	bench.open_menu()
	await process_frame
	_expect(bench._menu_drink_origin_tag("pine_lager").contains("100分宗师") and bench._menu_drink_origin_tag("camp_ale") == "开张自带",
		"粉笔黑板未为满分酒款显示 100分宗师 或改动了开张自带标签: " + bench._menu_drink_origin_tag("pine_lager"))
	var ws_smart_btn := bench.find_child("WorkshopSmartMenu", true, false) as Button
	_expect(ws_smart_btn != null and not ws_smart_btn.disabled, "粉笔黑板顶栏缺少智能配单按钮")
	if ws_smart_btn != null:
		ws_smart_btn.pressed.emit()
	await process_frame
	_expect("camp_ale" not in ledger.menu and "goji_tonic" in ledger.menu and "pine_lager" in ledger.menu and "golden_tide" in ledger.menu,
		"粉笔黑板智能配单未保留高价值代表款或未剔除营地麦酒: %s" % [ledger.menu])
	_expect(bench._menu_rule_hint.text.contains("分层精选"), "粉笔黑板智能配单后未刷新提示文案: " + bench._menu_rule_hint.text)
	_expect(bench._menu_active_header.text.contains("种风味") and bench._menu_active_header.text.contains("宗师"),
		"粉笔黑板在售标题未汇总宗师印与风味种类: " + bench._menu_active_header.text)
	bench.close_overlay()
	await process_frame
	# M43: 调酒工作台 PC 快捷热键（B 图鉴 / M 酒单 / T 便签 / H 试饮官贴士）及品鉴命名框避让校验
	_expect(bench.handle_workshop_hotkey(KEY_B) and bench.active_overlay_name() == &"book", "热键 B 未能展开研发图鉴")
	_expect(bench.handle_workshop_hotkey(KEY_M) and bench.active_overlay_name() == &"menu", "热键 M 未能切换至粉笔今日酒单")
	_expect(bench.handle_workshop_hotkey(KEY_T) and bench.active_overlay_name() == &"ticket", "热键 T 未能切换至目标便签")
	_expect(bench.handle_workshop_hotkey(KEY_T) and bench.active_overlay_name() == &"none", "再次按热键 T 未能收起目标便签")
	_expect(bench.handle_workshop_hotkey(KEY_H) and bench.stage.last_coach_tip().contains("试饮官"), "静息态热键 H 未唤起试饮官贴士")
	bench.stage.clear_badges()
	bench.stage.load_formula_to_workbench([3, 1, 1, 2], 0, 0, ledger.garnish("pine_lager"))
	bench.trial.strength = bench.trial.goal()
	bench.stage.cup_poured = true
	bench.open_tasting()
	await process_frame
	var star_preview := bench.preview_business_metrics()
	_expect(int(star_preview["price"]) == ledger.list_price("pine_lager"), "品鉴笺预计标价未计入精酿2星加成")
	_expect(is_equal_approx(float(star_preview["primary_attraction"]), ledger.attraction("pine_lager", int(star_preview["primary_tier"]))), "品鉴笺预计吸引率未计入精酿2星加成")
	_expect(bench._taste_compare.text.contains("精酿★2") and bench._taste_stamp._foil_burst > 0.0, "品鉴笺未显示精酿星级或未触发100分宗师金印星火")
	# M49: 品鉴笺已定稿/已存状态下「下一杯：XXX →」一键连调直通车核验
	var taste_next_btn := bench.find_child("TasteNextDrink", true, false) as Button
	_expect(taste_next_btn != null and taste_next_btn.visible and taste_next_btn.text.begins_with("下一杯："),
		"已定稿酒款在品鉴笺未展示一键连调下一杯按钮")
	if taste_next_btn != null:
		taste_next_btn.pressed.emit()
	await process_frame
	_expect(bench.active_overlay_name() == &"none" and bench.trial.drink_id() != "pine_lager" and ledger.rating(bench.trial.drink_id()) < 100,
		"点击品鉴笺下一杯连调按钮未收起品鉴笺或未切换至下一款待冲刺酒款: " + bench.trial.drink_id())
	bench.select_project("pine_lager")
	bench.stage.load_formula_to_workbench([3, 1, 1, 2], 0, 0, ledger.garnish("pine_lager"))
	bench.trial.strength = bench.trial.goal()
	bench.stage.cup_poured = true
	await process_frame

	# 11. 四级 Esc 层级验证：命名框失焦 -> 关闭弹层 -> 取消手中拖拽 -> 静息关闭窗口
	bench.open_tasting()
	await process_frame
	name_edit = bench.find_child("DrinkName", true, false) as LineEdit
	name_edit.grab_focus()
	_expect(name_edit.has_focus(), "命名框未获得焦点")
	_press_key(KEY_ESCAPE)
	await process_frame
	_expect(not name_edit.has_focus() and bench.active_overlay_name() == &"tasting", "一级 Esc 未先释放命名输入框焦点")
	_press_key(KEY_ESCAPE)
	await process_frame
	_expect(bench.active_overlay_name() == &"none" and is_instance_valid(win), "二级 Esc 未先收起展开文书")

	# 老玩家重进无新手小手打扰核验 + 三级 Esc 取消拖拽 + 四级 Esc 关窗
	_expect(not bench.stage.is_novice_guide_active(), "已有定稿记录的老玩家仍显示新手手势引导")
	await _snap_frame("18_veteran_clean_workbench")

	# M19: 试饮官三花多阶段实时工序贴士与窗外动态天气同步校验
	ledger.set_weather_mode(TavernProgress.WEATHER_RAIN)
	_expect(bench.stage.current_weather_id() == "rain", "调酒工作台窗外未同步微雨天气模式")
	bench.stage.queue_redraw()
	await process_frame
	ledger.set_weather_mode(TavernProgress.WEATHER_FIREFLY)
	_expect(bench.stage.current_weather_id() == "firefly", "调酒工作台窗外未同步萤火天气模式")
	ledger.set_weather_mode(TavernProgress.WEATHER_AUTO)
	bench.select_project("pine_lager")
	_click(bench.stage.item_center(&"calico_cat"))
	await process_frame
	_expect(bench.stage.last_coach_tip().contains("试饮官") and bench.stage.last_coach_tip().contains("松香拉格"),
		"点击试饮官三花未给出当前目标酒款的缺量工序贴士: " + bench.stage.last_coach_tip())
	bench.stage.load_formula_to_workbench([1, 0, 0, 0], 2, 0, 0, false, "pine_lager")
	_expect(bench.stage.calico_coach_tip().contains("误投") and bench.stage.calico_coach_tip().contains("月光金酒"),
		"误投基酒时试饮官贴士未准确提示换回目标基酒: " + bench.stage.calico_coach_tip())
	bench.stage.reset_workbench(false)
	bench.stage.clear_badges()
	await process_frame
	_button(whiskey, true)
	_move(whiskey + Vector2(36.0, 20.0), MOUSE_BUTTON_MASK_LEFT, Vector2(36.0, 20.0))
	_expect(bench.stage.has_active_gesture(), "拖拽手势未激活")
	_press_key(KEY_ESCAPE)
	await process_frame
	_expect(not bench.stage.has_active_gesture() and is_instance_valid(win), "三级 Esc 在拖拽中误关了整个工作台窗口")
	_press_key(KEY_ESCAPE)
	await process_frame
	_expect(not is_instance_valid(win), "四级 Esc 在静息态关闭工作台失败")

	# 12. 独立临时存档回读一致性校验
	if _temp_save_service != null:
		var loaded_disk := _temp_save_service.load_game()
		var disk_progress := TavernProgress.new()
		disk_progress.restore(loaded_disk, loaded_disk.get("tavern", {}).get("progress", {}))
		_expect(disk_progress.drink_name("golden_tide") == "暮金海岸" and disk_progress.garnish("golden_tide") == 2, "独立临时存档回读杯饰或命名不一致")
		_expect("goji_tonic" in disk_progress.menu and disk_progress.list_price("golden_tide") == ledger.list_price("golden_tide"), "独立临时存档回读菜单或标价不一致")
		_temp_save_service.free()

	if is_instance_valid(win):
		win.free()
	await process_frame

	# 13. 原生逐帧连续互动实机录制（20 FPS / 1.0x 实际速度，完整捕捉误投纠正、连续倒酒蓄满、摇晃停手与出杯品鉴）
	if _capture_enabled() and _record_continuous:
		await _record_continuous_demo()

	await create_timer(0.25).timeout
	print("调酒工作台测试结束，失败 %d 项。" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _record_step(frames_n: int = 1) -> void:
	for _f: int in maxi(1, frames_n):
		await process_frame
		await RenderingServer.frame_post_draw
		if _capture_enabled() and is_instance_valid(win):
			var img := win.get_texture().get_image()
			_cont_index += 1
			var cpath := _capture_dir.path_join("continuous_frames/cframe_%04d.jpg" % _cont_index)
			_expect(img.save_jpg(cpath, 0.94) == OK, "保存连续互动帧失败: " + cpath)


func _smooth_glide(from_pt: Vector2, to_pt: Vector2, frames_n: int, mask: int = 0) -> void:
	var prev := from_pt
	var total := maxi(1, frames_n)
	for i: int in range(1, total + 1):
		var u := float(i) / float(total)
		var eased := u * u * (3.0 - 2.0 * u)
		var cur := from_pt.lerp(to_pt, eased)
		_move(cur, mask, cur - prev)
		prev = cur
		await _record_step(1)


func _smooth_drag_drop(from_pt: Vector2, to_pt: Vector2, drag_frames: int = 11, settle_frames: int = 5) -> void:
	_button(from_pt, true)
	await _record_step(2)
	await _smooth_glide(from_pt, to_pt, drag_frames, MOUSE_BUTTON_MASK_LEFT)
	_button(to_pt, false)
	await _record_step(settle_frames)


func _record_continuous_demo() -> void:
	var demo_ledger := TavernProgress.new()
	demo_ledger.add_material("pine_bark", 2)
	win = DrinkWorkshop.open(root, demo_ledger, Callable(), "pine_lager")
	win.unfocusable = true
	win.position = Vector2i(-8000, -8000)
	bench = win.get_node("Workbench") as DrinkWorkshop
	await process_frame
	await process_frame

	var gin: Vector2 = bench.stage.item_center(&"spirit_0")
	var whiskey: Vector2 = bench.stage.item_center(&"spirit_2")
	var lemon: Vector2 = bench.stage.item_center(&"lemon_juice")
	var syrup: Vector2 = bench.stage.item_center(&"simple_syrup")
	var ice: Vector2 = bench.stage.item_center(&"ice_bucket")
	var jigger_pt: Vector2 = bench.stage.item_center(&"jigger")
	var spoon: Vector2 = bench.stage.item_center(&"bar_spoon")
	var undo_btn: Vector2 = bench.stage.item_center(&"undo_scoop")
	var shaker: Vector2 = bench.stage.item_center(&"shaker")
	var mouth := shaker + Vector2(0.0, -44.0)
	var lid: Vector2 = bench.stage.item_center(&"shaker_lid")
	var coupe: Vector2 = bench.stage.item_center(&"coupe_glass")

	# ==================== 第一路实测：零拖拽「全点击投料 + 手动看时机点击停手」完整出杯（松香拉格） ====================
	_move(gin)
	await _record_step(8)
	for _i: int in 3:
		_click(gin)
		await _record_step(6)
		await _smooth_glide(gin, jigger_pt, 6, 0)
		_click(jigger_pt)
		await _record_step(6)
		if _i < 2:
			await _smooth_glide(jigger_pt, gin, 6, 0)

	await _smooth_glide(jigger_pt, lemon, 6, 0)
	_click(lemon)
	await _record_step(5)
	await _smooth_glide(lemon, jigger_pt, 6, 0)
	_click(jigger_pt)
	await _record_step(5)

	await _smooth_glide(jigger_pt, syrup, 6, 0)
	_click(syrup)
	await _record_step(5)
	await _smooth_glide(syrup, jigger_pt, 6, 0)
	_click(jigger_pt)
	await _record_step(5)

	# 单击冰桶两次直接加 2 块老冰（不再卡在“仅提示拖冰”）
	await _smooth_glide(jigger_pt, ice, 6, 0)
	_click(ice)
	await _record_step(6)
	_click(ice)
	await _record_step(7)

	# 单击长柄吧勺开启自动旋搅 -> 冰镇温度计实时爬升至金星「停手!」-> 玩家手动单击停手获 100 分
	await _smooth_glide(ice, spoon, 7, 0)
	_click(spoon)
	var stir_guard := 0
	while bench.stage.is_click_timing_mix_active() and bench.stage.meter < float(bench.trial.goal() - 1) and stir_guard < 100:
		stir_guard += 1
		await _record_step(1)
	await _record_step(2)
	_click(shaker)
	await _record_step(8)
	_expect(bench.trial.quality() == 100, "连续录制第一路（全点击控时搅拌）未达满分: %d" % bench.trial.quality())

	await _smooth_glide(spoon, coupe, 8, 0)
	_click(coupe)
	await _record_step(24)
	bench.close_overlay()
	await _record_step(6)

	# ==================== 第二路实测：稀疏零中间移动拖放 + 常规拖拽 + 误投/过量退1份 + 摇和停手（金色潮汐） ====================
	bench.select_project("golden_tide")
	await _record_step(8)

	# 故意误投月光金酒入壶 -> 工序轨阻断在 1.纠错 -> 单击「退1份」恢复
	await _smooth_drag_drop(gin, mouth, 10, 14)
	await _smooth_glide(mouth, undo_btn, 8, 0)
	_click(undo_btn)
	await _record_step(10)

	# 前 2 份基酒与柠檬、冰桶采用「零中间移动事件」的稀疏拖放（按下->0个MouseMotion->壶口直接松开），第 3 份与过量纠偏演示连续拖拽
	_raw_window_button(whiskey, true, true)
	await _record_step(3)
	_raw_window_button(mouth, false, true)
	await _record_step(7)

	_raw_window_button(whiskey, true, true)
	await _record_step(3)
	_raw_window_button(mouth, false, true)
	await _record_step(7)

	await _smooth_glide(undo_btn, whiskey, 6, 0)
	await _smooth_drag_drop(whiskey, mouth, 9, 6)
	# 故意过量第 4 份（60/45ml）-> 点退1份回正
	await _smooth_glide(mouth, whiskey, 5, 0)
	await _smooth_drag_drop(whiskey, mouth, 8, 9)
	await _smooth_glide(mouth, undo_btn, 7, 0)
	_click(undo_btn)
	await _record_step(8)

	for _l: int in 3:
		_raw_window_button(lemon, true, true)
		await _record_step(2)
		_raw_window_button(mouth, false, true)
		await _record_step(5)
	for _s: int in 2:
		_raw_window_button(syrup, true, true)
		await _record_step(2)
		_raw_window_button(mouth, false, true)
		await _record_step(5)
	for _ic: int in 2:
		_raw_window_button(ice, true, true)
		await _record_step(2)
		_raw_window_button(mouth, false, true)
		await _record_step(6)

	# 单击摇杯盖封壶 + 连续往复摇晃至金星最佳区间松手 -> 出杯切换樱桃签核对总监客收益
	await _smooth_glide(undo_btn, lid, 7, 0)
	_click(lid)
	await _record_step(7)
	_button(shaker, true)
	var prev_shake := shaker + Vector2(22.0, -10.0)
	_move(prev_shake, MOUSE_BUTTON_MASK_LEFT, Vector2(22.0, -10.0))
	await _record_step(1)
	var shake_frames := 0
	while bench.stage.mixing and bench.stage.meter < float(bench.trial.goal() - 1) and shake_frames < 80:
		shake_frames += 1
		var ang := float(shake_frames) * 0.92
		var nxt := shaker + Vector2(sin(ang) * 52.0, -cos(ang * 2.0) * 20.0 - 12.0)
		_move(nxt, MOUSE_BUTTON_MASK_LEFT, nxt - prev_shake)
		prev_shake = nxt
		await _record_step(1)
	await _record_step(3)
	_button(prev_shake, false)
	await _record_step(8)
	_expect(bench.trial.quality() == 100, "连续录制第二路（稀疏拖放+摇和）未达满分: %d" % bench.trial.quality())

	await _smooth_glide(prev_shake, coupe, 8, 0)
	_click(coupe)
	await _record_step(24)
	var g2_btn := bench.find_child("Garnish2", true, false) as Button
	if g2_btn != null:
		var g2_center := g2_btn.get_global_rect().get_center()
		await _smooth_glide(coupe, g2_center, 9, 0)
		_click(g2_center)
		await _record_step(16)

	if is_instance_valid(win):
		win.free()
	await process_frame

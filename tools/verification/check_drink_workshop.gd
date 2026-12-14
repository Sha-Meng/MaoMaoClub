extends SceneTree

## 默认无窗口回归。使用普通渲染器并追加 -- --capture 可输出实机调酒工作台各状态画面。
var failures: Array[String] = []
var win: Window
var bench: DrinkWorkshop
var saves: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _expect(condition: bool, issue: String) -> void:
	if not condition:
		failures.append(issue)
		push_error(issue)


func _save() -> Error:
	saves += 1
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
	trial.garnish = 1
	_expect(progress.publish(trial, "改良版", true) and progress.materials.pine_bark == 2, "同分换杯饰不应消耗材料")
	_expect(progress.mix_seconds("pine_lager") > base_time and progress.menu_appeal(0, "") > base_appeal, "薄荷未增强吸引力或增加耗时")
	trial.garnish = 2
	_expect(progress.publish(trial, "改良版", true) and progress.mix_seconds("pine_lager") < base_time, "樱桃未加快制作")
	trial.choose("brass_steam")
	trial.doses.assign(trial.target().slice(1, 5))
	trial.strength = trial.goal()
	for key: String in TavernCatalog.MATERIAL_ORDER:
		progress.add_material(key, 100)
	_expect(not progress.publish(trial, "", true), "等级未到却能定稿")
	progress.business_xp = 1100
	for id: String in DrinkTrial.TARGETS:
		trial.choose(id)
		trial.doses.assign(trial.target().slice(1, 5))
		trial.strength = trial.goal()
		_expect(trial.quality() == 100 and trial.drink_id() == id, id + " 完美配比不可达")
		if id != "pine_lager":
			_expect(progress.publish(trial, "", true), "定稿失败 " + id)
	_expect(progress.recipes.size() == 21 and progress.menu.size() == 10, "菜单已满时未收录余下配方")
	_expect(not progress.set_on_menu("brass_steam", true), "超出菜单容量")
	var data := progress.to_data()
	var restored := TavernProgress.new()
	restored.restore({"business_xp": 1100}, data)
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


func _button(point: Vector2, down: bool) -> void:
	_move(point, 0 if down else MOUSE_BUTTON_MASK_LEFT)
	var click := InputEventMouseButton.new()
	click.position = point
	click.global_position = point
	click.button_index = MOUSE_BUTTON_LEFT
	click.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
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


func _capture(label: String) -> void:
	if DisplayServer.get_name() == "headless" or not OS.get_cmdline_user_args().has("--capture"):
		return
	await process_frame
	await RenderingServer.frame_post_draw
	_expect(win.get_texture().get_image().save_png("res://.work/research_%s.png" % label) == OK, "保存截图失败: " + label)


func _shake_until_goal() -> void:
	var center := bench.stage.item_center(&"shaker")
	_button(center, true)
	var start := center + Vector2(24.0, -12.0)
	_move(start, MOUSE_BUTTON_MASK_LEFT, Vector2(24.0, -12.0))
	_expect(bench.stage.mixing, "封盖拖动未进入摇杯混合状态")
	var prev := start
	var dir := 1.0
	var guard := 0
	while bench.stage.mixing and bench.stage.meter < float(bench.trial.goal() - 2) and guard < 160:
		guard += 1
		dir = -dir if guard % 3 == 0 else dir
		var nxt := center + Vector2(46.0 * dir, -26.0 * dir)
		_move(nxt, MOUSE_BUTTON_MASK_LEFT, nxt - prev)
		prev = nxt
		await process_frame
	await _capture("shake")
	_button(prev, false)
	_expect(not bench.stage.mixing and bench.trial.strength >= 0, "松开摇杯未完成融合")


func _stir_until_goal() -> void:
	var spoon := bench.stage.item_center(&"bar_spoon")
	var shaker := bench.stage.item_center(&"shaker")
	_button(spoon, true)
	_move(shaker, MOUSE_BUTTON_MASK_LEFT, shaker - spoon)
	var prev := shaker
	var guard := 0
	while bench.stage.meter < float(bench.trial.goal() - 2) and guard < 160:
		guard += 1
		var phase := float(guard) * 0.65
		var nxt := shaker + Vector2(sin(phase) * 28.0, cos(phase) * 10.0)
		_move(nxt, MOUSE_BUTTON_MASK_LEFT, nxt - prev)
		prev = nxt
		await process_frame
	_button(prev, false)
	_expect(bench.trial.method == 0 and bench.trial.strength >= 0, "长柄吧勺搅拌未生效")


func _run() -> void:
	Engine.max_fps = 60
	_domain()
	for issue: String in CatBarAssetValidator.new().validate():
		_expect(false, issue)
	root.position = Vector2i(-8000, -8000)
	var ledger := TavernProgress.new()
	win = DrinkWorkshop.open(root, ledger, _save)
	bench = win.get_node("Workbench") as DrinkWorkshop
	await process_frame
	await process_frame
	_expect(win == DrinkWorkshop.open(root, ledger, _save), "同一入口出现多个研发台")
	_expect(bench.trial.is_empty_cup() and bench.active_overlay_name() == &"none", "工作台未以静息空壶启动")
	await _capture("start")

	# 1. 鼠标移上去仅显示物件名称，不弹出页面
	var whiskey := bench.stage.item_center(&"spirit_2")
	_move(whiskey)
	await create_timer(0.16).timeout
	_expect(bench.stage.hovered_item_name() == "落日威士忌" and bench.active_overlay_name() == &"none", "悬停未仅显示名称")
	await _capture("hover")

	# 2. 长按 Q 弹弹出物件介绍页面
	_button(whiskey, true)
	await create_timer(0.50).timeout
	_button(whiskey, false)
	_expect(bench.active_overlay_name() == &"inspect" and bench.inspected_item_id() == &"spirit_2", "长按未弹出介绍页面")
	await create_timer(0.22).timeout
	await _capture("inspect")
	_click(Vector2(30.0, 30.0))
	await process_frame
	_expect(bench.active_overlay_name() == &"none", "点击外部未关闭介绍页面")

	# 3. 实体拖拽：直接倒基酒 + 双头量酒器精量转倒 + 柠檬汁 + 糖浆 + 夹冰入壶
	var shaker := bench.stage.item_center(&"shaker")
	var jigger := bench.stage.item_center(&"jigger")
	_drag(whiskey, shaker)
	_drag(whiskey, shaker)
	_drag(whiskey, jigger)
	_expect(bench.stage.is_jigger_filled(), "量酒器未承接基酒")
	_drag(jigger, shaker)
	_expect(bench.trial.spirit == 2 and bench.trial.doses[0] == 3, "基酒倾倒与量酒器转倒剂量不符")

	var lemon := bench.stage.item_center(&"lemon_juice")
	var syrup := bench.stage.item_center(&"simple_syrup")
	var ice := bench.stage.item_center(&"ice_bucket")
	for _i: int in 3:
		_drag(lemon, shaker)
	for _i: int in 2:
		_drag(syrup, shaker)
	for _i: int in 2:
		_drag(ice, shaker)
	_expect(bench.trial.doses == [3, 3, 2, 2], "辅料与冰块拖拽投料不符: " + str(bench.trial.doses))

	# 4. 拖上摇杯盖封盖，点击并晃动摇杯混合
	_drag(bench.stage.item_center(&"shaker_lid"), shaker)
	_expect(bench.stage.is_sealed() and bench.trial.method == 1, "摇杯盖封盖未生效")
	await _shake_until_goal()
	_expect(bench.trial.quality() >= 95, "摇杯混合后的评分过低: %d" % bench.trial.quality())
	_expect(ledger.recipes.size() == 1 and saves == 0, "未定稿前不应修改进度")

	# 5. 出杯倾倒 -> 拖放薄荷杯饰到品鉴杯 -> 按出品铃品鉴命名并定稿上架
	_click(bench.stage.item_center(&"coupe_glass"))
	await create_timer(0.95).timeout
	_expect(bench.stage.cup_poured and bench.active_overlay_name() == &"tasting", "出杯后未自动弹出品鉴卡")
	bench.close_overlay()
	await process_frame
	_drag(bench.stage.item_center(&"garnish_1"), bench.stage.item_center(&"coupe_glass"))
	_expect(bench.trial.garnish == 1, "拖拽杯饰到品鉴杯未生效")
	_click(bench.stage.item_center(&"service_bell"))
	await create_timer(0.24).timeout
	_expect(bench.active_overlay_name() == &"tasting", "出品铜铃未唤起品鉴卡")
	(bench.find_child("DrinkName", true, false) as LineEdit).text = "暮金海岸"
	await _capture("taste")
	var publish_btn := bench.find_child("Publish", true, false) as Button
	_click(publish_btn.get_global_rect().get_center())
	_expect(ledger.menu.has("golden_tide") and saves == 1 and ledger.drink_name("golden_tide") == "暮金海岸", "定稿上架未生效")
	_expect(ledger.garnish("golden_tide") == 1, "杯饰未保存")
	_click(publish_btn.get_global_rect().get_center())
	_expect(saves == 1, "重复提交")
	bench.close_overlay()
	await process_frame

	# 6. 点击台面今日菜单立牌下架旧酒
	_click(bench.stage.item_center(&"menu_board"))
	await create_timer(0.22).timeout
	_expect(bench.active_overlay_name() == &"menu", "今日菜单立牌未打开")
	await _capture("menu")
	var camp_btn := bench.find_child("Menu_camp_ale", true, false) as Button
	_click(camp_btn.get_global_rect().get_center())
	_expect(ledger.menu == ["golden_tide"], "下架旧酒失败")
	bench.close_overlay()
	await process_frame

	# 7. 点击台面皮革研发图鉴本，选择松香拉格并用长柄吧勺搅拌完成研发
	_click(bench.stage.item_center(&"recipe_book"))
	await create_timer(0.22).timeout
	_expect(bench.active_overlay_name() == &"book", "皮革研发图鉴未打开")
	await _capture("catalog")
	var pine_btn := bench.find_child("Trial_pine_lager", true, false) as Button
	_click(pine_btn.get_global_rect().get_center())
	await process_frame
	_expect(bench.trial.project == "pine_lager" and bench.active_overlay_name() == &"none", "图鉴未开启材料试调")

	var gin := bench.stage.item_center(&"spirit_0")
	for _i: int in 3:
		_drag(gin, shaker)
	_drag(lemon, shaker)
	_drag(syrup, shaker)
	_drag(ice, shaker)
	_drag(ice, shaker)
	await _stir_until_goal()
	_click(bench.stage.item_center(&"coupe_glass"))
	await create_timer(0.95).timeout
	publish_btn = bench.find_child("Publish", true, false) as Button
	_click(publish_btn.get_global_rect().get_center())
	_expect(not ledger.recipes.has("pine_lager"), "缺少材料时意外解锁")
	ledger.add_material("pine_bark", 2)
	await process_frame
	_click(publish_btn.get_global_rect().get_center())
	_expect(ledger.recipes.has("pine_lager") and ledger.materials.pine_bark == 0, "营业入库后未自动允许定稿")

	# 8. Esc 先收起弹窗，再按 Esc 关闭工作台窗口
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	win.push_input(esc, true)
	await process_frame
	_expect(bench.active_overlay_name() == &"none" and is_instance_valid(win), "首次 Esc 未先收起弹窗")
	win.push_input(esc, true)
	await process_frame
	_expect(not is_instance_valid(win) and ledger.recipes.size() == 3, "无弹窗时 Esc 关闭工作台失败")
	if is_instance_valid(win):
		win.free()
	await create_timer(0.3).timeout
	print("调酒工作台测试结束，失败 %d 项。" % failures.size())
	quit(0 if failures.is_empty() else 1)

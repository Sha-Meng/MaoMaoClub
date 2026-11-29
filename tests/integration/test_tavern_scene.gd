extends RefCounted


func run(test: SceneTree) -> void:
	var before: int = test.failures.size()
	var save: SaveService = SaveService.new()
	save.save_path = "user://tavern_test_isolated.cfg"
	test.root.add_child(save)
	var window_controller: DesktopWindowController = DesktopWindowController.new()
	test.root.add_child(window_controller)
	var scene: TavernLoopController = preload("res://features/tavern_loop/tavern_loop.tscn").instantiate() as TavernLoopController
	test.root.add_child(scene)
	scene.setup(save, window_controller, save.make_default_save())
	await test.process_frame
	scene.set_process(false)
	scene.world.set_process(false)
	test.check(scene.world != null and scene.hud != null, "完整场景有世界与 HUD")
	test.check(scene.world.art.frames.size() == 9, "九个人物体型均有运行时图集")
	for id: String in CastCatalog.all_ids():
		var regions: Array = scene.world.art.frames[id]
		test.check(regions.size() == 6, "每位人物六种基础姿势: " + id)
	# 上岗的是抽取到的任意体型，三只猫都要从站姿切换为持物工作姿势。
	for body: String in CastCatalog.STAFF_IDS:
		var worker := TavernPerson.new()
		worker.profile_id = body
		worker.state = "working"
		worker.action = "mix_drink"
		var shake := scene.world.art.pose_for(worker)
		test.check(not scene.world.art.uses_walk_animation(worker), "调酒手势进入工作图集: " + body)
		worker.action = "pour_drink"
		test.check(not scene.world.art.uses_walk_animation(worker) and scene.world.art.pose_for(worker) != shake, "倒酒独立于摇壶: " + body)
	var neon := TavernArt.NEON.get_image()
	test.check(neon.get_size() == Vector2i(TavernLayout.SHOP_SIZE) and neon.get_used_rect().has_area(), "灯管与立面像素一一对应")
	test.check(neon.get_pixel(220, 100).a == 0.0 and neon.get_pixel(220, 155).a == 0.0, "服务窗口与柜面保持独立遮挡")
	# 开张：摆桌 + 上岗，再推进营业。
	while scene.simulation.stored_table_sets() > 0 and not scene.simulation.place_table_set().is_empty():
		pass
	var best: TavernCat = scene.simulation.progress.cats[0]
	for cat: TavernCat in scene.simulation.progress.cats:
		if cat.craft > best.craft:
			best = cat
	scene.simulation.assign_cat(best.uid, "bar_0")
	var balance: int = scene.simulation.progress.coins
	scene.simulation.advance(180.0)
	test.check(scene.simulation.progress.coins > balance or scene.simulation.progress.served_total > 0, "场景接线后可自动营业")
	scene.hud.set_panel_open(true)
	test.check(scene.hud.panel_open, "酒摊面板可展开")
	(scene.hud.find_child("Tab建造", true, false) as Button).pressed.emit()
	test.check(scene.world.edit_mode, "建造页签进入建造模式")
	(scene.hud.find_child("Tab酒单", true, false) as Button).pressed.emit()
	test.check(scene.hud.find_child("Tab研发", true, false) != null, "面板提供研发页签")
	(scene.hud.find_child("Tab猫猫", true, false) as Button).pressed.emit()
	(scene.hud.find_child("Tab经营", true, false) as Button).pressed.emit()
	test.check(scene.hud.find_child("Quit", true, false) != null, "经营页提供保存退出")
	scene.hud.set_panel_open(false)
	test.check(not scene.world.edit_mode, "关闭面板结束建造模式")
	var snapshot: Dictionary = scene.make_save_snapshot()
	test.check(save.save_game(snapshot) == OK, "检查点可写入隔离存档")
	var loaded: Dictionary = save.load_game()
	test.check(int(loaded["coins"]) == scene.simulation.progress.coins and loaded.has("tavern"), "真实文件往返保留经济与布局")
	var tavern_data: Dictionary = loaded["tavern"] as Dictionary if loaded["tavern"] is Dictionary else {}
	test.check(int(tavern_data.get("schema", 0)) == TavernSimulation.SCHEMA, "桌面检查点 schema 为 3")
	scene.hud.set_panel_open(true)
	(scene.hud.find_child("Tab经营", true, false) as Button).pressed.emit()
	var quit_calls: Array[int] = []
	scene.quit_requested.connect(func() -> void: quit_calls.append(1))
	(scene.hud.find_child("Quit", true, false) as Button).pressed.emit()
	test.check(quit_calls.size() == 1, "保存退出按钮正确转发")
	# 视口拖猫
	scene.hud.set_panel_open(false)
	scene.world.edit_mode = false
	scene.simulation = TavernSimulation.new(137)
	scene.world.simulation = scene.simulation
	scene.simulation.auto_spawn = false
	var cat_id: String = scene.simulation.cat_ids()[0]
	var cat_person: TavernPerson = scene.simulation.people[cat_id] as TavernPerson
	var initial: Vector2 = cat_person.position
	var click_point: Vector2 = scene.world.object_bounds(cat_id).get_center()
	var clicks: Array[String] = []
	scene.world.object_clicked.connect(func(id: String) -> void: clicks.append(id))
	_pointer(test, click_point, true)
	_motion(test, click_point + Vector2(2.0, 0.0))
	test.check(scene.simulation.dragged_object.is_empty(), "小于阈值的移动不是拖动")
	_pointer(test, click_point + Vector2(2.0, 0.0), false)
	test.check(clicks.has(cat_id), "单击猫产生点击事件")
	var click_count: int = clicks.size()
	_pointer(test, click_point, true)
	_motion(test, click_point + Vector2(60.0, -20.0))
	test.check(scene.simulation.dragged_object == cat_id, "超过阈值由真实视口输入启动拖动")
	_pointer(test, click_point + Vector2(60.0, -20.0), false)
	test.check(clicks.size() == click_count, "拖动释放不误触单击")
	test.check(cat_person.position.distance_to(initial) > 20.0 and not cat_person.dragging, "视口拖动完成并清理锁定")
	test.check(cat_person.position.y == TavernLayout.GROUND, "真实斜向拖动不会改变 Y")
	for texture: Texture2D in TavernArt.SHEETS:
		test.check(texture.get_image().detect_alpha() != Image.ALPHA_NONE, "运行图集保留透明 alpha")
	scene.free()
	window_controller.free()
	save.free()
	test.case_done("场景、资源、HUD、存档集成", before)
	before = test.failures.size()
	var main: Node = preload("res://app/main.tscn").instantiate()
	main.save_path = "user://maomao_main_entry_test.cfg"
	main.session_port = 44331
	test.root.add_child(main)
	for _frame: int in range(12):
		await test.process_frame
	var actual_loop: TavernLoopController = _find_loop(main)
	test.check(actual_loop != null and actual_loop.simulation != null
		and actual_loop.simulation.progress.cats.size() >= 3, "正式主入口加载完整酒馆")
	if actual_loop != null:
		actual_loop.set_process(false)
		actual_loop.simulation.advance(20.0)
		test.check(main.save_before_quit() == OK, "正式主入口退出前保存成功")
		var service: SaveService = main.get_node("SaveService") as SaveService
		test.check(int(service.load_game()["coins"]) == actual_loop.simulation.progress.coins, "主入口保存的是当前完整营业状态")
		service.save_path = "user://does_not_exist/maomao_never.cfg"
		test.check(main.save_before_quit() != OK, "保存失败返回错误且不退出")
	main.free()
	test.case_done("正式启动入口及退出保存", before)


func _find_loop(root: Node) -> TavernLoopController:
	if root is TavernLoopController:
		return root as TavernLoopController
	for child: Node in root.get_children():
		var found: TavernLoopController = _find_loop(child)
		if found != null:
			return found
	return null


func _pointer(test: SceneTree, point: Vector2, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	test.root.push_input(event, true)


func _motion(test: SceneTree, point: Vector2) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	test.root.push_input(event, true)

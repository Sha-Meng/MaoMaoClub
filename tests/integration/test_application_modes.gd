extends SceneTree

const MAIN_SCENE: PackedScene = preload("res://app/main.tscn")
const SAVE_PATH: String = "user://integration_modes_test.cfg"

var assertions: int = 0
var failures: Array[String] = []
var _door_viewport: SubViewport


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_clean_save()
	_test_partition_round_trip()
	_test_legacy_cat_bar()
	_clean_save()
	await _test_main_modes()
	_clean_save()
	await _test_guest_door()
	_clean_save()
	print("Application integration: %d assertions, %d failures" % [assertions, failures.size()])
	quit(0 if failures.is_empty() else 1)


func _test_partition_round_trip() -> void:
	var service: SaveService = SaveService.new()
	service.save_path = SAVE_PATH
	var desktop: Dictionary = {"coins": 17, "tavern": {"layout": {"shop_x": 400}},
		"window_position": Vector2i(70, 90), "window_size": Vector2i(768, 224), "window_layout_version": 2}
	_check(service.save_game(desktop) == OK, "桌面检查点写入成功")
	var phone: WechatService = WechatService.new()
	phone.send_player_message(&"worker_cat", "你好")
	var cat_bar: Dictionary = {"coins": 29, "bartending": {"active": true, "session_id": "integration"},
		"wechat": phone.to_save_data(), "content_unlocks": {"test_marker": 7},
		"cat_bar_window_position": Vector2i(200, 180), "cat_bar_window_size": Vector2i(1200, 675)}
	_check(service.save_game(cat_bar) == OK, "调酒分区写入成功")
	var restored: Dictionary = service.load_game()
	_check(restored["tavern"] == desktop["tavern"], "保存调酒不会清空桌面布局和经营检查点")
	_check(restored["window_position"] == desktop["window_position"], "调酒不覆盖桌面窗口位置")
	_check(restored["window_size"] == Vector2i(768, 224), "桌面缩放尺寸不被 540 高画布覆盖")
	_check(restored["coins"] == 29, "共享经济采用最近一次保存的值")
	_check(service.save_game({"coins": 31, "tavern": {"layout": {"shop_x": 500}}}) == OK, "返回桌面保存成功")
	restored = service.load_game()
	for key: String in ["bartending", "wechat", "content_unlocks", "cat_bar_window_position", "cat_bar_window_size"]:
		_check(restored[key] == cat_bar[key], "桌面保存保留调酒分区：" + key)
	var broken: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	broken.store_string("invalid config [")
	broken.close()
	restored = service.load_game()
	_check(service.recovered_from_backup, "损坏主存档从有效备份恢复")
	_check(restored["bartending"] == cat_bar["bartending"] and restored["tavern"] == desktop["tavern"], "备份同时包含两种模式进度")
	service.free()


func _test_legacy_cat_bar() -> void:
	_clean_save()
	var legacy: ConfigFile = ConfigFile.new()
	legacy.set_value("meta", "save_version", 2)
	for key: String in ["coins", "business_xp", "served_customers_total"]:
		legacy.set_value("economy", key, 5)
	legacy.set_value("window", "position", Vector2i(50, 60))
	legacy.set_value("window", "size", Vector2i(1000, 600))
	legacy.set_value("cat_bar", "bartending", {"active": true})
	legacy.set_value("phone", "wechat", "damaged")
	_check(legacy.save(SAVE_PATH) == OK, "旧主分支 v2 测试文件写入")
	var service: SaveService = SaveService.new()
	service.save_path = SAVE_PATH
	var restored: Dictionary = service.load_game()
	_check(restored["coins"] == 5 and restored["bartending"]["active"], "旧 v2 经济与调酒数据保留")
	_check(restored["cat_bar_window_position"] == Vector2i(50, 60), "旧调酒窗口迁移到专用分区")
	_check(restored["cat_bar_window_size"] == Vector2i(1000, 600), "旧调酒尺寸迁移")
	_check(restored["window_size"] == Vector2i(960, 280), "迁移不会将桌面窗口拉高")
	_check(restored["wechat"] is Dictionary, "损坏手机分区独立回退")
	service.free()


func _test_main_modes() -> void:
	var main: Node = MAIN_SCENE.instantiate()
	main.save_path = SAVE_PATH
	main.session_port = 44339
	root.add_child(main)
	await process_frame
	_check(main.has_node("TavernLoop") and not main.has_node("CatBar"), "默认入口只装配桌面营业")
	var loop: TavernLoopController = main.get_node("TavernLoop") as TavernLoopController
	loop.set_process(false)
	loop.simulation.advance(12.0)
	_check(main.save_before_quit() == OK, "桌面入口保存成功")
	var service: SaveService = main.get_node("SaveService") as SaveService
	var checkpoint: Dictionary = service.load_game()["tavern"]
	_check(Engine.max_fps == 30 and root.content_scale_size == Vector2i(960, 280), "桌面保持 30 FPS 与紧凑画布")
	main.free()
	main = MAIN_SCENE.instantiate()
	main.save_path = SAVE_PATH
	main.session_port = 44339
	main.cat_bar_enabled = true
	root.add_child(main)
	await process_frame
	_check(main.has_node("CatBar") and not main.has_node("TavernLoop"), "显式入口只装配调酒场景")
	_check(Engine.max_fps == 60 and root.content_scale_size == Vector2i(960, 540), "调酒恢复 60 FPS 与完整画布")
	var cat_bar: CatBarController = main.get_node("CatBar") as CatBarController
	_check(cat_bar.open_phone() and cat_bar.is_phone_visible(), "主入口下手机仍可打开")
	cat_bar.get_wechat_service().send_player_message(&"worker_cat", "你好")
	cat_bar.close_phone()
	_check(main.save_before_quit() == OK, "调酒入口保存成功")
	service = main.get_node("SaveService") as SaveService
	_check(service.load_game()["tavern"] == checkpoint, "真实主入口切换保留桌面营业检查点")
	var phone_snapshot: Dictionary = service.load_game()["wechat"]
	service.save_path = "user://missing_integration_directory/unwritable.cfg"
	_check(main.save_before_quit() != OK and main.is_inside_tree(), "调酒保存失败返回错误并保留场景")
	main.free()
	main = MAIN_SCENE.instantiate()
	main.save_path = SAVE_PATH
	main.session_port = 44339
	root.add_child(main)
	await process_frame
	_check(main.save_before_quit() == OK, "再次进入桌面可以正常保存")
	service = main.get_node("SaveService") as SaveService
	_check(service.load_game()["wechat"] == phone_snapshot, "真实模式往返不删除聊天记录")
	main.free()


func _test_guest_door() -> void:
	var app := MAIN_SCENE.instantiate() as MaoMaoApplication
	app.save_path = SAVE_PATH
	app.session_port = 0
	# 原生窗口仍由应用切换。独立视口接收测试指针，不依赖系统光标位置。
	_door_viewport = SubViewport.new()
	_door_viewport.size = Vector2i(TavernLayout.SIZE)
	root.add_child(_door_viewport)
	_door_viewport.notify_mouse_entered()
	_door_viewport.add_child(app)
	await process_frame
	var loop := app.get_node("TavernLoop") as TavernLoopController
	var world := loop.world
	var door := world.object_bounds(TavernWorldView.INTERIOR_DOOR)
	var sign := door.position + Vector2(door.size.x * 0.5, 8)
	_tap(world.counter_surface_position() + Vector2(0, 10))
	_check(loop.hud.panel_open, "点击窗下柜面打开经营面板")
	loop.hud.set_panel_open(false)
	_button(sign, true)
	var motion := InputEventMouseMotion.new()
	motion.position = sign + Vector2(18, 0)
	motion.global_position = motion.position
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	_door_viewport.push_input(motion, true)
	_button(sign, false)
	await process_frame
	_check(app.get_node_or_null("TavernLoop") == loop, "拖过门再松开不会误入内场")

	world.edit_mode = true
	_button(sign, true)
	_door_viewport.push_input(motion, true)
	_button(motion.position, false)
	world.edit_mode = false
	_check(world.object_bounds(TavernWorldView.INTERIOR_DOOR).position == door.position + Vector2(18, 0), "摆放模式可从门牌拖动建筑")
	sign += Vector2(18, 0)
	var placement := loop.simulation.layout.shop_position()
	loop.simulation.auto_spawn = false
	var guest := loop.simulation.spawn_guest("customer_fox")
	loop.simulation.advance(8.0)
	var order_id := guest.order_id
	_check(order_id > 0 and loop.simulation.orders.has(order_id), "进门前外场已有顾客订单")
	loop.simulation.coins = 39
	app.save_service.save_path = "user://missing_integration_directory/door.cfg"
	_tap(sign)
	await process_frame
	_check(app.get_node_or_null("TavernLoop") == loop and loop.hud.panel_open, "进门保存失败时提示并保留外场")

	app.save_service.save_path = SAVE_PATH
	loop.hud.set_panel_open(false)
	_tap(sign)
	_tap(sign)
	await process_frame
	var bar := app.get_node_or_null("CatBar") as CatBarController
	_check(bar != null and not app.has_node("TavernLoop") and Engine.max_fps == 60, "连续点击客门只进入一个正式内场")
	if bar == null:
		_door_viewport.free()
		return
	_check(bar.get_economy().coins == 39 and root.content_scale_size == Vector2i(960, 540), "进门交接经济和内场窗口")
	_door_viewport.size = root.content_scale_size
	var exterior := bar.get_node("%ExteriorDoor") as Button
	_check(bar.open_phone() and not exterior.is_visible_in_tree(), "手机独占输入时收起回外场入口")
	bar.close_phone()
	var station := bar.get_bartending_station()
	_check(station.simulate_drop_for_test(&"moon_gin", &"jigger").success, "通过客门进入后可以直接量酒")
	var draft := station.get_session().to_save_data()
	_tap(exterior.get_global_rect().get_center())
	await process_frame
	loop = app.get_node_or_null("TavernLoop") as TavernLoopController
	_check(loop != null and not app.has_node("CatBar") and Engine.max_fps == 30, "点击回外场恢复桌面营业窗口")
	if loop != null:
		_door_viewport.size = root.content_scale_size
		_check(root.content_scale_size == Vector2i(960, 280) and loop.simulation.layout.shop_position() == placement, "恢复外场画布和移动后的店铺")
		_check(loop.simulation.orders.has(order_id) and loop.simulation.coins == 39, "恢复原顾客订单且往返没有重复发奖")
		_tap(sign)
		await process_frame
		bar = app.get_node_or_null("CatBar") as CatBarController
		_check(bar != null and bar.get_bartending_station().get_session().to_save_data() == draft, "再次进门继续离开时量好的同一杯酒")
		if bar != null:
			app.save_service.save_path = "user://missing_integration_directory/door.cfg"
			bar.exterior_requested.emit()
			await process_frame
			_check(app.get_node_or_null("CatBar") == bar and app.save_service.last_error != OK, "回外场写盘失败时保留内场草稿")
			app.save_service.save_path = SAVE_PATH
	_door_viewport.free()
	await process_frame


func _tap(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	_door_viewport.push_input(motion, true)
	_button(point, true)
	_button(point, false)


func _button(point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	_door_viewport.push_input(event, true)


func _clean_save() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		var path: String = SAVE_PATH + suffix
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _check(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures.append(message)
		push_error(message)

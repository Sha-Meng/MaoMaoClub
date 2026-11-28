extends SceneTree

const MAIN_SCENE: PackedScene = preload("res://app/main.tscn")
const SAVE_PATH: String = "user://integration_modes_test.cfg"

var assertions: int = 0
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_clean_save()
	_test_partition_round_trip()
	_test_legacy_cat_bar()
	_clean_save()
	await _test_main_modes()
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

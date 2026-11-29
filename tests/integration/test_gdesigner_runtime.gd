extends SceneTree

const MAIN: PackedScene = preload("res://app/main.tscn")
const STATION: PackedScene = preload("res://features/cat_bar/bartending/presentation/bartending_station.tscn")
var _checks: int = 0
var _failures: Array[String] = []
var _folder: String


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_folder = "user://framework_test_" + Crypto.new().generate_random_bytes(8).hex_encode()
	DirAccess.make_dir_recursive_absolute(_folder)
	_test_desktop_layout()
	_test_counter_and_guide()
	await _test_mode_lifecycle()
	for suffix: String in ["", ".bak", ".tmp"]:
		var file := _folder.path_join("session.cfg") + suffix
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	DirAccess.remove_absolute(_folder)
	print("GdesignerTools 运行时：%d 项断言，%d 项失败" % [_checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)


func _test_desktop_layout() -> void:
	var level := TavernLayout.DEFAULT_LEVEL.duplicate(true) as GDLevelSceneRes
	var table_set := level.editor_try_get_placement(10001)["inst"] as GDPlacementInstanceRes
	table_set.position = Vector3(1227, 70, 0)
	table_set.display_name = "改名后的桌椅落位"
	var model := TavernSimulation.new(12, level)
	var id := model.place_table_set()
	var x := model.layout.shop_left + 670.0
	_check(not id.is_empty() and is_equal_approx(model.layout.sets[id]["x"], x), "首套桌椅跟随关卡落位")
	model.begin_drag(id, true)
	model.drag_to(Vector2(x + 40, TavernLayout.GROUND))
	model.end_drag()
	var saved := model.to_snapshot()
	var fresh := TavernSimulation.new(12, level)
	var fresh_id := fresh.place_table_set()
	_check(is_equal_approx(fresh.layout.sets[fresh_id]["x"], x), "新营业使用当前关卡")
	fresh.restore(saved)
	_check(is_equal_approx(fresh.layout.sets[id]["x"], x + 40), "玩家布局优先")
	level.placements.append(table_set)
	_check(not TavernLayout.validate_level(level).is_empty(), "拒绝重复的关卡实例编号")


func _test_counter_and_guide() -> void:
	var station := STATION.instantiate() as BartendingStation
	station.content_catalog = station.content_catalog.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as CatBarContentCatalog
	var layout := station.content_catalog.station_layout
	var bottle := layout.counter_level.editor_try_get_placement(10000)["inst"] as GDPlacementInstanceRes
	bottle.position = Vector3(239, 57, 0)
	station.drag_instructions = station.drag_instructions.duplicate(true) as GDGuideGraphRes
	for atom: GDGuideAtoms.GuideAtom in station.drag_instructions.atoms:
		if atom is GDGuideAtoms.WeakGuideAtom and atom.display_name == "原料":
			(atom as GDGuideAtoms.WeakGuideAtom).set_text("测试提示：{item} → {target}")
	root.add_child(station)
	var item := station.get_node("Item_moon_gin") as DiegeticDragItem
	_check(item.home_position == Vector2(239, 57), "酒瓶从关卡读取拾取位置")
	_check(station.begin_drag_for_test(&"moon_gin"), "通过正式输入路径拿起酒瓶")
	var hint := station.get_node("Instruction") as Label
	_check(hint.text.begins_with("测试提示：") and hint.text.ends_with("量酒器"), "引导图分支与文本插值")
	station.cancel_drag_for_test()
	_check(item.position == item.home_position and hint.text == "拖拽吧台物件开始调酒", "松手后归位并恢复起始提示")
	var registry := CatBarContentRegistry.new()
	registry.build(station.content_catalog)
	var old_drink := DrinkResult.from_save_data({"recipe_id": "moonlit_meow", "glass_id": "coupe_glass", "appearance": {"liquid_amount_ml": 60.0}}, registry)
	_check(old_drink != null and old_drink.appearance[&"liquid_amount_ml"] == 60.0, "读取旧存档中的普通字典与字符串外观字段")
	station.free()


func _test_mode_lifecycle() -> void:
	var app := MAIN.instantiate() as MaoMaoApplication
	app.save_path = _folder.path_join("session.cfg")
	app.session_port = 0
	root.add_child(app)
	await process_frame
	var mode := GDGameMode.current
	_check(mode != null and mode.current_state_key == &"desktop", "正式启动器进入默认状态")
	if mode == null or not app.has_node("TavernLoop"):
		app.free()
		return
	var validation := GDGameModeValidation.load_checked(app.config_path)
	_check(validation.ok and validation.validation.warnings.is_empty(), "游戏进程资源通过插件预检")
	var locator := GDCoreServices.get_locator()
	var session_serial := _serial(mode, "global")
	var tavern := app.get_node("TavernLoop") as TavernLoopController
	var before := tavern.simulation.clock
	mode.machine.tick_update(0.2)
	_check(is_equal_approx(tavern.simulation.clock - before, 0.2) and not tavern.is_processing(), "框架每次更新只推进一次营业")
	paused = true
	before = tavern.simulation.clock
	await process_frame
	await process_frame
	_check(tavern.simulation.clock == before, "树暂停时停止营业")
	paused = false

	var coins := tavern.simulation.progress.coins + 37
	tavern.simulation.progress.coins = coins
	var original_save := app.save_service
	var blocked_temp := app.save_path + ".tmp"
	DirAccess.make_dir_absolute(blocked_temp)
	_check(app.save_before_quit() != OK and app.is_inside_tree(), "写入失败保留本次营业")
	var switched := mode.execute_debug_command("switch_state", {"key": "cat_bar"})
	_check(switched.ok and not tavern.is_inside_tree() and not app.has_node("TavernLoop"), "运行监控切换时移除旧场景")
	var bar := app.get_node("CatBar") as CatBarController
	_check(bar.get_economy().coins == coins, "调试强制切换也保留未写入的经济")
	DirAccess.remove_absolute(blocked_temp)
	_check(app.save_before_quit() == OK and not original_save.load_game()["tavern"].is_empty(), "可写后一次保存补齐两个分区")
	_check(app.save_service == original_save and _serial(mode, "global") == session_serial, "跨状态共用同一全局模块和存档服务")
	_check(root.content_scale_size == Vector2i(960, 540) and Engine.max_fps == 60, "切换酒吧恢复窗口配置")
	_check_native_window(false)
	var station := bar.get_bartending_station()
	station.animal_action = station.animal_action.duplicate(true) as GDSkillRes
	for clip: GDSkillClips.SkillClip in GDSkillRuntime.SkillRunner.build_dispatch_order(station.animal_action):
		if (clip as GDSkillClips.PlayAnimationClip).state_name == "finish":
			clip.start_ms = 3000
	station.animal_action.set_duration(3000)
	station.begin_drag_for_test(&"worker_cat")
	station.finish_active_drag_on_target_for_test()
	mode.machine.tick_update(2.0)
	_check(station.is_animal_sequence_playing(), "修改技能结束时刻后继续占用动物")
	mode.machine.tick_update(1.01)
	_check(not station.is_animal_sequence_playing() and not station.is_scene_source_displaced(&"worker_cat"), "技能时间轴驱动原位恢复")

	bar.get_wechat_service().send_player_message(&"worker_cat", "换班")
	var history := bar.get_wechat_service().to_save_data()
	var drink := _make_drink(station)
	_check(drink.success and station.get_session().state == BartendingSessionState.State.READY_TO_SERVE, "取得尚未送达的正式成品")
	var old_business: Object = locator.resolve(MaoGameServices.CAT_BAR_BUSINESS)
	_check(mode.restart_state(), "运行监控重启营业状态")
	bar = app.get_node("CatBar") as CatBarController
	_check(bar.business != old_business and bar.get_mode() == CatBarModeController.Mode.SERVING, "重建业务服务并重新派送在途成品")
	_check(bar.get_wechat_service().to_save_data() == history, "重启保留聊天记录")
	await create_timer(2.8).timeout
	_check(bar.get_economy().served_customers_total == 1 and bar.get_economy().coins > coins, "恢复后仅结算一次")
	var earned := bar.get_economy().coins
	_check(mode.apply_config(app.config_path, mode.config_digest) == OK, "插件校验摘要后重新应用磁盘配置")
	bar = app.get_node("CatBar") as CatBarController
	_check(mode.current_state_key == &"cat_bar" and bar.get_economy().coins == earned and bar.get_economy().served_customers_total == 1, "应用后恢复当前模式且不重复发奖")
	_check(mode.switch_state(&"desktop"), "返回桌面")
	tavern = app.get_node("TavernLoop") as TavernLoopController
	_check(root.content_scale_size == Vector2i(tavern.world.size) and Engine.max_fps == 30 and tavern.simulation.progress.coins == earned, "桌面恢复画布、帧率和共享经济")
	_check_native_window(true)
	_check(not locator.has_service(MaoGameServices.CAT_BAR_BUSINESS), "离开酒吧后清除状态服务")
	app.free()
	await process_frame
	_check(GDGameMode.current == null and not locator.has_service(MaoGameServices.HOST) and not locator.has_service(MaoGameServices.MODE) and not locator.has_service(MaoGameServices.SAVE), "关闭后释放宿主、全局和状态服务")


func _check_native_window(desktop: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	_check(root.transparent == desktop and root.transparent_bg == desktop, "模式切换更新原生与画布透明")
	_check(root.borderless == desktop and DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP) == desktop, "模式切换更新窗口边框和置顶")


func _make_drink(station: BartendingStation) -> InteractionResult:
	for ingredient: StringName in [&"moon_gin", &"dusk_liqueur"]:
		station.simulate_drop_for_test(ingredient, &"jigger")
		station.simulate_drop_for_test(&"jigger", &"shaker")
	station.simulate_drop_for_test(&"clear_ice", &"shaker")
	station.simulate_drop_for_test(&"clear_ice", &"shaker")
	station.simulate_drop_for_test(&"catnip_spice", &"shaker")
	station.submit_stir_gesture(120, 2)
	station.toggle_seal()
	station.complete_shake_for_test({&"duration": 4.0, &"distance": 320.0, &"reversals": 8.0, &"peak_speed": 420.0})
	return station.pour_to_glass()


func _serial(mode: GDGameMode, scope: String) -> int:
	for entry: Dictionary in mode.capture_snapshot().modules:
		if entry.scope == scope and entry.lifecycle == "running":
			return entry.instance_serial
	return -1


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)

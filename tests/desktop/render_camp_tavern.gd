extends SceneTree

## 启动正式主入口，把营地酒馆 demo 的几个关键阶段渲染成图片，并记录帧耗时。
## 用法：Godot --path . --script res://tests/desktop/render_camp_tavern.gd

const FOLDER: String = "res://production/qa/camp_tavern/"

var _loop: TavernLoopController
var _report: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.max_fps = 30
	root.unfocusable = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	var save_path: String = "user://maomao_camp_render_test.cfg"
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(save_path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path + suffix))
	var main: Node = preload("res://app/main.tscn").instantiate()
	main.save_path = save_path
	main.session_port = 44333
	root.add_child(main)
	# 停止自动贴底，把窗口挪到屏幕外渲染。
	var window_controller: DesktopWindowController = main.get_node("DesktopWindowController") as DesktopWindowController
	window_controller.set_process(false)
	root.position = Vector2i(-10000, -10000)
	await process_frame
	_loop = main.get_node_or_null("TavernLoop") as TavernLoopController
	if _loop == null:
		push_error("主入口没有挂载桌面酒馆。")
		quit(1)
		return
	var simulation: TavernSimulation = _loop.simulation
	var progress: TavernProgress = simulation.progress
	var hud: HudView = _loop.hud
	_report["canvas"] = [window_controller.canvas_size.x, window_controller.canvas_size.y]
	_report["window"] = [root.size.x, root.size.y]

	await _shot("01_first_launch")

	# 引导：拖猫上岗、摆两套桌椅。
	var cat: TavernPerson = simulation.cat_person(2)
	var grab: Vector2 = _loop.world.object_bounds(cat.id).get_center()
	_pointer(grab, true)
	_motion(grab + Vector2(-40.0, -50.0))
	_motion(Vector2(simulation.layout.station_x("bar_0") + 30.0, 150.0))
	await _shot("02_drag_cat_to_station")
	_motion(Vector2(simulation.layout.station_x("bar_0"), 150.0))
	_pointer(Vector2(simulation.layout.station_x("bar_0"), 150.0), false)
	hud.show_tab("建造")
	simulation.place_table_set()
	simulation.place_table_set()
	await _shot("03_build_tab")
	hud.set_panel_open(false)
	simulation.assign_cat(3, "clean_0")
	_advance(150.0)
	await _shot("04_early_night")

	# 中期：两级、三套桌椅、几件装饰、几款酒。
	progress.add_coins(1400)
	progress.business_xp = 500
	progress.changed.emit()
	for id: String in ["camp_flags", "barrel", "lantern", "fern", "chalkboard", "brazier"]:
		simulation.buy_decor(id)
	simulation.buy_table_set()
	for material: String in TavernCatalog.MATERIAL_ORDER:
		progress.add_material(material, 12)
	for id: String in ["pine_lager", "goji_tonic", "pepper_mule", "overtime_fizz", "forest_sour", "mint_breeze"]:
		progress.research(id)
	simulation.assign_cat(1, "bar_1")
	for index: int in range(4):
		simulation.recruit()
	_advance(200.0)
	await _shot("05_mid_game")
	hud.show_tab("酒单")
	await _shot("06_menu_tab")
	hud.show_tab("研发")
	await _shot("07_research_tab")
	hud.show_tab("猫猫")
	await _shot("08_cats_tab")
	hud.show_tab("经营")
	await _shot("09_stats_tab")
	hud.set_panel_open(false)

	# 后期：满级、十件装饰、四套桌椅、十只猫，同时压一批路人测性能。
	progress.add_coins(6000)
	progress.business_xp = 1000
	progress.changed.emit()
	for id: String in TavernCatalog.DECOR_ORDER:
		simulation.buy_decor(id)
	simulation.buy_table_set()
	for id: String in TavernCatalog.DRINK_ORDER:
		progress.research(id)
	for set_id: String in simulation.layout.set_ids():
		simulation.set_table_look(set_id, mini(progress.max_table_look(), simulation.layout.set_ids().find(set_id)))
	for index: int in range(4):
		simulation.recruit()
	_advance(240.0)
	for index: int in range(14):
		simulation.spawn_passerby()
		_advance(1.3)
	await _shot("10_late_game")
	_report["people"] = simulation.people.size()
	_report["frame_ms"] = await _measure(90)
	_loop.operations.input_bounds_due.disconnect(_loop._refresh_input_bounds)
	_report["frame_ms_static_region"] = await _measure(90)
	_loop.operations.input_bounds_due.connect(_loop._refresh_input_bounds)

	# 白天。
	simulation.day_clock = TavernSimulation.NIGHT + 5.0
	for frame: int in range(200):
		await process_frame
	await _shot("11_daytime")

	_report["invariants"] = simulation.validate_invariants()
	_report["engine"] = Engine.get_version_info()["string"]
	_report["borderless"] = root.borderless
	_report["transparent"] = root.transparent and root.transparent_bg
	_report["seen_actions"] = simulation.seen_actions.keys()
	var output: FileAccess = FileAccess.open(FOLDER + "report.json", FileAccess.WRITE)
	output.store_string(JSON.stringify(_report, "\t"))
	print(JSON.stringify(_report))
	var passed: bool = (_report["invariants"] as Array).is_empty() and root.borderless and bool(_report["transparent"])
	main.free()
	quit(0 if passed else 1)


func _advance(seconds: float) -> void:
	var left: float = seconds
	while left > 0.0:
		_loop.simulation.advance(minf(left, 1.0))
		left -= 1.0


func _shot(title: String) -> void:
	for frame: int in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png(FOLDER + title + ".png")
	# 透明背景不便检查，另存一张垫了桌面色的预览。
	var preview: Image = Image.create(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8)
	preview.fill(Color(0.42, 0.55, 0.66))
	image.convert(Image.FORMAT_RGBA8)
	preview.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i.ZERO)
	preview.save_png(FOLDER + title + "_preview.png")


func _measure(frames: int) -> Dictionary:
	var total: float = 0.0
	var worst: float = 0.0
	var draw: float = 0.0
	var bounds: float = 0.0
	var sim: float = 0.0
	for frame: int in range(frames):
		await process_frame
		var ms: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		total += ms
		worst = maxf(worst, ms)
		draw += float(_loop.world.draw_usec) / 1000.0
		bounds += float(_loop.bounds_usec) / 1000.0
		var started: int = Time.get_ticks_usec()
		_loop.simulation.advance(1.0 / 30.0)
		sim += float(Time.get_ticks_usec() - started) / 1000.0
	var count: float = float(frames)
	return {"average": total / count, "worst": worst, "draw": draw / count, "bounds": bounds / count, "sim_step": sim / count}


func _pointer(point: Vector2, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	root.push_input(event, true)


func _motion(point: Vector2) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(event, true)

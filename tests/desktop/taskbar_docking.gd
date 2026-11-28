extends SceneTree
## 用独立窗口的实际工作区坐标和渲染底行检查贴底效果。

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("任务栏贴底验证需要原生窗口。")
		quit(1)
		return
	var controller := DesktopWindowController.new()
	root.add_child(controller)
	controller.apply_desktop_window({})
	var usable := DisplayServer.screen_get_usable_rect(root.current_screen)
	_check(root.position + root.size == usable.end, "首次启动贴工作区右下角")
	var world := TavernWorldView.new()
	world.simulation = TavernSimulation.new()
	root.add_child(world)
	world.set_process(false)

	for preference: float in [0.8, 1.0, 1.2]:
		controller.apply_display_scale(preference)
		await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		_check(image.get_size() == root.size, "渲染图 %s 应覆盖原生窗口 %s" % [image.get_size(), root.size])
		_check(root.position.y + root.size.y == usable.end.y, "缩放后窗口仍然贴底")
		var shop := world.object_bounds("shop")
		var threshold_x := world.object_bounds(TavernWorldView.INTERIOR_DOOR).get_center().x
		_check_contact(image, threshold_x - 8.0, threshold_x + 8.0, "门槛", preference)
		_check_contact(image, shop.end.x - 62.0, shop.end.x - 46.0, "吧台基座", preference)
		for id: String in ["manager", "chair_0", "table_0"]:
			var bounds := world.object_bounds(id)
			_check_contact(image, bounds.position.x, bounds.end.x, id, preference)
		_check(image.get_pixel(0, image.get_height() - 1).a == 0.0, "场景外底行透明")

	var docked := Vector2i(maxi(usable.position.x, root.position.x - 20), root.position.y)
	_check(controller.resolve_window_position(docked - Vector2i(0, 2), root.size) == docked,
		"拖近任务栏时贴底，保留横坐标")
	var floating := docked - Vector2i(0, 40)
	_check(controller.resolve_window_position(floating, root.size) == floating, "窗口可以拖离底边")
	for position_to_save: Vector2i in [docked, floating]:
		root.position = position_to_save
		var placement := controller.capture_window_placement()
		placement["tavern"] = {"scale": 1.2}
		controller.free()
		controller = DesktopWindowController.new()
		root.add_child(controller)
		controller.apply_desktop_window(placement)
		_check(root.position == position_to_save, "恢复已保存的贴底或悬浮位置")

	controller.free()
	controller = DesktopWindowController.new()
	root.add_child(controller)
	controller.apply_cat_bar_window({})
	var near_edge := usable.end - root.size - Vector2i(0, 2)
	_check(controller.resolve_window_position(near_edge, root.size) == near_edge, "CatBar 保留普通窗口位置")

	for message: String in failures:
		printerr(message)
	if failures.is_empty():
		print("通过：三档缩放下，客门门槛、吧台基座、人物脚底和桌椅脚均接触原生窗口底行。")
	quit(0 if failures.is_empty() else 1)


func _check_contact(image: Image, left: float, right: float, label: String, preference: float) -> void:
	var scale_x := image.get_width() / TavernLayout.SIZE.x
	for x: int in range(floori(left * scale_x), ceili(right * scale_x)):
		if image.get_pixel(x, image.get_height() - 1).a >= 0.5:
			return
	failures.append("%d%% 下%s未接触窗口底行" % [roundi(preference * 100), label])


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

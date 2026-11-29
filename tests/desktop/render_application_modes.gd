extends SceneTree

const MAIN_SCENE: PackedScene = preload("res://app/main.tscn")
const SAVE_PATH: String = "user://application_native_smoke.cfg"
const EVIDENCE: String = "res://production/qa/main_integration/"

var failures: Array[String] = []
var observations: Array[Dictionary] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_clean_save()
	for mode: bool in [false, true, false]:
		await _capture_mode(mode)
	_clean_save()
	var report: Dictionary = {"engine": Engine.get_version_info()["string"],
		"renderer": RenderingServer.get_current_rendering_method(), "modes": observations, "failures": failures}
	var output: FileAccess = FileAccess.open(EVIDENCE + "native_modes.json", FileAccess.WRITE)
	output.store_string(JSON.stringify(report, "\t"))
	output.close()
	print(JSON.stringify(report))
	quit(0 if failures.is_empty() else 1)


func _capture_mode(cat_bar_enabled: bool) -> void:
	var main: Node = MAIN_SCENE.instantiate()
	main.save_path = SAVE_PATH
	main.session_port = 44340
	main.cat_bar_enabled = cat_bar_enabled
	root.add_child(main)
	root.position = Vector2i(-10000, -10000)
	for frame: int in range(5):
		await process_frame
	var native_topmost: bool = DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP)
	var window_controller := main.get_node("DesktopWindowController") as DesktopWindowController
	var expected_size := Vector2i(960, 540) if cat_bar_enabled else Vector2i(window_controller.canvas_size)
	_check(root.content_scale_size == expected_size, "画布尺寸符合模式")
	_check(root.transparent == not cat_bar_enabled and root.transparent_bg == not cat_bar_enabled, "原生窗口和视口透明策略正确")
	_check(root.borderless == not cat_bar_enabled, "窗口边框符合模式")
	_check(native_topmost == not cat_bar_enabled, "原生置顶标志符合模式")
	if cat_bar_enabled:
		var cat_bar: CatBarController = main.get_node("CatBar") as CatBarController
		_check(cat_bar.open_phone(), "GPU 运行时可打开手机")
		cat_bar.close_phone()
	else:
		window_controller.restore_desktop_layer()
		_check(DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP), "桌面层重申后仍置顶")
	await RenderingServer.frame_post_draw
	var frame_image: Image = root.get_texture().get_image()
	_check(frame_image != null and not frame_image.is_empty(), "GPU 画面非空")
	var transparent_corner: bool = frame_image.get_pixel(0, 0).a == 0.0
	_check(transparent_corner == not cat_bar_enabled, "实际像素透明度符合模式")
	var mode_name: String = "cat_bar" if cat_bar_enabled else "desktop"
	_check(frame_image.save_png(EVIDENCE + mode_name + ".png") == OK, "渲染截图写入成功")
	observations.append({"mode": mode_name, "size": [root.size.x, root.size.y],
		"canvas": [root.content_scale_size.x, root.content_scale_size.y],
		"native_topmost": native_topmost, "borderless": root.borderless,
		"transparent_corner": transparent_corner})
	_check(main.save_before_quit() == OK, "原生模式保存成功")
	main.free()
	await process_frame


func _clean_save() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		var path: String = SAVE_PATH + suffix
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)

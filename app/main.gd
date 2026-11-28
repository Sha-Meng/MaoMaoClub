extends Node

const TAVERN_LOOP_SCENE: PackedScene = preload("res://features/tavern_loop/tavern_loop.tscn")
const CAT_BAR_SCENE: PackedScene = preload("res://features/cat_bar/cat_bar.tscn")

@export var cat_bar_enabled: bool = false
@export var save_path: String = SaveService.SAVE_PATH
@export var session_port: int = SessionGuard.SESSION_PORT

var _save_service: SaveService
var _window_controller: DesktopWindowController
var _tavern_loop: TavernLoopController
var _cat_bar: CatBarController
var _session_guard: SessionGuard
var _save_error_dialog: AcceptDialog

func _ready() -> void:
	cat_bar_enabled = cat_bar_enabled or OS.get_cmdline_user_args().has("--cat-bar")
	Engine.max_fps = 60 if cat_bar_enabled else 30
	_session_guard = SessionGuard.new()
	if not _session_guard.acquire(session_port):
		push_warning("酒馆已经运行，请从任务栏恢复；本实例不会修改存档。")
		get_tree().quit()
		return
	get_tree().auto_accept_quit = false
	get_window().close_requested.connect(_quit_after_save)
	_save_service = SaveService.new()
	_save_service.save_path = save_path
	_save_service.name = "SaveService"
	add_child(_save_service)
	_save_service.save_failed.connect(_on_save_failed)

	var save_data: Dictionary = _save_service.load_game()

	_window_controller = DesktopWindowController.new()
	_window_controller.name = "DesktopWindowController"
	add_child(_window_controller)
	if cat_bar_enabled:
		_window_controller.apply_cat_bar_window(save_data)
		load_cat_bar(save_data)
	else:
		_window_controller.apply_desktop_window(save_data)
		load_desktop_idle_mvp(save_data)
	_window_controller.window_placement_changed.connect(_on_window_placement_changed)


func _quit_after_save() -> void:
	if save_before_quit() == OK:
		get_tree().quit()


func _on_window_placement_changed(_position: Vector2i, _size: Vector2i) -> void:
	save_before_quit()


func load_cat_bar(save_data: Dictionary) -> void:
	_cat_bar = CAT_BAR_SCENE.instantiate() as CatBarController
	add_child(_cat_bar)
	_cat_bar.setup(_save_service, _window_controller, save_data)


func load_desktop_idle_mvp(save_data: Dictionary) -> void:
	_tavern_loop = TAVERN_LOOP_SCENE.instantiate() as TavernLoopController
	add_child(_tavern_loop)
	_tavern_loop.setup(_save_service, _window_controller, save_data)
	_tavern_loop.quit_requested.connect(_quit_after_save)


func save_before_quit() -> Error:
	if _cat_bar != null:
		return _cat_bar.save_now()
	if _tavern_loop != null:
		return _tavern_loop.save_now()
	return OK


func _on_save_failed(message: String) -> void:
	if _cat_bar == null:
		return
	if _save_error_dialog == null:
		_save_error_dialog = AcceptDialog.new()
		_save_error_dialog.title = "保存失败"
		add_child(_save_error_dialog)
	_save_error_dialog.dialog_text = message + "\n进度仍保留在当前窗口，请修复保存位置后重试。"
	if DisplayServer.get_name() != "headless":
		_save_error_dialog.popup_centered()


func _exit_tree() -> void:
	if _session_guard != null:
		_session_guard.release()

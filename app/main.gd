class_name MaoMaoApplication
extends GDGameModeBootstrap

@export var cat_bar_enabled: bool = false
@export var save_path: String = SaveService.SAVE_PATH
@export var session_port: int = SessionGuard.SESSION_PORT

@onready var save_service: SaveService = $SaveService
@onready var window_controller: DesktopWindowController = $DesktopWindowController

var _guard := SessionGuard.new()
var _mode: GDGameMode
var _previous_auto_quit: bool
var _save_error_dialog: AcceptDialog


func _ready() -> void:
	if is_instance_valid(GDGameMode.current):
		queue_free()
		return
	if not _guard.acquire(session_port):
		push_warning("酒馆已经运行，请从任务栏恢复。")
		get_tree().quit()
		return
	cat_bar_enabled = cat_bar_enabled or OS.get_cmdline_user_args().has("--cat-bar")
	save_service.save_path = save_path
	save_service.save_failed.connect(_on_save_failed)
	_previous_auto_quit = get_tree().auto_accept_quit
	get_tree().auto_accept_quit = false
	get_window().close_requested.connect(quit_after_save)
	GDCoreServices.get_locator().register_service(MaoGameServices.HOST, self)
	super._ready()
	_mode = GDGameMode.current
	if _mode == null:
		get_tree().quit(1)


func save_before_quit() -> Error:
	var active := GDCoreServices.get_locator().resolve(MaoGameServices.MODE) as MaoGameSceneModule
	return active.save_now() if active != null else OK


func quit_after_save() -> void:
	if save_before_quit() == OK:
		get_tree().quit()


func _on_save_failed(message: String) -> void:
	if not is_instance_valid(_mode) or _mode.current_state_key != &"cat_bar":
		return
	if _save_error_dialog == null:
		_save_error_dialog = AcceptDialog.new()
		_save_error_dialog.title = "保存失败"
		add_child(_save_error_dialog)
	_save_error_dialog.dialog_text = message + "\n进度仍保留在当前窗口，请修复保存位置后重试。"
	if DisplayServer.get_name() != "headless":
		_save_error_dialog.popup_centered()


func _exit_tree() -> void:
	if GDCoreServices.get_locator().resolve(MaoGameServices.HOST) != self:
		return
	if is_instance_valid(_mode):
		# 启动器可能仍在等待延迟挂载，清除配置可取消本次启动。
		if not _mode.is_inside_tree():
			_mode.config = null
		_mode.shutdown()
		_mode.queue_free()
	GDCoreServices.get_locator().unregister_service(MaoGameServices.HOST)
	get_tree().auto_accept_quit = _previous_auto_quit
	_guard.release()

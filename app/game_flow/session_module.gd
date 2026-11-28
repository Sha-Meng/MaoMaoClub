extends GDGameFramework.GameModuleBase

const MODULE_CATEGORY := GDCoreTypes.ModuleCategory.SCENE
const TICK_ENABLED := false

var _app: MaoMaoApplication


func on_construct(ctx: GDGameFramework.GameModeContext) -> void:
	_app = ctx.services.resolve(MaoGameServices.HOST) as MaoMaoApplication
	if _app == null:
		report_fault(&"construct", "游戏进程缺少应用宿主。")
		return
	provide_service(MaoGameServices.SAVE, _app.save_service)
	provide_service(MaoGameServices.WINDOW, _app.window_controller)
	listen(MaoGameServices.QUIT_REQUESTED, _on_quit_requested)
	listen(GDGameFramework.GameStateMachine.EVENT_GAME_STATE_CHANGED, _on_state_changed)
	_app.window_controller.window_placement_changed.connect(_on_window_moved)


func _on_window_moved(_position: Vector2i, _size: Vector2i) -> void:
	_app.save_before_quit()


func _on_quit_requested(_event: Variant) -> void:
	_app.quit_after_save()


func _on_state_changed(event: Dictionary) -> void:
	if event.old_state_key == &"launch" and not _services.has_service(MaoGameServices.MODE):
		_app.get_tree().quit(1)


func on_dispose() -> void:
	if is_instance_valid(_app) and is_instance_valid(_app.window_controller):
		_app.window_controller.window_placement_changed.disconnect(_on_window_moved)

extends MaoGameSceneModule


func mount_scene(host: Node, saved: Dictionary, _ctx: GDGameFramework.GameModeContext) -> String:
	var tavern := scene as TavernLoopController
	if tavern == null:
		return "桌面状态需要 TavernLoopController 场景。"
	var problems := CastCatalog.validation_errors.duplicate()
	problems.append_array(TavernLayout.validate_level(tavern.initial_layout))
	if not problems.is_empty():
		return "桌面酒馆配置无效：\n" + "\n".join(problems)
	window_controller.apply_desktop_window(saved)
	host.add_child(tavern)
	tavern.setup(save_service, window_controller, saved)
	tavern.world.interior_requested.connect(change_room.bind(&"cat_bar"), CONNECT_DEFERRED)
	tavern.set_process(false)
	systems.add(tavern.operations)
	tavern.quit_requested.connect(_request_quit)
	bind_checkpoint(tavern.save_now)
	return ""


func _request_quit() -> void:
	event_bus.publish(MaoGameServices.QUIT_REQUESTED)

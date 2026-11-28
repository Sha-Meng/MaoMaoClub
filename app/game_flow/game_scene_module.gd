class_name MaoGameSceneModule
extends GDGameFramework.GameModuleBase

const MODULE_CATEGORY := GDCoreTypes.ModuleCategory.SCENE
const PARAMS_SCRIPT := preload("res://app/game_flow/mode_scene_params.gd")
const TICK_ENABLED := true

var save_service: SaveService
var window_controller: DesktopWindowController
var scene: Node
var _checkpoint: Callable


func on_begin_play(ctx: GDGameFramework.GameModeContext) -> void:
	var host := ctx.services.resolve(MaoGameServices.HOST) as Node
	save_service = ctx.services.resolve(MaoGameServices.SAVE) as SaveService
	window_controller = ctx.services.resolve(MaoGameServices.WINDOW) as DesktopWindowController
	var settings := params as ModeSceneParams
	if host == null or save_service == null or window_controller == null or settings == null or settings.scene == null:
		report_fault(&"begin_play", "营业模块缺少场景、宿主或全局服务。")
		return
	scene = settings.scene.instantiate()
	var saved := save_service.load_session()
	var problem := mount_scene(host, saved, ctx)
	if not problem.is_empty():
		report_fault(&"begin_play", problem)
		push_error(problem)
		_unmount()
		return
	Engine.max_fps = settings.frame_limit
	provide_service(MaoGameServices.MODE, self)


func mount_scene(_host: Node, _saved: Dictionary, _ctx: GDGameFramework.GameModeContext) -> String:
	return "营业模块缺少场景装配方法。"


func bind_checkpoint(callback: Callable) -> void:
	_checkpoint = callback


func save_now() -> Error:
	return _checkpoint.call() if _checkpoint.is_valid() else ERR_UNCONFIGURED


func change_room(target: StringName) -> void:
	if not is_instance_valid(scene) or not scene.is_inside_tree() or save_now() != OK:
		return
	# 门的点击先写盘；运行监控直接切换时仍由 on_dispose 交接。
	var checkpoint := _checkpoint
	_checkpoint = Callable()
	if not GDGameMode.current.switch_state(target, &"door"):
		_checkpoint = checkpoint


func on_dispose() -> void:
	if not is_instance_valid(scene):
		return
	if scene.is_inside_tree() and _checkpoint.is_valid():
		save_now()
	_checkpoint = Callable()
	_unmount()


func _unmount() -> void:
	if not is_instance_valid(scene):
		return
	if scene.get_parent() != null:
		if scene.is_inside_tree():
			scene.get_parent().remove_child(scene)
		else:
			# 宿主正在退出，场景随后会由其父节点释放。
			return
	scene.queue_free()
	scene = null

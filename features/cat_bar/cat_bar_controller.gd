extends Node2D
class_name CatBarController

signal mode_changed(mode: CatBarModeController.Mode)
signal exterior_requested
signal phone_open_rejected(reason: String)

const HallHud = preload("res://features/cat_bar/cat_bar_hud.gd")

@export var service_layout: GDLevelSceneRes
@export var bartender_placement_id: int = 10003
@export var worker_placement_id: int = 10004

@onready var _camera: Camera2D = %Camera2D
@onready var _camera_controller: CatBarCameraController = %CameraController
@onready var _hud: HallHud = %HudLayer
@onready var _bar_hotspot: Button = %BarHotspot
@onready var _exterior_door: Button = %ExteriorDoor
@onready var _world_view: CatBarWorldView = %WorldView
@onready var _patron_ambience: PatronAmbienceController = %PatronAmbience
@onready var _phone_shell: PhoneShell = %PhoneShell

var operations := TavernOperatingSystem.new()
var simulation: TavernSimulation:
	get:
		return operations.simulation
var business: CatBarBusiness
var _mode_controller := CatBarModeController.new()
var _save_service: SaveService
var _window_controller: DesktopWindowController
var _layout_session: GDSceneEditorRuntime.PlacementSession
var _service_layout_ready: bool = false
var _workshop: Window


func _ready() -> void:
	_mode_controller.name = "ModeController"
	add_child(_mode_controller)
	_mode_controller.mode_changed.connect(_on_mode_changed)
	_mode_controller.focus_owner_changed.connect(_apply_focus_owner)
	_camera_controller.setup(_camera)
	_service_layout_ready = _configure_service_layout()
	_bar_hotspot.pressed.connect(enter_mixing)
	_exterior_door.pressed.connect(_on_exterior_door_pressed)
	_phone_shell.open_requested.connect(open_phone)
	_phone_shell.close_requested.connect(close_phone)
	_phone_shell.set_open(false)
	_apply_focus_owner(&"world")
	if get_parent() == get_tree().root:
		# F6 单独调试不访问玩家存档，正式入口由应用提供共享营业会话。
		var window := DesktopWindowController.new()
		add_child(window)
		window.apply_cat_bar_window({})
		Engine.max_fps = 60
		setup(null, window, {})


func setup(save_service: SaveService, window_controller: DesktopWindowController, saved: Dictionary) -> void:
	_window_controller = window_controller
	_save_service = save_service
	if business == null:
		business = CatBarBusiness.new()
	if _save_service != null:
		# 大厅的 960 像素宽度仅用于绘制，外场模拟保留原有桌面画布尺寸。
		operations.simulation = _save_service.resume_tavern(saved, window_controller.canvas_size.x)
	else:
		operations.simulation = TavernSimulation.new()
		simulation.restore(saved)
	business.restore(simulation, saved)
	_phone_shell.bind_wechat(business.wechat)
	business.wechat.state_changed.connect(save_now)
	_hud.bind_tavern(simulation)
	_world_view.set_night(simulation.is_night())
	simulation.notice.connect(_on_notice)
	simulation.reward_earned.connect(_on_sale)
	operations.autosave_due.connect(save_now)
	save_now()


func _process(delta: float) -> void:
	# 正式入口由 GdesignerTools 调用同一系统，此处仅用于独立运行。
	operations.on_update(delta)


func _on_notice(_text: String) -> void:
	_world_view.set_night(simulation.is_night())


func _on_sale(_coins: int, _xp: int, _point: Vector2) -> void:
	business.record_sale()


func _configure_service_layout() -> bool:
	var options := GDSceneEditorRuntime.SceneEditorBootstrapOptions.new()
	options.parent = self
	options.layout = service_layout
	options.register_to_global_locator = false
	options.publish_events_to_bus = false
	options.auto_attach_click_handler = false
	_layout_session = GDSceneEditorRuntime.load_session(options)
	if _layout_session == null:
		push_error("CatBar 无法加载大厅关卡。")
		return false
	if _staff_at(bartender_placement_id) == null or _staff_at(worker_placement_id) == null:
		push_error("大厅需要有效的调酒师和服务员演员生成点。")
		return false
	var booths: Dictionary[StringName, Vector2] = {}
	for seat: PatronSeatDefinition in _patron_ambience.config.seats:
		if seat == null or not seat.enabled:
			continue
		if seat.seat_id.is_empty() or booths.has(seat.seat_id):
			push_error("CatBar 卡座缺少唯一的业务 ID。")
			return false
		if seat.placement_id == 0:
			booths[seat.seat_id] = seat.position_pixels.round()
			continue
		var marker := _layout_session.instance_registry.try_get_node(seat.placement_id).get("node") as Marker2D
		if marker == null:
			push_error("CatBar 关卡缺少卡座挂点 %d。" % seat.placement_id)
			return false
		booths[seat.seat_id] = to_local(marker.global_position).round()
	_patron_ambience.configure_seat_positions(booths)
	_world_view.set_booth_positions(booths)
	return true


func _staff_at(id: int) -> CatBarStaffActor:
	var point := _layout_session.instance_registry.try_get_node(id).get("node") as GDActorSpawnPoint2D
	return point.spawned_actor as CatBarStaffActor if point != null else null


func _exit_tree() -> void:
	if _layout_session != null:
		_layout_session.dispose()


func enter_mixing() -> bool:
	if simulation == null or not _mode_controller.request_mode(CatBarModeController.Mode.MIXING):
		return false
	_workshop = DrinkWorkshop.open(self, simulation.progress, save_now)
	_workshop.tree_exited.connect(_on_workshop_closed, CONNECT_ONE_SHOT)
	return true


func _on_workshop_closed() -> void:
	_workshop = null
	if is_inside_tree():
		_mode_controller.request_mode(CatBarModeController.Mode.OVERVIEW)


func open_phone() -> bool:
	if not _mode_controller.open_phone():
		phone_open_rejected.emit("请先关闭研发台")
		return false
	_phone_shell.set_open(true)
	_patron_ambience.set_suspended(true)
	return true


func close_phone() -> bool:
	if not _mode_controller.close_phone():
		return false
	_phone_shell.set_open(false)
	_patron_ambience.set_suspended(false)
	return true


func get_mode() -> CatBarModeController.Mode:
	return _mode_controller.mode


func get_focus_owner() -> StringName:
	return _mode_controller.focus_owner


func is_phone_visible() -> bool:
	return _phone_shell.is_open()


func make_save_snapshot() -> Dictionary:
	var snapshot := business.snapshot()
	if _window_controller != null:
		snapshot.merge(_window_controller.capture_window_placement(), true)
	return snapshot


func save_now() -> Error:
	return _save_service.save_game(make_save_snapshot()) if _save_service != null else OK


func get_patron_ambience() -> PatronAmbienceController:
	return _patron_ambience


func is_service_layout_ready() -> bool:
	return _service_layout_ready


func get_progression() -> TavernProgress:
	return simulation.progress


func get_wechat_service() -> WechatService:
	return business.wechat


func get_phone_shell() -> PhoneShell:
	return _phone_shell


func _on_mode_changed(_previous: CatBarModeController.Mode, current: CatBarModeController.Mode) -> void:
	mode_changed.emit(current)


func _apply_focus_owner(owner_id: StringName) -> void:
	var in_hall := owner_id == &"world"
	_bar_hotspot.disabled = not in_hall
	_exterior_door.visible = in_hall and exterior_requested.has_connections()
	_phone_shell.set_entry_enabled(in_hall)


func _on_exterior_door_pressed() -> void:
	if _mode_controller.focus_owner == &"world":
		exterior_requested.emit()

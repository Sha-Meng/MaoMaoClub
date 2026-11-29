extends Node2D
class_name CatBarController

signal mode_changed(mode: CatBarModeController.Mode)
signal exterior_requested
signal phone_open_rejected(reason: String)
signal drink_awaiting_service(result: DrinkResult)
signal bartender_placed_drink(delivery_key: StringName)
signal worker_picked_drink(delivery_key: StringName)
signal drink_delivered(order_id: int, result: DrinkResult, rewards: Dictionary)

@export var service_layout: GDLevelSceneRes
@export var pickup_placement_id: int = 10000
@export var bartender_placement_id: int = 10003
@export var worker_placement_id: int = 10004

@onready var _camera: Camera2D = %Camera2D
@onready var _camera_controller: CatBarCameraController = %CameraController
@onready var _bartending_station: BartendingStation = %BartendingStation
@onready var _bar_hotspot: Button = %BarHotspot
@onready var _mode_label: Label = %ModeLabel
@onready var _exterior_door: Button = %ExteriorDoor
@onready var _counter_drink: CounterDrinkView = %CounterDrink
@onready var _world_view: CatBarWorldView = %WorldView
@onready var _patron_ambience: PatronAmbienceController = %PatronAmbience
@onready var _phone_shell: PhoneShell = %PhoneShell

var _mode_controller := CatBarModeController.new()
var _neko: NekoDeliveryActor
var _worker_cat: WorkerCatDeliveryActor
var business: CatBarBusiness
var _save_service: SaveService
var _window_controller: DesktopWindowController
var _layout_session: GDSceneEditorRuntime.PlacementSession
var _service_layout_ready: bool = false


func _ready() -> void:
	if get_parent() == get_tree().root:
		# F6 独立运行也使用完整画布；正式入口由 app 协调窗口与存档。
		_window_controller = DesktopWindowController.new()
		add_child(_window_controller)
		_window_controller.apply_cat_bar_window({})
		if get_tree().current_scene == self:
			Engine.max_fps = 60
	_mode_controller.name = "ModeController"
	add_child(_mode_controller)
	_mode_controller.mode_changed.connect(_on_mode_changed)
	_mode_controller.focus_owner_changed.connect(_apply_focus_owner)
	_camera_controller.setup(_camera)
	_camera_controller.transition_finished.connect(_on_camera_transition_finished)
	_bartending_station.drink_ready.connect(_on_drink_ready)
	_bartending_station.exit_requested.connect(_on_bartending_exit_requested)
	_service_layout_ready = _configure_service_layout() and _bartending_station.is_operational()
	if _service_layout_ready:
		_neko.drink_placed_on_bar.connect(_on_neko_drink_placed_on_bar)
		_worker_cat.drink_picked_up.connect(_on_worker_drink_picked_up)
		_worker_cat.delivery_completed.connect(_on_worker_delivery_completed)
	_counter_drink.take_drink()
	if business == null:
		business = CatBarBusiness.new()
	var economy := EconomyState.new()
	economy.name = "CatBarEconomy"
	add_child(economy)
	setup_economy(economy)
	_phone_shell.bind_wechat(business.wechat)
	business.wechat.state_changed.connect(_on_wechat_state_changed)
	_phone_shell.open_requested.connect(open_phone)
	_phone_shell.close_requested.connect(close_phone)
	_exterior_door.pressed.connect(_on_exterior_door_pressed)
	_patron_ambience.patron_entered.connect(_on_patron_roster_changed)
	_patron_ambience.patron_left.connect(_on_patron_roster_changed)
	_style_world_controls()
	_bar_hotspot.visible = false
	_bartending_station.visible = _service_layout_ready or not _bartending_station.is_operational()
	_phone_shell.set_open(false)
	_sync_scene_grab_sources()
	_apply_focus_owner(&"world")
	_update_mode_label()


func _configure_service_layout() -> bool:
	var options := GDSceneEditorRuntime.SceneEditorBootstrapOptions.new()
	options.parent = self
	options.layout = service_layout
	options.register_to_global_locator = false
	options.publish_events_to_bus = false
	options.auto_attach_click_handler = false
	_layout_session = GDSceneEditorRuntime.load_session(options)
	if _layout_session == null:
		push_error("CatBar 无法加载服务关卡，调酒已停用。")
		return false
	_neko = _staff_at(bartender_placement_id) as NekoDeliveryActor
	_worker_cat = _staff_at(worker_placement_id) as WorkerCatDeliveryActor
	if _neko == null or _worker_cat == null:
		push_error("大厅需要有效的调酒师和服务员演员生成点。")
		return false
	var pickup := _service_marker(pickup_placement_id)
	if pickup == null:
		return false
	var booths: Dictionary[StringName, Vector2] = {}
	for seat: PatronSeatDefinition in _patron_ambience.config.seats:
		if seat == null or not seat.enabled:
			continue
		if seat.seat_id.is_empty() or booths.has(seat.seat_id):
			push_error("CatBar 卡座缺少唯一的业务 ID，调酒已停用。")
			return false
		if seat.placement_id == 0:
			booths[seat.seat_id] = seat.position_pixels.round()
			continue
		var marker := _service_marker(seat.placement_id)
		if marker == null:
			return false
		booths[seat.seat_id] = to_local(marker.global_position).round()
	var counter_position := to_local(pickup.global_position).round()
	_counter_drink.position = counter_position + Vector2(0, -6)
	var neko_parent := _neko.get_parent() as Node2D
	var worker_parent := _worker_cat.get_parent() as Node2D
	var worker_booths: Dictionary[StringName, Vector2] = {}
	for id: StringName in booths:
		worker_booths[id] = worker_parent.to_local(to_global(booths[id]))
	_neko.configure_handoff(neko_parent.to_local(pickup.global_position))
	_worker_cat.configure_path(worker_parent.to_local(pickup.global_position), worker_booths)
	_patron_ambience.configure_seat_positions(booths)
	_world_view.set_booth_positions(booths)
	return true


func _staff_at(id: int) -> CatBarStaffActor:
	var point := _layout_session.instance_registry.try_get_node(id).get("node") as GDActorSpawnPoint2D
	return point.spawned_actor as CatBarStaffActor if point != null else null


func _service_marker(id: int) -> Marker2D:
	var marker := _layout_session.instance_registry.try_get_node(id).get("node") as Marker2D
	if marker == null:
		push_error("CatBar 关卡缺少服务挂点 %d，调酒已停用。" % id)
	return marker


func _exit_tree() -> void:
	if _layout_session != null:
		_layout_session.dispose()


func enter_mixing(instant: bool = false) -> bool:
	# 兼容旧调用：场景直取模式不再切镜头或等待进入调酒台。
	if not _service_layout_ready or _mode_controller.mode != CatBarModeController.Mode.OVERVIEW:
		return false
	_bartending_station.visible = true
	_sync_scene_grab_sources()
	return true


func exit_mixing(instant: bool = false) -> bool:
	if _mode_controller.mode == CatBarModeController.Mode.OVERVIEW:
		_bartending_station.reset_session()
		_refresh_active_order()
		_sync_scene_grab_sources()
		return true
	if _mode_controller.mode != CatBarModeController.Mode.MIXING and _mode_controller.mode != CatBarModeController.Mode.SERVING:
		return false
	if not _mode_controller.request_mode(CatBarModeController.Mode.RETURNING_OVERVIEW):
		return false
	_camera_controller.transition_to_overview(instant)
	return true


func open_phone() -> bool:
	if not _phone_allowed():
		phone_open_rejected.emit("当前动作中不能打开手机")
		return false
	if not _mode_controller.open_phone():
		phone_open_rejected.emit("当前场景模式不能打开手机")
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


func get_bartending_station() -> BartendingStation:
	return _bartending_station


func is_phone_visible() -> bool:
	return _phone_shell.is_open()


func is_transition_input_locked() -> bool:
	return _mode_controller.focus_owner == &"transition"


func setup_economy(economy: EconomyState, progression: CatBarProgressionState = null) -> void:
	if business.economy != economy and is_instance_valid(business.economy) and business.economy.get_parent() == self:
		business.economy.queue_free()
	if economy.get_parent() == null:
		add_child(economy)
	business.bind_economy(economy, progression)
	_refresh_active_order()


func setup(save_service: SaveService, window_controller: DesktopWindowController, save_data: Dictionary) -> void:
	_window_controller = window_controller
	business.restore(save_data)
	_bartending_station.restore_session(save_data.get("bartending", {}), SaveService.DEPRECATED_CONTENT_IDS)
	_refresh_active_order()
	_save_service = save_service
	save_now()
	var session := _bartending_station.get_session()
	if session.state == BartendingSessionState.State.READY_TO_SERVE:
		_on_drink_ready(session.get_last_result())


func make_save_snapshot() -> Dictionary:
	var snapshot := business.snapshot(_bartending_station.get_session())
	if _window_controller != null:
		snapshot.merge(_window_controller.capture_window_placement(), true)
	return snapshot


func save_now() -> Error:
	return _save_service.save_game(make_save_snapshot()) if _save_service != null else OK


func get_patron_ambience() -> PatronAmbienceController:
	return _patron_ambience


func is_service_layout_ready() -> bool:
	return _service_layout_ready


func set_delivery_instant_for_test(enabled: bool) -> void:
	_neko.instant_delivery = enabled
	_worker_cat.instant_delivery = enabled


func get_counter_drink() -> CounterDrinkView:
	return _counter_drink


func get_worker_cat() -> WorkerCatDeliveryActor:
	return _worker_cat


func get_economy() -> EconomyState:
	return business.economy


func get_progression() -> CatBarProgressionState:
	return business.progression


func get_wechat_service() -> WechatService:
	return business.wechat


func get_phone_shell() -> PhoneShell:
	return _phone_shell


func _phone_allowed() -> bool:
	if _mode_controller.mode != CatBarModeController.Mode.OVERVIEW and _mode_controller.mode != CatBarModeController.Mode.MIXING:
		return false
	if _bartending_station.is_animal_sequence_playing():
		return false
	var session_state := _bartending_station.get_session().state
	return session_state != BartendingSessionState.State.SHAKING and session_state != BartendingSessionState.State.POURING


func _on_camera_transition_finished(target_mode: CatBarModeController.Mode) -> void:
	if target_mode == CatBarModeController.Mode.MIXING:
		_bar_hotspot.visible = false
		_bartending_station.visible = true
		_patron_ambience.set_suspended(true)
		_sync_scene_grab_sources()
		_mode_controller.request_mode(CatBarModeController.Mode.MIXING)
	elif target_mode == CatBarModeController.Mode.OVERVIEW:
		_bar_hotspot.visible = false
		_bartending_station.visible = true
		_patron_ambience.set_suspended(false)
		if _bartending_station.prepare_for_entry():
			_refresh_active_order()
		_sync_scene_grab_sources()
		_mode_controller.request_mode(CatBarModeController.Mode.OVERVIEW)
	elif target_mode == CatBarModeController.Mode.SERVING:
		_bartending_station.visible = false
		_bar_hotspot.visible = false


func _on_mode_changed(_previous: CatBarModeController.Mode, current: CatBarModeController.Mode) -> void:
	_update_mode_label()
	mode_changed.emit(current)


func _apply_focus_owner(owner_id: StringName) -> void:
	_bar_hotspot.disabled = owner_id != &"world"
	_exterior_door.visible = owner_id == &"world" and exterior_requested.has_connections()
	_phone_shell.set_entry_enabled(owner_id == &"world" or owner_id == &"bartending")
	var direct_bartending_focus := _service_layout_ready and (owner_id == &"world" or owner_id == &"bartending")
	_bartending_station.mouse_filter = Control.MOUSE_FILTER_PASS if direct_bartending_focus else Control.MOUSE_FILTER_IGNORE
	_bartending_station.set_pointer_enabled(direct_bartending_focus)


func _on_exterior_door_pressed() -> void:
	if _mode_controller.focus_owner == &"world" and not _bartending_station.has_active_drag():
		exterior_requested.emit()


func _on_drink_ready(result: DrinkResult) -> void:
	if _service_layout_ready and _mode_controller.request_mode(CatBarModeController.Mode.SERVING):
		_bartending_station.visible = false
		_camera_controller.transition_to_service_overview()
		drink_awaiting_service.emit(result.copy())
		_neko.begin_handoff(
			_bartending_station.get_session().make_delivery_key(),
			_bartending_station.get_session().order_id,
			_bartending_station.get_session().booth_id,
			result
		)


func _on_neko_drink_placed_on_bar(
	delivery_key: StringName,
	order_id: int,
	booth_id: StringName,
	result: DrinkResult
) -> void:
	_counter_drink.show_drink(result)
	bartender_placed_drink.emit(delivery_key)
	_worker_cat.begin_delivery(delivery_key, order_id, booth_id, result)


func _on_worker_drink_picked_up(
	delivery_key: StringName,
	_order_id: int,
	_booth_id: StringName,
	_result: DrinkResult
) -> void:
	_counter_drink.take_drink()
	worker_picked_drink.emit(delivery_key)


func _on_worker_delivery_completed(
	delivery_key: StringName,
	order_id: int,
	_booth_id: StringName,
	result: DrinkResult
) -> void:
	var rewards := business.settle(_bartending_station.get_session(), delivery_key, result)
	if not bool(rewards.get("success", false)):
		return
	drink_delivered.emit(order_id, result.copy(), rewards.duplicate(true))
	save_now()
	exit_mixing(true)


func _on_bartending_exit_requested(instant: bool) -> void:
	_counter_drink.take_drink()
	save_now()
	if _mode_controller.mode == CatBarModeController.Mode.OVERVIEW:
		_bartending_station.prepare_for_entry()
		_refresh_active_order()
		_sync_scene_grab_sources()
		return
	exit_mixing(instant)


func _refresh_active_order() -> void:
	business.select_order(_bartending_station.get_session())


func _update_mode_label() -> void:
	if _mode_label != null:
		if not _service_layout_ready:
			_mode_label.text = "调酒暂停：请检查大厅和工作台配置"
			return
		match _mode_controller.mode:
			CatBarModeController.Mode.SERVING: _mode_label.text = "正在送酒"
			CatBarModeController.Mode.PHONE_OPEN: _mode_label.text = "查看手机"
			_: _mode_label.text = "大厅调酒"


func _on_wechat_state_changed() -> void:
	save_now()


func _style_world_controls() -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.08, 0.035, 0.045, 0.16)
	normal.border_color = Color(0.88, 0.55, 0.25, 0.38)
	normal.set_border_width_all(2)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.18, 0.07, 0.08, 0.72)
	hover.border_color = Color(1.0, 0.72, 0.34, 0.95)
	var pressed := hover.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.35, 0.12, 0.11, 0.88)
	_bar_hotspot.add_theme_stylebox_override("normal", normal)
	_bar_hotspot.add_theme_stylebox_override("hover", hover)
	_bar_hotspot.add_theme_stylebox_override("pressed", pressed)
	_bar_hotspot.add_theme_color_override("font_color", Color(0.95, 0.78, 0.54, 0.72))
	_bar_hotspot.add_theme_color_override("font_hover_color", Color("ffe0a0"))
	_bar_hotspot.add_theme_font_size_override("font_size", 17)
	_mode_label.add_theme_color_override("font_color", TavernTheme.TEXT)
	_mode_label.add_theme_stylebox_override("normal", TavernTheme.frame(TavernTheme.PANEL, TavernTheme.BRASS))
	_mode_label.add_theme_font_size_override("font_size", 14)
	_mode_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _sync_scene_grab_sources() -> void:
	if not _service_layout_ready:
		return
	var sources: Dictionary[StringName, Node2D] = {
		&"bartender_cat": _neko,
		&"worker_cat": _worker_cat,
	}
	for actor: PatronAmbienceActor in _patron_ambience.get_active_actors():
		sources[StringName("patron_%d" % actor.visitor_id)] = actor
	_bartending_station.configure_scene_grab_sources(sources)


func _on_patron_roster_changed(_arg1: Variant, _arg2: Variant = null, _arg3: Variant = null) -> void:
	if _bartending_station.has_active_drag():
		return
	_sync_scene_grab_sources()

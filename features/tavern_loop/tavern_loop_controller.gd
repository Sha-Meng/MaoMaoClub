extends Control
class_name TavernLoopController

signal customer_spawned(customer_id: int)
signal service_started(customer_id: int, cat_id: int)
signal service_completed(customer_id: int, cat_id: int, coins: int, business_xp: int)
signal quit_requested

@export var initial_layout: GDLevelSceneRes = TavernLayout.DEFAULT_LEVEL

var operations := TavernOperatingSystem.new()
var simulation: TavernSimulation:
	get:
		return operations.simulation
	set(value):
		operations.simulation = value
var world: TavernWorldView
var hud: HudView
var _save_service: SaveService
var _window_controller: DesktopWindowController


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = TavernLayout.SIZE
	if get_parent() == get_tree().root:
		_start_standalone.call_deferred()


func _start_standalone() -> void:
	if get_tree().current_scene != self or simulation != null:
		return
	var window := DesktopWindowController.new()
	add_child(window)
	window.apply_desktop_window({})
	Engine.max_fps = 30
	setup(null, window, {})
	quit_requested.connect(get_tree().quit)


func setup(save_service: SaveService, window_controller: DesktopWindowController, save_data: Dictionary) -> void:
	_save_service = save_service
	_window_controller = window_controller
	simulation = TavernSimulation.new(int(Time.get_ticks_usec()), initial_layout)
	simulation.restore(save_data)
	simulation.reward_earned.connect(_on_reward)
	simulation.visitor_arrived.connect(_on_visitor)
	simulation.layout_changed.connect(save_now)
	world = TavernWorldView.new()
	world.name = "World"
	world.simulation = simulation
	add_child(world)
	hud = HudView.new()
	hud.name = "Hud"
	add_child(hud)
	hud.configure(simulation, world)
	world.object_clicked.connect(hud.object_activated)
	world.selection_changed.connect(hud.set_selection)
	hud.window_drag_requested.connect(_window_controller.begin_window_drag)
	hud.minimize_requested.connect(_window_controller.minimize_window)
	hud.quit_requested.connect(quit_requested.emit)
	hud.scale_requested.connect(_window_controller.apply_display_scale)
	hud.layout_edited.connect(save_now)
	hud.interaction_changed.connect(_refresh_input_bounds)
	if _save_service != null:
		_save_service.save_failed.connect(_on_save_failed)
	get_window().focus_exited.connect(world.cancel_pointer)
	if _save_service != null and _save_service.recovered_from_backup:
		hud.show_status("已从备份恢复进度。")
	operations.autosave_due.connect(save_now)
	operations.input_bounds_due.connect(_refresh_input_bounds)
	_refresh_input_bounds()
	save_now()


func _process(delta: float) -> void:
	operations.on_update(delta)


func _refresh_input_bounds() -> void:
	_window_controller.set_interaction_bounds(world.interaction_bounds().merge(hud.interaction_bounds()))


func _on_reward(order_id: int, coins: int, xp: int, point: Vector2) -> void:
	world.show_reward(coins, xp, point)
	hud.refresh()
	service_completed.emit(order_id, 3, coins, xp)
	save_now()


func _on_visitor(person_id: String) -> void:
	customer_spawned.emit(person_id.trim_prefix("guest_").to_int())


func save_now() -> Error:
	if _save_service != null and simulation != null:
		return _save_service.save_game(make_save_snapshot())
	return OK


func _on_save_failed(message: String) -> void:
	hud.show_status(message)
	hud.set_panel_open(true)


func make_save_snapshot() -> Dictionary:
	if simulation == null:
		return {}
	var snapshot: Dictionary = simulation.to_snapshot()
	if _window_controller != null:
		snapshot.merge(_window_controller.capture_window_placement(), true)
	return snapshot

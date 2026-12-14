extends Control
class_name TavernLoopController

## 桌面酒馆场景：组装营业模拟、世界绘制和界面，并把它们接到窗口与存档上。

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
## 最近一次刷新穿透区域的耗时（微秒），供性能检查读取。
var bounds_usec: int = 0
var _save_service: SaveService
var _window_controller: DesktopWindowController


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(TavernLayout.DEFAULT_WIDTH, TavernLayout.HEIGHT)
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
	var canvas: Vector2 = window_controller.canvas_size
	size = canvas
	if save_service != null:
		simulation = save_service.resume_tavern(save_data, canvas.x, initial_layout)
	else:
		simulation = TavernSimulation.new(Time.get_ticks_usec(), initial_layout, canvas.x)
		simulation.restore(save_data)
	world = TavernWorldView.new()
	world.name = "World"
	world.simulation = simulation
	world.size = canvas
	add_child(world)
	hud = HudView.new()
	hud.name = "Hud"
	add_child(hud)
	hud.configure(simulation, world)
	simulation.reward_earned.connect(_on_reward)
	simulation.tip_earned.connect(_on_tip)
	simulation.material_collected.connect(world.show_material)
	simulation.layout_changed.connect(save_now)
	simulation.progress.level_up.connect(_on_level_up)
	world.object_clicked.connect(hud.object_activated)
	world.selection_changed.connect(hud.set_selection)
	hud.minimize_requested.connect(_window_controller.minimize_window)
	hud.quit_requested.connect(quit_requested.emit)
	hud.scale_requested.connect(_window_controller.apply_display_scale)
	hud.layout_edited.connect(save_now)
	hud.research_requested.connect(_open_workshop)
	hud.interaction_changed.connect(_refresh_input_bounds)
	_window_controller.canvas_changed.connect(_on_canvas_changed)
	if _save_service != null:
		_save_service.save_failed.connect(_on_save_failed)
	get_window().focus_exited.connect(world.cancel_pointer)
	if _save_service != null and _save_service.recovered_from_backup:
		hud.show_toast("已从备份恢复进度。")
	operations.autosave_due.connect(save_now)
	operations.input_bounds_due.connect(_refresh_input_bounds)
	_refresh_input_bounds()
	save_now()


func _process(delta: float) -> void:
	operations.on_update(delta)


func _open_workshop(target: String) -> void:
	world.cancel_pointer()
	DrinkWorkshop.open(self, simulation.progress, save_now, target)


func _on_canvas_changed(canvas: Vector2) -> void:
	size = canvas
	simulation.set_canvas_width(canvas.x)
	world.set_canvas_width(canvas.x)
	hud.set_canvas_width(canvas.x)
	_refresh_input_bounds()


## Windows 上穿透区域同时裁剪画面，所以每一帧都要让它跟上会动的东西。
func _refresh_input_bounds() -> void:
	var started: int = Time.get_ticks_usec()
	var rects: Array[Rect2] = world.interaction_rects()
	rects.append_array(hud.interaction_rects())
	_window_controller.set_interaction_rects(rects)
	bounds_usec = Time.get_ticks_usec() - started


func _on_reward(coins: int, xp: int, point: Vector2) -> void:
	world.show_reward(coins, xp, point)
	hud.pulse_assets()


func _on_tip(coins: int, point: Vector2) -> void:
	world.show_tip(coins, point)
	hud.pulse_assets()


func _on_level_up(_level: int) -> void:
	hud.pulse_assets()
	save_now()


func save_now() -> Error:
	if _save_service != null and simulation != null:
		return _save_service.save_game(make_save_snapshot())
	return OK


func _on_save_failed(message: String) -> void:
	hud.show_toast(message)


func make_save_snapshot() -> Dictionary:
	if simulation == null:
		return {}
	var snapshot: Dictionary = simulation.to_snapshot()
	if _window_controller != null:
		snapshot.merge(_window_controller.capture_window_placement(), true)
	return snapshot

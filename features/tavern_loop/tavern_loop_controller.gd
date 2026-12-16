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
var audio: TavernAudioDirector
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
	audio = TavernAudioDirector.new()
	audio.name = "AudioDirector"
	add_child(audio)
	audio.bind_simulation(simulation, false)
	simulation.reward_earned.connect(_on_reward)
	simulation.tip_earned.connect(_on_tip)
	simulation.material_collected.connect(world.show_material)
	simulation.layout_changed.connect(save_now)
	simulation.progress.level_up.connect(_on_level_up)
	simulation.progress.reputation_up.connect(_on_reputation_up)
	simulation.focus_session_completed.connect(_on_focus_session_completed)
	simulation.purr_choir_triggered.connect(_on_purr_choir_triggered)
	simulation.vip_guest_arrived.connect(_on_vip_guest_arrived)
	simulation.cat_leveled_up.connect(_on_cat_leveled_up)
	world.object_clicked.connect(_on_world_object_clicked)
	world.selection_changed.connect(hud.set_selection)
	world.drag_started.connect(_on_world_drag_started)
	world.drag_ended.connect(_on_world_drag_ended)
	world.interior_requested.connect(_on_interior_requested)
	hud.minimize_requested.connect(_window_controller.minimize_window)
	hud.quit_requested.connect(quit_requested.emit)
	hud.scale_requested.connect(_window_controller.apply_display_scale)
	hud.layout_edited.connect(save_now)
	hud.research_requested.connect(_open_workshop)
	hud.interaction_changed.connect(_refresh_input_bounds)
	hud.sfx_requested.connect(_on_hud_sfx_requested)
	_window_controller.canvas_changed.connect(_on_canvas_changed)
	if _save_service != null:
		_save_service.save_failed.connect(_on_save_failed)
	get_window().focus_exited.connect(world.cancel_pointer)
	if _save_service != null and _save_service.recovered_from_backup:
		hud.show_toast("已从备份恢复进度。")
	elif simulation != null and simulation.progress != null and simulation.progress.has_offline_report():
		var off_rep: Dictionary = simulation.progress.pending_offline_report
		var dur_txt := TavernProgress.format_offline_duration(int(off_rep.get("seconds", 180)))
		hud.show_toast("元宝交班简报：离线值守 %s 攒下 +%d 金币（去经营→荣誉册领取）" % [dur_txt, int(off_rep.get("coins", 0))])
	operations.autosave_due.connect(save_now)
	operations.input_bounds_due.connect(_refresh_input_bounds)
	_refresh_input_bounds()
	save_now()


func _process(delta: float) -> void:
	operations.on_update(delta)


func _open_workshop(target: String) -> void:
	if audio != null:
		audio.play_cue(&"ui_click", 1.04, -18.0)
	world.cancel_pointer()
	var ws_win: Window = DrinkWorkshop.open(self, simulation.progress, save_now, target)
	if ws_win != null and not ws_win.tree_exited.is_connected(_on_workshop_closed):
		ws_win.tree_exited.connect(_on_workshop_closed, CONNECT_ONE_SHOT)


func _on_workshop_closed() -> void:
	if is_inside_tree() and _window_controller != null:
		_window_controller.restore_desktop_layer.call_deferred()


func _on_world_object_clicked(object_id: String) -> void:
	if audio != null and simulation != null:
		var person := simulation.people.get(object_id) as TavernPerson
		if person != null and person.is_cat():
			audio.play_cat_voice(person.cat)
		elif object_id in [TavernWorldView.SHOP, TavernWorldView.CLEANING]:
			audio.play_cue(&"ui_tab", 1.0, -19.0)
	hud.object_activated(object_id)


func _on_world_drag_started(object_id: String) -> void:
	if audio == null or simulation == null:
		return
	var person := simulation.people.get(object_id) as TavernPerson
	if person != null and person.is_cat():
		audio.play_cue(&"cat_pickup", 1.0, -17.5)
	else:
		audio.play_cue(&"ui_click", 0.92, -20.0)


func _on_world_drag_ended(object_id: String) -> void:
	if audio == null or simulation == null:
		return
	var person := simulation.people.get(object_id) as TavernPerson
	if person != null and person.is_cat():
		audio.play_cue(&"cat_land", 1.05 if not person.cat.station.is_empty() else 0.95, -17.5)
	else:
		audio.play_cue(&"ui_click", 1.06, -20.0)


func _on_interior_requested() -> void:
	if audio != null:
		audio.play_cue(&"door_chime", 1.0, -16.0, 40)


func _on_hud_sfx_requested(cue: StringName) -> void:
	if audio != null:
		audio.play_cue(cue)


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


func _on_reputation_up(rank: int) -> void:
	hud.pulse_assets()
	hud.show_toast("名店声望晋升至 ★%d！可在「经营 → 荣誉册」领取补给礼盒" % rank)
	save_now()


func _on_focus_session_completed(minutes: int, reward_coins: int) -> void:
	if audio != null:
		audio.play_cue(&"medal_unlock", 1.0, -15.5, 60)
	if world != null and simulation != null:
		world.spawn_celebration_burst(simulation.layout.shop_bounds().get_center(), 12, TavernTheme.GOLD, TavernTheme.CYAN)
	if hud != null:
		hud.pulse_assets()
		hud.show_toast("伴工专注 %d 分钟圆满！全员猫猫呼噜鼓舞，赠茶歇礼 +%d 金币" % [minutes, reward_coins])
	save_now()


func _on_purr_choir_triggered(duty_count: int, center: Vector2) -> void:
	if audio != null:
		audio.play_cue(&"medal_unlock", 1.08, -17.0, 45)
	if world != null:
		world.spawn_celebration_burst(center, 10, TavernTheme.GOLD, TavernTheme.NEON_PINK)
	if hud != null:
		hud.show_toast("♪ 全员呼噜协奏！%d 只当班猫猫齐声打呼噜，干劲满满！" % duty_count)


func _on_vip_guest_arrived(vip_id: String, _person_id: String, point: Vector2) -> void:
	if world != null:
		var safe_pt := Vector2(clampf(point.x, 48.0, maxf(48.0, world.size.x - 48.0)), 182.0)
		world.spawn_celebration_burst(safe_pt, 6, TavernTheme.GOLD, Color.WHITE)
	if hud != null and not hud.peek_mode and simulation != null and simulation.progress != null:
		if TavernCatalog.VIP_REGULARS.has(vip_id) and not bool(simulation.progress.vip_wishes.get(vip_id, false)):
			var ve: Dictionary = TavernCatalog.VIP_REGULARS[vip_id]
			var wishes: Array = ve.get("wishes", [])
			var w_name := simulation.progress.drink_name(str(wishes[0])) if not wishes.is_empty() else "精酿好酒"
			hud.show_toast("★ 街区熟客「%s·%s」进店啦！（心愿：%s）" % [str(ve["name"]), str(ve["role"]), w_name])


func _on_cat_leveled_up(cat_uid: int, new_level: int, point: Vector2) -> void:
	if world != null:
		var safe_pt := Vector2(clampf(point.x, 36.0, maxf(36.0, world.size.x - 36.0)), 184.0)
		world.spawn_celebration_burst(safe_pt, 10 if new_level >= TavernCatalog.CAT_MAX_LEVEL else 6, TavernTheme.GOLD, TavernTheme.CYAN)
	if hud != null and not hud.peek_mode and new_level >= TavernCatalog.CAT_MAX_LEVEL and simulation != null and simulation.progress != null:
		var c_ref := simulation.progress.cat_by_uid(cat_uid)
		if c_ref != null:
			hud.show_toast("★ 猫猫「%s」满级晋升 Lv.5 首席猫匠！" % c_ref.name)


func _exit_tree() -> void:
	var host_win := get_window()
	if host_win != null and world != null and host_win.focus_exited.is_connected(world.cancel_pointer):
		host_win.focus_exited.disconnect(world.cancel_pointer)
	if simulation != null:
		if simulation.focus_session_completed.is_connected(_on_focus_session_completed):
			simulation.focus_session_completed.disconnect(_on_focus_session_completed)
		if simulation.purr_choir_triggered.is_connected(_on_purr_choir_triggered):
			simulation.purr_choir_triggered.disconnect(_on_purr_choir_triggered)
		if simulation.vip_guest_arrived.is_connected(_on_vip_guest_arrived):
			simulation.vip_guest_arrived.disconnect(_on_vip_guest_arrived)
		if simulation.cat_leveled_up.is_connected(_on_cat_leveled_up):
			simulation.cat_leveled_up.disconnect(_on_cat_leveled_up)
	if simulation != null and simulation.progress != null:
		if simulation.progress.level_up.is_connected(_on_level_up):
			simulation.progress.level_up.disconnect(_on_level_up)
		if simulation.progress.reputation_up.is_connected(_on_reputation_up):
			simulation.progress.reputation_up.disconnect(_on_reputation_up)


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

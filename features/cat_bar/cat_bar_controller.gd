extends Node2D
class_name CatBarController

signal mode_changed(mode: CatBarModeController.Mode)
signal exterior_requested
signal phone_open_rejected(reason: String)
signal action_rejected(reason: String)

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
var audio: TavernAudioDirector
var _mode_controller := CatBarModeController.new()
var _save_service: SaveService
var _window_controller: DesktopWindowController
var _layout_session: GDSceneEditorRuntime.PlacementSession
var _service_layout_ready: bool = false
var _workshop: Window
var _exterior_transition_pending: bool = false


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
	_phone_shell.app_sfx_requested.connect(_on_phone_sfx_requested)
	_phone_shell.photo_captured.connect(_on_phone_photo_captured)
	_phone_shell.set_open(false)
	audio = TavernAudioDirector.new()
	audio.name = "AudioDirector"
	add_child(audio)
	if _hud != null and not _hud.audio_preset_cycled.is_connected(_on_audio_preset_cycled):
		_hud.audio_preset_cycled.connect(_on_audio_preset_cycled)
	if _hud != null and not _hud.jukebox_cycled.is_connected(_on_audio_preset_cycled):
		_hud.jukebox_cycled.connect(_on_audio_preset_cycled)
	if _hud != null:
		if not _hud.bartender_interacted.is_connected(interact_bartender):
			_hud.bartender_interacted.connect(interact_bartender)
		if not _hud.worker_interacted.is_connected(interact_worker):
			_hud.worker_interacted.connect(interact_worker)
		if not _hud.trophy_interacted.is_connected(interact_trophy):
			_hud.trophy_interacted.connect(interact_trophy)
		if not _hud.stage_mic_interacted.is_connected(interact_stage_mic):
			_hud.stage_mic_interacted.connect(interact_stage_mic)
		if not _hud.jukebox_prop_interacted.is_connected(interact_jukebox_prop):
			_hud.jukebox_prop_interacted.connect(interact_jukebox_prop)
		if not _hud.window_interacted.is_connected(interact_panoramic_window):
			_hud.window_interacted.connect(interact_panoramic_window)
		if not _hud.menu_drink_edit_requested.is_connected(enter_mixing):
			_hud.menu_drink_edit_requested.connect(enter_mixing)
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
	_exterior_transition_pending = false
	if _save_service != null and not _save_service.save_failed.is_connected(_on_save_failed):
		_save_service.save_failed.connect(_on_save_failed)
	if business == null:
		business = CatBarBusiness.new()
	if _save_service != null:
		# 大厅的 960 像素宽度仅用于绘制，外场模拟保留原有桌面画布尺寸。
		operations.simulation = _save_service.resume_tavern(saved, window_controller.canvas_size.x)
	else:
		operations.simulation = TavernSimulation.new()
		simulation.restore(saved)
	business.restore(simulation, saved)
	if audio != null:
		audio.bind_simulation(simulation, true)
	_phone_shell.bind_wechat(business.wechat)
	_phone_shell.bind_tavern(simulation)
	business.record_time_progress()
	if not business.wechat.state_changed.is_connected(_on_wechat_state_changed):
		business.wechat.state_changed.connect(_on_wechat_state_changed)
	_hud.bind_tavern(simulation)
	if not simulation.progress.changed.is_connected(_sync_business_presentation):
		simulation.progress.changed.connect(_sync_business_presentation)
	if not simulation.layout_changed.is_connected(_sync_business_presentation):
		simulation.layout_changed.connect(_sync_business_presentation)
	if not simulation.notice.is_connected(_on_notice):
		simulation.notice.connect(_on_notice)
	if not simulation.reward_earned.is_connected(_on_sale):
		simulation.reward_earned.connect(_on_sale)
	if not simulation.bonus_earned.is_connected(_on_bonus_earned):
		simulation.bonus_earned.connect(_on_bonus_earned)
	if not operations.autosave_due.is_connected(_on_autosave_due):
		operations.autosave_due.connect(_on_autosave_due)
	if not operations.input_bounds_due.is_connected(_sync_live_weather):
		operations.input_bounds_due.connect(_sync_live_weather)
	_sync_business_presentation()
	_apply_focus_owner(_mode_controller.focus_owner)
	save_now()


func _process(delta: float) -> void:
	# 正式入口由 GdesignerTools 调用同一系统，此处仅用于独立运行。
	operations.on_update(delta)


func _on_notice(_text: String) -> void:
	if business != null:
		business.record_time_progress()
	_sync_business_presentation()


func _on_autosave_due() -> void:
	if business != null:
		business.record_time_progress()
	save_now()


func _sync_live_weather() -> void:
	if simulation != null and _world_view != null:
		_world_view.set_night(simulation.is_night())
		_world_view.set_weather(simulation.current_weather())


func _on_sale(_coins: int, _xp: int, _point: Vector2) -> void:
	business.record_sale()
	if _patron_ambience != null:
		_patron_ambience.trigger_cheers(false)
	_sync_business_presentation()


func _on_bonus_earned(_extra: int, _mat: String, _cnt: int, _point: Vector2) -> void:
	if _patron_ambience != null:
		_patron_ambience.trigger_cheers(true)


func _on_save_failed(message: String) -> void:
	_exterior_transition_pending = false
	_reject_action(message + "（暂未切换场景）")


func _sync_business_presentation() -> void:
	if simulation == null:
		return
	if business != null:
		business.sync_milestones()
	var snap := CatBarStatusPresenter.build_snapshot(simulation)
	var is_open := bool(snap["is_open"])
	_world_view.set_night(simulation.is_night())
	_world_view.set_weather(simulation.current_weather())
	_world_view.set_business_open(is_open)
	var live_colors: Array[Color] = []
	for did: String in simulation.progress.menu:
		live_colors.append(TavernCatalog.drink(did)["color"] as Color)
	_world_view.sync_hall_showcase(live_colors, simulation.progress.reputation_rank(), simulation.progress.demo_cleared)
	_world_view.sync_stage_mic(simulation.progress.level() >= 3 or simulation.progress.prosperity >= 25)
	var bgm_live := is_open and not simulation.progress.is_audio_muted() and simulation.progress.bgm_enabled
	_world_view.sync_jukebox_state(bgm_live, simulation.progress.bgm_track)
	_patron_ambience.set_menu_colors(live_colors)
	_patron_ambience.set_business_open(is_open)
	var bartender := _staff_at(bartender_placement_id)
	if bartender != null:
		bartender.visible = bool(snap["bartender_visible"])
		bartender.set_on_duty(bool(snap["bartender_on_duty"]), "")
	var worker := _staff_at(worker_placement_id)
	if worker != null:
		worker.visible = bool(snap["worker_visible"])
		worker.set_on_duty(bool(snap["worker_on_duty"]), "")
	_phone_shell.set_shift_memo(
		str(snap["phone_memo"]),
		str(snap["phone_headline"]),
		is_open
	)
	_phone_shell.refresh_companion_apps()
	_hud.refresh_live_status()


func refresh_business_presentation() -> void:
	_sync_business_presentation()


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
	if _layout_session == null:
		return null
	var point := _layout_session.instance_registry.try_get_node(id).get("node") as GDActorSpawnPoint2D
	return point.spawned_actor as CatBarStaffActor if point != null else null


func get_bartender_actor() -> CatBarStaffActor:
	return _staff_at(bartender_placement_id)


func get_worker_actor() -> CatBarStaffActor:
	return _staff_at(worker_placement_id)


func _exit_tree() -> void:
	if simulation != null:
		if simulation.progress != null and simulation.progress.changed.is_connected(_sync_business_presentation):
			simulation.progress.changed.disconnect(_sync_business_presentation)
		if simulation.layout_changed.is_connected(_sync_business_presentation):
			simulation.layout_changed.disconnect(_sync_business_presentation)
		if simulation.notice.is_connected(_on_notice):
			simulation.notice.disconnect(_on_notice)
		if simulation.reward_earned.is_connected(_on_sale):
			simulation.reward_earned.disconnect(_on_sale)
		if simulation.bonus_earned.is_connected(_on_bonus_earned):
			simulation.bonus_earned.disconnect(_on_bonus_earned)
	if business != null and business.wechat != null and business.wechat.state_changed.is_connected(_on_wechat_state_changed):
		business.wechat.state_changed.disconnect(_on_wechat_state_changed)
	if _save_service != null and _save_service.save_failed.is_connected(_on_save_failed):
		_save_service.save_failed.disconnect(_on_save_failed)
	if _layout_session != null:
		_layout_session.dispose()


func _reject_action(reason: String) -> void:
	# 手机或研发窗口已覆盖大厅时，不在背景悬挂冗余大厅警告，仅记录诊断原因并发出信号
	var show_on_hall := _mode_controller.mode == CatBarModeController.Mode.OVERVIEW
	if _hud != null:
		_hud.show_feedback_reason(reason, show_on_hall)
	action_rejected.emit(reason)


func enter_mixing(target_drink_id: String = "") -> bool:
	if _exterior_transition_pending:
		_reject_action("正在切换回桌面外场，请稍候")
		return false
	if simulation == null:
		_reject_action("营业账本尚未就绪，暂时无法打开研发台")
		return false
	if _mode_controller.mode == CatBarModeController.Mode.PHONE_OPEN:
		_reject_action("正在查看手机，请先收起手机再使用研发台")
		return false
	if _mode_controller.mode == CatBarModeController.Mode.MIXING:
		_reject_action("酒水研发台已处于开启状态")
		return false
	if not _mode_controller.request_mode(CatBarModeController.Mode.MIXING):
		return false
	if _hud != null:
		_hud.clear_feedback_reason()
	if audio != null:
		audio.play_cue(&"ui_click", 1.04, -17.5)
	_workshop = DrinkWorkshop.open(self, simulation.progress, save_now, target_drink_id)
	_workshop.tree_exited.connect(_on_workshop_closed, CONNECT_ONE_SHOT)
	return true


func _on_workshop_closed() -> void:
	_workshop = null
	if is_inside_tree():
		_mode_controller.request_mode(CatBarModeController.Mode.OVERVIEW)
		_sync_business_presentation()


func open_phone() -> bool:
	if _exterior_transition_pending:
		var msg := "正在切换回桌面外场，请稍候"
		phone_open_rejected.emit(msg)
		_reject_action(msg)
		return false
	if _mode_controller.mode == CatBarModeController.Mode.MIXING:
		var reason := "研发台开启中，请先关闭研发台再打开手机"
		phone_open_rejected.emit(reason)
		_reject_action(reason)
		return false
	if _mode_controller.mode == CatBarModeController.Mode.PHONE_OPEN:
		return false
	if not _mode_controller.open_phone():
		var fallback_reason := "请先关闭当前窗口再看手机"
		phone_open_rejected.emit(fallback_reason)
		_reject_action(fallback_reason)
		return false
	if _hud != null:
		_hud.clear_feedback_reason()
	if audio != null:
		audio.play_cue(&"ui_tab", 1.06, -18.0)
	_sync_business_presentation()
	_phone_shell.set_open(true)
	_patron_ambience.set_suspended(true)
	return true


func close_phone() -> bool:
	if not _mode_controller.close_phone():
		return false
	_phone_shell.set_open(false)
	_patron_ambience.set_suspended(false)
	return true


func request_exterior() -> bool:
	if _exterior_transition_pending:
		return false
	if _mode_controller.focus_owner != &"world":
		var blocker := "正在查看手机，请先收起手机再回外场" if _mode_controller.mode == CatBarModeController.Mode.PHONE_OPEN else "研发台开启中，请先关闭研发台再回外场"
		_reject_action(blocker)
		return false
	if not exterior_requested.has_connections():
		_reject_action("当前为大厅独立调试模式，未挂载桌面外场")
		return false
	_exterior_transition_pending = true
	if audio != null:
		audio.play_cue(&"door_chime", 0.96, -16.0, 40)
	exterior_requested.emit()
	return true


func get_mode() -> CatBarModeController.Mode:
	return _mode_controller.mode


func get_focus_owner() -> StringName:
	return _mode_controller.focus_owner


func is_phone_visible() -> bool:
	return _phone_shell.is_open()


func get_last_feedback_reason() -> String:
	return _hud.get_last_feedback_reason() if _hud != null else ""


func get_last_coaster_toast() -> String:
	return _hud.get_last_coaster_toast() if _hud != null else ""


func interact_bartender() -> String:
	if _mode_controller.focus_owner != &"world" or simulation == null or simulation.progress == null:
		return ""
	var bartender := get_bartender_actor()
	if bartender == null or not bartender.visible or not bartender.is_on_duty():
		return ""
	if audio != null:
		audio.play_cue(&"cat_purr", 1.0, -16.5, 50)
	if _world_view != null:
		_world_view.spawn_hall_burst(Vector2(440.0, 142.0), "heart")
	var tip := _build_bartender_coaster_tip()
	if _hud != null:
		_hud.show_hall_toast(tip, TavernTheme.GOLD)
	return tip


func interact_worker() -> String:
	if _mode_controller.focus_owner != &"world" or simulation == null or simulation.progress == null:
		return ""
	var worker := get_worker_actor()
	if worker == null or not worker.visible or not worker.is_on_duty():
		return ""
	if audio != null:
		audio.play_cue(&"cat_meow", 1.08, -17.0, 50)
	if _world_view != null:
		_world_view.spawn_hall_burst(Vector2(546.0, 142.0), "heart")
	var tip := _build_worker_floor_tip()
	if _hud != null:
		_hud.show_hall_toast(tip, TavernTheme.CYAN)
	return tip


func interact_trophy() -> String:
	if _mode_controller.focus_owner != &"world" or simulation == null or simulation.progress == null:
		return ""
	if _world_view == null or not _world_view.has_golden_trophy():
		return ""
	if audio != null:
		audio.play_cue(&"medal_unlock", 1.04, -17.0, 50)
	_world_view.spawn_hall_burst(Vector2(256.0, 210.0), "star")
	var prog := simulation.progress
	var rep_rank := prog.reputation_rank()
	var lv_title := ("Lv.5★%d" % rep_rank) if rep_rank > 0 else ("Lv.%d" % prog.level())
	var engrave := "名店金杯铭文：%s · 荣誉勋章 %d/%d · 宗师金印 %d 款 · 累计 %d 杯" % [
		lv_title,
		prog.unlocked_medal_count(),
		TavernCatalog.HONOR_MEDALS.size(),
		prog.mastered_recipe_count(),
		prog.served_total,
	]
	if _hud != null:
		_hud.show_hall_toast(engrave, TavernTheme.GOLD)
	return engrave


func interact_stage_mic() -> String:
	if _mode_controller.focus_owner != &"world" or simulation == null or simulation.progress == null:
		return ""
	if _world_view == null or not _world_view.has_stage_mic() or not _world_view.is_business_open():
		return ""
	if audio != null:
		audio.play_cue(&"jackpot_chime", 1.06, -16.5, 60)
	_world_view.spawn_hall_burst(Vector2(308.0, 202.0), "star")
	var cheered := _patron_ambience.trigger_cheers(true) if _patron_ambience != null else 0
	var track_title := simulation.progress.bgm_track_name()
	var tail := ("，%d 位卡座酒客举杯喝彩！" % cheered) if cheered > 0 else "，暖琥珀灯影随夜曲摇曳。"
	var line := "♪ 驻唱立麦安可 ·「%s」回荡大厅%s" % [track_title, tail]
	if _hud != null:
		_hud.show_hall_toast(line, TavernTheme.NEON_PINK)
	return line


func interact_jukebox_prop() -> String:
	if _mode_controller.focus_owner != &"world" or simulation == null or simulation.progress == null:
		return ""
	var prog := simulation.progress
	if prog.is_audio_muted():
		prog.set_sfx_mode(TavernProgress.SFX_SOFT)
		prog.set_bgm_enabled(true)
	elif not prog.bgm_enabled:
		prog.set_bgm_enabled(true)
	else:
		prog.cycle_bgm_track()
	if _world_view != null:
		_world_view.spawn_hall_burst(Vector2(675.0, 208.0), "star")
	_on_audio_preset_cycled()
	var mood := prog.bgm_track_mood_line()
	if _hud != null:
		_hud.show_hall_toast(mood, TavernTheme.CYAN)
	return mood


func interact_panoramic_window() -> String:
	if _mode_controller.focus_owner != &"world" or simulation == null or simulation.progress == null:
		return ""
	var prog := simulation.progress
	prog.set_weather_mode((prog.weather_mode + 1) % TavernProgress.WEATHER_MODE_NAMES.size())
	_sync_live_weather()
	_sync_business_presentation()
	if audio != null and not prog.is_audio_muted():
		audio.play_cue(&"door_chime", 1.08, -18.5, 40)
	if _world_view != null:
		_world_view.spawn_hall_burst(Vector2(484.0, 88.0), "star")
	save_now()
	var mode_lbl: String = TavernProgress.WEATHER_MODE_NAMES[prog.weather_mode]
	var cur_lbl: String = simulation.weather_display_name()
	var line := "猫头拱窗夜眺：窗外天象切至「%s」（天气偏好：%s）" % [cur_lbl, mode_lbl]
	if _hud != null:
		_hud.show_hall_toast(line, TavernTheme.CYAN)
	return line


func _build_bartender_coaster_tip() -> String:
	var prog := simulation.progress
	var trend_id := prog.trending_drink_id()
	if not trend_id.is_empty() and TavernCatalog.DRINKS.has(trend_id):
		var trend_name := prog.drink_name(trend_id)
		if not prog.is_unlocked(trend_id):
			return "今夜酒签 · 主调师：呼噜~街坊热搜「%s」正热门，点吧台研发调酒试调看看" % trend_name
		if trend_id not in prog.menu:
			return "今夜酒签 · 主调师：呼噜~街坊热搜「%s」已收录，挂上今日酒单最招客" % trend_name
		if prog.infusion_stars(trend_id) < 3 or prog.rating(trend_id) < 100:
			return "今夜酒签 · 主调师：呼噜~热搜在售「%s」还可改良冲刺三星满分" % trend_name
		return "今夜酒签 · 主调师：呼噜~热搜王牌「%s」（%d金）已在售，酒香正浓" % [trend_name, prog.list_price(trend_id)]
	var cur_lv := prog.level()
	for did: String in TavernCatalog.DRINK_ORDER:
		if did == TavernCatalog.BASE_DRINK:
			continue
		if not prog.is_unlocked(did) and int(TavernCatalog.drink(did)["level"]) <= cur_lv:
			return "今夜酒签 · 主调师：呼噜~「%s」已达等级，点吧台研发调酒试调看看" % str(TavernCatalog.drink(did)["name"])
	for mid: String in prog.menu:
		if mid == TavernCatalog.BASE_DRINK:
			continue
		if prog.infusion_stars(mid) < 3 or prog.rating(mid) < 100:
			return "今夜酒签 · 主调师：呼噜~在售「%s」还可改良冲刺三星满分" % prog.drink_name(mid)
	var best_id := TavernCatalog.BASE_DRINK
	var best_price := -1
	for mid: String in prog.menu:
		var p := prog.list_price(mid)
		if p > best_price:
			best_price = p
			best_id = mid
	return "今夜酒签 · 主调师：呼噜~今夜主打招牌「%s」（%d金），酒香正浓" % [prog.drink_name(best_id), maxi(best_price, 0)]


func _build_worker_floor_tip() -> String:
	var prog := simulation.progress
	var w_label := simulation.weather_display_name()
	for vid: String in TavernCatalog.VIP_ORDER:
		if not bool(prog.vip_wishes.get(vid, false)):
			var vdef: Dictionary = TavernCatalog.VIP_REGULARS[vid]
			return "跑堂快讯：%s · 街区熟客「%s」常逛夜巷，偏爱精酿好酒" % [w_label, str(vdef["name"])]
	return "跑堂快讯：%s · 六位街区熟客心愿皆已达成，已奉客 %d 杯" % [w_label, prog.served_total]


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
	_exterior_door.disabled = not in_hall
	_phone_shell.set_entry_enabled(in_hall)
	if _hud != null:
		_hud.set_hall_interactive(in_hall)


func _on_exterior_door_pressed() -> void:
	request_exterior()


func _on_wechat_state_changed() -> void:
	if audio != null:
		audio.play_cue(&"wechat_ping", 1.0, -18.5, 110)
	save_now()


func _on_audio_preset_cycled() -> void:
	if audio != null and simulation != null and simulation.progress != null and not simulation.progress.is_audio_muted():
		audio.play_cue(&"ui_click", 1.08, -18.0, 30)
	if _patron_ambience != null and simulation != null and simulation.progress != null and not simulation.progress.is_audio_muted() and simulation.progress.bgm_enabled:
		_patron_ambience.trigger_cheers(false)
	_sync_business_presentation()
	save_now()


func _on_phone_sfx_requested(cue: StringName) -> void:
	if audio != null:
		audio.play_cue(cue, 1.04, -18.5, 45)


func _on_phone_photo_captured() -> void:
	save_now()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_ev := event as InputEventKey
		if not key_ev.pressed or key_ev.echo or key_ev.ctrl_pressed or key_ev.alt_pressed or key_ev.meta_pressed:
			return
		var focus_ctrl := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
		if focus_ctrl is LineEdit or focus_ctrl is TextEdit:
			return
		if handle_hall_hotkey(key_ev.keycode) and is_inside_tree():
			get_viewport().set_input_as_handled()


func handle_hall_hotkey(keycode: Key) -> bool:
	if _exterior_transition_pending or simulation == null or simulation.progress == null:
		return false
	if _mode_controller == null or _mode_controller.mode != CatBarModeController.Mode.OVERVIEW:
		return false
	match keycode:
		KEY_P:
			return open_phone()
		KEY_R:
			return enter_mixing()
		KEY_J:
			simulation.progress.cycle_bgm_track()
			_on_audio_preset_cycled()
			if _hud != null:
				_hud.show_hall_toast(simulation.progress.bgm_track_mood_line(), TavernTheme.CYAN)
			return true
		KEY_W:
			return not interact_panoramic_window().is_empty()
		KEY_M:
			var now_muted := simulation.progress.toggle_quick_mute()
			_on_audio_preset_cycled()
			if _hud != null:
				_hud.show_hall_toast(
					"大厅已静音（按 M 恢复音效）" if now_muted else ("大厅音效已恢复（%s）" % simulation.progress.audio_preset_label()),
					TavernTheme.GOLD
				)
			return true
		KEY_F1:
			if audio != null and not simulation.progress.is_audio_muted():
				audio.play_cue(&"ui_click", 1.04, -18.0, 30)
			if _hud != null:
				_hud.show_hall_toast("大厅热键：P手机 · R研发台 · J切歌 · W天气 · M静音", TavernTheme.GOLD)
			return true
	return false

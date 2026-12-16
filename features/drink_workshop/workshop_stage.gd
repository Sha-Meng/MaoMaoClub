extends Control
class_name WorkshopStage

## 1080×660 全屏实体调酒工作台：负责物件弹性表现、悬停名称、长按蓄力、防呆纠偏与直接鼠标调酒工序。
signal inspect_requested(item_id: StringName, anchor: Vector2)
signal book_requested
signal menu_requested
signal ticket_requested
signal tasting_requested(auto_triggered: bool)
signal exit_requested
signal state_changed
signal garnish_changed(index: int)

const STAGE_SIZE := Vector2(1080.0, 660.0)
const DRAG_THRESHOLD: float = 10.0
const LONG_PRESS_DELAY: float = 0.45
const CHARGE_RING_DELAY: float = 0.16
const HOVER_RESUME_DISTANCE: float = 14.0

const DOSAGE_PLAQUE_RECT := Rect2(246.0, 10.0, 588.0, 48.0)
const SHAKER_HOME := Vector2(548.0, 520.0)
const SHAKER_BADGE_POS := Vector2(586.0, 304.0)
const SHAKER_POUR_ZONE := Rect2(456.0, 236.0, 196.0, 392.0)
const SHAKER_DROP_RECT := Rect2(452.0, 340.0, 196.0, 286.0)
const JIGGER_DROP_RECT := Rect2(368.0, 486.0, 86.0, 132.0)
const COUPE_HOME := Vector2(832.0, 500.0)
const COUPE_DROP_RECT := Rect2(752.0, 416.0, 160.0, 174.0)
const SINK_DROP_RECT := Rect2(220.0, 556.0, 112.0, 86.0)
const SEALED_CAP_KNOB_RECT := Rect2(492.0, 360.0, 112.0, 66.0)


class PropState extends RefCounted:
	var id: StringName
	var title: String
	var home: Vector2
	var hit_rect: Rect2
	var draggable: bool
	var offset: WorkbenchSpring.Vec2
	var scale: WorkbenchSpring.Vec2
	var angle: WorkbenchSpring.Scalar

	func _init(p_id: StringName, p_title: String, p_home: Vector2, p_rect: Rect2, p_drag: bool = true) -> void:
		id = p_id
		title = p_title
		home = p_home
		hit_rect = p_rect
		draggable = p_drag
		offset = WorkbenchSpring.Vec2.new(Vector2.ZERO, 28.0, 0.46)
		scale = WorkbenchSpring.Vec2.new(Vector2.ONE, 32.0, 0.42)
		angle = WorkbenchSpring.Scalar.new(0.0, 26.0, 0.50)

	func step(delta: float) -> void:
		offset.step(delta)
		scale.step(delta)
		angle.step(delta)


class SplashDrop extends RefCounted:
	var pos: Vector2
	var vel: Vector2
	var color: Color
	var life: float
	var max_life: float
	var radius: float


class FloatBadge extends RefCounted:
	var text: String
	var pos: Vector2
	var color: Color
	var age: float = 0.0
	var duration: float = 1.45


var trial: DrinkTrial
var progress: TavernProgress
var sfx: WorkbenchSfx
var weather_source: Callable = Callable()
var backdrop_override: Texture2D = null: set = set_backdrop_override
var overlay_blocked: bool = false
var meter: float = 0.0
var mixing: bool = false
var cup_poured: bool = false
var completed_tastings: int = 0

var _props: Dictionary[StringName, PropState] = {}
var _prop_order: Array[StringName] = []
var _adapter := MixingVesselAdapter.new()
var _snapshot := MixingVesselVisualSnapshot.new()

var _time: float = 0.0
var _sealed: bool = false
var _jigger_kind: int = -1
var _aroma_sparkle: float = 0.0
var _sweet_chime_played: bool = false
var _method_warned: bool = false
var _meter_before_gesture: float = 0.0
var _undo_stack: Array[Dictionary] = []

var _pointer: Vector2 = Vector2(-100.0, -100.0)
var _pointer_vel: Vector2 = Vector2.ZERO
var _hover_id: StringName = &""
var _pill_scale := WorkbenchSpring.Scalar.new(0.0, 34.0, 0.44)
var _hover_suppressed: bool = false
var _hover_suppress_origin: Vector2 = Vector2.ZERO

var _press_id: StringName = &""
var _press_origin: Vector2 = Vector2.ZERO
var _press_clock: float = 0.0
var _long_press_fired: bool = false
var _long_press_hold_id: StringName = &""
var _long_press_hold_origin: Vector2 = Vector2.ZERO

var _drag_id: StringName = &""
var _drag_grab_offset: Vector2 = Vector2.ZERO

var _stir_active: bool = false
var _click_stir_hold: bool = false
var _stir_phase: float = 0.0
var _stir_sound_accum: float = 0.0

var _click_shake_hold: bool = false
var _shake_last_delta: Vector2 = Vector2.ZERO
var _shake_sound_accum: float = 0.0
var _slosh_wave: float = 0.0

var _pour_fx_clock: float = -1.0
var _pour_fx_from: Vector2 = Vector2.ZERO
var _pour_fx_to: Vector2 = Vector2.ZERO
var _pour_fx_color: Color = Color.WHITE
var _pour_fx_bottle_idx: int = -1

var _serve_pour_clock: float = -1.0
var _auto_taste_clock: float = -1.0
var _ice_ripple_clock: float = -1.0
var _bell_ring_wave: float = 0.0
var _cat_emote_clock: float = -1.0
var _cat_emote_text: String = "♪"
var _last_coach_tip: String = ""

var _drops: Array[SplashDrop] = []
var _badges: Array[FloatBadge] = []


func _ready() -> void:
	size = STAGE_SIZE
	custom_minimum_size = STAGE_SIZE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_adapter.visual_snapshot_changed.connect(_on_snapshot)
	add_child(_adapter)
	if sfx == null:
		sfx = WorkbenchSfx.new()
		sfx.name = "WorkbenchSfx"
		add_child(sfx)
	_register_props()
	mouse_exited.connect(_on_mouse_exited)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		cancel_interactions(true)


func _register_props() -> void:
	for i: int in 5:
		var x := 92.0 + float(i) * 90.0
		_add_prop(StringName("spirit_%d" % i), DrinkTrial.SPIRITS[i], Vector2(x, 324.0), Rect2(x - 37.0, 254.0, 74.0, 140.0), true)
	_add_prop(&"recipe_ticket", "目标配方便签", Vector2(576.0, 392.0), Rect2(538.0, 360.0, 76.0, 64.0), false)
	_add_prop(&"recipe_book", "研发图鉴", Vector2(690.0, 392.0), Rect2(648.0, 360.0, 84.0, 66.0), false)
	_add_prop(&"calico_cat", "试饮官三花", Vector2(800.0, 292.0), Rect2(692.0, 220.0, 216.0, 136.0), false)
	_add_prop(&"menu_board", "今日菜单", Vector2(998.0, 396.0), Rect2(960.0, 360.0, 76.0, 72.0), false)
	_add_prop(&"exit_sign", "返回酒馆", Vector2(1026.0, 36.0), Rect2(994.0, 12.0, 64.0, 48.0), false)

	_add_prop(&"lemon_juice", "柠檬汁", Vector2(96.0, 486.0), Rect2(60.0, 430.0, 72.0, 110.0), true)
	_add_prop(&"simple_syrup", "糖浆", Vector2(188.0, 486.0), Rect2(152.0, 430.0, 72.0, 110.0), true)
	_add_prop(&"specialty_dish", "特调秘料", Vector2(280.0, 498.0), Rect2(240.0, 464.0, 80.0, 56.0), true)
	_add_prop(&"undo_scoop", "撤回上一份", Vector2(342.0, 546.0), Rect2(315.0, 523.0, 54.0, 46.0), false)
	_add_prop(&"ice_bucket", "冰桶", Vector2(132.0, 600.0), Rect2(80.0, 550.0, 104.0, 96.0), true)
	_add_prop(&"bar_sink", "倒酒重调", Vector2(276.0, 602.0), Rect2(230.0, 570.0, 92.0, 64.0), false)

	_add_prop(&"jigger", "双头量酒器", Vector2(416.0, 556.0), Rect2(378.0, 500.0, 76.0, 112.0), true)
	_add_prop(&"shaker", "雪克调酒壶", SHAKER_HOME, Rect2(482.0, 428.0, 132.0, 192.0), true)
	_add_prop(&"bar_spoon", "长柄吧勺", Vector2(684.0, 504.0), Rect2(634.0, 456.0, 100.0, 94.0), true)
	_add_prop(&"shaker_lid", "摇杯盖", Vector2(684.0, 596.0), Rect2(632.0, 560.0, 104.0, 72.0), true)

	_add_prop(&"coupe_glass", "品鉴酒杯", COUPE_HOME, Rect2(768.0, 432.0, 128.0, 144.0), false)
	_add_prop(&"service_bell", "出品品鉴铃", Vector2(966.0, 522.0), Rect2(922.0, 482.0, 88.0, 72.0), false)
	for g: int in 3:
		var gx := 814.0 + float(g) * 84.0
		_add_prop(StringName("garnish_%d" % g), DrinkTrial.GARNISHES[g], Vector2(gx, 616.0), Rect2(gx - 39.0, 590.0, 78.0, 52.0), true)


func _add_prop(id: StringName, title: String, home: Vector2, rect: Rect2, draggable: bool) -> void:
	var p := PropState.new(id, title, home, rect, draggable)
	_props[id] = p
	_prop_order.append(id)
	if id == &"calico_cat":
		_sync_backdrop_cat_layout()


func set_backdrop_override(value: Texture2D) -> void:
	backdrop_override = value
	_sync_backdrop_cat_layout()
	queue_redraw()


func is_using_square_660_backdrop() -> bool:
	var tex := backdrop_override if backdrop_override != null else WorkbenchArt.BACKDROP
	return tex != null and tex.get_width() < 960


func _sync_backdrop_cat_layout() -> void:
	if not _props.has(&"calico_cat"):
		return
	var cat := _props[&"calico_cat"]
	if is_using_square_660_backdrop():
		cat.home = Vector2(905.0, 292.0)
		cat.hit_rect = Rect2(838.0, 212.0, 134.0, 158.0)
	else:
		cat.home = Vector2(800.0, 292.0)
		cat.hit_rect = Rect2(692.0, 220.0, 216.0, 136.0)


func is_auto_tasting_pending() -> bool:
	return _serve_pour_clock >= 0.0 or _auto_taste_clock >= 0.0


func _on_snapshot(value: MixingVesselVisualSnapshot) -> void:
	_snapshot = value


func _on_mouse_exited() -> void:
	if _drag_id == &"" and not mixing:
		_set_hover(&"")


func has_active_gesture() -> bool:
	return _drag_id != &"" or mixing or _stir_active or _click_shake_hold or _click_stir_hold or (_press_id != &"" and not _long_press_fired)


func is_click_timing_mix_active() -> bool:
	return (_click_shake_hold and mixing) or (_click_stir_hold and _stir_active)


func has_long_press_drag_candidate() -> bool:
	return _long_press_hold_id != &""


func long_press_candidate_id() -> StringName:
	return _long_press_hold_id


func long_press_candidate_origin() -> Vector2:
	return _long_press_hold_origin


func clear_long_press_drag_candidate() -> void:
	_long_press_hold_id = &""


func should_promote_long_press(point: Vector2) -> bool:
	if _long_press_hold_id == &"" or not _is_inside_stage(point):
		return false
	if point.distance_to(_long_press_hold_origin) <= 28.0:
		return false
	if _long_press_hold_id == &"shaker" and _sealed:
		return true
	var p := _props.get(_long_press_hold_id) as PropState
	return p != null and p.draggable


func apply_promoted_long_press_drag(pid: StringName, origin: Vector2, point: Vector2, release_now: bool) -> void:
	_long_press_hold_id = &""
	if pid == &"":
		return
	_press_id = pid
	_press_origin = origin
	_press_clock = 0.0
	_long_press_fired = false
	_pointer = point
	_begin_drag_from_press(point)
	if release_now:
		if mixing and not _click_shake_hold:
			_apply_hand_shake(point - origin)
			_finish_mix(true)
			_press_id = &""
			_suppress_hover_at(point)
		elif _drag_id != &"":
			_update_active_drag(point, point - origin)
			_finish_active_drag(point)
			_press_id = &""
			_suppress_hover_at(point)
	elif _drag_id != &"":
		_update_active_drag(point, point - origin)


func _is_inside_stage(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, STAGE_SIZE).grow(2.0).has_point(point)


func can_undo() -> bool:
	return trial != null and not _undo_stack.is_empty() and trial.strength < 0 and not cup_poured and not _sealed


func set_overlay_blocked(blocked: bool) -> void:
	overlay_blocked = blocked
	if blocked:
		var keep_id := _long_press_hold_id
		var keep_origin := _long_press_hold_origin
		cancel_interactions(false)
		_long_press_hold_id = keep_id
		_long_press_hold_origin = keep_origin
	else:
		_long_press_hold_id = &""
	_suppress_hover_at(_pointer)


func _suppress_hover_at(point: Vector2) -> void:
	_hover_suppressed = true
	_hover_suppress_origin = point
	_set_hover(&"")
	_pill_scale.snap(0.0)


func cancel_interactions(rollback_unfinished_mix: bool = true) -> void:
	if mixing:
		if rollback_unfinished_mix and trial != null and trial.strength < 0:
			meter = _meter_before_gesture
		_finish_mix(false)
	if _stir_active or _click_stir_hold:
		if rollback_unfinished_mix and trial != null and trial.strength < 0:
			meter = _meter_before_gesture
		_click_stir_hold = false
		_stir_active = false
	_click_shake_hold = false
	_long_press_hold_id = &""
	_press_id = &""
	_press_clock = 0.0
	_long_press_fired = false
	if _drag_id != &"":
		var prop := _props.get(_drag_id) as PropState
		if prop != null:
			prop.offset.target = Vector2.ZERO
			prop.scale.target = Vector2.ONE
			prop.angle.target = 0.0
		_drag_id = &""
	mouse_default_cursor_shape = CURSOR_ARROW
	for p: PropState in _props.values():
		p.scale.target = Vector2.ONE
		if p.id != _hover_id:
			p.offset.target = Vector2.ZERO
			p.angle.target = 0.0


func reset_workbench(play_rinse_sfx: bool = false) -> void:
	cancel_interactions(false)
	_sealed = false
	_jigger_kind = -1
	cup_poured = false
	meter = 0.0
	_meter_before_gesture = 0.0
	_sweet_chime_played = false
	_method_warned = false
	_undo_stack.clear()
	_serve_pour_clock = -1.0
	_auto_taste_clock = -1.0
	_pour_fx_clock = -1.0
	_ice_ripple_clock = -1.0
	_badges.clear()
	if trial != null:
		trial.clear_cup()
	_adapter.reset()
	_props[&"shaker"].scale.squash(2.6)
	_props[&"coupe_glass"].scale.squash(2.0)
	if play_rinse_sfx:
		sfx.play(&"rinse")
		_spawn_splash(_props[&"bar_sink"].home - Vector2(0, 8), Color("89dcff"), 9)
		_push_badge("已冲洗干净 · 空壶就绪", _props[&"bar_sink"].home - Vector2(0, 34), WorkbenchArt.MINT)
	state_changed.emit()


## 将指定配比直接备入调酒壶（用于“按最佳记录快速备料”与品鉴单“留底微调”）。
func load_formula_to_workbench(
	doses: Array,
	spirit_idx: int,
	method_idx: int,
	garnish_idx: int,
	seal_for_shake: bool = true,
	badge_label: String = "已备好配比"
) -> void:
	reset_workbench(false)
	trial.spirit = clampi(spirit_idx, 0, 4)
	trial.method = clampi(method_idx, 0, 1)
	trial.garnish = clampi(garnish_idx, 0, 2)
	for i: int in mini(4, doses.size()):
		var count := clampi(int(doses[i]), 0, DrinkTrial.MAX_DOSES[i])
		trial.doses[i] = count
		for _step: int in count:
			_undo_stack.append({"slot": i, "spirit": trial.spirit})
	trial.strength = -1
	if seal_for_shake and trial.method == 1 and trial.doses[0] > 0:
		_sealed = true
	_sync_adapter_from_trial()
	_props[&"shaker"].scale.squash(3.2)
	sfx.play(&"pop", 1.1)
	if not badge_label.is_empty():
		_push_badge(badge_label, SHAKER_BADGE_POS, WorkbenchArt.GOLD)
	state_changed.emit()


## 单步退回最近一次投入壶中的原料份数（解决倒过头与选错基酒的零弹窗快速修正）。
func undo_last_addition() -> bool:
	if not can_undo():
		if _sealed:
			_props[&"shaker_lid"].scale.squash(-2.6)
			sfx.play(&"warn", 1.1, -18.0)
			_push_badge("先取下摇杯盖再退料，或直接点水槽清空", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
		elif trial != null and (trial.strength >= 0 or cup_poured):
			_props[&"bar_sink"].scale.squash(-2.6)
			sfx.play(&"warn", 1.0, -18.0)
			_push_badge("酒液已混合 · 点水槽可整壶重调", _props[&"bar_sink"].home - Vector2(0, 34), WorkbenchArt.GOLD)
		else:
			sfx.play(&"hover", 0.85, -20.0)
			_push_badge("当前没有可撤回的投料", _props[&"undo_scoop"].home - Vector2(0, 32), WorkbenchArt.CREAM)
		return false
	var last: Dictionary = _undo_stack.pop_back()
	var slot := clampi(int(last.get("slot", 0)), 0, 3)
	if trial.doses[slot] <= 0:
		return false
	trial.doses[slot] -= 1
	if trial.doses[0] == 0 and trial.has_explicit_target():
		trial.spirit = int(trial.target()[0])
	_invalidate_mix_after_add()
	_sync_adapter_from_trial()
	_props[&"undo_scoop"].scale.squash(3.0)
	_props[&"shaker"].scale.squash(-2.2)
	sfx.play(&"undo")
	var unit := "块" if slot == 3 else "ml"
	var part_name := DrinkTrial.SPIRITS[int(last.get("spirit", trial.spirit))] if slot == 0 else DrinkTrial.INGREDIENTS[slot]
	var cur_amt := trial.doses[slot] * DrinkTrial.PORTIONS[slot]
	var tail := "余 %d%s" % [cur_amt, unit]
	if trial.has_explicit_target() and not has_wrong_spirit_error():
		var need_amt := int(trial.target()[slot + 1]) * DrinkTrial.PORTIONS[slot]
		tail = "现 %d/%d%s" % [cur_amt, need_amt, unit]
	_push_badge("已退回 %s -%d%s（%s）" % [part_name, DrinkTrial.PORTIONS[slot], unit, tail], SHAKER_BADGE_POS, WorkbenchArt.MINT)
	state_changed.emit()
	return true


func _sync_adapter_from_trial() -> void:
	_adapter.reset()
	var fluid_id := 1 if trial.spirit in [1, 2] else 0
	var liquid_batches := mini(4, maxi(0, trial.doses[0] + (1 if trial.doses[1] + trial.doses[2] > 0 else 0)))
	for _b: int in liquid_batches:
		_adapter.add_fluid(fluid_id)
	if trial.doses[3] > 0:
		_adapter.add_ice(trial.doses[3])
	_adapter.set_sealed(_sealed)


func item_center(id: StringName) -> Vector2:
	if id == &"shaker_lid" and _sealed:
		return SHAKER_HOME + Vector2(0.0, -108.0)
	var p := _props.get(id) as PropState
	return p.home + p.offset.value if p != null else STAGE_SIZE * 0.5


func item_title(id: StringName) -> String:
	if id == &"specialty_dish" and trial != null and not trial.project.is_empty():
		var costs: Dictionary = TavernCatalog.drink(trial.project).get("cost", {})
		var names := PackedStringArray()
		for k: Variant in costs.keys():
			names.append(TavernCatalog.material_name(str(k)))
		if not names.is_empty():
			return "特调秘料：" + "·".join(names)
	if id == &"recipe_ticket" and trial != null:
		if trial.has_explicit_target():
			return "目标便签：" + TavernCatalog.drink_name(trial.explicit_target_id())
		return "自由试调便签"
	if id == &"coupe_glass" and cup_poured and trial != null:
		var custom_name := progress.drink_name(trial.drink_id()) if progress != null else TavernCatalog.drink_name(trial.drink_id())
		return "成品：" + custom_name
	var p := _props.get(id) as PropState
	return p.title if p != null else ""


func hovered_item_id() -> StringName:
	return _hover_id


func hovered_item_name() -> String:
	return item_title(_hover_id) if _hover_id != &"" else ""


func is_sealed() -> bool:
	return _sealed


func is_jigger_filled() -> bool:
	return _jigger_kind >= 0


func jigger_summary() -> String:
	if _jigger_kind < 0:
		return "当前为空 · 单击或拖入基酒（%d ml）、柠檬汁（%d ml）或糖浆（%d ml）精量单份" % [
			DrinkTrial.PORTIONS[0], DrinkTrial.PORTIONS[1], DrinkTrial.PORTIONS[2]
		]
	if _jigger_kind <= 4:
		return "已量取：%s %d ml（单击量酒器或拖至调酒壶注入，也可拖水槽清空）" % [DrinkTrial.SPIRITS[_jigger_kind], DrinkTrial.PORTIONS[0]]
	return "已量取：%s %d ml（单击量酒器或拖至调酒壶注入，也可拖水槽清空）" % [
		"柠檬汁" if _jigger_kind == 10 else "糖浆",
		DrinkTrial.PORTIONS[1 if _jigger_kind == 10 else 2],
	]


func clear_badges() -> void:
	if not _badges.is_empty():
		_badges.clear()
		queue_redraw()


func active_badge_count() -> int:
	return _badges.size()


func current_weather_id() -> String:
	if weather_source.is_valid():
		var w := str(weather_source.call())
		if not w.is_empty():
			return w
	if progress != null:
		if progress.weather_mode == TavernProgress.WEATHER_RAIN:
			return "rain"
		if progress.weather_mode == TavernProgress.WEATHER_FIREFLY:
			return "firefly"
	return "clear"


func last_coach_tip() -> String:
	return _last_coach_tip


func trigger_calico_coach() -> String:
	if sfx != null:
		sfx.play(&"pop", 1.35)
	show_cat_reaction("喵★" if (cup_poured and trial != null and trial.quality() == 100) else "喵♪")
	_last_coach_tip = calico_coach_tip()
	_push_badge(_last_coach_tip, Vector2(740.0, 198.0), WorkbenchArt.GOLD)
	return _last_coach_tip


func calico_coach_tip() -> String:
	if trial == null:
		return "试饮官：喵~任选后排基酒打底即可开始试调"
	if has_wrong_spirit_error():
		return "试饮官：喵呜！基酒误投啦，点「退1份」或冲洗换用%s" % DrinkTrial.SPIRITS[int(trial.target()[0])]
	if has_wrong_method_error():
		var m_word := "开口吧勺搅拌" if int(trial.target()[5]) == 0 else "扣盖摇壶摇和"
		return "试饮官：喵~这杯要用「%s」工序，留意壶口提示哦" % m_word
	if cup_poured:
		return "试饮官：酒香四溢喵！点品鉴杯或按铜铃看我的品鉴笺（%d分）" % trial.quality()
	if trial.strength >= 0 and trial.doses[0] > 0:
		return "试饮官：冰镇完成喵！点或拖至右侧品鉴杯滤酒入杯吧"
	if _sealed:
		return "试饮官：已扣紧顶盖喵！点或按住调酒壶摇至右侧金星★停手"
	if trial.has_explicit_target():
		var ideal := trial.target()
		var miss := first_missing_target_slot()
		if miss >= 0:
			var m_nm := DrinkTrial.SPIRITS[int(ideal[0])] if miss == 0 else DrinkTrial.INGREDIENTS[miss]
			var diff_n := int(ideal[miss + 1]) - trial.doses[miss]
			var unit_s := ("%d块" % diff_n) if miss == 3 else ("%d份" % diff_n)
			return "试饮官：调「%s」还差%s%s，按铜牌一步步来喵" % [TavernCatalog.drink_name(trial.explicit_target_id()), m_nm, unit_s]
		var ex := first_excess_target_slot()
		if ex >= 0:
			return "试饮官：有配料略多1份，点左下「退1份」就能精准满分喵"
		var mix_w := "吧勺搅拌" if int(ideal[5]) == 0 else "摇杯盖封口摇和"
		return "试饮官：四项配料分毫不差！快用%s至金星★停手喵" % mix_w
	if trial.doses[0] == 0:
		return "试饮官：自由试调免材料喵！任选基酒打底探索10款店创酒"
	return "试饮官：当前趋近「%s」喵，混合后按铜铃我来打分" % TavernCatalog.drink_name(trial.actual_house_id())


func has_wrong_spirit_error() -> bool:
	return trial != null and trial.has_explicit_target() and trial.doses[0] > 0 and trial.spirit != int(trial.target()[0])


func has_wrong_method_error() -> bool:
	if trial == null or not trial.has_explicit_target() or has_wrong_spirit_error() or trial.doses[0] == 0 or cup_poured:
		return false
	var need_m := int(trial.target()[5])
	if _sealed and need_m == 0:
		return true
	if trial.strength >= 0 and trial.method != need_m:
		return true
	return false


func has_blocking_error() -> bool:
	return has_wrong_spirit_error() or has_wrong_method_error()


## 显式目标下核对基酒、柠檬、糖浆、老冰四项是否全部达到目标份数；自由试调下只要已有基酒即视为可混合。
func are_target_ingredients_met() -> bool:
	if trial == null or trial.doses[0] <= 0 or has_wrong_spirit_error():
		return false
	if not trial.has_explicit_target():
		return true
	var ideal := trial.target()
	for s: int in 4:
		if trial.doses[s] < int(ideal[s + 1]):
			return false
	return true


## 按基酒(0) -> 柠檬汁(1) -> 糖浆(2) -> 老冰(3) 顺序返回首个尚未达标的目标槽位；全部达标或无目标返回 -1。
func first_missing_target_slot() -> int:
	if trial == null or not trial.has_explicit_target():
		return -1
	var ideal := trial.target()
	if trial.doses[0] > 0 and trial.spirit != int(ideal[0]):
		return 0
	for s: int in 4:
		if trial.doses[s] < int(ideal[s + 1]):
			return s
	return -1


## 返回当前超出显式目标份数的槽位（优先返回最近一次投料槽，便于一键退1份），无超量返回 -1。
func first_excess_target_slot() -> int:
	if trial == null or not trial.has_explicit_target() or has_wrong_spirit_error():
		return -1
	var ideal := trial.target()
	if not _undo_stack.is_empty():
		var last_slot := clampi(int(_undo_stack.back().get("slot", -1)), 0, 3)
		if trial.doses[last_slot] > int(ideal[last_slot + 1]):
			return last_slot
	for s: int in 4:
		if trial.doses[s] > int(ideal[s + 1]):
			return s
	return -1


## 返回当前推荐操作的器物 ID（用于目标星标、新手指引与自动化断言，严格指向真实缺量或纠错动作）。
func next_recommended_prop_id() -> StringName:
	if trial == null:
		return &""
	if has_wrong_spirit_error():
		return &"undo_scoop" if can_undo() else &"bar_sink"
	if has_wrong_method_error():
		if _sealed and int(trial.target()[5]) == 0:
			return &"shaker_lid"
		return &"bar_spoon" if int(trial.target()[5]) == 0 else &"shaker_lid"
	var actively_mixed_or_sealed := _sealed or mixing or _stir_active or meter > 0.5 or trial.strength >= 0 or cup_poured
	if not actively_mixed_or_sealed:
		if trial.has_explicit_target():
			var ideal := trial.target()
			if _jigger_kind >= 0:
				if _jigger_kind <= 4 and _jigger_kind == int(ideal[0]) and trial.doses[0] < int(ideal[1]):
					return &"jigger"
				if _jigger_kind in [10, 11]:
					var jslot := 1 if _jigger_kind == 10 else 2
					if trial.doses[jslot] < int(ideal[jslot + 1]):
						return &"jigger"
			var miss := first_missing_target_slot()
			match miss:
				0:
					return StringName("spirit_%d" % clampi(int(ideal[0]), 0, 4))
				1:
					return &"lemon_juice"
				2:
					return &"simple_syrup"
				3:
					return &"ice_bucket"
			return &"bar_spoon" if int(ideal[5]) == 0 else &"shaker_lid"
		if _jigger_kind >= 0:
			return &"jigger"
		if trial.doses[0] == 0:
			return &"spirit_2"
		return &"bar_spoon"
	if trial.strength < 0:
		if _sealed:
			return &"shaker"
		if trial.has_explicit_target():
			return &"bar_spoon" if int(trial.target()[5]) == 0 else &"shaker_lid"
		return &"bar_spoon"
	if not cup_poured:
		return &"coupe_glass"
	return &"service_bell"


func current_pipeline_error_step() -> int:
	if has_wrong_spirit_error():
		return 0
	if has_wrong_method_error():
		return 1
	return -1


func current_pipeline_step() -> int:
	if trial == null or trial.doses[0] == 0 or has_wrong_spirit_error():
		return 0
	var actively_mixed_or_sealed := _sealed or mixing or _stir_active or meter > 0.5 or trial.strength >= 0 or cup_poured
	if not actively_mixed_or_sealed and not are_target_ingredients_met():
		return 0
	if mixing or _stir_active or trial.strength < 0 or has_wrong_method_error():
		return 1
	if not cup_poured:
		return 2
	return 3


func is_novice_guide_active() -> bool:
	if overlay_blocked or trial == null or completed_tastings > 0:
		return false
	if progress != null and (not progress.formulas.is_empty() or progress.recipes.size() > 1):
		return false
	return true


func show_cat_reaction(emote: String) -> void:
	_cat_emote_text = emote
	_cat_emote_clock = 1.35
	_props[&"calico_cat"].scale.squash(-2.8)


func _prop_at(point: Vector2) -> StringName:
	if _sealed and SEALED_CAP_KNOB_RECT.has_point(point):
		return &"shaker_lid"
	if _sealed and Rect2(482.0, 384.0, 132.0, 236.0).has_point(point):
		return &"shaker"
	for idx: int in range(_prop_order.size() - 1, -1, -1):
		var id := _prop_order[idx]
		if id == &"specialty_dish" and (trial == null or trial.project.is_empty()):
			continue
		if id == &"shaker_lid" and _sealed:
			continue
		var p := _props[id]
		var live_rect := Rect2(p.hit_rect.position + p.offset.value, p.hit_rect.size)
		if p.hit_rect.has_point(point) or (p.draggable and live_rect.grow(4.0).has_point(point)):
			return id
	return &""


func _in_zone(zone: Rect2, point: Vector2, dragged_id: StringName) -> bool:
	if zone.has_point(point):
		return true
	if dragged_id != &"" and _props.has(dragged_id):
		var p := _props[dragged_id]
		return zone.has_point(p.home + p.offset.target)
	return false


## 统一液体瓶倾斜反馈与松手落点的唯一判定（覆盖抓瓶颈高处倾倒姿态，彻底消除倾斜死区与量酒器误抢）。
func _resolve_liquid_target(point: Vector2, dragged_id: StringName) -> StringName:
	if JIGGER_DROP_RECT.has_point(point):
		return &"jigger"
	if SHAKER_POUR_ZONE.has_point(point):
		return &"shaker"
	if COUPE_DROP_RECT.has_point(point):
		return &"coupe_glass"
	if dragged_id != &"" and _props.has(dragged_id):
		var p := _props[dragged_id]
		var center_pt := p.home + p.offset.target
		var spout_pt := center_pt + Vector2(26.0, 32.0)
		if SHAKER_POUR_ZONE.has_point(center_pt) or SHAKER_POUR_ZONE.has_point(spout_pt):
			return &"shaker"
		if JIGGER_DROP_RECT.has_point(center_pt):
			return &"jigger"
		if COUPE_DROP_RECT.has_point(center_pt):
			return &"coupe_glass"
	return &""


func _is_over_shaker_pour(point: Vector2, dragged_id: StringName) -> bool:
	if SHAKER_POUR_ZONE.has_point(point):
		return true
	if dragged_id != &"" and dragged_id != &"ice_bucket" and _props.has(dragged_id):
		var p := _props[dragged_id]
		var center_pt := p.home + p.offset.target
		return SHAKER_POUR_ZONE.has_point(center_pt) or SHAKER_POUR_ZONE.has_point(center_pt + Vector2(24.0, 24.0))
	return false


func _is_method_matching_target(m_idx: int) -> bool:
	if trial == null or not trial.has_explicit_target():
		return true
	return int(trial.target()[5]) == m_idx


func _pulse_spirits() -> void:
	if trial != null and trial.has_explicit_target():
		var target_sp := clampi(int(trial.target()[0]), 0, 4)
		_props[StringName("spirit_%d" % target_sp)].scale.squash(-3.0)
	else:
		for i: int in 5:
			_props[StringName("spirit_%d" % i)].scale.squash(-2.0)


func _set_hover(next_id: StringName) -> void:
	if _hover_id == next_id:
		return
	if _hover_id != &"" and _props.has(_hover_id):
		_props[_hover_id].scale.target = Vector2.ONE
		_props[_hover_id].offset.target = Vector2.ZERO
	_hover_id = next_id
	if _hover_id != &"" and _props.has(_hover_id):
		var p := _props[_hover_id]
		p.scale.target = Vector2(1.06, 1.06)
		p.scale.squash(-1.45)
		p.offset.target = Vector2(0.0, -5.0)
		_pill_scale.snap(0.42)
		_pill_scale.target = 1.0
		_pill_scale.impulse(9.5)
		sfx.play(&"hover", 1.0, -24.0)
	else:
		_pill_scale.target = 0.0


func _gui_input(event: InputEvent) -> void:
	if overlay_blocked or trial == null:
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		_pointer_vel = motion.relative / maxf(0.008, get_process_delta_time())
		_pointer = motion.position
		_handle_motion(motion.position, motion.relative)
		return
	var btn := event as InputEventMouseButton
	if btn == null:
		return
	_pointer = btn.position
	if btn.button_index == MOUSE_BUTTON_RIGHT and btn.pressed:
		if _click_shake_hold:
			_click_shake_hold = false
			_finish_mix(true)
			return
		if _click_stir_hold:
			_finish_click_stir(true)
			return
		if _drag_id != &"":
			cancel_interactions(true)
			sfx.play(&"hover", 0.85, -19.0)
			return
		if _sealed and not mixing and SHAKER_DROP_RECT.has_point(btn.position):
			_set_sealed_state(false)
			return
		if not _sealed and can_undo() and SHAKER_DROP_RECT.has_point(btn.position):
			undo_last_addition()
			return
		if _jigger_kind >= 0 and JIGGER_DROP_RECT.has_point(btn.position):
			_jigger_kind = -1
			sfx.play(&"rinse")
			_push_badge("量酒器已清空", _props[&"jigger"].home - Vector2(0, 62), WorkbenchArt.MINT)
			state_changed.emit()
			return
	if btn.button_index != MOUSE_BUTTON_LEFT:
		return
	if btn.pressed:
		_handle_left_down(btn.position)
	else:
		_handle_left_up(btn.position)


func _handle_left_down(point: Vector2) -> void:
	if _serve_pour_clock >= 0.0 or not _is_inside_stage(point):
		return
	_long_press_hold_id = &""
	if _click_shake_hold:
		_click_shake_hold = false
		_finish_mix(true)
		_suppress_hover_at(point)
		return
	if _click_stir_hold:
		_finish_click_stir(true)
		_suppress_hover_at(point)
		return
	var hit := _prop_at(point)
	_press_id = hit
	_press_origin = point
	_press_clock = 0.0
	_long_press_fired = false
	if hit != &"":
		_set_hover(&"")
		var p := _props[hit]
		p.scale.target = Vector2(1.13, 0.87)
		p.scale.squash(2.0)


func _handle_motion(point: Vector2, relative: Vector2) -> void:
	if (_click_shake_hold and mixing) or (_click_stir_hold and _stir_active):
		return
	if _press_id != &"" and _drag_id == &"" and not mixing and not _long_press_fired:
		if point.distance_to(_press_origin) > DRAG_THRESHOLD:
			_begin_drag_from_press(point)
	if _drag_id != &"":
		_update_active_drag(point, relative)
		return
	if mixing and not _click_shake_hold:
		_apply_hand_shake(relative)
		return
	if _press_id == &"":
		if _hover_suppressed:
			if point.distance_to(_hover_suppress_origin) <= HOVER_RESUME_DISTANCE:
				return
			_hover_suppressed = false
		var hit := _prop_at(point)
		_set_hover(hit)
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if hit != &"" else CURSOR_ARROW


func _handle_left_up(point: Vector2) -> void:
	_long_press_hold_id = &""
	# 跨窗口/越界松开保护：拖出工作台窗口外松手一律安全取消，绝不误结算边缘器物
	if not _is_inside_stage(point):
		if _drag_id != &"" or _press_id != &"" or (mixing and not _click_shake_hold):
			cancel_interactions(true)
		_suppress_hover_at(point)
		return
	if mixing and not _click_shake_hold:
		_finish_mix(true)
		_press_id = &""
		_suppress_hover_at(point)
		return
	# 稀疏输入与无中间移动事件拖放结算：窗口内器物按下后直接在目标区松开，升级为完整拖放并提交
	if _drag_id == &"" and _press_id != &"" and not _long_press_fired and point.distance_to(_press_origin) > DRAG_THRESHOLD:
		_begin_drag_from_press(point)
		if mixing and not _click_shake_hold:
			_apply_hand_shake(point - _press_origin)
			_finish_mix(true)
			_press_id = &""
			_suppress_hover_at(point)
			return
		if _drag_id != &"":
			_update_active_drag(point, point - _press_origin)
			_finish_active_drag(point)
			_press_id = &""
			_suppress_hover_at(point)
			return
	if _drag_id != &"":
		_finish_active_drag(point)
		_press_id = &""
		_suppress_hover_at(point)
		return
	var clicked := _press_id
	_press_id = &""
	if clicked != &"" and _props.has(clicked):
		_props[clicked].scale.target = Vector2.ONE
	if _long_press_fired or clicked == &"":
		_long_press_fired = false
		_suppress_hover_at(point)
		return
	if point.distance_to(_press_origin) <= DRAG_THRESHOLD * 1.5:
		_handle_quick_click(clicked, point)
	_suppress_hover_at(point)


func _begin_drag_from_press(point: Vector2) -> void:
	var id := _press_id
	if id == &"":
		return
	var p := _props[id]
	p.scale.target = Vector2.ONE
	# 封盖调酒壶按下直接拖动 => 进入摇杯混合，清空 _press_id 防长按蓄力冲突
	if id == &"shaker" and _sealed:
		_press_id = &""
		if trial.doses[0] == 0:
			_set_sealed_state(false)
			_pulse_spirits()
			_push_badge("已自动开盖 · 先拖入基酒打底吧", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
			return
		_start_shake_mix(false)
		return
	# 封盖顶钮向外拖 => 从壶顶实际锚点平滑拔开摇杯盖（消除 200px 跳变）；弹簧回弹中途再抓则承接实时视觉位置
	var grab_anchor := p.home + p.offset.value if (p.offset.value.length() > 14.0 and not p.hit_rect.has_point(_press_origin)) else p.home
	if id == &"shaker_lid" and _sealed:
		grab_anchor = SHAKER_HOME + Vector2(0.0, -108.0)
		_set_sealed_state(false, false)
	if not p.draggable:
		return
	if id == &"jigger" and _jigger_kind < 0:
		sfx.play(&"warn", 1.15, -18.0)
		_push_badge("量酒器为空 · 单击或拖酒瓶到量酒器精量 1 份", p.home - Vector2(0, 62), WorkbenchArt.CREAM)
		p.scale.squash(2.4)
		_press_id = &""
		return
	if id == &"shaker" and not _sealed and trial.is_empty_cup():
		_pulse_spirits()
		sfx.play(&"warn", 1.1, -18.0)
		_push_badge("空壶 · 先从后排拖一瓶基酒入壶打底", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
		p.scale.squash(2.2)
		_press_id = &""
		return
	_pour_fx_clock = -1.0
	_drag_id = id
	_drag_grab_offset = grab_anchor - _press_origin
	_stir_active = false
	_method_warned = false
	_meter_before_gesture = meter
	var safe_pt := point.clamp(Vector2(24.0, 24.0), STAGE_SIZE - Vector2(24.0, 24.0))
	if id != &"ice_bucket":
		p.scale.target = Vector2(1.09, 1.09)
		p.scale.squash(-2.4)
		p.offset.value = safe_pt + _drag_grab_offset - p.home
		p.offset.target = p.offset.value
	else:
		p.scale.squash(2.5)
	sfx.play(&"pickup")
	mouse_default_cursor_shape = CURSOR_DRAG


func _update_active_drag(point: Vector2, relative: Vector2) -> void:
	var p := _props.get(_drag_id) as PropState
	if p == null:
		return
	var safe_pt := point.clamp(Vector2(20.0, 20.0), STAGE_SIZE - Vector2(20.0, 20.0))
	if _drag_id != &"ice_bucket":
		var desired := safe_pt + _drag_grab_offset - p.home
		p.offset.target = desired
		p.angle.target = clampf(relative.x * 0.032, -0.34, 0.34)
	if _is_liquid_source(_drag_id):
		var drop_tgt := _resolve_liquid_target(point, _drag_id)
		var over_shaker := (not _sealed) and drop_tgt == &"shaker"
		var over_jigger := drop_tgt == &"jigger"
		_props[&"shaker"].scale.target = Vector2(1.06, 1.06) if over_shaker else Vector2.ONE
		_props[&"jigger"].scale.target = Vector2(1.08, 1.08) if over_jigger else Vector2.ONE
		if over_shaker:
			p.angle.target = 1.08
		elif over_jigger:
			p.angle.target = 0.92
		return
	if _drag_id == &"jigger":
		var over := (not _sealed) and (not SINK_DROP_RECT.has_point(point)) and _is_over_shaker_pour(point, _drag_id)
		_props[&"shaker"].scale.target = Vector2(1.06, 1.06) if over else Vector2.ONE
		if over:
			p.angle.target = 1.15
		return
	if _drag_id == &"ice_bucket":
		_props[&"shaker"].scale.target = Vector2(1.06, 1.06) if (not _sealed and _is_over_shaker_pour(point, _drag_id)) else Vector2.ONE
		return
	if _drag_id == &"shaker_lid":
		_props[&"shaker"].scale.target = Vector2(1.06, 1.06) if _is_over_shaker_pour(point, _drag_id) else Vector2.ONE
		return
	if _drag_id.begins_with("garnish_"):
		var over_glass := _in_zone(COUPE_DROP_RECT, point, _drag_id)
		_props[&"coupe_glass"].scale.target = Vector2(1.08, 1.08) if over_glass else Vector2.ONE
		if over_glass or _is_over_shaker_pour(point, _drag_id):
			p.angle.target = 0.0
		return
	if _drag_id == &"shaker":
		var can_pour_glass := trial.strength >= 0 and trial.doses[0] > 0 and _in_zone(COUPE_DROP_RECT, point, _drag_id)
		var over_sink := _in_zone(SINK_DROP_RECT, point, _drag_id)
		_props[&"coupe_glass"].scale.target = Vector2(1.09, 1.09) if can_pour_glass else Vector2.ONE
		if can_pour_glass or over_sink:
			p.angle.target = 0.85 if can_pour_glass else -0.85
		return
	# 长柄吧勺入壶开口搅拌
	if _drag_id == &"bar_spoon":
		_pour_fx_clock = -1.0
		var in_stir_zone := Rect2(424.0, 330.0, 248.0, 296.0).has_point(point)
		if in_stir_zone:
			if _sealed:
				if not _stir_active:
					_props[&"shaker_lid"].scale.squash(-2.8)
					sfx.play(&"warn", 1.1, -17.0)
					_push_badge("调酒壶已扣盖 · 先点顶盖取下才能伸入吧勺", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
					_stir_active = true
				return
			if trial.doses[0] == 0:
				if not _stir_active:
					_pulse_spirits()
					sfx.play(&"warn", 1.05, -17.0)
					_push_badge("先拖基酒入壶打底，再用吧勺搅拌", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
					_stir_active = true
				return
			if cup_poured:
				cup_poured = false
			if not _stir_active:
				_stir_active = true
				trial.last_mix_by_click = false
				if trial.method != 0:
					trial.method = 0
					meter = 0.0
					trial.strength = -1
					_sweet_chime_played = false
				_meter_before_gesture = meter
				sfx.play(&"stir", 0.95)
				if not _is_method_matching_target(0) and not _method_warned:
					_method_warned = true
					_props[&"shaker_lid"].scale.squash(-3.0)
					sfx.play(&"warn", 0.95, -15.0)
					_push_badge("目标需「扣盖摇和」· 改拖摇杯盖封口摇匀才对味！", SHAKER_BADGE_POS, WorkbenchArt.CORAL)
			var swirl_x := clampf(point.x - SHAKER_HOME.x, -30.0, 30.0)
			p.offset.target = (SHAKER_HOME + Vector2(swirl_x, -92.0)) - p.home
			p.angle.target = 0.76 + swirl_x * 0.006
			var dist := relative.length()
			if dist > 0.2:
				_stir_phase += dist * 0.09
				_slosh_wave = clampf(_slosh_wave + relative.x * 0.04, -1.0, 1.0)
				_advance_mix_meter(dist * 0.24)
				_stir_sound_accum += dist
				if _stir_sound_accum >= 44.0:
					_stir_sound_accum = 0.0
					sfx.play(&"stir", 0.92 + clampf(meter / 160.0, 0.0, 0.55), -18.0)


func _finish_active_drag(point: Vector2) -> void:
	var id := _drag_id
	var prop_for_drop := _props.get(id) as PropState
	if prop_for_drop != null and id != &"ice_bucket" and id != &"bar_spoon":
		var safe_pt := point.clamp(Vector2(20.0, 20.0), STAGE_SIZE - Vector2(20.0, 20.0))
		prop_for_drop.offset.target = safe_pt + _drag_grab_offset - prop_for_drop.home
	var center_at_drop := (prop_for_drop.home + prop_for_drop.offset.target) if prop_for_drop != null else point
	var liquid_target := _resolve_liquid_target(point, id) if _is_liquid_source(id) else &""
	var on_shaker := _is_over_shaker_pour(point, id)
	var on_jigger := JIGGER_DROP_RECT.has_point(point) or JIGGER_DROP_RECT.has_point(center_at_drop)
	var on_coupe := COUPE_DROP_RECT.has_point(point) or COUPE_DROP_RECT.has_point(center_at_drop)
	var on_sink := SINK_DROP_RECT.has_point(point) or SINK_DROP_RECT.has_point(center_at_drop)

	_drag_id = &""
	mouse_default_cursor_shape = CURSOR_ARROW
	_props[&"shaker"].scale.target = Vector2.ONE
	_props[&"jigger"].scale.target = Vector2.ONE
	_props[&"coupe_glass"].scale.target = Vector2.ONE
	var p := _props.get(id) as PropState
	if p != null:
		p.offset.target = Vector2.ZERO
		p.scale.target = Vector2.ONE
		p.scale.squash(1.8)
		p.angle.target = 0.0

	if _is_liquid_source(id):
		if liquid_target == &"jigger":
			_fill_jigger(_liquid_kind_for(id))
		elif liquid_target == &"shaker":
			if p != null and id.begins_with("spirit_"):
				p.offset.snap(Vector2.ZERO)
			_pour_liquid_to_shaker(_liquid_kind_for(id), true)
		elif liquid_target == &"coupe_glass":
			_props[&"shaker"].scale.squash(-2.8)
			sfx.play(&"warn", 1.0, -16.0)
			_push_badge("先倒入中央调酒壶混合，再滤入品鉴杯哦", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
		return

	if id == &"jigger":
		if on_sink:
			_jigger_kind = -1
			sfx.play(&"rinse")
			_push_badge("量酒器已清空", _props[&"bar_sink"].home - Vector2(0, 34), WorkbenchArt.MINT)
			state_changed.emit()
		elif on_shaker and _jigger_kind >= 0:
			if _pour_liquid_to_shaker(_jigger_kind, false):
				_jigger_kind = -1
		elif on_coupe:
			_props[&"shaker"].scale.squash(-2.6)
			sfx.play(&"warn", 1.05, -17.0)
			_push_badge("请把量酒器转倒入中央调酒壶", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
		return

	if id == &"ice_bucket":
		if on_shaker:
			_drop_ice_to_shaker()
		elif COUPE_DROP_RECT.has_point(point) or JIGGER_DROP_RECT.has_point(point):
			_props[&"shaker"].scale.squash(-2.6)
			sfx.play(&"warn", 1.05, -17.0)
			_push_badge("老冰请直接投入中央调酒壶控温", SHAKER_BADGE_POS, WorkbenchArt.FROST)
		return

	if id == &"specialty_dish":
		if on_shaker:
			if _sealed:
				_props[&"shaker_lid"].scale.squash(-2.6)
				sfx.play(&"warn", 1.1, -17.0)
				_push_badge("先取下摇杯盖再投入特调秘料", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
			else:
				_aroma_sparkle = 1.2
				sfx.play(&"sweet", 1.25, -17.0)
				_props[&"shaker"].scale.squash(2.2)
				_push_badge("秘料香气入壶 ✨（首次≥60分定稿才扣料）", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
		elif on_coupe:
			_props[&"shaker"].scale.squash(-2.4)
			_push_badge("秘料请投入中央调酒壶同调", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
		return

	if id == &"shaker_lid":
		if on_shaker:
			if trial.doses[0] == 0:
				_pulse_spirits()
				sfx.play(&"warn", 0.95, -15.0)
				_push_badge("空壶先别扣盖 · 拖入基酒与配料后再封口摇和", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
			else:
				_set_sealed_state(true)
		elif on_coupe:
			_props[&"shaker"].scale.squash(-2.4)
			_push_badge("摇杯盖用于扣紧中央调酒壶", SHAKER_BADGE_POS, WorkbenchArt.CREAM)
		return

	if id == &"bar_spoon":
		if _stir_active and trial.doses[0] > 0 and not _sealed:
			if meter >= 6.0:
				trial.strength = roundi(meter)
				_props[&"shaker"].scale.squash(2.0)
				if not _is_method_matching_target(0):
					_push_badge("当前为搅拌 · 目标需扣盖摇和（可点摇杯盖重摇）", SHAKER_BADGE_POS, WorkbenchArt.CORAL)
				elif absf(meter - float(trial.goal())) <= 7.0:
					_props[&"coupe_glass"].scale.squash(-2.4)
					_push_badge("搅拌时机正好 ★ 冰镇到位！点品鉴杯或按铜铃滤酒", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
				elif meter < float(trial.goal() - 7):
					_push_badge("搅拌时间偏短（未到金星区）· 可继续补搅或直接出杯", SHAKER_BADGE_POS, WorkbenchArt.MINT)
				else:
					_push_badge("搅拌过久（超过金星区，略化水）· 可出杯试饮或水槽重调", SHAKER_BADGE_POS, WorkbenchArt.CYAN)
				_stir_active = false
				state_changed.emit()
				return
			# 稀疏拖放吧勺入壶未旋搅即松开：顺畅转入自动旋搅控时态，由玩家观察金星★点击停手
			_stir_active = false
			_start_click_stir_mix()
			return
		elif on_shaker and not _sealed and trial.doses[0] > 0:
			_stir_active = false
			_start_click_stir_mix()
			return
		elif on_coupe or on_jigger:
			_props[&"shaker"].scale.squash(-2.4)
			sfx.play(&"warn", 1.05, -17.0)
			_push_badge("把吧勺伸入中央开口调酒壶（或直接单击吧勺搅拌）", SHAKER_BADGE_POS, WorkbenchArt.CREAM)
		_stir_active = false
		return

	if id.begins_with("garnish_"):
		var g_idx := int(str(id).trim_prefix("garnish_"))
		if on_coupe or on_shaker:
			_apply_garnish(g_idx, COUPE_HOME if on_coupe else SHAKER_HOME)
		else:
			_props[&"coupe_glass"].scale.squash(-2.2)
			_push_badge("把杯饰拖到右侧品鉴酒杯即可点缀", COUPE_HOME - Vector2(0, 84), WorkbenchArt.CREAM)
		return

	if id == &"shaker":
		if on_sink:
			reset_workbench(true)
		elif on_coupe:
			_try_pour_to_coupe()
		elif not _sealed and trial.doses[0] > 0 and trial.strength < 0:
			_bounce_next_guidance_prop()
			_push_badge(_unmixed_shaker_hint(), SHAKER_BADGE_POS, WorkbenchArt.GOLD)


func _bounce_recommended_mix_tool() -> void:
	if trial != null and trial.has_explicit_target():
		var need_shake := int(trial.target()[5]) == 1
		_props[&"shaker_lid" if need_shake else &"bar_spoon"].scale.squash(-3.0)
	else:
		_props[&"shaker_lid"].scale.squash(-2.6)
		_props[&"bar_spoon"].scale.squash(-2.6)


func _bounce_next_guidance_prop() -> void:
	var rec := next_recommended_prop_id()
	if rec != &"" and _props.has(rec):
		_props[rec].scale.squash(-3.0)
	else:
		_bounce_recommended_mix_tool()


func _short_missing_summary() -> String:
	if trial == null or not trial.has_explicit_target():
		return ""
	var ideal := trial.target()
	var parts := PackedStringArray()
	for s: int in 4:
		var diff := int(ideal[s + 1]) - trial.doses[s]
		if diff > 0:
			var nm := DrinkTrial.SPIRITS[int(ideal[0])] if s == 0 else DrinkTrial.INGREDIENTS[s]
			var unit := "块" if s == 3 else "ml"
			parts.append("%s%d%s" % [nm, diff * DrinkTrial.PORTIONS[s], unit])
	return "·".join(parts)


func _unmixed_shaker_hint() -> String:
	if trial != null and trial.has_explicit_target() and not are_target_ingredients_met():
		var missing := _short_missing_summary()
		if not missing.is_empty():
			return "目标还差%s（也可直接用吧勺/摇盖试验当前配比）" % missing
	return "拖吧勺入壶搅拌，或盖上摇杯盖摇晃混合"


func _handle_quick_click(id: StringName, _point: Vector2) -> void:
	var p := _props.get(id) as PropState
	if p != null:
		p.scale.squash(2.6)
	match id:
		&"recipe_book":
			sfx.play(&"page")
			book_requested.emit()
		&"menu_board":
			sfx.play(&"page", 0.92)
			menu_requested.emit()
		&"recipe_ticket":
			sfx.play(&"page", 1.08)
			ticket_requested.emit()
		&"exit_sign":
			sfx.play(&"pop", 0.85)
			exit_requested.emit()
		&"calico_cat":
			trigger_calico_coach()
		&"undo_scoop":
			undo_last_addition()
		&"bar_sink":
			if not trial.is_empty_cup() or _jigger_kind >= 0 or cup_poured or _sealed:
				reset_workbench(true)
			else:
				sfx.play(&"hover", 0.8)
				_push_badge("台面与酒具已是洁净空态", p.home - Vector2(0, 32), WorkbenchArt.CREAM)
		&"shaker_lid":
			if _sealed and not mixing:
				_set_sealed_state(false)
			elif not _sealed:
				if trial.doses[0] == 0:
					_pulse_spirits()
					sfx.play(&"warn", 0.95, -15.0)
					_push_badge("空壶先别扣盖 · 先加基酒与配料后再封口摇和", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
				else:
					_set_sealed_state(true)
		&"shaker":
			if _sealed:
				if trial.doses[0] == 0:
					_set_sealed_state(false)
					_pulse_spirits()
					_push_badge("已开盖 · 先加基酒打底", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
				else:
					_start_shake_mix(true)
			elif _jigger_kind >= 0:
				if _pour_liquid_to_shaker(_jigger_kind, false):
					_jigger_kind = -1
			elif trial.strength >= 0 and trial.doses[0] > 0:
				_try_pour_to_coupe()
			elif trial.doses[0] > 0:
				_bounce_next_guidance_prop()
				_push_badge(_unmixed_shaker_hint(), SHAKER_BADGE_POS, WorkbenchArt.GOLD)
			else:
				_pulse_spirits()
				_push_badge("第一步：单击或拖后排基酒入壶打底", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
		&"coupe_glass":
			if cup_poured:
				if _serve_pour_clock >= 0.0:
					return
				if _auto_taste_clock >= 0.0:
					_auto_taste_clock = -1.0
					completed_tastings += 1
				sfx.play(&"pop")
				tasting_requested.emit(false)
			elif trial.strength >= 0 and trial.doses[0] > 0:
				_try_pour_to_coupe()
			elif trial.doses[0] == 0:
				_pulse_spirits()
				sfx.play(&"warn", 1.1, -18.0)
				_push_badge("先往中央调酒壶加基酒调配，混好再入此杯", COUPE_HOME - Vector2(0, 82), WorkbenchArt.GOLD)
			else:
				_bounce_next_guidance_prop()
				sfx.play(&"warn", 1.1, -18.0)
				_push_badge("壶内酒液尚未混合 · " + _unmixed_shaker_hint(), COUPE_HOME - Vector2(0, 82), WorkbenchArt.GOLD)
		&"service_bell":
			_ring_service_bell()
		&"jigger":
			if _jigger_kind >= 0:
				if _pour_liquid_to_shaker(_jigger_kind, false):
					_jigger_kind = -1
			else:
				sfx.play(&"hover", 1.1, -19.0)
				_push_badge("单击或拖酒瓶到量酒器精量 1 份，再点量酒器入壶", p.home - Vector2(0, 62), WorkbenchArt.CREAM)
		&"specialty_dish":
			if _sealed:
				_props[&"shaker_lid"].scale.squash(-2.6)
				sfx.play(&"warn", 1.1, -17.0)
				_push_badge("先取下摇杯盖再投入特调秘料", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
			else:
				_aroma_sparkle = 1.2
				sfx.play(&"sweet", 1.25, -17.0)
				_props[&"shaker"].scale.squash(2.2)
				_push_badge("秘料香气入壶 ✨（首次≥60分定稿才扣料）", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
		_:
			if _is_liquid_source(id):
				if _sealed:
					_props[&"shaker_lid"].scale.squash(-2.6)
					sfx.play(&"warn", 1.1, -17.0)
					_push_badge("调酒壶已扣盖 · 先点顶盖开壶再量取投料", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
				else:
					var lkind := _liquid_kind_for(id)
					if _jigger_kind == lkind:
						if _pour_liquid_to_shaker(_jigger_kind, false):
							_jigger_kind = -1
					else:
						_fill_jigger(lkind)
			elif id == &"ice_bucket":
				_drop_ice_to_shaker()
			elif id.begins_with("garnish_"):
				var g_idx := int(str(id).trim_prefix("garnish_"))
				_apply_garnish(g_idx, COUPE_HOME)
			elif id == &"bar_spoon":
				_start_click_stir_mix()


func _is_liquid_source(id: StringName) -> bool:
	return id.begins_with("spirit_") or id == &"lemon_juice" or id == &"simple_syrup"


func _liquid_kind_for(id: StringName) -> int:
	if id.begins_with("spirit_"):
		return int(str(id).trim_prefix("spirit_"))
	return 10 if id == &"lemon_juice" else 11


func _liquid_color(kind: int) -> Color:
	if kind >= 0 and kind <= 4:
		return DrinkTrial.TINTS[kind]
	return Color("ffe548") if kind == 10 else Color("ee8d2b")


func _fill_jigger(kind: int) -> void:
	var replaced := _jigger_kind >= 0 and _jigger_kind != kind
	_jigger_kind = kind
	_props[&"jigger"].scale.squash(3.0)
	var label := "%s %dml" % [DrinkTrial.SPIRITS[kind], DrinkTrial.PORTIONS[0]] if kind <= 4 else (
		"%s %dml" % ["柠檬汁" if kind == 10 else "糖浆", DrinkTrial.PORTIONS[1 if kind == 10 else 2]]
	)
	sfx.play(&"pour", 1.25)
	var prefix := "已换量 " if replaced else "已量取 "
	_push_badge(prefix + label + " · 点量酒器或再点该瓶入壶", _props[&"jigger"].home - Vector2(0, 66), _liquid_color(kind).lightened(0.25))
	state_changed.emit()


func _format_dose_progress_badge(slot: int, item_label: String, unit_amt: int, unit_str: String) -> Dictionary:
	var cur_n: int = trial.doses[slot]
	var cur_amt := cur_n * unit_amt
	if trial.has_explicit_target() and not has_wrong_spirit_error():
		var need_n := int(trial.target()[slot + 1])
		var need_amt := need_n * unit_amt
		var diff_n := need_n - cur_n
		if diff_n > 0:
			return {
				"text": "%s +%d%s（%d/%d%s · 还差%d%s）" % [item_label, unit_amt, unit_str, cur_amt, need_amt, unit_str, diff_n, "块" if slot == 3 else "份"],
				"color": Color(0, 0, 0, 0),
			}
		if diff_n == 0:
			var suffix := "✓ 配料已齐" if are_target_ingredients_met() else "✓ 已达标"
			return {
				"text": "%s +%d%s（%d/%d%s %s）" % [item_label, unit_amt, unit_str, cur_amt, need_amt, unit_str, suffix],
				"color": WorkbenchArt.MINT,
			}
		return {
			"text": "%s +%d%s（%d/%d%s · 超%d%s，可点退1份）" % [item_label, unit_amt, unit_str, cur_amt, need_amt, unit_str, -diff_n, "块" if slot == 3 else "份"],
			"color": WorkbenchArt.GOLD,
		}
	return {
		"text": "%s +%d%s（共 %d%s）" % [item_label, unit_amt, unit_str, cur_amt, unit_str],
		"color": Color(0, 0, 0, 0),
	}


func _pour_liquid_to_shaker(kind: int, animate_bottle: bool) -> bool:
	if _sealed:
		_props[&"shaker_lid"].scale.squash(-3.0)
		sfx.play(&"warn", 1.15, -16.0)
		_push_badge("调酒壶已扣盖 · 先点顶盖开壶再注液", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
		return false
	if cup_poured:
		cup_poured = false
		trial.clear_cup()
		_undo_stack.clear()
		_adapter.reset()
		meter = 0.0
	if kind <= 4:
		if trial.doses[0] > 0 and trial.spirit != kind:
			_props[&"undo_scoop"].scale.squash(-3.0)
			_props[&"bar_sink"].scale.squash(-2.6)
			sfx.play(&"warn", 0.92, -15.0)
			_push_badge("壶内已有%s · 点「退1份」或拖水槽可换基酒" % DrinkTrial.SPIRITS[trial.spirit], SHAKER_BADGE_POS, WorkbenchArt.GOLD)
			return false
		if trial.doses[0] >= DrinkTrial.MAX_DOSES[0]:
			sfx.play(&"warn", 1.1, -17.0)
			_push_badge("基酒已达上限 %d ml（多倒可点「退1份」）" % (DrinkTrial.MAX_DOSES[0] * DrinkTrial.PORTIONS[0]), SHAKER_BADGE_POS, WorkbenchArt.CORAL)
			return false
		trial.spirit = kind
		trial.doses[0] += 1
		_undo_stack.append({"slot": 0, "spirit": kind})
		_invalidate_mix_after_add()
		_adapter.add_fluid(1 if kind in [1, 2] else 0)
		sfx.play_step(&"pour", trial.doses[0] - 1)
		var wrong_target_sp := trial.has_explicit_target() and kind != int(trial.target()[0])
		if wrong_target_sp:
			var need_sp := DrinkTrial.SPIRITS[int(trial.target()[0])]
			_trigger_pour_fx(kind, animate_bottle, "⚠ 目标需「%s」（现倒入%s · 可点退1份）" % [need_sp, DrinkTrial.SPIRITS[kind]], WorkbenchArt.CORAL)
			sfx.play(&"warn", 0.95, -16.0)
		else:
			var sp_msg := _format_dose_progress_badge(0, DrinkTrial.SPIRITS[kind], 15, "ml")
			_trigger_pour_fx(kind, animate_bottle, str(sp_msg["text"]), sp_msg["color"] as Color)
		return true
	var slot := 1 if kind == 10 else 2
	var label := "柠檬汁" if slot == 1 else "糖浆"
	if trial.doses[slot] >= DrinkTrial.MAX_DOSES[slot]:
		sfx.play(&"warn", 1.1, -17.0)
		_push_badge("%s已达上限 %d ml（可点「退1份」微调）" % [label, DrinkTrial.MAX_DOSES[slot] * DrinkTrial.PORTIONS[slot]], SHAKER_BADGE_POS, WorkbenchArt.CORAL)
		return false
	trial.doses[slot] += 1
	_undo_stack.append({"slot": slot, "spirit": trial.spirit})
	_invalidate_mix_after_add()
	if _snapshot.particle_count < 36:
		_adapter.add_fluid(0)
	sfx.play_step(&"pour", trial.doses[slot])
	var mix_msg := _format_dose_progress_badge(slot, label, 5, "ml")
	_trigger_pour_fx(kind, animate_bottle, str(mix_msg["text"]), mix_msg["color"] as Color)
	return true


func _invalidate_mix_after_add() -> void:
	trial.strength = -1
	meter = 0.0
	_sweet_chime_played = false
	_method_warned = false


func _trigger_pour_fx(kind: int, show_tilted_bottle: bool, badge_text: String, override_badge_col: Color = Color(0, 0, 0, 0)) -> void:
	var hue := _liquid_color(kind)
	_pour_fx_color = hue
	_pour_fx_from = SHAKER_HOME + Vector2(-46.0, -148.0)
	_pour_fx_to = SHAKER_HOME + Vector2(-6.0, -76.0)
	_pour_fx_bottle_idx = kind if (show_tilted_bottle and kind <= 4) else -1
	_pour_fx_clock = 0.0
	_slosh_wave = 0.85
	_props[&"shaker"].scale.squash(2.6)
	_props[&"shaker"].offset.impulse(Vector2(0.0, 68.0))
	_spawn_splash(SHAKER_HOME + Vector2(0.0, -68.0), hue.lightened(0.2), 7)
	var bcol := override_badge_col if override_badge_col.a > 0.01 else hue.lightened(0.32)
	_push_badge(badge_text, SHAKER_BADGE_POS, bcol)
	state_changed.emit()


func _drop_ice_to_shaker() -> bool:
	if _sealed:
		_props[&"shaker_lid"].scale.squash(-3.0)
		sfx.play(&"warn", 1.15, -16.0)
		_push_badge("调酒壶已扣盖 · 先点顶盖开壶再投冰", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
		return false
	if cup_poured:
		cup_poured = false
		trial.clear_cup()
		_undo_stack.clear()
		_adapter.reset()
		meter = 0.0
	if trial.doses[3] >= DrinkTrial.MAX_DOSES[3]:
		sfx.play(&"warn", 1.1, -17.0)
		_push_badge("老冰已达上限 %d 块（可点「退1份」取出 1 块）" % DrinkTrial.MAX_DOSES[3], SHAKER_BADGE_POS, WorkbenchArt.FROST)
		return false
	trial.doses[3] += 1
	_undo_stack.append({"slot": 3, "spirit": trial.spirit})
	_invalidate_mix_after_add()
	_adapter.add_ice(1)
	_slosh_wave = -0.95
	_props[&"shaker"].scale.squash(3.1)
	_props[&"shaker"].offset.impulse(Vector2(0.0, 92.0))
	sfx.play_step(&"ice", trial.doses[3])
	_ice_ripple_clock = 0.0
	_spawn_splash(SHAKER_HOME + Vector2(0.0, -64.0), WorkbenchArt.FROST, 11)
	var ice_msg := _format_dose_progress_badge(3, "老冰", 1, "块")
	var ice_col := (ice_msg["color"] as Color) if (ice_msg["color"] as Color).a > 0.01 else WorkbenchArt.FROST
	_push_badge(str(ice_msg["text"]), SHAKER_BADGE_POS, ice_col)
	state_changed.emit()
	return true


func _set_sealed_state(value: bool, snap_lid_return: bool = true) -> void:
	if _sealed == value:
		return
	_pour_fx_clock = -1.0
	_sealed = value
	_adapter.set_sealed(value)
	if value:
		if trial.method != 1:
			trial.method = 1
			meter = 0.0
			trial.strength = -1
			_sweet_chime_played = false
		_props[&"shaker"].scale.squash(4.2)
		_props[&"shaker"].offset.impulse(Vector2(0.0, 95.0))
		sfx.play(&"lid", 1.0)
		_spawn_splash(SHAKER_HOME + Vector2(0.0, -96.0), WorkbenchArt.GOLD, 6)
		if not _is_method_matching_target(1):
			_props[&"bar_spoon"].scale.squash(-2.8)
			sfx.play(&"warn", 0.95, -15.0)
			_push_badge("⚠ 目标需「开口搅拌」· 点顶盖取下改用吧勺才对味", SHAKER_BADGE_POS, WorkbenchArt.CORAL)
		else:
			_push_badge("已扣盖 · 按住摇壶往复晃动至金星凝霜", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
	else:
		if snap_lid_return:
			_props[&"shaker_lid"].offset.snap(SHAKER_HOME + Vector2(0.0, -108.0) - _props[&"shaker_lid"].home)
			_props[&"shaker_lid"].offset.target = Vector2.ZERO
		_props[&"shaker_lid"].scale.squash(-3.0)
		_props[&"shaker"].scale.squash(-2.2)
		sfx.play(&"pop", 1.2)
		if trial.doses[0] > 0 and trial.strength < 0:
			_push_badge("已开盖 · 可继续投料、退料或改用吧勺搅拌", SHAKER_BADGE_POS, WorkbenchArt.CREAM)
	state_changed.emit()


func _start_click_stir_mix() -> void:
	if _sealed:
		_props[&"shaker_lid"].scale.squash(-2.8)
		sfx.play(&"warn", 1.1, -17.0)
		_push_badge("调酒壶已扣盖 · 先点壶顶取下杯盖再用吧勺", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
		return
	if trial.doses[0] == 0:
		_pulse_spirits()
		sfx.play(&"warn", 1.05, -17.0)
		_push_badge("先加基酒入壶打底，再用吧勺搅拌", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
		return
	_pour_fx_clock = -1.0
	if cup_poured:
		cup_poured = false
	if trial.method != 0 or meter >= 98.5:
		trial.method = 0
		meter = 0.0
		trial.strength = -1
		_sweet_chime_played = false
	_meter_before_gesture = meter
	_stir_active = true
	_click_stir_hold = true
	trial.last_mix_by_click = true
	_stir_sound_accum = 0.0
	sfx.play(&"stir", 0.95)
	if not _is_method_matching_target(0):
		_props[&"shaker_lid"].scale.squash(-2.8)
		sfx.play(&"warn", 0.95, -15.0)
		_push_badge("⚠ 目标需「扣盖摇和」· 点击停手后可点摇杯盖封口重摇", SHAKER_BADGE_POS, WorkbenchArt.CORAL)
	else:
		_push_badge("正在旋搅 · 见壶右金星★再点一下停手！", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
	state_changed.emit()


func _finish_click_stir(commit: bool) -> void:
	_click_stir_hold = false
	_stir_active = false
	var spoon_prop := _props[&"bar_spoon"]
	spoon_prop.offset.target = Vector2.ZERO
	spoon_prop.scale.target = Vector2.ONE
	spoon_prop.scale.squash(2.2)
	spoon_prop.angle.target = 0.0
	if commit and trial.doses[0] > 0 and not _sealed:
		if meter >= 6.0:
			trial.strength = roundi(meter)
			_props[&"shaker"].scale.squash(2.0)
			if not _is_method_matching_target(0):
				_push_badge("当前为搅拌 · 目标需扣盖摇和（可点摇杯盖封口重摇）", SHAKER_BADGE_POS, WorkbenchArt.CORAL)
			elif absf(meter - float(trial.goal())) <= 7.0:
				_props[&"coupe_glass"].scale.squash(-2.4)
				_push_badge("搅拌时机正好 ★ 冰镇到位！点品鉴杯或按铜铃滤酒", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
			elif meter < float(trial.goal() - 7):
				_push_badge("搅拌时间偏短（未到金星区）· 可再点吧勺补搅或直接出杯", SHAKER_BADGE_POS, WorkbenchArt.MINT)
			else:
				_push_badge("搅拌过久（超过金星区，略化水）· 可出杯试饮或点水槽重调", SHAKER_BADGE_POS, WorkbenchArt.CYAN)
		else:
			_push_badge("停手过快 · 点吧勺等冰镇计升至金星★再点停手", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
	state_changed.emit()


func _start_shake_mix(click_hold_mode: bool) -> void:
	if not _sealed or trial.doses[0] == 0:
		return
	_pour_fx_clock = -1.0
	if cup_poured:
		cup_poured = false
	if trial.method != 1 or (click_hold_mode and meter >= 98.5):
		trial.method = 1
		meter = 0.0
		trial.strength = -1
		_sweet_chime_played = false
	_meter_before_gesture = meter
	mixing = true
	_click_shake_hold = click_hold_mode
	trial.last_mix_by_click = click_hold_mode
	_shake_last_delta = Vector2.ZERO
	_shake_sound_accum = 0.0
	_adapter.set_sealed(true)
	_adapter.begin_shake()
	_props[&"shaker"].scale.target = Vector2(1.07, 1.07)
	_props[&"shaker"].scale.squash(-2.6)
	if not _is_method_matching_target(1):
		_push_badge("⚠ 当前目标推荐「吧勺开口搅拌」，摇和将偏离工序", SHAKER_BADGE_POS, WorkbenchArt.CORAL)
	elif click_hold_mode:
		_props[&"shaker"].offset.target = Vector2(0.0, -20.0)
		_push_badge("正在摇和 · 见壶右金星★再点一下停手！", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
	sfx.play(&"pickup", 1.1)
	state_changed.emit()


func _apply_hand_shake(relative: Vector2) -> void:
	var dist := relative.length()
	if dist <= 0.1:
		return
	var dt := maxf(1.0 / 120.0, get_process_delta_time())
	_adapter.apply_shake_delta(relative * 1.4, dt)
	var clamped_offset := (_pointer - SHAKER_HOME).limit_length(68.0)
	_props[&"shaker"].offset.target = clamped_offset + (Vector2(0, -16) if _click_shake_hold else Vector2.ZERO)
	_props[&"shaker"].angle.target = clampf((relative.x - relative.y * 0.45) * 0.025, -0.42, 0.42)

	var reversal_bonus := 0.0
	if _shake_last_delta.length_squared() > 4.0 and relative.dot(_shake_last_delta) < -2.0:
		reversal_bonus = 1.65
		_props[&"shaker"].scale.squash(2.2)
		sfx.play(&"shake", randf_range(0.92, 1.18), -15.0)
		_shake_sound_accum = 0.0
	_shake_last_delta = relative
	_shake_sound_accum += dist
	if _shake_sound_accum >= 62.0:
		_shake_sound_accum = 0.0
		sfx.play(&"shake", 0.96 + clampf(meter / 180.0, 0.0, 0.4), -17.0)
	_advance_mix_meter(dist * 0.16 + reversal_bonus)


func _advance_mix_meter(gain: float) -> void:
	var before := meter
	meter = clampf(meter + gain, 0.0, 100.0)
	if not _is_method_matching_target(trial.method):
		return
	var g := float(trial.goal())
	if not _sweet_chime_played and absf(before - g) > 7.0 and absf(meter - g) <= 7.0:
		_sweet_chime_played = true
		sfx.play(&"sweet")
		show_cat_reaction("★")
		_spawn_splash(SHAKER_HOME + Vector2(0.0, -76.0), WorkbenchArt.GOLD, 8)
		var stop_cue := "冰镇刚好 ★ 立即点击停手！" if (_click_shake_hold or _click_stir_hold) else "冰镇刚好 ★ 立即松手出杯！"
		_push_badge(stop_cue, SHAKER_BADGE_POS, WorkbenchArt.GOLD)


func _finish_mix(commit: bool) -> void:
	var was_click_shake := _click_shake_hold
	if _adapter != null:
		_adapter.end_shake()
	mixing = false
	_click_shake_hold = false
	var shaker_prop := _props[&"shaker"]
	shaker_prop.offset.target = Vector2.ZERO
	shaker_prop.scale.target = Vector2.ONE
	shaker_prop.scale.squash(3.0)
	shaker_prop.angle.target = 0.0
	if commit and trial.doses[0] > 0:
		if meter >= 6.0:
			trial.strength = roundi(meter)
			sfx.play(&"lid", 1.15, -17.0)
			_props[&"coupe_glass"].scale.squash(-2.2)
			if not _is_method_matching_target(1):
				_push_badge("当前为摇和 · 目标需开口吧勺搅拌（可开盖用吧勺重搅）", SHAKER_BADGE_POS, WorkbenchArt.CORAL)
			elif absf(meter - float(trial.goal())) <= 7.0:
				_push_badge("摇和时机正好 ★ 冰镇到位！点击高脚杯或按铜铃出酒", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
			elif meter < float(trial.goal() - 7):
				_push_badge(
					"摇和时间偏短（未到金星区）· 可%s或直接出杯" % ("再点调酒壶补摇" if was_click_shake else "继续补摇"),
					SHAKER_BADGE_POS,
					WorkbenchArt.MINT
				)
			else:
				_push_badge("摇和过久（超过金星区，略化水）· 可出杯看品鉴或水槽重调", SHAKER_BADGE_POS, WorkbenchArt.CYAN)
		else:
			_push_badge(
				"停手过快 · 点调酒壶等冰镇计升至金星★再点停手" if was_click_shake else "摇晃幅度过短 · 按住摇壶大幅往复晃动至金星区",
				SHAKER_BADGE_POS,
				WorkbenchArt.GOLD
			)
	state_changed.emit()


func _try_pour_to_coupe() -> bool:
	if trial.doses[0] == 0:
		_pulse_spirits()
		sfx.play(&"warn", 1.05, -16.0)
		_push_badge("调酒壶里还没有基酒 · 先拖基酒入壶打底", COUPE_HOME - Vector2(0, 84), WorkbenchArt.GOLD)
		return false
	if trial.strength < 0:
		_bounce_next_guidance_prop()
		sfx.play(&"warn", 1.05, -16.0)
		_push_badge("酒液尚未混合 · " + _unmixed_shaker_hint(), SHAKER_BADGE_POS, WorkbenchArt.GOLD)
		return false
	if _sealed:
		_sealed = false
		_adapter.set_sealed(false)
		_props[&"shaker_lid"].offset.snap(SHAKER_HOME + Vector2(0.0, -108.0) - _props[&"shaker_lid"].home)
		_props[&"shaker_lid"].offset.target = Vector2.ZERO
	_serve_pour_clock = 0.0
	cup_poured = true
	sfx.play(&"pour", 1.05)
	_props[&"coupe_glass"].scale.squash(3.4)
	_spawn_splash(COUPE_HOME + Vector2(0.0, -38.0), trial.tint().lightened(0.25), 10)
	state_changed.emit()
	return true


func _apply_garnish(g_idx: int, at: Vector2) -> void:
	trial.garnish = clampi(g_idx, 0, 2)
	_props[&"coupe_glass"].scale.squash(3.2)
	sfx.play(&"pop", 1.22)
	_spawn_splash(at + Vector2(36.0, -48.0), WorkbenchArt.GOLD, 7)
	var effect := DrinkTrial.describe_garnish_short(trial.garnish)
	var badge_at := COUPE_HOME - Vector2(0, 88) if at == COUPE_HOME else SHAKER_BADGE_POS
	_push_badge("杯饰：%s（%s）" % [DrinkTrial.GARNISHES[trial.garnish], effect], badge_at, WorkbenchArt.GOLD)
	garnish_changed.emit(trial.garnish)
	state_changed.emit()


func _ring_service_bell() -> void:
	_bell_ring_wave = 1.0
	_props[&"service_bell"].scale.squash(3.8)
	sfx.play(&"bell")
	if cup_poured:
		if _serve_pour_clock >= 0.0:
			return
		if _auto_taste_clock >= 0.0:
			_auto_taste_clock = -1.0
			completed_tastings += 1
		tasting_requested.emit(false)
		return
	if has_wrong_spirit_error():
		show_cat_reaction("？")
		if can_undo():
			_props[&"undo_scoop"].scale.squash(-3.2)
		else:
			_props[&"bar_sink"].scale.squash(-3.0)
		sfx.play(&"warn", 0.95, -16.0)
		_push_badge("⚠ 基酒不符目标 · 先点「退1份」或水槽换用「%s」" % DrinkTrial.SPIRITS[int(trial.target()[0])], SHAKER_BADGE_POS, WorkbenchArt.CORAL)
		return
	if has_wrong_method_error():
		show_cat_reaction("？")
		_bounce_recommended_mix_tool()
		sfx.play(&"warn", 0.95, -16.0)
		var need_m := int(trial.target()[5])
		_push_badge(
			"⚠ 手法不符目标 · 先%s再出杯" % ("取下摇杯盖改用吧勺搅拌" if need_m == 0 else "扣上摇杯盖往复摇匀"),
			SHAKER_BADGE_POS,
			WorkbenchArt.CORAL
		)
		return
	if trial.strength >= 0 and trial.doses[0] > 0:
		_try_pour_to_coupe()
		return
	show_cat_reaction("？")
	if trial.is_empty_cup():
		_pulse_spirits()
		_push_badge("空壶无法出品 · 第一步：拖后排基酒入壶打底", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
	elif trial.doses[0] == 0:
		_pulse_spirits()
		_push_badge("壶内还缺基酒打底 · 拖一瓶基酒入壶（至少 15 ml）", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
	elif _sealed:
		_props[&"shaker"].scale.squash(-3.0)
		_push_badge("已封盖但尚未摇匀 · 单击或按住调酒壶摇至金星★再出杯", SHAKER_BADGE_POS, WorkbenchArt.GOLD)
	else:
		_bounce_next_guidance_prop()
		_push_badge("酒液尚未混合 · " + _unmixed_shaker_hint(), SHAKER_BADGE_POS, WorkbenchArt.GOLD)


func _spawn_splash(origin: Vector2, color: Color, count: int) -> void:
	for i: int in count:
		var drop := SplashDrop.new()
		var angle := lerpf(-PI * 0.88, -PI * 0.12, float(i) / maxf(1.0, float(count - 1))) + randf_range(-0.14, 0.14)
		var speed := randf_range(75.0, 175.0)
		drop.pos = origin
		drop.vel = Vector2(cos(angle), sin(angle)) * speed
		drop.color = color
		drop.max_life = randf_range(0.28, 0.48)
		drop.life = drop.max_life
		drop.radius = randf_range(2.2, 4.0)
		_drops.append(drop)


func _push_badge(text: String, pos: Vector2, color: Color) -> void:
	_badges.clear()
	var badge := FloatBadge.new()
	badge.text = text
	badge.pos = pos
	badge.color = color
	_badges.append(badge)


func _process(delta: float) -> void:
	_time += delta
	_slosh_wave = move_toward(_slosh_wave, 0.0, delta * 2.2)
	if _aroma_sparkle > 0.0:
		_aroma_sparkle = maxf(0.0, _aroma_sparkle - delta)
	if _bell_ring_wave > 0.0:
		_bell_ring_wave = maxf(0.0, _bell_ring_wave - delta * 2.4)
	if _cat_emote_clock >= 0.0:
		_cat_emote_clock -= delta

	# 长按蓄力判定（低帧率单帧步长限幅防抖，0.45s 弹出器物铭牌，未松手大幅移动可转回拖拽）
	if not overlay_blocked and _press_id != &"" and _drag_id == &"" and not mixing and not _click_stir_hold and not _long_press_fired:
		_press_clock += minf(delta, 0.08)
		if _press_clock >= LONG_PRESS_DELAY:
			_long_press_fired = true
			_long_press_hold_id = _press_id
			_long_press_hold_origin = _press_origin
			var pressed_prop := _props.get(_press_id) as PropState
			if pressed_prop != null:
				pressed_prop.scale.target = Vector2.ONE
				pressed_prop.scale.squash(-3.6)
			sfx.play(&"pop", 1.06)
			inspect_requested.emit(_press_id, item_center(_press_id))

	# 单击开启的吧勺自动旋搅控时（需玩家看金星最佳时机手动点击结束，不自动满分）
	if not overlay_blocked and _click_stir_hold and _stir_active:
		var step_dt := minf(delta, 0.10)
		_stir_phase += step_dt * 10.5
		var swirl_x := sin(_stir_phase) * 24.0
		var sp_prop := _props[&"bar_spoon"]
		sp_prop.offset.target = (SHAKER_HOME + Vector2(swirl_x, -92.0)) - sp_prop.home
		sp_prop.angle.target = 0.76 + swirl_x * 0.006
		_slosh_wave = sin(_stir_phase) * 0.72
		_stir_sound_accum += step_dt * 110.0
		if _stir_sound_accum >= 44.0:
			_stir_sound_accum = 0.0
			sfx.play(&"stir", 0.92 + clampf(meter / 160.0, 0.0, 0.55), -18.0)
		_advance_mix_meter(step_dt * 34.0)
		if meter >= 100.0:
			_finish_click_stir(true)

	# 单击开启的封盖摇壶自动摇晃控时（需玩家看金星最佳时机手动点击结束，不自动满分）
	if not overlay_blocked and _click_shake_hold and mixing:
		var step_dt := minf(delta, 0.10)
		var phase := _time * 24.0
		var osc := Vector2(sin(phase) * 26.0, -absf(cos(phase)) * 18.0 - 12.0)
		_props[&"shaker"].offset.target = osc
		_props[&"shaker"].angle.target = sin(phase) * 0.26
		_adapter.apply_shake_delta(Vector2(cos(phase) * 180.0, sin(phase * 2.0) * 90.0) * step_dt, maxf(1.0 / 120.0, step_dt))
		_shake_sound_accum += step_dt * 145.0
		if _shake_sound_accum >= 62.0:
			_shake_sound_accum = 0.0
			sfx.play(&"shake", 0.96 + clampf(meter / 180.0, 0.0, 0.4), -17.0)
		_advance_mix_meter(step_dt * 36.0)
		if meter >= 100.0:
			_finish_mix(true)

	if _pour_fx_clock >= 0.0:
		_pour_fx_clock += delta
		if _pour_fx_clock >= 0.42:
			_pour_fx_clock = -1.0

	if _ice_ripple_clock >= 0.0:
		_ice_ripple_clock += delta
		if _ice_ripple_clock >= 0.38:
			_ice_ripple_clock = -1.0

	if _serve_pour_clock >= 0.0:
		_serve_pour_clock += delta
		if _serve_pour_clock >= 0.56:
			_serve_pour_clock = -1.0
			var score := trial.quality() if trial != null else 0
			sfx.play(&"sweet" if score >= DrinkTrial.MIN_QUALITY else &"ice", 1.1 if score >= 85 else 0.95)
			show_cat_reaction("♥" if score >= 85 else ("♪" if score >= DrinkTrial.MIN_QUALITY else "…"))
			_auto_taste_clock = 0.30

	if _auto_taste_clock >= 0.0:
		_auto_taste_clock -= delta
		if _auto_taste_clock < 0.0 and not overlay_blocked and cup_poured:
			completed_tastings += 1
			tasting_requested.emit(true)

	for p: PropState in _props.values():
		p.step(delta)
	_pill_scale.step(delta)

	for i: int in range(_drops.size() - 1, -1, -1):
		var d := _drops[i]
		d.life -= delta
		if d.life <= 0.0:
			_drops.remove_at(i)
		else:
			d.vel.y += 420.0 * delta
			d.pos += d.vel * delta

	for i: int in range(_badges.size() - 1, -1, -1):
		var b := _badges[i]
		b.age += delta
		b.pos.y -= 18.0 * delta
		if b.age >= b.duration:
			_badges.remove_at(i)

	queue_redraw()


func _current_preview_kind() -> int:
	if _sealed:
		return -1
	if _is_liquid_source(_drag_id) and _resolve_liquid_target(_pointer, _drag_id) == &"shaker":
		return _liquid_kind_for(_drag_id)
	if _drag_id == &"jigger" and _jigger_kind >= 0 and not SINK_DROP_RECT.has_point(_pointer) and _is_over_shaker_pour(_pointer, _drag_id):
		return _jigger_kind
	if _drag_id == &"ice_bucket" and _is_over_shaker_pour(_pointer, _drag_id):
		return 20
	return -1


func _shaker_preview_for_kind(kind: int) -> Dictionary:
	if _sealed:
		return {"text": "调酒壶已扣盖 · 先点顶盖开壶再投料", "pos": SHAKER_BADGE_POS, "color": WorkbenchArt.CORAL}
	var slot := 0 if kind <= 4 else (1 if kind == 10 else (2 if kind == 11 else 3))
	if slot == 0 and not cup_poured and trial.doses[0] > 0 and trial.spirit != kind:
		return {
			"text": "壶内已有%s · 先点退1份或冲洗再换基酒" % DrinkTrial.SPIRITS[trial.spirit],
			"pos": SHAKER_BADGE_POS,
			"color": WorkbenchArt.CORAL,
		}
	var cur_n := 0 if cup_poured else trial.doses[slot]
	var max_n := DrinkTrial.MAX_DOSES[slot]
	var unit_amt := DrinkTrial.PORTIONS[slot]
	var unit_str := "块" if slot == 3 else "ml"
	var nm := DrinkTrial.SPIRITS[kind] if slot == 0 else DrinkTrial.INGREDIENTS[slot]
	if cur_n >= max_n:
		return {
			"text": "%s已满 %d%s（可点退1份微调）" % [nm, max_n * unit_amt, unit_str],
			"pos": SHAKER_BADGE_POS,
			"color": WorkbenchArt.CORAL,
		}
	var next_amt := (cur_n + 1) * unit_amt
	if trial.has_explicit_target():
		var ideal := trial.target()
		if slot == 0 and kind != int(ideal[0]):
			return {
				"text": "⚠ 非目标基酒（目标需%s）· 松手 +%dml" % [DrinkTrial.SPIRITS[int(ideal[0])], unit_amt],
				"pos": SHAKER_BADGE_POS,
				"color": WorkbenchArt.CORAL,
			}
		var need_n := int(ideal[slot + 1])
		var need_amt := need_n * unit_amt
		if cur_n + 1 < need_n:
			return {
				"text": "松手 +%d%s → %s %d/%d%s（还差%d%s）" % [unit_amt, unit_str, nm, next_amt, need_amt, unit_str, need_n - (cur_n + 1), "块" if slot == 3 else "份"],
				"pos": SHAKER_BADGE_POS,
				"color": WorkbenchArt.GOLD,
			}
		if cur_n + 1 == need_n:
			return {
				"text": "松手 +%d%s → %s %d/%d%s ✓ 刚好达标" % [unit_amt, unit_str, nm, next_amt, need_amt, unit_str],
				"pos": SHAKER_BADGE_POS,
				"color": WorkbenchArt.MINT,
			}
		return {
			"text": "松手 +%d%s → %s %d/%d%s（将超%d%s）" % [unit_amt, unit_str, nm, next_amt, need_amt, unit_str, (cur_n + 1) - need_n, "块" if slot == 3 else "份"],
			"pos": SHAKER_BADGE_POS,
			"color": WorkbenchArt.CORAL,
		}
	return {
		"text": "松手 +%d%s → %s 共 %d%s（%d份）" % [unit_amt, unit_str, nm, next_amt, unit_str, cur_n + 1],
		"pos": SHAKER_BADGE_POS,
		"color": WorkbenchArt.MINT,
	}


func _active_drop_preview() -> Dictionary:
	if _drag_id == &"" or trial == null:
		return {}
	if _is_liquid_source(_drag_id):
		var tgt := _resolve_liquid_target(_pointer, _drag_id)
		var lkind := _liquid_kind_for(_drag_id)
		if tgt == &"jigger":
			var nm := DrinkTrial.SPIRITS[lkind] if lkind <= 4 else ("柠檬汁" if lkind == 10 else "糖浆")
			var ml := DrinkTrial.PORTIONS[0 if lkind <= 4 else (1 if lkind == 10 else 2)]
			return {
				"text": "松手量入量酒器：%s %dml（1份）" % [nm, ml],
				"pos": _props[&"jigger"].home - Vector2(0.0, 68.0),
				"color": WorkbenchArt.GOLD,
			}
		if tgt == &"shaker":
			return _shaker_preview_for_kind(lkind)
	elif _drag_id == &"jigger" and _jigger_kind >= 0:
		if SINK_DROP_RECT.has_point(_pointer):
			return {"text": "松手清空量酒器", "pos": _props[&"bar_sink"].home - Vector2(0.0, 40.0), "color": WorkbenchArt.MINT}
		if _is_over_shaker_pour(_pointer, _drag_id):
			return _shaker_preview_for_kind(_jigger_kind)
	elif _drag_id == &"ice_bucket" and _is_over_shaker_pour(_pointer, _drag_id):
		return _shaker_preview_for_kind(20)
	return {}


func _build_dosage_plaque_data(drop_preview: Dictionary) -> Dictionary:
	var parts: Array[Dictionary] = []
	var line2 := ""
	var col2 := WorkbenchArt.CREAM
	var alert := false
	if trial == null:
		return {"parts": parts, "line2": "", "color2": col2, "alert": false}

	var wrong_sp := has_wrong_spirit_error()
	var wrong_md := has_wrong_method_error()
	if trial.has_explicit_target():
		var tid := trial.explicit_target_id()
		var ideal := trial.target()
		var need_sp := int(ideal[0])
		parts.append({"text": "目标·%s ｜ " % TavernCatalog.drink_name(tid), "color": WorkbenchArt.GOLD})
		var miss_slot := first_missing_target_slot()
		var short_names: Array[String] = [DrinkTrial.SPIRITS[need_sp], "柠檬", "糖浆", "老冰"]
		for s: int in 4:
			if s > 0:
				parts.append({"text": " · ", "color": Color("6e7b99")})
			var cur_n: int = trial.doses[s]
			var need_n := int(ideal[s + 1])
			var unit_amt := DrinkTrial.PORTIONS[s]
			var unit_str := "块" if s == 3 else "ml"
			if s == 0 and wrong_sp:
				parts.append({
					"text": "错投:%s%dml(需%s%dml)" % [DrinkTrial.SPIRITS[trial.spirit], cur_n * 15, DrinkTrial.SPIRITS[need_sp], need_n * 15],
					"color": WorkbenchArt.CORAL,
				})
			elif cur_n == need_n:
				var ok_txt := ("%s %d/%d✓" % [short_names[s], cur_n * unit_amt, need_n * unit_amt]) if need_n > 0 else ("%s 0✓" % short_names[s])
				var ok_col := WorkbenchArt.MINT if (need_n > 0 or trial.doses[0] > 0) else Color("8a98b8")
				parts.append({"text": ok_txt, "color": ok_col})
			elif cur_n > need_n:
				parts.append({
					"text": "%s %d/%d(+%d)" % [short_names[s], cur_n * unit_amt, need_n * unit_amt, (cur_n - need_n) * unit_amt],
					"color": WorkbenchArt.CORAL,
				})
			else:
				parts.append({
					"text": "%s %d/%d%s" % [short_names[s], cur_n * unit_amt, need_n * unit_amt, unit_str],
					"color": WorkbenchArt.GOLD if s == miss_slot else WorkbenchArt.CREAM,
				})
	else:
		parts.append({"text": "自由试调 ｜ ", "color": WorkbenchArt.MINT})
		if trial.doses[0] == 0:
			parts.append({"text": "空壶待投料（任选后排基酒入壶打底 · 10款免料配方自由探索）", "color": WorkbenchArt.CREAM})
		else:
			parts.append({
				"text": "%s %dml(%d份) · 柠檬 %dml · 糖浆 %dml · 老冰 %d块" % [
					DrinkTrial.SPIRITS[trial.spirit],
					trial.doses[0] * 15,
					trial.doses[0],
					trial.doses[1] * 5,
					trial.doses[2] * 5,
					trial.doses[3],
				],
				"color": WorkbenchArt.CREAM,
			})

	if not drop_preview.is_empty():
		line2 = "▶ " + str(drop_preview["text"])
		col2 = drop_preview["color"] as Color
	elif wrong_sp:
		alert = true
		col2 = WorkbenchArt.CORAL
		line2 = "⚠ 基酒不符：目标需「%s」，请先点「退1份」或冲洗水槽纠正" % DrinkTrial.SPIRITS[int(trial.target()[0])]
	elif wrong_md:
		alert = true
		col2 = WorkbenchArt.CORAL
		if _sealed and int(trial.target()[5]) == 0:
			line2 = "⚠ 工序不符：目标需「吧勺搅拌」，请先点壶顶取下摇杯盖再用吧勺"
		else:
			var need_m := int(trial.target()[5])
			line2 = "⚠ 工序不符：目标需「%s」，请改用%s重混再出杯" % [
				"开口搅拌" if need_m == 0 else "扣盖摇和",
				"长柄吧勺" if need_m == 0 else "摇杯盖",
			]
	elif mixing or _stir_active:
		col2 = WorkbenchArt.GOLD
		var stop_act := "点击停手！" if (_click_shake_hold or _click_stir_hold) else "松手！"
		line2 = "正在%s：看壶右冰镇计，升至金星★最佳区间立即%s" % ["扣盖摇和" if mixing else "吧勺旋搅", stop_act]
	elif cup_poured:
		if is_auto_tasting_pending():
			col2 = WorkbenchArt.GOLD
			line2 = "正在滤酒入杯 · 即将自动展开品鉴笺…"
		else:
			col2 = WorkbenchArt.MINT
			line2 = "已装入品鉴杯 ✓ 可点/拖杯饰点缀，点酒杯或按出品铜铃重开品鉴"
	elif trial.strength >= 0 and trial.doses[0] > 0:
		col2 = WorkbenchArt.MINT
		line2 = "混合完成 ✓ 下一步：点击或拖至右侧「品鉴酒杯」（或直接按铜铃）"
	elif _sealed:
		col2 = WorkbenchArt.GOLD
		line2 = "已扣紧摇杯盖：单击或按住调酒壶摇至金星★停手（点顶盖可开壶）"
	elif trial.has_explicit_target():
		var ideal := trial.target()
		var rec := next_recommended_prop_id()
		var ex := first_excess_target_slot()
		var miss := first_missing_target_slot()
		if rec == &"jigger" and _jigger_kind >= 0:
			var j_nm := DrinkTrial.SPIRITS[_jigger_kind] if _jigger_kind <= 4 else ("柠檬汁" if _jigger_kind == 10 else "糖浆")
			var j_ml := DrinkTrial.PORTIONS[0 if _jigger_kind <= 4 else (1 if _jigger_kind == 10 else 2)]
			col2 = WorkbenchArt.GOLD
			line2 = "下一步：点「双头量酒器」或再点酒瓶入壶（%s %dml）" % [j_nm, j_ml]
		elif miss >= 0:
			var m_nm := DrinkTrial.SPIRITS[int(ideal[0])] if miss == 0 else DrinkTrial.INGREDIENTS[miss]
			var diff_n := int(ideal[miss + 1]) - trial.doses[miss]
			var diff_amt := diff_n * DrinkTrial.PORTIONS[miss]
			col2 = WorkbenchArt.GOLD
			if ex >= 0:
				var ex_nm := DrinkTrial.SPIRITS[trial.spirit] if ex == 0 else DrinkTrial.INGREDIENTS[ex]
				line2 = "%s多%d份（可点退1份）；下一步还缺：%s %d%s" % [
					ex_nm, trial.doses[ex] - int(ideal[ex + 1]), m_nm, diff_amt, "块" if miss == 3 else "ml"
				]
			elif miss == 3:
				line2 = "下一步：加老冰 %d块（单击或从「冰桶」拖入壶，每次 +1块）" % diff_n
			else:
				line2 = "下一步：加「%s」%d份/%dml（拖入壶口，或单击瓶身→点量酒器）" % [
					m_nm,
					diff_n,
					diff_amt,
				]
		else:
			var mix_act := "单击或拖「长柄吧勺」搅拌" if int(ideal[5]) == 0 else "单击或拖「摇杯盖」封口摇和"
			if ex >= 0:
				var ex_nm2 := DrinkTrial.SPIRITS[trial.spirit] if ex == 0 else DrinkTrial.INGREDIENTS[ex]
				col2 = WorkbenchArt.GOLD
				line2 = "%s多%d份：可点「退1份」回标准量，或直接%s试验" % [ex_nm2, trial.doses[ex] - int(ideal[ex + 1]), mix_act]
			else:
				col2 = WorkbenchArt.MINT
				line2 = "四项配料已齐 ✓ 下一步：%s，至金星★停手" % mix_act
	else:
		if _jigger_kind >= 0:
			col2 = WorkbenchArt.GOLD
			line2 = "量酒器已备好 1 份：点击量酒器或再点该瓶即可注入"
		elif trial.doses[0] == 0:
			col2 = WorkbenchArt.GOLD
			line2 = "第一步：单击或拖任意基酒入壶打底（或点铁夹便签选目标配方）"
		else:
			col2 = WorkbenchArt.CREAM
			line2 = "当前趋近「%s」：可继续加料，或单击/拖吧勺搅拌、摇杯盖摇和" % TavernCatalog.drink_name(trial.actual_house_id())

	return {"parts": parts, "line2": line2, "color2": col2, "alert": alert}


func _draw() -> void:
	var wrong_sp := has_wrong_spirit_error()
	var wrong_md := has_wrong_method_error()
	var ready_to_pour := trial != null and trial.doses[0] > 0 and trial.strength >= 0 and not cup_poured and not wrong_sp and not wrong_md
	var sel_garnish := trial.garnish if trial != null else 0
	WorkbenchArt.draw_environment(self, size, _time, ready_to_pour, sel_garnish, current_pipeline_step(), current_pipeline_error_step(), backdrop_override, current_weather_id())
	var font := TavernTheme.pixel_font()
	var drop_preview := _active_drop_preview()

	# 顶部悬吊黄铜调配核对牌（当前/目标剂量 + 松手预览/下一步真实缺量，零遮挡常驻直读）
	if not overlay_blocked and trial != null:
		var plaque_info := _build_dosage_plaque_data(drop_preview)
		WorkbenchArt.draw_dosage_plaque(
			self,
			DOSAGE_PLAQUE_RECT,
			plaque_info["parts"],
			str(plaque_info["line2"]),
			plaque_info["color2"] as Color,
			bool(plaque_info["alert"])
		)

	# 台面周边器物摆件
	_draw_prop_wrapped(&"recipe_ticket", func() -> void:
		WorkbenchArt.draw_recipe_ticket(self, trial.drink_id() if trial != null else "moonlit_meow", trial != null and trial.has_explicit_target())
	)
	_draw_prop_wrapped(&"recipe_book", func() -> void:
		WorkbenchArt.draw_recipe_book(self, progress.recipes.size() if progress != null else 1)
	)
	_draw_prop_wrapped(&"menu_board", func() -> void:
		WorkbenchArt.draw_menu_board(self, font, progress.menu.size() if progress != null else 1)
	)
	_draw_prop_wrapped(&"exit_sign", func() -> void:
		WorkbenchArt.draw_exit_sign(self)
	)
	_draw_prop_wrapped(&"bar_sink", func() -> void:
		var hi := _drag_id in [&"shaker", &"jigger"] and _in_zone(SINK_DROP_RECT, _pointer, _drag_id)
		var dirty := trial != null and (not trial.is_empty_cup() or _jigger_kind >= 0 or cup_poured)
		WorkbenchArt.draw_bar_sink(self, hi, dirty)
	)
	_draw_prop_wrapped(&"undo_scoop", func() -> void:
		WorkbenchArt.draw_undo_token(self, can_undo(), _hover_id == &"undo_scoop")
	)

	var has_target := trial != null and trial.has_explicit_target()
	var ideal: Array = trial.target() if has_target else []
	var target_spirit := int(ideal[0]) if has_target else -1
	var target_method := int(ideal[5]) if has_target else -1
	var rec_prop := next_recommended_prop_id()
	var excess_slot := first_excess_target_slot()

	# 后排五瓶基酒（仅当基酒仍缺量且未误投其它基酒时，在目标基酒下悬挂真实缺量星标）
	for i: int in 5:
		var sid := StringName("spirit_%d" % i)
		if _drag_id == sid:
			continue
		if not (_pour_fx_clock >= 0.0 and _pour_fx_bottle_idx == i):
			_draw_spirit_bottle(i, _props[sid])
		if has_target and not wrong_sp and rec_prop == sid:
			var need_sp_n := maxi(1, int(ideal[1]) - trial.doses[0])
			var sp_pin := ("目标%d份" % int(ideal[1])) if trial.doses[0] == 0 else ("差%d份" % need_sp_n)
			WorkbenchArt.draw_target_pin(self, _props[sid].home + Vector2(0.0, 76.0), _time, sp_pin)

	# 左侧柠檬汁、糖浆、特调秘料、冰桶
	if _drag_id != &"lemon_juice":
		_draw_prop_with_shadow(&"lemon_juice", 26.0, func() -> void: WorkbenchArt.draw_lemon_pitcher(self))
		if has_target and not wrong_sp and rec_prop == &"lemon_juice":
			WorkbenchArt.draw_target_pin(self, _props[&"lemon_juice"].home + Vector2(0.0, -60.0), _time, "差%d份" % maxi(1, int(ideal[2]) - trial.doses[1]))
	if _drag_id != &"simple_syrup":
		_draw_prop_with_shadow(&"simple_syrup", 25.0, func() -> void: WorkbenchArt.draw_syrup_bottle(self))
		if has_target and not wrong_sp and rec_prop == &"simple_syrup":
			WorkbenchArt.draw_target_pin(self, _props[&"simple_syrup"].home + Vector2(0.0, -60.0), _time, "差%d份" % maxi(1, int(ideal[3]) - trial.doses[2]))
	if trial != null and not trial.project.is_empty() and _drag_id != &"specialty_dish":
		_draw_prop_with_shadow(&"specialty_dish", 32.0, func() -> void: WorkbenchArt.draw_specialty_dish(self, trial.project))
	_draw_ice_bucket()
	if has_target and not wrong_sp and rec_prop == &"ice_bucket" and _drag_id != &"ice_bucket":
		WorkbenchArt.draw_target_pin(self, _props[&"ice_bucket"].home + Vector2(0.0, -54.0), _time, "差%d块" % maxi(1, int(ideal[4]) - trial.doses[3]))

	# 中央量酒器、调酒壶、吧勺、摇杯盖（逐项真实缺量推进；错误态仅保留补救动作，配料未齐绝不催促混合）
	if _drag_id != &"jigger":
		_draw_jigger(_props[&"jigger"])
		if rec_prop == &"jigger" and not wrong_sp and not wrong_md:
			WorkbenchArt.draw_target_pin(self, _props[&"jigger"].home + Vector2(0.0, -58.0), _time, "入壶")
	if _drag_id != &"shaker":
		_draw_shaker_vessel(_props[&"shaker"])
	if wrong_sp:
		if can_undo():
			WorkbenchArt.draw_target_pin(self, _props[&"undo_scoop"].home + Vector2(0.0, -34.0), _time, "退1份", true)
		else:
			WorkbenchArt.draw_target_pin(self, _props[&"bar_sink"].home + Vector2(0.0, -34.0), _time, "冲洗", true)
	else:
		if excess_slot >= 0 and can_undo() and not _sealed and trial.strength < 0 and not cup_poured:
			WorkbenchArt.draw_target_pin(self, _props[&"undo_scoop"].home + Vector2(0.0, -34.0), _time, "可退1份")
		if wrong_md and _sealed and target_method == 0:
			WorkbenchArt.draw_target_pin(self, SHAKER_HOME + Vector2(0.0, -138.0), _time, "拔盖", true)
	if _drag_id != &"bar_spoon":
		_draw_spoon(_props[&"bar_spoon"])
		if has_target and not wrong_sp and target_method == 0 and not _stir_active:
			if wrong_md and not _sealed:
				WorkbenchArt.draw_target_pin(self, _props[&"bar_spoon"].home + Vector2(0.0, 44.0), _time, "重搅", true)
			elif not wrong_md and rec_prop == &"bar_spoon":
				WorkbenchArt.draw_target_pin(self, _props[&"bar_spoon"].home + Vector2(0.0, 44.0), _time, "搅拌")
	if not _sealed and _drag_id != &"shaker_lid":
		_draw_lid(_props[&"shaker_lid"])
		if has_target and not wrong_sp and target_method == 1:
			if wrong_md:
				WorkbenchArt.draw_target_pin(self, _props[&"shaker_lid"].home + Vector2(0.0, -44.0), _time, "扣盖", true)
			elif rec_prop == &"shaker_lid":
				WorkbenchArt.draw_target_pin(self, _props[&"shaker_lid"].home + Vector2(0.0, -44.0), _time, "扣盖")

	# 右侧品鉴杯、出品铜铃与三格杯饰
	_draw_coupe_vessel(_props[&"coupe_glass"])
	_draw_prop_with_shadow(&"service_bell", 32.0, func() -> void:
		WorkbenchArt.draw_service_bell(self, (cup_poured and not is_auto_tasting_pending()) or ready_to_pour, _bell_ring_wave, _time)
	)
	for g: int in 3:
		var gid := StringName("garnish_%d" % g)
		if _drag_id == gid:
			continue
		_draw_prop_wrapped(gid, func() -> void: WorkbenchArt.draw_garnish_item(self, g, 1.0))

	# 新手自适应无打断像素手势引导（仅新存档首杯可见，自动滤酒与自动弹笺过渡期内静默不催铃）
	if is_novice_guide_active() and not has_active_gesture() and not is_auto_tasting_pending():
		_draw_contextual_novice_guide(target_spirit, target_method)

	# 三花猫像素表情气泡
	if _cat_emote_clock > 0.0:
		var elapsed := 1.35 - _cat_emote_clock
		var pop := 0.85 + 0.20 * sin(minf(1.0, elapsed * 8.0) * PI)
		var base_bubble := Vector2(982.0, 248.0) if is_using_square_660_backdrop() else Vector2(906.0, 258.0)
		var bubble_at := Vector2(base_bubble.x, base_bubble.y - minf(10.0, elapsed * 14.0)).round()
		draw_set_transform(bubble_at, 0.0, Vector2.ONE * pop)
		WorkbenchArt.draw_pixel_plaque(self, Rect2(-20.0, -16.0, 40.0, 30.0), WorkbenchArt.CREAM, WorkbenchArt.GOLD, WorkbenchArt.OUTLINE)
		draw_string(font, Vector2(-18.0, 4.0), _cat_emote_text, HORIZONTAL_ALIGNMENT_CENTER, 36.0, 12, WorkbenchArt.WOOD_DARK)
		draw_set_transform(Vector2.ZERO)

	# 倾倒水柱与出杯倾倒演出
	_draw_active_pour_streams()

	# 正在拖拽的顶层物件
	_draw_dragged_foreground()

	# 悬停壶口/量酒器时的松手单份预览微牌（按住不偷跑连倒，清晰预览松手后剂量）
	if not overlay_blocked and not drop_preview.is_empty():
		WorkbenchArt.draw_drop_preview_pill(
			self,
			str(drop_preview["text"]),
			drop_preview["pos"] as Vector2,
			drop_preview["color"] as Color
		)

	# 像素飞溅液滴
	for d: SplashDrop in _drops:
		var alpha := clampf(d.life / d.max_life, 0.0, 1.0)
		var side := maxf(2.0, roundf(d.radius * 1.6 * alpha))
		WorkbenchArt.px_rect(self, d.pos.x - side * 0.5, d.pos.y - side * 0.5, side, side, Color(d.color, alpha))

	# 瞬态浮动像素微标签（操作瞬间浮现后自动消散，弹窗展开期间隐藏且静息零残留）
	var active_badge_rects: Array[Rect2] = [DOSAGE_PLAQUE_RECT]
	if not overlay_blocked and drop_preview.is_empty():
		for b: FloatBadge in _badges:
			var fade := 1.0 - clampf((b.age - b.duration * 0.62) / (b.duration * 0.38), 0.0, 1.0)
			var tw := roundf(font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 20.0)
			var bx := clampf(roundf(b.pos.x - tw * 0.5), 10.0, size.x - tw - 10.0)
			var by := clampf(roundf(b.pos.y - 13.0), 64.0, size.y - 34.0)
			var rect := Rect2(bx, by, tw, 24.0)
			active_badge_rects.append(rect)
			draw_rect(rect, Color(0.07, 0.09, 0.16, 0.94 * fade))
			draw_rect(rect, Color(b.color, 0.95 * fade), false, 2.0)
			draw_string(font, Vector2(rect.position.x, rect.position.y + 17.0), b.text, HORIZONTAL_ALIGNMENT_CENTER, tw, 12, Color(b.color, fade))

	# 极简悬停名称胶囊（松手原地抑制；调酒壶锚定于壶底，且自动避让上方读数与瞬态提示）
	if not overlay_blocked and _drag_id == &"" and not mixing and _hover_id != &"":
		var below_mode := (_hover_id == &"shaker")
		var anchor := Vector2(SHAKER_HOME.x, 594.0) if below_mode else (item_center(_hover_id) + Vector2(0.0, -_hover_height_offset(_hover_id)))
		WorkbenchArt.draw_hover_pill(self, font, item_title(_hover_id), anchor, _pill_scale.value, size, below_mode, active_badge_rects)

	# 长按像素蓄力环
	if not overlay_blocked and _press_id != &"" and _drag_id == &"" and not mixing and not _long_press_fired and _press_clock >= CHARGE_RING_DELAY:
		var ratio := (_press_clock - CHARGE_RING_DELAY) / (LONG_PRESS_DELAY - CHARGE_RING_DELAY)
		WorkbenchArt.draw_charge_ring(self, _pointer + Vector2(0.0, -26.0), ratio)


func _guide_arc(from_pos: Vector2, to_pos: Vector2, caption: String, alert_mode: bool = false) -> void:
	# 有悬停名签或瞬态浮标时省略弧线文字框（仅画动态虚线弧与小手），彻底杜绝叠字
	var clean_cap := "" if (_hover_id != &"" or not _badges.is_empty()) else caption
	WorkbenchArt.draw_novice_guide(self, from_pos, to_pos, clean_cap, _time, alert_mode)


func _draw_contextual_novice_guide(target_spirit: int, target_method: int) -> void:
	if has_wrong_spirit_error():
		if can_undo():
			_guide_arc(SHAKER_HOME + Vector2(-42.0, -34.0), _props[&"undo_scoop"].home + Vector2(0.0, -6.0), "点「退1份」撤回", true)
		else:
			_guide_arc(SHAKER_HOME + Vector2(-42.0, -10.0), _props[&"bar_sink"].home + Vector2(0.0, -6.0), "点冲洗水槽重调", true)
		return
	if has_wrong_method_error():
		if _sealed and target_method == 0:
			_guide_arc(SHAKER_HOME + Vector2(0.0, -108.0), _props[&"shaker_lid"].home, "点顶盖开壶改搅拌", true)
		elif target_method == 0:
			_guide_arc(_props[&"bar_spoon"].home, SHAKER_HOME + Vector2(0.0, -78.0), "点或拖吧勺重搅", true)
		else:
			_guide_arc(_props[&"shaker_lid"].home, SHAKER_HOME + Vector2(0.0, -88.0), "点或拖摇杯盖重摇", true)
		return
	if not _sealed and trial.strength < 0 and not cup_poured:
		var rec := next_recommended_prop_id()
		if trial.has_explicit_target():
			var ideal := trial.target()
			if rec == &"jigger":
				_guide_arc(_props[&"jigger"].home, SHAKER_HOME + Vector2(0.0, -76.0), "点量酒器或拖入壶")
				return
			if str(rec).begins_with("spirit_"):
				var diff0 := maxi(1, int(ideal[1]) - trial.doses[0])
				var cap0 := ("拖或点目标基酒(%d份)" % diff0) if trial.doses[0] == 0 else ("再加基酒(差%d份)" % diff0)
				_guide_arc(_props[rec].home + Vector2(0.0, -10.0), SHAKER_HOME + Vector2(0.0, -76.0), cap0)
				return
			if rec == &"lemon_juice":
				var diff1 := maxi(1, int(ideal[2]) - trial.doses[1])
				_guide_arc(_props[&"lemon_juice"].home, SHAKER_HOME + Vector2(0.0, -76.0), "拖或点柠檬汁(差%d份)" % diff1)
				return
			if rec == &"simple_syrup":
				var diff2 := maxi(1, int(ideal[3]) - trial.doses[2])
				_guide_arc(_props[&"simple_syrup"].home, SHAKER_HOME + Vector2(0.0, -76.0), "拖或点糖浆(差%d份)" % diff2)
				return
			if rec == &"ice_bucket":
				var diff3 := maxi(1, int(ideal[4]) - trial.doses[3])
				_guide_arc(_props[&"ice_bucket"].home, SHAKER_HOME + Vector2(0.0, -72.0), "点或拖老冰(差%d块)" % diff3)
				return
			if rec == &"shaker_lid":
				_guide_arc(_props[&"shaker_lid"].home, SHAKER_HOME + Vector2(0.0, -88.0), "配料齐·点或拖摇杯盖")
				return
			_guide_arc(_props[&"bar_spoon"].home, SHAKER_HOME + Vector2(0.0, -78.0), "配料齐·点或拖吧勺")
			return
		# 自由试调新手首杯指引
		if _jigger_kind >= 0:
			_guide_arc(_props[&"jigger"].home, SHAKER_HOME + Vector2(0.0, -76.0), "点量酒器或拖入壶")
		elif trial.doses[0] == 0:
			var sp_idx := target_spirit if target_spirit >= 0 else 2
			_guide_arc(_props[StringName("spirit_%d" % sp_idx)].home + Vector2(0.0, -10.0), SHAKER_HOME + Vector2(0.0, -76.0), "拖或点基酒入壶")
		elif trial.doses[1] + trial.doses[2] + trial.doses[3] == 0:
			_guide_arc(_props[&"ice_bucket"].home, SHAKER_HOME + Vector2(0.0, -72.0), "加柠/糖/冰或直接混合")
		else:
			_guide_arc(_props[&"bar_spoon"].home, SHAKER_HOME + Vector2(0.0, -78.0), "点/拖吧勺 或 摇杯盖")
		return
	if trial.strength < 0:
		if _sealed:
			_guide_arc(SHAKER_HOME + Vector2(-38.0, -24.0), SHAKER_HOME + Vector2(38.0, -24.0), "点或按住摇壶至金星★")
		elif target_method == 1:
			_guide_arc(_props[&"shaker_lid"].home, SHAKER_HOME + Vector2(0.0, -88.0), "点或拖摇杯盖封口")
		else:
			_guide_arc(_props[&"bar_spoon"].home, SHAKER_HOME + Vector2(0.0, -78.0), "点或拖吧勺搅拌")
	elif not cup_poured:
		_guide_arc(SHAKER_HOME + Vector2(20.0, -40.0), COUPE_HOME + Vector2(0.0, -30.0), "点击或拖至品鉴杯")
	elif not is_auto_tasting_pending():
		_guide_arc(COUPE_HOME + Vector2(28.0, -10.0), _props[&"service_bell"].home + Vector2(0.0, -14.0), "按出品铜铃品鉴")


func _hover_height_offset(id: StringName) -> float:
	if id.begins_with("spirit_"):
		return 78.0
	if id == &"shaker":
		return 104.0
	if id == &"coupe_glass":
		return 78.0
	if id in [&"lemon_juice", &"simple_syrup", &"jigger", &"ice_bucket", &"bar_spoon"]:
		return 58.0
	return 38.0


func _draw_prop_wrapped(id: StringName, painter: Callable) -> void:
	var p := _props[id]
	draw_set_transform((p.home + p.offset.value).round(), p.angle.value, p.scale.value)
	painter.call()
	draw_set_transform(Vector2.ZERO)


func _draw_prop_with_shadow(id: StringName, shadow_rx: float, painter: Callable) -> void:
	var p := _props[id]
	var lift := clampf(-p.offset.value.y, 0.0, 90.0)
	var base_y := p.hit_rect.end.y - 6.0
	WorkbenchArt.shadow(self, Vector2(p.home.x + p.offset.value.x * 0.85, base_y), shadow_rx * (1.0 + lift * 0.002), 7.0, 0.42 - lift * 0.002)
	draw_set_transform((p.home + p.offset.value).round(), p.angle.value, p.scale.value)
	painter.call()
	draw_set_transform(Vector2.ZERO)


func _draw_spirit_bottle(index: int, p: PropState) -> void:
	var active_base := trial != null and trial.doses[0] > 0 and trial.spirit == index
	var pos := (p.home + p.offset.value).round()
	var lift := clampf(-p.offset.value.y, 0.0, 120.0)
	WorkbenchArt.shadow(self, Vector2(pos.x, p.home.y + 66.0 + minf(16.0, lift * 0.15)), 30.0, 7.0, 0.45 - minf(0.22, lift * 0.0018))
	if active_base and _drag_id != p.id:
		WorkbenchArt.px_rect(self, pos.x - 32.0, pos.y + 62.0, 64.0, 4.0, WorkbenchArt.GOLD)
	draw_set_transform(pos, p.angle.value, p.scale.value)
	draw_texture_rect(WorkbenchArt.BOTTLES[index], Rect2(-36.0, -70.0, 72.0, 140.0), false)
	draw_set_transform(Vector2.ZERO)


func _draw_ice_bucket() -> void:
	var p := _props[&"ice_bucket"]
	var pos := (p.home + p.offset.value).round()
	WorkbenchArt.shadow(self, Vector2(pos.x, p.home.y + 42.0), 40.0, 8.0, 0.44)
	draw_set_transform(pos, p.angle.value, p.scale.value)
	draw_texture_rect(WorkbenchArt.ICE_BUCKET, Rect2(-44.0, -48.0, 88.0, 96.0), false)
	draw_set_transform(Vector2.ZERO)


func _draw_jigger(p: PropState) -> void:
	var pos := (p.home + p.offset.value).round()
	WorkbenchArt.shadow(self, Vector2(pos.x, p.home.y + 46.0), 24.0, 6.0, 0.42)
	draw_set_transform(pos, p.angle.value, p.scale.value)
	draw_texture_rect(WorkbenchArt.JIGGER, Rect2(-32.0, -48.0, 64.0, 96.0), false)
	if _jigger_kind >= 0:
		var hue := _liquid_color(_jigger_kind)
		WorkbenchArt.px_rect(self, -13.0, -37.0, 26.0, 18.0, Color(hue, 0.92))
		WorkbenchArt.px_rect(self, -13.0, -37.0, 26.0, 3.0, hue.lightened(0.45))
	draw_set_transform(Vector2.ZERO)


func _draw_spoon(p: PropState) -> void:
	var pos := (p.home + p.offset.value).round()
	if not _stir_active:
		WorkbenchArt.shadow(self, Vector2(pos.x, p.home.y + 38.0), 34.0, 6.0, 0.34)
	draw_set_transform(pos, p.angle.value, p.scale.value)
	draw_texture_rect(WorkbenchArt.SPOON, Rect2(-46.0, -41.0, 92.0, 82.0), false)
	draw_set_transform(Vector2.ZERO)


func _draw_lid(p: PropState) -> void:
	var pos := (p.home + p.offset.value).round()
	WorkbenchArt.shadow(self, Vector2(pos.x, p.home.y + 28.0), 36.0, 7.0, 0.40)
	draw_set_transform(pos, p.angle.value, p.scale.value)
	draw_texture_rect(WorkbenchArt.LID, Rect2(-48.0, -32.0, 96.0, 64.0), false)
	draw_set_transform(Vector2.ZERO)


func _draw_shaker_vessel(p: PropState) -> void:
	if _serve_pour_clock >= 0.0:
		return
	var phys_offset := _snapshot.shaker_offset.limit_length(20.0) if mixing else Vector2.ZERO
	var phys_rot := _snapshot.shaker_rotation * 0.65 if mixing else 0.0
	var pos := (p.home + p.offset.value + phys_offset).round()
	WorkbenchArt.shadow(self, Vector2(p.home.x + p.offset.value.x * 0.6, p.home.y + 88.0), 54.0, 10.0, 0.46)
	draw_set_transform(pos, p.angle.value + phys_rot, p.scale.value)
	draw_texture_rect(WorkbenchArt.SHAKER, Rect2(-64.0, -96.0, 128.0, 192.0), false)

	# 嵌入式像素观液刻度窗与四列剂量格（装杯后壶内清空）
	if not cup_poured:
		WorkbenchArt.draw_shaker_sight_window(self, trial, _time, _stir_phase, _slosh_wave, _current_preview_kind())
		var vol := trial.volume() if trial != null else 0
		var bottom := 64.0
		var top := bottom - 104.0 * clampf(float(vol) / 100.0, 0.0, 1.0)
		if vol > 0:
			var vessel := _snapshot.vessel_size_meters.max(Vector2(0.001, 0.001))
			for i: int in range(0, _snapshot.fluid_positions_local_meters.size(), 2):
				var local := _snapshot.fluid_positions_local_meters[i] / vessel
				var py := clampf(lerpf(top, bottom, local.y), top + 3.0, bottom - 3.0)
				var px := clampf(local.x * 28.0, -14.0, 14.0)
				WorkbenchArt.px_rect(self, px - 1.0, py - 1.0, 3.0, 3.0, Color(1.0, 1.0, 0.88, 0.55))

		var ice_n := trial.doses[3] if trial != null else 0
		for i: int in ice_n:
			var ip := Vector2(float(i % 2) * 12.0 - 6.0 + sin(_stir_phase + float(i)) * (5.0 if _stir_active else 0.0), minf(top + 10.0, 52.0) - float(i) * 11.0)
			if mixing and i < _snapshot.ice_positions_local_meters.size():
				var local := _snapshot.ice_positions_local_meters[i] / _snapshot.vessel_size_meters.max(Vector2(0.001, 0.001))
				ip = Vector2(clampf(local.x * 26.0, -12.0, 12.0), clampf(local.y * 96.0 - 38.0, -36.0, 52.0))
			WorkbenchArt.draw_ice_cube(self, ip, 0.0, 0.62)

	# 像素凝霜层与过度化水蓝滴表现
	var chill_ratio := clampf(meter / maxf(1.0, float(trial.goal() if trial != null else 60)), 0.0, 1.35) if not cup_poured else 0.0
	if chill_ratio > 0.18:
		var frost_alpha := clampf((chill_ratio - 0.18) * 0.36, 0.0, 0.32)
		WorkbenchArt.px_rect(self, -34.0, -62.0, 68.0, 134.0, Color(0.84, 0.96, 1.0, frost_alpha))
		if trial != null and _is_method_matching_target(trial.method) and absf(meter - float(trial.goal())) <= 7.0:
			for s_i: int in 5:
				var ang := _time * 2.4 + float(s_i) * TAU / 5.0
				WorkbenchArt.star(self, Vector2(cos(ang) * 54.0, sin(ang) * 66.0 - 10.0), 4.0, WorkbenchArt.GOLD)
		elif trial != null and meter > float(trial.goal() + 7):
			for d_i: int in 3:
				var dy := -20.0 + fposmod(_time * 38.0 + float(d_i) * 29.0, 76.0)
				WorkbenchArt.px_rect(self, -22.0 + float(d_i) * 20.0, dy, 4.0, 6.0, WorkbenchArt.CYAN)

	if _sealed:
		draw_texture_rect(WorkbenchArt.LID, Rect2(-70.0, -124.0, 140.0, 94.0), false)
	draw_set_transform(Vector2.ZERO)

	# 混合中或已有混合度时，在壶右显示像素冰镇进度计
	if trial != null and trial.doses[0] > 0 and not cup_poured and (mixing or _stir_active or meter > 0.5):
		WorkbenchArt.draw_chill_gauge(
			self,
			pos,
			meter,
			trial.goal(),
			trial.method,
			_is_method_matching_target(trial.method),
			mixing or _stir_active,
			_time,
			_click_shake_hold or _click_stir_hold
		)


func _draw_coupe_vessel(p: PropState) -> void:
	var pos := (p.home + p.offset.value).round()
	draw_set_transform(pos, p.angle.value, p.scale.value)
	draw_texture_rect(WorkbenchArt.GLASS, Rect2(-68.0, -73.0, 136.0, 146.0), false)
	var fill_t := 0.0
	if cup_poured:
		fill_t = clampf(_serve_pour_clock / 0.50, 0.1, 1.0) if _serve_pour_clock >= 0.0 else 1.0
	if fill_t > 0.01 and trial != null:
		var hue := trial.tint()
		# 阶梯像素杯碗酒液，摇和带绵密奶白微泡沫顶层，搅拌为清透亮边
		var steps := maxi(1, roundi(5.0 * fill_t))
		for s_i: int in steps:
			var sy := -14.0 - float(s_i + 1) * 5.0
			var half := 16.0 + float(s_i + 1) * 6.0
			WorkbenchArt.px_rect(self, -half, sy, half * 2.0, 5.0, Color(hue, 0.92))
		var top_y := -14.0 - float(steps) * 5.0
		var top_half := 16.0 + float(steps) * 6.0
		var foam_col := WorkbenchArt.CREAM if trial.method == 1 else hue.lightened(0.48)
		WorkbenchArt.px_rect(self, -top_half, top_y, top_half * 2.0, 3.0 if trial.method == 1 else 2.0, foam_col)
		for i: int in 6:
			var bx := float((i * 15) % 40) - 20.0
			var by := top_y + 4.0 + fposmod(float(i) * 13.0 - _time * 16.0, maxf(4.0, float(steps) * 4.0))
			WorkbenchArt.px_rect(self, bx, by, 2.0, 2.0, Color(1.0, 1.0, 0.88, 0.75 * fill_t))
		WorkbenchArt.draw_garnish_item(self, trial.garnish, 0.92, Vector2(40.0, -44.0))
		if fill_t >= 0.98:
			for i: int in 4:
				var ray := Vector2.LEFT.rotated(float(i) * PI / 3.0)
				WorkbenchArt.star(self, ray * 68.0 + Vector2(0, -20), 3.0, WorkbenchArt.CREAM)
	draw_set_transform(Vector2.ZERO)


func _draw_active_pour_streams() -> void:
	if _ice_ripple_clock >= 0.0:
		var ir := clampf(_ice_ripple_clock / 0.38, 0.0, 1.0)
		var ia := 1.0 - ir * ir
		var mouth := (SHAKER_HOME + Vector2(0.0, -68.0)).round()
		var half_w := roundf(lerpf(12.0, 34.0, ir))
		WorkbenchArt.px_rect(self, mouth.x - half_w, mouth.y - 2.0, 8.0, 2.0, Color(WorkbenchArt.FROST, ia))
		WorkbenchArt.px_rect(self, mouth.x + half_w - 8.0, mouth.y - 2.0, 8.0, 2.0, Color(WorkbenchArt.FROST, ia))
		WorkbenchArt.px_rect(self, mouth.x - half_w * 0.6, mouth.y + 2.0, half_w * 1.2, 2.0, Color(WorkbenchArt.CYAN, ia * 0.72))
		WorkbenchArt.star(self, mouth + Vector2(-half_w * 0.75, -8.0 - ir * 10.0), 2.5, Color(WorkbenchArt.FROST, ia))
		WorkbenchArt.star(self, mouth + Vector2(half_w * 0.75, -6.0 - ir * 12.0), 2.0, Color(WorkbenchArt.CYAN, ia))

	if _pour_fx_clock >= 0.0:
		var prog := clampf(_pour_fx_clock / 0.42, 0.0, 1.0)
		var t := sin(prog * PI)
		var start := _pour_fx_from
		if _drag_id != &"" and _is_liquid_source(_drag_id):
			start = item_center(_drag_id) + Vector2(28.0, 26.0)
		var segs := 10
		for i: int in segs:
			var pt := start.lerp(_pour_fx_to, float(i) / float(segs)).round()
			var w := roundf(4.0 + t * 2.0)
			WorkbenchArt.px_rect(self, pt.x - w * 0.5, pt.y - 3.0, w, 8.0, _pour_fx_color)
			WorkbenchArt.px_rect(self, pt.x - 1.0, pt.y - 3.0, 2.0, 8.0, _pour_fx_color.lightened(0.45))
		for b_i: int in 3:
			var bt := fposmod(prog * 2.6 + float(b_i) * 0.33, 1.0)
			var bpt := start.lerp(_pour_fx_to, bt).round() + Vector2(sin(bt * TAU + float(b_i)) * 4.0, 0.0).round()
			WorkbenchArt.px_rect(self, bpt.x - 1.0, bpt.y - 1.0, 3.0, 3.0, _pour_fx_color.lightened(0.55))
		var crown_w := roundf(10.0 + t * 12.0)
		WorkbenchArt.px_rect(self, _pour_fx_to.x - crown_w * 0.5, _pour_fx_to.y - 1.0, crown_w, 2.0, Color(_pour_fx_color.lightened(0.5), 0.85 * t))
		if _pour_fx_bottle_idx >= 0 and _drag_id == &"":
			draw_set_transform((start - Vector2(20.0, 18.0)).round(), 1.98)
			draw_texture_rect(WorkbenchArt.BOTTLES[_pour_fx_bottle_idx], Rect2(-28.0, -54.0, 56.0, 108.0), false)
			draw_set_transform(Vector2.ZERO)

	if _serve_pour_clock >= 0.0 and trial != null:
		var p := clampf(_serve_pour_clock / 0.56, 0.0, 1.0)
		var lift := sin(p * PI)
		var shaker_at := (COUPE_HOME + Vector2(-92.0, -112.0 * lift - 24.0)).round()
		var spout := shaker_at + Vector2(46.0, 26.0)
		var target_lip := COUPE_HOME + Vector2(0.0, -36.0)
		var hue := trial.tint()
		for i: int in 12:
			var pt := spout.lerp(target_lip, float(i) / 12.0).round()
			WorkbenchArt.px_rect(self, pt.x - 3.0, pt.y - 3.0, 6.0, 8.0, hue)
			WorkbenchArt.px_rect(self, pt.x - 1.0, pt.y - 3.0, 2.0, 8.0, hue.lightened(0.48))
		for d_i: int in 3:
			var dt := fposmod(p * 3.0 + float(d_i) * 0.33, 1.0)
			var dpt := spout.lerp(target_lip, dt).round() + Vector2((d_i - 1) * 3, 0)
			WorkbenchArt.px_rect(self, dpt.x - 1.0, dpt.y - 1.0, 3.0, 3.0, WorkbenchArt.CREAM)
		var lip_w := roundf(14.0 + lift * 14.0)
		WorkbenchArt.px_rect(self, target_lip.x - lip_w * 0.5, target_lip.y - 1.0, lip_w, 2.0, Color(WorkbenchArt.CREAM, 0.85 * lift))
		draw_set_transform(shaker_at, 1.82 * lift + 0.35)
		draw_texture_rect(WorkbenchArt.SHAKER, Rect2(-56.0, -84.0, 112.0, 168.0), false)
		draw_set_transform(Vector2.ZERO)


func _draw_dragged_foreground() -> void:
	if _drag_id == &"":
		return
	if _drag_id.begins_with("spirit_"):
		var idx := int(str(_drag_id).trim_prefix("spirit_"))
		_draw_spirit_bottle(idx, _props[_drag_id])
	elif _drag_id == &"lemon_juice":
		_draw_prop_with_shadow(&"lemon_juice", 28.0, func() -> void: WorkbenchArt.draw_lemon_pitcher(self))
	elif _drag_id == &"simple_syrup":
		_draw_prop_with_shadow(&"simple_syrup", 26.0, func() -> void: WorkbenchArt.draw_syrup_bottle(self))
	elif _drag_id == &"specialty_dish":
		_draw_prop_with_shadow(&"specialty_dish", 32.0, func() -> void: WorkbenchArt.draw_specialty_dish(self, trial.project))
	elif _drag_id == &"ice_bucket":
		var clamped_pt := _pointer.clamp(Vector2(20.0, 20.0), STAGE_SIZE - Vector2(20.0, 20.0))
		WorkbenchArt.shadow(self, Vector2(clamped_pt.x, minf(636.0, clamped_pt.y + 52.0)), 16.0, 5.0, 0.32)
		WorkbenchArt.draw_ice_cube(self, clamped_pt, 0.0, 1.35)
	elif _drag_id == &"jigger":
		_draw_jigger(_props[&"jigger"])
	elif _drag_id == &"shaker":
		_draw_shaker_vessel(_props[&"shaker"])
	elif _drag_id == &"bar_spoon":
		_draw_spoon(_props[&"bar_spoon"])
	elif _drag_id == &"shaker_lid":
		_draw_lid(_props[&"shaker_lid"])
	elif _drag_id.begins_with("garnish_"):
		var g_idx := int(str(_drag_id).trim_prefix("garnish_"))
		_draw_prop_wrapped(_drag_id, func() -> void: WorkbenchArt.draw_garnish_item(self, g_idx, 1.15))

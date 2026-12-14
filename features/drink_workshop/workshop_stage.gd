extends Control
class_name WorkshopStage

## 1080×660 全屏实体调酒工作台：负责物件弹性表现、悬停名称、长按蓄力与直接鼠标调酒工序。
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
const LONG_PRESS_DELAY: float = 0.42
const CHARGE_RING_DELAY: float = 0.09
const HOLD_POUR_FIRST: float = 0.34
const HOLD_POUR_STEP: float = 0.44

const SHAKER_HOME := Vector2(548.0, 520.0)
const SHAKER_DROP_RECT := Rect2(460.0, 356.0, 176.0, 270.0)
const SHAKER_MOUTH_RECT := Rect2(466.0, 332.0, 164.0, 196.0)
const JIGGER_DROP_RECT := Rect2(368.0, 486.0, 100.0, 136.0)
const COUPE_HOME := Vector2(832.0, 500.0)
const COUPE_DROP_RECT := Rect2(756.0, 420.0, 152.0, 166.0)
const SINK_DROP_RECT := Rect2(224.0, 560.0, 104.0, 80.0)
const SEALED_CAP_KNOB_RECT := Rect2(514.0, 368.0, 68.0, 42.0)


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
	var duration: float = 1.05


var trial: DrinkTrial
var progress: TavernProgress
var sfx: WorkbenchSfx
var overlay_blocked: bool = false
var meter: float = 0.0
var mixing: bool = false
var cup_poured: bool = false

var _props: Dictionary[StringName, PropState] = {}
var _prop_order: Array[StringName] = []
var _adapter := MixingVesselAdapter.new()
var _snapshot := MixingVesselVisualSnapshot.new()

var _time: float = 0.0
var _sealed: bool = false
var _jigger_kind: int = -1
var _aroma_sparkle: float = 0.0
var _sweet_chime_played: bool = false

var _pointer: Vector2 = Vector2(-100.0, -100.0)
var _pointer_vel: Vector2 = Vector2.ZERO
var _hover_id: StringName = &""
var _pill_scale := WorkbenchSpring.Scalar.new(0.0, 34.0, 0.44)

var _press_id: StringName = &""
var _press_origin: Vector2 = Vector2.ZERO
var _press_clock: float = 0.0
var _long_press_fired: bool = false

var _drag_id: StringName = &""
var _drag_grab_offset: Vector2 = Vector2.ZERO
var _hold_pour_clock: float = 0.0
var _poured_during_hold: bool = false

var _stir_active: bool = false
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
var _bell_ring_wave: float = 0.0
var _cat_emote_clock: float = -1.0
var _cat_emote_text: String = "♪"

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


func _register_props() -> void:
	for i: int in 5:
		var x := 92.0 + float(i) * 90.0
		_add_prop(StringName("spirit_%d" % i), DrinkTrial.SPIRITS[i], Vector2(x, 324.0), Rect2(x - 37.0, 254.0, 74.0, 140.0), true)
	_add_prop(&"recipe_ticket", "目标配方便签", Vector2(576.0, 392.0), Rect2(538.0, 360.0, 76.0, 64.0), false)
	_add_prop(&"recipe_book", "研发图鉴", Vector2(690.0, 392.0), Rect2(648.0, 360.0, 84.0, 66.0), false)
	_add_prop(&"calico_cat", "试饮官三花", Vector2(856.0, 336.0), Rect2(786.0, 252.0, 138.0, 158.0), false)
	_add_prop(&"menu_board", "今日菜单", Vector2(988.0, 392.0), Rect2(948.0, 356.0, 80.0, 72.0), false)
	_add_prop(&"exit_sign", "返回酒馆", Vector2(1026.0, 36.0), Rect2(994.0, 12.0, 64.0, 48.0), false)

	_add_prop(&"lemon_juice", "柠檬汁", Vector2(96.0, 486.0), Rect2(60.0, 430.0, 72.0, 110.0), true)
	_add_prop(&"simple_syrup", "糖浆", Vector2(188.0, 486.0), Rect2(152.0, 430.0, 72.0, 110.0), true)
	_add_prop(&"specialty_dish", "特调秘料", Vector2(280.0, 498.0), Rect2(240.0, 464.0, 80.0, 56.0), true)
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


func _on_snapshot(value: MixingVesselVisualSnapshot) -> void:
	_snapshot = value


func _on_mouse_exited() -> void:
	if _drag_id == &"" and not mixing:
		_set_hover(&"")


func set_overlay_blocked(blocked: bool) -> void:
	overlay_blocked = blocked
	if blocked:
		cancel_interactions()
		_set_hover(&"")


func cancel_interactions() -> void:
	if mixing:
		_finish_mix(false)
	_click_shake_hold = false
	_stir_active = false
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
	for p: PropState in _props.values():
		if p.id != _hover_id:
			p.scale.target = Vector2.ONE


func reset_workbench(play_rinse_sfx: bool = false) -> void:
	cancel_interactions()
	_sealed = false
	_jigger_kind = -1
	cup_poured = false
	meter = 0.0
	_sweet_chime_played = false
	_serve_pour_clock = -1.0
	_auto_taste_clock = -1.0
	_pour_fx_clock = -1.0
	if trial != null:
		trial.clear_cup()
	_adapter.reset()
	_props[&"shaker"].scale.squash(2.6)
	_props[&"coupe_glass"].scale.squash(2.0)
	if play_rinse_sfx:
		sfx.play(&"rinse")
		_spawn_splash( _props[&"bar_sink"].home - Vector2(0, 8), Color("89dcff"), 9)
		_push_badge("已冲洗干净", _props[&"bar_sink"].home - Vector2(0, 34), WorkbenchArt.MINT)
	state_changed.emit()


## 将指定配比直接备入调酒壶（用于“按最佳记录快速备料”）。
func load_formula_to_workbench(doses: Array, spirit_idx: int, method_idx: int, garnish_idx: int) -> void:
	reset_workbench(false)
	trial.spirit = clampi(spirit_idx, 0, 4)
	trial.method = clampi(method_idx, 0, 1)
	trial.garnish = clampi(garnish_idx, 0, 2)
	for i: int in mini(4, doses.size()):
		trial.doses[i] = clampi(int(doses[i]), 0, DrinkTrial.MAX_DOSES[i])
	trial.strength = -1
	_sync_adapter_from_trial()
	if trial.method == 1:
		_sealed = true
		_adapter.set_sealed(true)
	_props[&"shaker"].scale.squash(3.2)
	sfx.play(&"pop", 1.1)
	_push_badge("已备好上次配比", SHAKER_HOME - Vector2(0, 118), WorkbenchArt.GOLD)
	state_changed.emit()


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
		return "自由试调便签" if trial.project.is_empty() else "配方目标：" + TavernCatalog.drink_name(trial.project)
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
		return "当前为空 · 可拖入基酒（15 ml）、柠檬汁（5 ml）或糖浆（5 ml）"
	if _jigger_kind <= 4:
		return "已量取：%s 15 ml（拖至调酒壶倾倒）" % DrinkTrial.SPIRITS[_jigger_kind]
	return "已量取：%s 5 ml（拖至调酒壶倾倒）" % ("柠檬汁" if _jigger_kind == 10 else "糖浆")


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
		if p.hit_rect.has_point(point):
			return id
	return &""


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
		if _sealed and not mixing and SHAKER_DROP_RECT.has_point(btn.position):
			_set_sealed_state(false)
			return
	if btn.button_index != MOUSE_BUTTON_LEFT:
		return
	if btn.pressed:
		_handle_left_down(btn.position)
	else:
		_handle_left_up(btn.position)


func _handle_left_down(point: Vector2) -> void:
	if _serve_pour_clock >= 0.0:
		return
	if _click_shake_hold:
		_click_shake_hold = false
		_finish_mix(true)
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
	if _click_shake_hold and mixing:
		_apply_hand_shake(relative)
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
		var hit := _prop_at(point)
		_set_hover(hit)
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if hit != &"" else CURSOR_ARROW


func _handle_left_up(point: Vector2) -> void:
	if mixing and not _click_shake_hold:
		_finish_mix(true)
		_press_id = &""
		return
	if _drag_id != &"":
		_finish_active_drag(point)
		_press_id = &""
		return
	var clicked := _press_id
	_press_id = &""
	if clicked != &"" and _props.has(clicked):
		_props[clicked].scale.target = Vector2.ONE
	if _long_press_fired or clicked == &"":
		_long_press_fired = false
		_set_hover(_prop_at(point))
		return
	if point.distance_to(_press_origin) <= DRAG_THRESHOLD * 1.5:
		_handle_quick_click(clicked, point)
	_set_hover(_prop_at(point))


func _begin_drag_from_press(point: Vector2) -> void:
	var id := _press_id
	if id == &"":
		return
	var p := _props[id]
	p.scale.target = Vector2.ONE
	# 封盖调酒壶按下直接拖动 => 进入摇杯混合！
	if id == &"shaker" and _sealed:
		if trial.doses[0] == 0:
			_push_badge("先取下杯盖倒入基酒哦", SHAKER_HOME - Vector2(0, 126), WorkbenchArt.GOLD)
			_props[&"shaker"].scale.squash(2.6)
			_press_id = &""
			return
		_start_shake_mix(false)
		return
	# 封盖顶钮向下/外拖 => 直接拔开摇杯盖
	if id == &"shaker_lid" and _sealed:
		_set_sealed_state(false)
	if not p.draggable:
		return
	if id == &"jigger" and _jigger_kind < 0:
		_push_badge("先把酒液拖到量酒器中量取", p.home - Vector2(0, 62), WorkbenchArt.CREAM)
		p.scale.squash(2.4)
		_press_id = &""
		return
	if id == &"shaker" and not _sealed and trial.is_empty_cup():
		_push_badge("空壶 · 先拖入基酒与冰块吧", SHAKER_HOME - Vector2(0, 114), WorkbenchArt.CREAM)
		p.scale.squash(2.2)
		_press_id = &""
		return
	_drag_id = id
	_drag_grab_offset = p.home - _press_origin
	_hold_pour_clock = 0.0
	_poured_during_hold = false
	_stir_active = false
	if id != &"ice_bucket":
		p.scale.target = Vector2(1.09, 1.09)
		p.scale.squash(-2.4)
		p.offset.value = point + _drag_grab_offset - p.home
		p.offset.target = p.offset.value
	else:
		p.scale.squash(2.5)
	sfx.play(&"pickup")
	mouse_default_cursor_shape = CURSOR_DRAG


func _update_active_drag(point: Vector2, relative: Vector2) -> void:
	var p := _props.get(_drag_id) as PropState
	if p == null:
		return
	if _drag_id != &"ice_bucket":
		var desired := point + _drag_grab_offset - p.home
		p.offset.target = desired
		p.angle.target = clampf(relative.x * 0.032, -0.34, 0.34)
	# 液体瓶悬停在开口壶上方时倾斜瓶身，停留即可按份连续咕嘟倾倒
	if _is_liquid_source(_drag_id):
		var over_shaker := not _sealed and SHAKER_MOUTH_RECT.has_point(point)
		var over_jigger := JIGGER_DROP_RECT.has_point(point)
		_props[&"shaker"].scale.target = Vector2(1.06, 1.06) if over_shaker else Vector2.ONE
		_props[&"jigger"].scale.target = Vector2(1.08, 1.08) if over_jigger else Vector2.ONE
		if over_shaker:
			p.angle.target = 1.08
		elif over_jigger:
			p.angle.target = 0.92
		return
	if _drag_id == &"jigger":
		var over := not _sealed and SHAKER_DROP_RECT.has_point(point)
		_props[&"shaker"].scale.target = Vector2(1.06, 1.06) if over else Vector2.ONE
		if over:
			p.angle.target = 1.15
		return
	if _drag_id == &"ice_bucket":
		_props[&"shaker"].scale.target = Vector2(1.06, 1.06) if (not _sealed and SHAKER_DROP_RECT.has_point(point)) else Vector2.ONE
		return
	if _drag_id == &"shaker_lid":
		_props[&"shaker"].scale.target = Vector2(1.06, 1.06) if SHAKER_DROP_RECT.has_point(point) else Vector2.ONE
		return
	if _drag_id.begins_with("garnish_"):
		var over_glass := COUPE_DROP_RECT.has_point(point) or SHAKER_DROP_RECT.has_point(point)
		_props[&"coupe_glass"].scale.target = Vector2(1.08, 1.08) if COUPE_DROP_RECT.has_point(point) else Vector2.ONE
		if over_glass:
			p.angle.target = 0.0
		return
	if _drag_id == &"shaker":
		var can_pour_glass := trial.strength >= 0 and trial.doses[0] > 0 and COUPE_DROP_RECT.has_point(point)
		var over_sink := SINK_DROP_RECT.has_point(point)
		_props[&"coupe_glass"].scale.target = Vector2(1.09, 1.09) if can_pour_glass else Vector2.ONE
		if can_pour_glass or over_sink:
			p.angle.target = 0.85 if can_pour_glass else -0.85
		return
	# 长柄吧勺入壶直接搅拌
	if _drag_id == &"bar_spoon":
		_pour_fx_clock = -1.0
		var in_stir_zone := Rect2(428.0, 336.0, 240.0, 290.0).has_point(point)
		if in_stir_zone:
			if _sealed:
				if not _stir_active:
					_push_badge("先取下摇杯盖才能伸入吧勺", SHAKER_HOME - Vector2(0, 126), WorkbenchArt.GOLD)
					_stir_active = true
				return
			if trial.doses[0] == 0:
				if not _stir_active:
					_push_badge("先倒入基酒再搅拌吧", SHAKER_HOME - Vector2(0, 120), WorkbenchArt.GOLD)
					_stir_active = true
				return
			if cup_poured:
				cup_poured = false
			if not _stir_active:
				_stir_active = true
				if trial.method != 0:
					trial.method = 0
					meter = 0.0
					trial.strength = -1
					_sweet_chime_played = false
				sfx.play(&"stir", 0.95)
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
		if not _poured_during_hold:
			if JIGGER_DROP_RECT.has_point(point):
				_fill_jigger(_liquid_kind_for(id))
			elif SHAKER_DROP_RECT.has_point(point):
				_pour_liquid_to_shaker(_liquid_kind_for(id), true)
		_poured_during_hold = false
		_hold_pour_clock = 0.0
		return

	if id == &"jigger":
		if SINK_DROP_RECT.has_point(point):
			_jigger_kind = -1
			sfx.play(&"rinse")
			_push_badge("量酒器已清空", _props[&"bar_sink"].home - Vector2(0, 34), WorkbenchArt.MINT)
		elif SHAKER_DROP_RECT.has_point(point) and _jigger_kind >= 0:
			if _pour_liquid_to_shaker(_jigger_kind, false):
				_jigger_kind = -1
		return

	if id == &"ice_bucket":
		if SHAKER_DROP_RECT.has_point(point):
			_drop_ice_to_shaker()
		return

	if id == &"specialty_dish":
		if SHAKER_DROP_RECT.has_point(point) and not _sealed:
			_aroma_sparkle = 1.2
			sfx.play(&"sweet", 1.25, -17.0)
			_props[&"shaker"].scale.squash(2.2)
			_push_badge("秘料香气入壶 ✨", SHAKER_HOME - Vector2(0, 118), WorkbenchArt.GOLD)
		return

	if id == &"shaker_lid":
		if SHAKER_DROP_RECT.has_point(point):
			_set_sealed_state(true)
		return

	if id == &"bar_spoon":
		if _stir_active and trial.doses[0] > 0 and not _sealed and meter >= 6.0:
			trial.strength = roundi(meter)
			_props[&"shaker"].scale.squash(2.0)
			_push_badge("搅拌融合 %d%%" % trial.strength, SHAKER_HOME - Vector2(0, 120), WorkbenchArt.MINT)
			state_changed.emit()
		_stir_active = false
		return

	if id.begins_with("garnish_"):
		var g_idx := int(str(id).trim_prefix("garnish_"))
		if COUPE_DROP_RECT.has_point(point) or SHAKER_DROP_RECT.has_point(point):
			_apply_garnish(g_idx, COUPE_HOME if COUPE_DROP_RECT.has_point(point) else SHAKER_HOME)
		return

	if id == &"shaker":
		if SINK_DROP_RECT.has_point(point):
			reset_workbench(true)
		elif COUPE_DROP_RECT.has_point(point):
			_try_pour_to_coupe()
		elif not _sealed and trial.doses[0] > 0 and trial.strength < 0:
			_props[&"shaker_lid"].scale.squash(-2.8)
			_props[&"bar_spoon"].scale.squash(-2.8)
			_push_badge("用吧勺搅拌，或盖上摇杯盖再摇匀", SHAKER_HOME - Vector2(0, 122), WorkbenchArt.GOLD)


func _handle_quick_click(id: StringName, _point: Vector2) -> void:
	var p := _props.get(id) as PropState
	if p != null:
		p.scale.squash(2.6)
	match id:
		&"recipe_book":
			sfx.play(&"pop")
			book_requested.emit()
		&"menu_board":
			sfx.play(&"pop")
			menu_requested.emit()
		&"recipe_ticket":
			sfx.play(&"pop")
			ticket_requested.emit()
		&"exit_sign":
			sfx.play(&"pop", 0.85)
			exit_requested.emit()
		&"calico_cat":
			sfx.play(&"pop", 1.35)
			show_cat_reaction("喵♪")
		&"bar_sink":
			if not trial.is_empty_cup() or _jigger_kind >= 0 or cup_poured or _sealed:
				reset_workbench(true)
			else:
				sfx.play(&"hover", 0.8)
				_push_badge("台面已整洁", p.home - Vector2(0, 32), WorkbenchArt.CREAM)
		&"shaker_lid":
			if _sealed and not mixing:
				_set_sealed_state(false)
			else:
				sfx.play(&"hover", 1.1)
				_push_badge("拖到调酒壶口可封盖", p.home - Vector2(0, 44), WorkbenchArt.CREAM)
		&"shaker":
			if _sealed:
				if trial.doses[0] == 0:
					_push_badge("先取下杯盖倒入基酒哦", SHAKER_HOME - Vector2(0, 126), WorkbenchArt.GOLD)
				else:
					_start_shake_mix(true)
			elif trial.strength >= 0 and trial.doses[0] > 0:
				_props[&"coupe_glass"].scale.squash(-2.6)
				_push_badge("拖至右侧品鉴杯即可出酒", SHAKER_HOME - Vector2(0, 118), WorkbenchArt.GOLD)
			else:
				_push_badge("拖入酒液与冰块开始调配", SHAKER_HOME - Vector2(0, 118), WorkbenchArt.CREAM)
		&"coupe_glass":
			if cup_poured:
				sfx.play(&"pop")
				tasting_requested.emit(false)
			elif trial.strength >= 0 and trial.doses[0] > 0:
				_try_pour_to_coupe()
			else:
				sfx.play(&"ice", 1.25, -20.0)
				_push_badge("调好后将酒液滤入此杯", COUPE_HOME - Vector2(0, 82), WorkbenchArt.CREAM)
		&"service_bell":
			_ring_service_bell()
		_:
			sfx.play(&"hover", 1.15, -19.0)
			if _is_liquid_source(id) or id == &"ice_bucket":
				_props[&"shaker"].scale.squash(-1.8)
				_push_badge("拖到调酒壶中加入", p.home - Vector2(0, 74), WorkbenchArt.CREAM)
			elif id.begins_with("garnish_"):
				_props[&"coupe_glass"].scale.squash(-1.8)
				_push_badge("拖到品鉴杯沿点缀", p.home - Vector2(0, 38), WorkbenchArt.CREAM)
			elif id == &"bar_spoon":
				_push_badge("拖入调酒壶中左右搅拌", p.home - Vector2(0, 56), WorkbenchArt.CREAM)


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
	_jigger_kind = kind
	_props[&"jigger"].scale.squash(3.0)
	var label := "%s 15 ml" % DrinkTrial.SPIRITS[kind] if kind <= 4 else ("%s 5 ml" % ("柠檬汁" if kind == 10 else "糖浆"))
	sfx.play(&"pour", 1.25)
	_push_badge("量取 " + label, _props[&"jigger"].home - Vector2(0, 66), _liquid_color(kind).lightened(0.25))


func _pour_liquid_to_shaker(kind: int, animate_bottle: bool) -> bool:
	if _sealed:
		_props[&"shaker_lid"].scale.squash(-3.0)
		sfx.play(&"lid", 1.35, -18.0)
		_push_badge("先取下摇杯盖再注液", SHAKER_HOME - Vector2(0, 128), WorkbenchArt.GOLD)
		return false
	if cup_poured:
		cup_poured = false
		trial.clear_cup()
		_adapter.reset()
		meter = 0.0
	if kind <= 4:
		if trial.doses[0] > 0 and trial.spirit != kind:
			_props[&"bar_sink"].scale.squash(-2.8)
			sfx.play(&"hover", 0.72, -16.0)
			_push_badge("壶中已有%s · 倒掉可换基酒" % DrinkTrial.SPIRITS[trial.spirit], SHAKER_HOME - Vector2(0, 122), WorkbenchArt.GOLD)
			return false
		if trial.doses[0] >= DrinkTrial.MAX_DOSES[0]:
			_push_badge("基酒已满 60 ml", SHAKER_HOME - Vector2(0, 122), WorkbenchArt.CREAM)
			return false
		trial.spirit = kind
		trial.doses[0] += 1
		_invalidate_mix_after_add()
		_adapter.add_fluid(1 if kind in [1, 2] else 0)
		sfx.play_step(&"pour", trial.doses[0] - 1)
		_trigger_pour_fx(kind, animate_bottle, "+15 ml（%d ml）" % (trial.doses[0] * 15))
		return true
	var slot := 1 if kind == 10 else 2
	var label := "柠檬汁" if slot == 1 else "糖浆"
	if trial.doses[slot] >= DrinkTrial.MAX_DOSES[slot]:
		_push_badge("%s已满 20 ml" % label, SHAKER_HOME - Vector2(0, 122), WorkbenchArt.CREAM)
		return false
	trial.doses[slot] += 1
	_invalidate_mix_after_add()
	if _snapshot.particle_count < 36:
		_adapter.add_fluid(0)
	sfx.play_step(&"pour", trial.doses[slot])
	_trigger_pour_fx(kind, animate_bottle, "+5 ml（%d ml）" % (trial.doses[slot] * 5))
	return true


func _invalidate_mix_after_add() -> void:
	trial.strength = -1
	meter = 0.0
	_sweet_chime_played = false


func _trigger_pour_fx(kind: int, show_tilted_bottle: bool, badge_text: String) -> void:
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
	_push_badge(badge_text, SHAKER_HOME - Vector2(0, 122), hue.lightened(0.32))
	state_changed.emit()


func _drop_ice_to_shaker() -> bool:
	if _sealed:
		_props[&"shaker_lid"].scale.squash(-3.0)
		sfx.play(&"lid", 1.35, -18.0)
		_push_badge("先取下摇杯盖再投冰", SHAKER_HOME - Vector2(0, 128), WorkbenchArt.GOLD)
		return false
	if cup_poured:
		cup_poured = false
		trial.clear_cup()
		_adapter.reset()
		meter = 0.0
	if trial.doses[3] >= DrinkTrial.MAX_DOSES[3]:
		_push_badge("老冰已满 3 块", SHAKER_HOME - Vector2(0, 120), WorkbenchArt.FROST)
		return false
	trial.doses[3] += 1
	_invalidate_mix_after_add()
	_adapter.add_ice(1)
	_slosh_wave = -0.95
	_props[&"shaker"].scale.squash(3.1)
	_props[&"shaker"].offset.impulse(Vector2(0.0, 92.0))
	sfx.play_step(&"ice", trial.doses[3])
	_spawn_splash(SHAKER_HOME + Vector2(0.0, -64.0), WorkbenchArt.FROST, 9)
	_push_badge("老冰 ×%d" % trial.doses[3], SHAKER_HOME - Vector2(0, 120), WorkbenchArt.FROST)
	state_changed.emit()
	return true


func _set_sealed_state(value: bool) -> void:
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
		_push_badge("已封盖 · 点击并晃动摇杯混合", SHAKER_HOME - Vector2(0, 134), WorkbenchArt.GOLD)
	else:
		_props[&"shaker_lid"].offset.snap(SHAKER_HOME + Vector2(0.0, -108.0) - _props[&"shaker_lid"].home)
		_props[&"shaker_lid"].offset.target = Vector2.ZERO
		_props[&"shaker_lid"].scale.squash(-3.0)
		_props[&"shaker"].scale.squash(-2.2)
		sfx.play(&"pop", 1.2)
	state_changed.emit()


func _start_shake_mix(click_hold_mode: bool) -> void:
	if not _sealed or trial.doses[0] == 0:
		return
	_pour_fx_clock = -1.0
	if cup_poured:
		cup_poured = false
	if trial.method != 1:
		trial.method = 1
		meter = 0.0
		trial.strength = -1
		_sweet_chime_played = false
	mixing = true
	_click_shake_hold = click_hold_mode
	_shake_last_delta = Vector2.ZERO
	_shake_sound_accum = 0.0
	_adapter.set_sealed(true)
	_adapter.begin_shake()
	_props[&"shaker"].scale.target = Vector2(1.07, 1.07)
	_props[&"shaker"].scale.squash(-2.6)
	if click_hold_mode:
		_props[&"shaker"].offset.target = Vector2(0.0, -20.0)
		_push_badge("晃动鼠标摇匀 · 再点一下停手", SHAKER_HOME - Vector2(0, 140), WorkbenchArt.GOLD)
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
	var g := float(trial.goal())
	if not _sweet_chime_played and absf(before - g) > 7.0 and absf(meter - g) <= 7.0:
		_sweet_chime_played = true
		sfx.play(&"sweet")
		show_cat_reaction("★")
		_spawn_splash(SHAKER_HOME + Vector2(0.0, -76.0), WorkbenchArt.GOLD, 8)
		_push_badge("冰镇刚好 ✨", SHAKER_HOME - Vector2(0, 136), WorkbenchArt.GOLD)


func _finish_mix(commit: bool) -> void:
	if _adapter != null:
		_adapter.end_shake()
	mixing = false
	_click_shake_hold = false
	var shaker_prop := _props[&"shaker"]
	shaker_prop.offset.target = Vector2.ZERO
	shaker_prop.scale.target = Vector2.ONE
	shaker_prop.scale.squash(3.0)
	shaker_prop.angle.target = 0.0
	if commit and trial.doses[0] > 0 and meter >= 6.0:
		trial.strength = roundi(meter)
		sfx.play(&"lid", 1.15, -17.0)
		_props[&"coupe_glass"].scale.squash(-2.2)
		_push_badge("摇和完成 %d%% · 点击或拖至品鉴杯出酒" % trial.strength, SHAKER_HOME - Vector2(0, 132), WorkbenchArt.MINT)
	state_changed.emit()


func _try_pour_to_coupe() -> bool:
	if trial.doses[0] == 0:
		_push_badge("调酒壶里还没有基酒", COUPE_HOME - Vector2(0, 84), WorkbenchArt.GOLD)
		return false
	if trial.strength < 0:
		_props[&"bar_spoon"].scale.squash(-2.4)
		_props[&"shaker_lid"].scale.squash(-2.4)
		_push_badge("先搅拌或封盖摇匀再出杯哦", SHAKER_HOME - Vector2(0, 122), WorkbenchArt.GOLD)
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
	_push_badge("点缀：%s" % DrinkTrial.GARNISHES[trial.garnish], at - Vector2(0, 88), WorkbenchArt.GOLD)
	garnish_changed.emit(trial.garnish)
	state_changed.emit()


func _ring_service_bell() -> void:
	_bell_ring_wave = 1.0
	_props[&"service_bell"].scale.squash(3.8)
	sfx.play(&"bell")
	if cup_poured:
		tasting_requested.emit(false)
	elif trial.strength >= 0 and trial.doses[0] > 0:
		_try_pour_to_coupe()
	else:
		show_cat_reaction("？")
		_push_badge("先把调匀的酒倒入品鉴杯再按铃喵～", _props[&"service_bell"].home - Vector2(40, 56), WorkbenchArt.GOLD)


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

	# 长按蓄力判定
	if not overlay_blocked and _press_id != &"" and _drag_id == &"" and not mixing and not _long_press_fired:
		_press_clock += delta
		if _press_clock >= LONG_PRESS_DELAY:
			_long_press_fired = true
			var pressed_prop := _props.get(_press_id) as PropState
			if pressed_prop != null:
				pressed_prop.scale.target = Vector2.ONE
				pressed_prop.scale.squash(-3.6)
			sfx.play(&"pop", 1.06)
			inspect_requested.emit(_press_id, item_center(_press_id))

	# 悬停壶口按份连续倾倒
	if not overlay_blocked and _is_liquid_source(_drag_id) and not _sealed and SHAKER_MOUTH_RECT.has_point(_pointer):
		_hold_pour_clock += delta
		var threshold := HOLD_POUR_FIRST if not _poured_during_hold else HOLD_POUR_STEP
		if _hold_pour_clock >= threshold:
			_hold_pour_clock = 0.0
			if _pour_liquid_to_shaker(_liquid_kind_for(_drag_id), false):
				_poured_during_hold = true
	else:
		_hold_pour_clock = 0.0

	if _pour_fx_clock >= 0.0:
		_pour_fx_clock += delta
		if _pour_fx_clock >= 0.42:
			_pour_fx_clock = -1.0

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
		b.pos.y -= 22.0 * delta
		if b.age >= b.duration:
			_badges.remove_at(i)

	queue_redraw()


func _draw() -> void:
	var ready_to_pour := trial != null and trial.doses[0] > 0 and trial.strength >= 0 and not cup_poured
	WorkbenchArt.draw_environment(self, size, _time, ready_to_pour)
	var font := get_theme_default_font()

	# 台面周边物件
	_draw_prop_wrapped(&"recipe_ticket", func() -> void:
		WorkbenchArt.draw_recipe_ticket(self, trial.drink_id() if trial != null else "moonlit_meow", trial != null and not trial.project.is_empty())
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
		var hi := _drag_id in [&"shaker", &"jigger"] and SINK_DROP_RECT.has_point(_pointer)
		WorkbenchArt.draw_bar_sink(self, hi)
	)

	# 后排五瓶基酒（无常驻文字框）
	for i: int in 5:
		var sid := StringName("spirit_%d" % i)
		if _drag_id == sid:
			continue
		_draw_spirit_bottle(i, _props[sid])

	# 左侧柠檬汁、糖浆、特调秘料、冰桶
	if _drag_id != &"lemon_juice":
		_draw_prop_with_shadow(&"lemon_juice", 28.0, func() -> void: WorkbenchArt.draw_lemon_pitcher(self))
	if _drag_id != &"simple_syrup":
		_draw_prop_with_shadow(&"simple_syrup", 27.0, func() -> void: WorkbenchArt.draw_syrup_bottle(self))
	if trial != null and not trial.project.is_empty() and _drag_id != &"specialty_dish":
		_draw_prop_with_shadow(&"specialty_dish", 34.0, func() -> void: WorkbenchArt.draw_specialty_dish(self, trial.project))
	_draw_ice_bucket()

	# 中央量酒器、调酒壶、吧勺、摇杯盖
	if _drag_id != &"jigger":
		_draw_jigger(_props[&"jigger"])
	if _drag_id != &"shaker":
		_draw_shaker_vessel(_props[&"shaker"])
	if _drag_id != &"bar_spoon":
		_draw_spoon(_props[&"bar_spoon"])
	if not _sealed and _drag_id != &"shaker_lid":
		_draw_lid(_props[&"shaker_lid"])

	# 右侧品鉴杯、出品铜铃与三格杯饰
	_draw_coupe_vessel(_props[&"coupe_glass"])
	_draw_prop_with_shadow(&"service_bell", 34.0, func() -> void:
		WorkbenchArt.draw_service_bell(self, cup_poured or ready_to_pour, _bell_ring_wave, _time)
	)
	for g: int in 3:
		var gid := StringName("garnish_%d" % g)
		if _drag_id == gid:
			continue
		_draw_prop_wrapped(gid, func() -> void: WorkbenchArt.draw_garnish_item(self, g, 0.92))

	# 三花猫表情气泡
	if _cat_emote_clock > 0.0 and font != null:
		var elapsed := 1.35 - _cat_emote_clock
		var pop := 0.85 + 0.25 * sin(minf(1.0, elapsed * 8.0) * PI)
		var bubble_at := Vector2(896.0, 242.0 - minf(10.0, elapsed * 14.0))
		draw_set_transform(bubble_at, 0.0, Vector2.ONE * pop)
		draw_circle(Vector2.ZERO, 20.0, WorkbenchArt.OUTLINE)
		draw_circle(Vector2.ZERO, 18.0, WorkbenchArt.CREAM)
		draw_string(font, Vector2(-18.0, 6.0), _cat_emote_text, HORIZONTAL_ALIGNMENT_CENTER, 36.0, 16, WorkbenchArt.WOOD_DARK)
		draw_set_transform(Vector2.ZERO)

	# 倾倒水柱与出杯倾倒演出
	_draw_active_pour_streams()

	# 正在拖拽的顶层物件
	_draw_dragged_foreground()

	# 飞溅水珠
	for d: SplashDrop in _drops:
		var alpha := clampf(d.life / d.max_life, 0.0, 1.0)
		draw_circle(d.pos, d.radius * alpha, Color(d.color, alpha))

	# 瞬态浮动微气泡（倒酒/加冰瞬间浮现后自动消散，静息零残留）
	if font != null:
		for b: FloatBadge in _badges:
			var fade := 1.0 - clampf((b.age - b.duration * 0.55) / (b.duration * 0.45), 0.0, 1.0)
			var tw := font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 18.0
			var rect := Rect2(b.pos.x - tw * 0.5, b.pos.y - 14.0, tw, 25.0)
			draw_rect(rect, Color(0.08, 0.13, 0.16, 0.86 * fade))
			draw_rect(rect, Color(b.color, 0.92 * fade), false, 1.5)
			draw_string(font, Vector2(rect.position.x, rect.position.y + 18.0), b.text, HORIZONTAL_ALIGNMENT_CENTER, tw, 14, Color(b.color, fade))

	# 极简悬停名称胶囊（仅显示名称！）
	if not overlay_blocked and _drag_id == &"" and not mixing and _hover_id != &"":
		var anchor := item_center(_hover_id) + Vector2(0.0, -_hover_height_offset(_hover_id))
		WorkbenchArt.draw_hover_pill(self, font, item_title(_hover_id), anchor, _pill_scale.value, size)

	# 长按蓄力圆环
	if not overlay_blocked and _press_id != &"" and _drag_id == &"" and not mixing and not _long_press_fired and _press_clock >= CHARGE_RING_DELAY:
		var ratio := (_press_clock - CHARGE_RING_DELAY) / (LONG_PRESS_DELAY - CHARGE_RING_DELAY)
		WorkbenchArt.draw_charge_ring(self, _pointer + Vector2(0.0, -26.0), ratio)


func _hover_height_offset(id: StringName) -> float:
	if id.begins_with("spirit_"):
		return 78.0
	if id == &"shaker":
		return 126.0 if _sealed else 104.0
	if id == &"coupe_glass":
		return 78.0
	if id in [&"lemon_juice", &"simple_syrup", &"jigger", &"ice_bucket", &"bar_spoon"]:
		return 58.0
	return 40.0


func _draw_prop_wrapped(id: StringName, painter: Callable) -> void:
	var p := _props[id]
	draw_set_transform(p.home + p.offset.value, p.angle.value, p.scale.value)
	painter.call()
	draw_set_transform(Vector2.ZERO)


func _draw_prop_with_shadow(id: StringName, shadow_rx: float, painter: Callable) -> void:
	var p := _props[id]
	var lift := clampf(-p.offset.value.y, 0.0, 90.0)
	var base_y := p.hit_rect.end.y - 6.0
	WorkbenchArt.shadow(self, Vector2(p.home.x + p.offset.value.x * 0.85, base_y), shadow_rx * (1.0 + lift * 0.002), 8.0, 0.42 - lift * 0.002)
	draw_set_transform(p.home + p.offset.value, p.angle.value, p.scale.value)
	painter.call()
	draw_set_transform(Vector2.ZERO)


func _draw_spirit_bottle(index: int, p: PropState) -> void:
	var active_base := trial != null and trial.doses[0] > 0 and trial.spirit == index
	var pos := p.home + p.offset.value
	var lift := clampf(-p.offset.value.y, 0.0, 120.0)
	WorkbenchArt.shadow(self, Vector2(pos.x, p.home.y + 66.0 + minf(16.0, lift * 0.15)), 32.0, 8.0, 0.45 - minf(0.22, lift * 0.0018))
	if active_base and _drag_id != p.id:
		draw_circle(pos, 44.0, Color(1.0, 0.83, 0.44, 0.16 + 0.05 * sin(_time * 4.0)))
	draw_set_transform(pos, p.angle.value, p.scale.value)
	draw_texture_rect(WorkbenchArt.BOTTLES[index], Rect2(-36.0, -70.0, 72.0, 140.0), false)
	draw_set_transform(Vector2.ZERO)


func _draw_ice_bucket() -> void:
	var p := _props[&"ice_bucket"]
	var pos := p.home + p.offset.value
	WorkbenchArt.shadow(self, Vector2(pos.x, p.home.y + 42.0), 42.0, 10.0, 0.44)
	draw_set_transform(pos, p.angle.value, p.scale.value)
	draw_texture_rect(WorkbenchArt.ICE_BUCKET, Rect2(-44.0, -48.0, 88.0, 96.0), false)
	draw_set_transform(Vector2.ZERO)


func _draw_jigger(p: PropState) -> void:
	var pos := p.home + p.offset.value
	WorkbenchArt.shadow(self, Vector2(pos.x, p.home.y + 46.0), 26.0, 7.0, 0.42)
	draw_set_transform(pos, p.angle.value, p.scale.value)
	draw_texture_rect(WorkbenchArt.JIGGER, Rect2(-32.0, -48.0, 64.0, 96.0), false)
	if _jigger_kind >= 0:
		var hue := _liquid_color(_jigger_kind)
		draw_colored_polygon(PackedVector2Array([
			Vector2(-15.0, -37.0), Vector2(15.0, -37.0), Vector2(9.0, -14.0), Vector2(-9.0, -14.0),
		]), Color(hue, 0.88))
		draw_line(Vector2(-15.0, -37.0), Vector2(15.0, -37.0), hue.lightened(0.45), 2.5)
	draw_set_transform(Vector2.ZERO)


func _draw_spoon(p: PropState) -> void:
	var pos := p.home + p.offset.value
	if not _stir_active:
		WorkbenchArt.shadow(self, Vector2(pos.x, p.home.y + 38.0), 36.0, 7.0, 0.34)
	draw_set_transform(pos, p.angle.value, p.scale.value)
	draw_texture_rect(WorkbenchArt.SPOON, Rect2(-46.0, -41.0, 92.0, 82.0), false)
	draw_set_transform(Vector2.ZERO)


func _draw_lid(p: PropState) -> void:
	var pos := p.home + p.offset.value
	WorkbenchArt.shadow(self, Vector2(pos.x, p.home.y + 28.0), 38.0, 8.0, 0.40)
	draw_set_transform(pos, p.angle.value, p.scale.value)
	draw_texture_rect(WorkbenchArt.LID, Rect2(-48.0, -32.0, 96.0, 64.0), false)
	draw_set_transform(Vector2.ZERO)


func _draw_shaker_vessel(p: PropState) -> void:
	if _serve_pour_clock >= 0.0:
		return
	var phys_offset := _snapshot.shaker_offset.limit_length(20.0) if mixing else Vector2.ZERO
	var phys_rot := _snapshot.shaker_rotation * 0.65 if mixing else 0.0
	var pos := p.home + p.offset.value + phys_offset
	WorkbenchArt.shadow(self, Vector2(p.home.x + p.offset.value.x * 0.6, p.home.y + 88.0), 58.0, 13.0, 0.46)
	draw_set_transform(pos, p.angle.value + phys_rot, p.scale.value)
	draw_texture_rect(WorkbenchArt.SHAKER, Rect2(-64.0, -96.0, 128.0, 192.0), false)

	# 透明观察窗内的真实液体与冰块（装杯后壶内清空）
	var vol := trial.volume() if (trial != null and not cup_poured) else 0
	var bottom := 68.0
	var top := bottom - 108.0 * float(vol) / 100.0
	for tick: int in 4:
		var ty := bottom - 108.0 * float(tick + 1) * 0.25
		draw_line(Vector2(21.0, ty), Vector2(27.0, ty), Color(1.0, 0.88, 0.62, 0.55), 1.6)
	if vol > 0:
		var hue := trial.tint()
		var half := 19.0 + (bottom - top) * 0.095
		var wave := sin(_time * 9.0 + _stir_phase) * 2.5 + _slosh_wave * 4.5
		draw_colored_polygon(PackedVector2Array([
			Vector2(-half, top - wave), Vector2(half, top + wave),
			Vector2(19.0, bottom), Vector2(-19.0, bottom),
		]), Color(hue, 0.85))
		draw_line(Vector2(-half, top - wave), Vector2(half, top + wave), hue.lightened(0.52), 3.0)
		var vessel := _snapshot.vessel_size_meters.max(Vector2(0.001, 0.001))
		for i: int in range(0, _snapshot.fluid_positions_local_meters.size(), 2):
			var local := _snapshot.fluid_positions_local_meters[i] / vessel
			var py := clampf(lerpf(top, bottom, local.y), top + 2.0, bottom - 2.0)
			var px := clampf(local.x * (36.0 + (bottom - py) * 0.16), -half + 3.0, half - 3.0)
			draw_circle(Vector2(px, py), 1.7, Color(1.0, 1.0, 0.88, 0.45))

	var ice_n := trial.doses[3] if (trial != null and not cup_poured) else 0
	for i: int in ice_n:
		var ip := Vector2(float(i % 2) * 18.0 - 9.0 + sin(_stir_phase + float(i)) * (7.0 if _stir_active else 0.0), minf(top + 11.0, 56.0) - float(i) * 10.0)
		if mixing and i < _snapshot.ice_positions_local_meters.size():
			var local := _snapshot.ice_positions_local_meters[i] / _snapshot.vessel_size_meters.max(Vector2(0.001, 0.001))
			ip = Vector2(local.x * 40.0, clampf(local.y * 104.0 - 40.0, -38.0, 54.0))
		var i_rot := 0.32 * float(i - 1) + (_stir_phase * 0.4 if _stir_active else 0.0)
		WorkbenchArt.draw_ice_cube(self, ip, i_rot, 0.72)

	# 冰镇凝霜与过度化水露珠表现
	var chill_ratio := clampf(meter / maxf(1.0, float(trial.goal() if trial != null else 60)), 0.0, 1.35) if not cup_poured else 0.0
	if chill_ratio > 0.18:
		var frost_alpha := clampf((chill_ratio - 0.18) * 0.42, 0.0, 0.36)
		draw_colored_polygon(PackedVector2Array([
			Vector2(-42.0, -64.0), Vector2(42.0, -64.0), Vector2(31.0, 76.0), Vector2(-31.0, 76.0),
		]), Color(0.84, 0.96, 1.0, frost_alpha))
		if trial != null and absf(meter - float(trial.goal())) <= 7.0:
			for s_i: int in 5:
				var ang := _time * 2.4 + float(s_i) * TAU / 5.0
				WorkbenchArt.star(self, Vector2(cos(ang) * 56.0, sin(ang) * 68.0 - 10.0), 4.0, WorkbenchArt.GOLD)
		elif trial != null and meter > float(trial.goal() + 7):
			for d_i: int in 3:
				var dy := -20.0 + fposmod(_time * 38.0 + float(d_i) * 29.0, 76.0)
				draw_circle(Vector2(-24.0 + float(d_i) * 22.0, dy), 2.8, Color("8fd8ff"))

	if _sealed:
		draw_texture_rect(WorkbenchArt.LID, Rect2(-70.0, -124.0, 140.0, 94.0), false)
	draw_set_transform(Vector2.ZERO)

	# 混合中或已有混合度时，在壶旁显示无文字弧形冰镇甜点环
	if trial != null and trial.doses[0] > 0 and not cup_poured and (mixing or _stir_active or meter > 0.5):
		WorkbenchArt.draw_chill_arc(self, pos, meter, trial.goal(), mixing or _stir_active, _time)


func _draw_coupe_vessel(p: PropState) -> void:
	var pos := p.home + p.offset.value
	draw_set_transform(pos, p.angle.value, p.scale.value)
	draw_texture_rect(WorkbenchArt.GLASS, Rect2(-68.0, -73.0, 136.0, 146.0), false)
	var fill_t := 0.0
	if cup_poured:
		fill_t = clampf(_serve_pour_clock / 0.50, 0.1, 1.0) if _serve_pour_clock >= 0.0 else 1.0
	if fill_t > 0.01 and trial != null:
		var hue := trial.tint()
		var y := -18.0 - 21.0 * fill_t
		var half := 14.0 + 33.0 * fill_t
		draw_colored_polygon(PackedVector2Array([
			Vector2(-half, y), Vector2(half, y), Vector2(29.0, -17.0),
			Vector2(10.0, -10.0), Vector2(-10.0, -10.0), Vector2(-29.0, -17.0),
		]), Color(hue, 0.90))
		draw_line(Vector2(-half, y), Vector2(half, y), hue.lightened(0.48), 3.2)
		for i: int in 8:
			var bx := float((i * 17) % 48) - 24.0
			var by := y + 3.0 + fposmod(float(i) * 19.0 - _time * 18.0, maxf(4.0, 18.0 * fill_t))
			draw_circle(Vector2(bx, by), 1.5, Color(1.0, 1.0, 0.85, 0.72 * fill_t))
		WorkbenchArt.draw_garnish_item(self, trial.garnish, 0.85, Vector2(40.0, -44.0))
		if fill_t >= 0.98:
			for i: int in 5:
				var ray := Vector2.LEFT.rotated(float(i) * PI / 4.0)
				WorkbenchArt.star(self, ray * 70.0 + Vector2(0, -18), 3.5 + 1.8 * sin(_time * 4.6 + float(i)), WorkbenchArt.CREAM)
	draw_set_transform(Vector2.ZERO)


func _draw_active_pour_streams() -> void:
	if _pour_fx_clock >= 0.0:
		var t := sin(clampf(_pour_fx_clock / 0.42, 0.0, 1.0) * PI)
		var start := _pour_fx_from
		if _drag_id != &"" and _is_liquid_source(_drag_id):
			start = item_center(_drag_id) + Vector2(28.0, 26.0)
		draw_line(start, _pour_fx_to, _pour_fx_color, 4.5 + t * 2.0)
		draw_line(start, _pour_fx_to, _pour_fx_color.lightened(0.45), 1.8)
		if _pour_fx_bottle_idx >= 0 and _drag_id == &"":
			draw_set_transform(start - Vector2(20.0, 18.0), 1.98)
			draw_texture_rect(WorkbenchArt.BOTTLES[_pour_fx_bottle_idx], Rect2(-28.0, -54.0, 56.0, 108.0), false)
			draw_set_transform(Vector2.ZERO)

	if _serve_pour_clock >= 0.0 and trial != null:
		var p := clampf(_serve_pour_clock / 0.56, 0.0, 1.0)
		var lift := sin(p * PI)
		var shaker_at := COUPE_HOME + Vector2(-92.0, -112.0 * lift - 24.0)
		var spout := shaker_at + Vector2(46.0, 26.0)
		var target_lip := COUPE_HOME + Vector2(0.0, -36.0)
		draw_line(spout, target_lip, trial.tint(), 5.5)
		draw_line(spout, target_lip, trial.tint().lightened(0.48), 2.0)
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
		_draw_prop_with_shadow(&"lemon_juice", 30.0, func() -> void: WorkbenchArt.draw_lemon_pitcher(self))
	elif _drag_id == &"simple_syrup":
		_draw_prop_with_shadow(&"simple_syrup", 28.0, func() -> void: WorkbenchArt.draw_syrup_bottle(self))
	elif _drag_id == &"specialty_dish":
		_draw_prop_with_shadow(&"specialty_dish", 34.0, func() -> void: WorkbenchArt.draw_specialty_dish(self, trial.project))
	elif _drag_id == &"ice_bucket":
		WorkbenchArt.shadow(self, Vector2(_pointer.x, minf(636.0, _pointer.y + 52.0)), 18.0, 5.0, 0.32)
		WorkbenchArt.draw_ice_cube(self, _pointer, clampf(_pointer_vel.x * 0.001, -0.45, 0.45), 1.25)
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
		_draw_prop_wrapped(_drag_id, func() -> void: WorkbenchArt.draw_garnish_item(self, g_idx, 1.12))

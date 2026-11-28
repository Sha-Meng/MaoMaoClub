extends CatBarStaffActor
class_name WorkerCatDeliveryActor

signal drink_picked_up(delivery_key: StringName, order_id: int, booth_id: StringName, result: DrinkResult)
signal delivery_completed(delivery_key: StringName, order_id: int, booth_id: StringName, result: DrinkResult)

enum State { IDLE, MOVING_TO_COUNTER, PICKING_UP, MOVING_TO_BOOTH, PLACING, RETURNING }

@export_range(0.1, 10.0, 0.1) var movement_seconds: float = 0.48
@export_range(0.5, 15.0, 0.5) var timeout_seconds: float = 5.0
@export var instant_delivery: bool = false

var state: State = State.IDLE
var _counter_position := Vector2.ZERO
var _booth_positions: Dictionary[StringName, Vector2] = {}
var _delivery_key: StringName = &""
var _order_id: int = 0
var _booth_id: StringName = &""
var _result: DrinkResult
var _picked_up: bool = false
var _completed: bool = false
var _tween: Tween


func configure_path(counter_position: Vector2, booths: Dictionary[StringName, Vector2]) -> void:
	_counter_position = counter_position
	_booth_positions = booths


func begin_delivery(delivery_key: StringName, order_id: int, booth_id: StringName, result: DrinkResult) -> bool:
	if state != State.IDLE or delivery_key.is_empty() or result == null or not result.valid:
		return false
	_delivery_key = delivery_key
	_order_id = order_id
	_booth_id = booth_id
	_result = result.copy()
	_picked_up = false
	_completed = false
	if instant_delivery:
		_set_state(State.PICKING_UP)
		_emit_picked_up_once()
		_set_state(State.PLACING)
		_emit_delivery_once()
		_finish_return()
		return true
	var target: Vector2 = _booth_positions.get(booth_id, _home_position)
	_set_state(State.MOVING_TO_COUNTER)
	_tween = create_tween()
	_tween.tween_property(self, "position", _counter_position, movement_seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_set_state.bind(State.PICKING_UP))
	_tween.tween_interval(0.12)
	_tween.tween_callback(_emit_picked_up_once)
	_tween.tween_callback(_set_state.bind(State.MOVING_TO_BOOTH))
	_tween.tween_property(self, "position", target, movement_seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_set_state.bind(State.PLACING))
	_tween.tween_interval(0.16)
	_tween.tween_callback(_emit_delivery_once)
	_tween.tween_callback(_set_state.bind(State.RETURNING))
	_tween.tween_property(self, "position", _home_position, movement_seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_finish_return)
	var timeout := get_tree().create_timer(timeout_seconds, false)
	timeout.timeout.connect(_on_timeout.bind(delivery_key))
	return true


func _set_state(next_state: State) -> void:
	state = next_state
	queue_redraw()


func _emit_picked_up_once() -> void:
	if _picked_up:
		return
	_picked_up = true
	drink_picked_up.emit(_delivery_key, _order_id, _booth_id, _result.copy())


func _emit_delivery_once() -> void:
	if _completed:
		return
	_emit_picked_up_once()
	_completed = true
	delivery_completed.emit(_delivery_key, _order_id, _booth_id, _result.copy())


func _on_timeout(key: StringName) -> void:
	if state == State.IDLE or _delivery_key != key:
		return
	_emit_delivery_once()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	position = _home_position
	_finish_return()


func _finish_return() -> void:
	state = State.IDLE
	_result = null
	queue_redraw()


func _draw() -> void:
	draw_portrait(Color("d88945"), Color("314537"))
	if state in [State.PICKING_UP, State.MOVING_TO_BOOTH, State.PLACING]:
		draw_line(Vector2(-22.0, 7.0), Vector2(24.0, 7.0), Color("8d5a35"), 4.0)
		draw_circle(Vector2(10.0, 1.0), 5.0, Color("d69a53"))

extends CatBarStaffActor
class_name NekoDeliveryActor

signal drink_placed_on_bar(delivery_key: StringName, order_id: int, booth_id: StringName, result: DrinkResult)

enum State { IDLE, MOVING_TO_COUNTER, PLACING, RETURNING }

@export_range(0.1, 10.0, 0.1) var movement_seconds: float = 0.34
@export_range(0.5, 15.0, 0.5) var timeout_seconds: float = 3.0
@export var instant_delivery: bool = false

var state: State = State.IDLE
var _counter_position := Vector2.ZERO
var _delivery_key: StringName = &""
var _order_id: int = 0
var _booth_id: StringName = &""
var _result: DrinkResult
var _placed: bool = false
var _tween: Tween


func configure_handoff(counter_position: Vector2) -> void:
	_counter_position = counter_position


func begin_handoff(delivery_key: StringName, order_id: int, booth_id: StringName, result: DrinkResult) -> bool:
	if state != State.IDLE or delivery_key.is_empty() or result == null or not result.valid:
		return false
	_delivery_key = delivery_key
	_order_id = order_id
	_booth_id = booth_id
	_result = result.copy()
	_placed = false
	if instant_delivery:
		_set_state(State.PLACING)
		_emit_placed_once()
		_finish_return()
		return true
	_set_state(State.MOVING_TO_COUNTER)
	_tween = create_tween()
	_tween.tween_property(self, "position", _counter_position, movement_seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_set_state.bind(State.PLACING))
	_tween.tween_interval(0.18)
	_tween.tween_callback(_emit_placed_once)
	_tween.tween_callback(_set_state.bind(State.RETURNING))
	_tween.tween_property(self, "position", _home_position, movement_seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_finish_return)
	var timeout := get_tree().create_timer(timeout_seconds, false)
	timeout.timeout.connect(_on_timeout.bind(delivery_key))
	return true


func _set_state(next_state: State) -> void:
	state = next_state
	queue_redraw()


func _emit_placed_once() -> void:
	if _placed:
		return
	_placed = true
	drink_placed_on_bar.emit(_delivery_key, _order_id, _booth_id, _result.copy())


func _on_timeout(key: StringName) -> void:
	if state == State.IDLE or _delivery_key != key:
		return
	_emit_placed_once()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	position = _home_position
	_finish_return()


func _finish_return() -> void:
	state = State.IDLE
	_result = null
	queue_redraw()


func _draw() -> void:
	draw_portrait(Color("bda39a"), Color("6b2738"))
	if state == State.MOVING_TO_COUNTER or state == State.PLACING:
		draw_circle(Vector2(25.0, -5.0), 6.0, Color("d69a53"))

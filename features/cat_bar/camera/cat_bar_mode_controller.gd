extends Node
class_name CatBarModeController

signal mode_changed(previous_mode: Mode, current_mode: Mode)
signal focus_owner_changed(owner_id: StringName)

enum Mode {
	OVERVIEW,
	MIXING,
	PHONE_OPEN,
}

var mode: Mode = Mode.OVERVIEW
var focus_owner: StringName = &"world"


func request_mode(next_mode: Mode) -> bool:
	if next_mode == mode or not _is_transition_allowed(mode, next_mode):
		return false
	var previous := mode
	mode = next_mode
	_set_focus_owner(_focus_for_mode(mode))
	mode_changed.emit(previous, mode)
	return true


func open_phone() -> bool:
	return request_mode(Mode.PHONE_OPEN)


func close_phone() -> bool:
	return mode == Mode.PHONE_OPEN and request_mode(Mode.OVERVIEW)


func _set_focus_owner(owner_id: StringName) -> void:
	if focus_owner == owner_id:
		return
	focus_owner = owner_id
	focus_owner_changed.emit(focus_owner)


func _focus_for_mode(value: Mode) -> StringName:
	match value:
		Mode.MIXING:
			return &"bartending"
		Mode.PHONE_OPEN:
			return &"phone"
	return &"world"


func _is_transition_allowed(from: Mode, to: Mode) -> bool:
	if from == Mode.OVERVIEW:
		return to == Mode.MIXING or to == Mode.PHONE_OPEN
	return to == Mode.OVERVIEW

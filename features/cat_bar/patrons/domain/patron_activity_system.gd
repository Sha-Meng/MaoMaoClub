class_name PatronActivitySystem
extends GDGameFramework.BaseSystem

signal arrival_due
signal visitors_advanced(delta: float)

var spawn_interval: float
var _spawn_elapsed: float = 0.0
var _suspended: bool = false
var _suspended_elapsed: float = 0.0


func set_suspended(value: bool) -> void:
	_suspended = value
	if not value:
		_suspended_elapsed = 0.0


func on_update(delta: float) -> void:
	if _suspended:
		_suspended_elapsed += delta
		if _suspended_elapsed < 0.5:
			return
		delta = _suspended_elapsed
		_suspended_elapsed = 0.0
	_spawn_elapsed += delta
	if _spawn_elapsed >= spawn_interval:
		_spawn_elapsed = 0.0
		arrival_due.emit()
	visitors_advanced.emit(delta)

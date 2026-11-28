class_name TavernOperatingSystem
extends GDGameFramework.BaseSystem

signal autosave_due
signal input_bounds_due

var simulation: TavernSimulation
var _autosave: float = 0.0
var _input_refresh: float = 0.0


func on_update(delta: float) -> void:
	if simulation == null:
		return
	simulation.advance(minf(delta, 60.0))
	_autosave += delta
	if _autosave >= 12.0:
		_autosave = 0.0
		autosave_due.emit()
	_input_refresh += delta
	if _input_refresh >= 0.1:
		_input_refresh = 0.0
		input_bounds_due.emit()

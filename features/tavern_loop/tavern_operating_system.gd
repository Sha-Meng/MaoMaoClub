class_name TavernOperatingSystem
extends GDGameFramework.BaseSystem

signal autosave_due
## 每帧发出：穿透区域同时裁剪画面，必须跟上走动的人物。
signal input_bounds_due

var simulation: TavernSimulation
var _autosave: float = 0.0


func on_update(delta: float) -> void:
	if simulation == null:
		return
	simulation.advance(minf(delta, 60.0))
	_autosave += delta
	if _autosave >= 12.0:
		_autosave = 0.0
		autosave_due.emit()
	input_bounds_due.emit()

class_name BartendingDragGuide
extends GDGameFramework.BaseSystem

signal hint_changed(hint: String)

var _graph: GDGuideGraphRes
var _host: GDGuideServices.GuideHost
var _runner: GDGuideRunnerSystem.GuideRunner
var _fields: Dictionary = {}


func open(graph: GDGuideGraphRes) -> void:
	_graph = graph
	_host = GDGuideServices.GuideHost.new()
	# 拖拽提示每次操作都可再读，无需写入玩家的新手进度。
	_host.progress = null
	var options := GDGuideRunnerSystem.GuideRunnerOptions.new()
	options.debug_name = "调酒拖拽"
	options.shared_blackboard = GDGuideData.GuideBlackboard.new()
	_runner = GDGuideRunnerSystem.GuideRunner.new(_host, options)
	_runner.node_changed.connect(_on_node_changed)
	_runner.try_start(_graph)


func begin_drag(subject: StringName, item: String, target: String) -> void:
	_fields = {"item": item, "target": target}
	_runner.options.shared_blackboard.set_value("subject", String(subject))
	_host.signals.publish("DragStarted")
	_runner.tick(0.0)


func end_drag() -> void:
	if _runner == null:
		return
	_host.signals.publish("DragEnded")
	_runner.tick(0.0)
	if not _runner.is_running:
		_runner.try_start(_graph)


func on_update(delta: float) -> void:
	if _runner != null:
		_runner.tick(delta)


func _on_node_changed(_event: Dictionary) -> void:
	var hint := _runner.active_atom as GDGuideAtoms.WeakGuideAtom
	if hint != null:
		hint_changed.emit(hint.text.format(_fields) if hint.show_text else "")


func close() -> void:
	if _runner != null:
		_runner.dispose()
		_host.dispose()
		_runner = null
		_host = null

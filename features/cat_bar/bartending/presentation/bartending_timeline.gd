class_name BartendingTimeline
extends GDGameFramework.BaseSystem

signal cue(action: StringName, seconds: float)
signal completed

const CASTER_ID := 1
var _bus := GDCoreServices.EventBus.new()
var _skills: GDSkillRuntime.SkillRuntimeService


func open() -> void:
	_skills = GDSkillRuntime.SkillRuntimeService.new(_bus)
	_bus.subscribe(GDSkillRuntime.EVENT_SKILL_NODE_FIRED, _on_clip)
	_bus.subscribe(GDSkillRuntime.EVENT_SKILL_ENDED, _on_ended)


func play(skill: GDSkillRes) -> bool:
	return _skills != null and _skills.try_cast(CASTER_ID, 0, skill)


func cancel() -> void:
	if _skills != null:
		_skills.cancel_active_cast(CASTER_ID)


func on_update(delta: float) -> void:
	if _skills != null:
		_skills.tick_active_runners(delta * 1000.0)


func _on_clip(event: Dictionary) -> void:
	var clip := event.get("clip") as GDSkillClips.PlayAnimationClip
	if clip != null:
		cue.emit(StringName(clip.state_name), float(clip.duration_ms) / 1000.0)


func _on_ended(event: Dictionary) -> void:
	if event.get("reason") in ["completed", "no-nodes"]:
		completed.emit()


func close() -> void:
	if _skills != null:
		_skills.dispose()
		_skills = null
	_bus.clear()

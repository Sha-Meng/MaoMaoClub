extends Resource
class_name StationLayoutDefinition

@export var layout_id: StringName = &"default_bar_station"
@export var zones: Array[StationZoneDefinition] = []
@export var counter_level: GDLevelSceneRes
@export var lid_placement_id: int = 0


func position_for(placement_id: int, fallback: Vector2) -> Vector2:
	if placement_id == 0:
		return fallback
	var point := counter_level.editor_try_get_placement(placement_id)["inst"] as GDPlacementData.PlacementInstance
	return Vector2(point.position.x, point.position.y)


func enabled_slots() -> Array[StationSlotDefinition]:
	var ordered_zones := zones.duplicate()
	ordered_zones.sort_custom(func(a: StationZoneDefinition, b: StationZoneDefinition) -> bool: return a.sort_order < b.sort_order)
	var result: Array[StationSlotDefinition] = []
	for zone: StationZoneDefinition in ordered_zones:
		var slots := zone.slots.filter(func(slot: StationSlotDefinition) -> bool: return slot.enabled)
		slots.sort_custom(func(a: StationSlotDefinition, b: StationSlotDefinition) -> bool: return a.sort_order < b.sort_order)
		result.append_array(slots)
	return result


func validate_definition() -> PackedStringArray:
	var errors := PackedStringArray()
	if layout_id.is_empty():
		errors.append("layout_id 不能为空")
	var seen_zones: Dictionary[StringName, bool] = {}
	var contents: Dictionary[StringName, bool] = {}
	var bindings: Dictionary[int, bool] = {}
	if lid_placement_id != 0:
		bindings[lid_placement_id] = true
	for zone: StationZoneDefinition in zones:
		if zone == null:
			errors.append("%s: 包含空分区" % layout_id)
			continue
		for error: String in zone.validate_definition():
			errors.append(error)
		if seen_zones.has(zone.zone_id):
			errors.append("%s: 重复 zone_id %s" % [layout_id, zone.zone_id])
		seen_zones[zone.zone_id] = true
		for slot: StationSlotDefinition in zone.slots:
			if slot == null or not slot.enabled:
				continue
			if contents.has(slot.content_id):
				errors.append("多个启用槽位绑定了同一物件 %s" % slot.content_id)
			contents[slot.content_id] = true
			if slot.placement_id != 0:
				if bindings.has(slot.placement_id):
					errors.append("柜台挂点 %d 被重复绑定" % slot.placement_id)
				bindings[slot.placement_id] = true
	for id: int in bindings:
		if counter_level == null or not counter_level.editor_try_get_placement(id)["ok"]:
			errors.append("柜台关卡缺少挂点 %d" % id)
	return errors


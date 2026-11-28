extends RefCounted
class_name CastCatalog

const LIBRARY: GDActorLibraryRes = preload("res://features/tavern/cast/tavern_cast.tres")
const FIELD_TYPES: Dictionary[String, int] = {
	"species": TYPE_STRING, "trait": TYPE_STRING, "body": TYPE_STRING, "height": TYPE_FLOAT,
	"speed": TYPE_FLOAT, "sheet": TYPE_INT, "row": TYPE_INT, "social": TYPE_FLOAT,
	"warmup": TYPE_FLOAT, "gesture": TYPE_STRING, "quote": TYPE_STRING, "reply": TYPE_STRING,
	"description": TYPE_STRING,
}

static var CUSTOMER_IDS: Array[String] = TavernCastActor.GUEST_KEYS.values()
static var STAFF_IDS: Array[String] = TavernCastActor.STAFF_KEYS.values()
static var validation_errors: PackedStringArray = []
static var PROFILES: Dictionary[String, Dictionary] = profiles_from_library(LIBRARY, validation_errors)
static var _fallback_profile: Dictionary = PROFILES.get("customer_dog", {})


static func _static_init() -> void:
	CUSTOMER_IDS.make_read_only()
	STAFF_IDS.make_read_only()


static func profiles_from_library(library: GDActorLibraryRes, errors: PackedStringArray) -> Dictionary[String, Dictionary]:
	var profiles: Dictionary[String, Dictionary] = {}
	for entry: Variant in library.archetypes:
		var actor: TavernCastActor = entry as TavernCastActor
		if actor == null or actor.profile_id.is_empty():
			continue
		if profiles.has(actor.profile_id):
			errors.append("重复的演员编号 %d（%s）" % [actor.stable_id, actor.profile_id])
			continue
		var data: Dictionary = {}
		for attribute: GDCustomAttributeDef in actor.custom_attributes:
			if attribute == null or not FIELD_TYPES.has(attribute.tag):
				continue
			if data.has(attribute.tag):
				errors.append("%s 的属性标签 %s 重复" % [actor.profile_id, attribute.tag])
			data[attribute.tag] = attribute.default_value
		_validate_fields(actor, data, errors)
		data["name"] = actor.display_name
		data["portrait"] = actor.character_texture
		data.make_read_only()
		profiles[actor.profile_id] = data
	for id: String in all_ids():
		if not profiles.has(id):
			errors.append("缺少营业角色 %s" % id)
	profiles.make_read_only()
	return profiles


static func _validate_fields(actor: TavernCastActor, data: Dictionary, errors: PackedStringArray) -> void:
	if actor.display_name.strip_edges().is_empty() or actor.character_texture == null:
		errors.append("%s 缺少显示名或站姿纹理" % actor.profile_id)
	for field: String in FIELD_TYPES:
		var value: Variant = data.get(field)
		if typeof(value) != FIELD_TYPES[field]:
			errors.append("%s 的属性 %s 缺失或类型错误" % [actor.profile_id, field])
			continue
		if value is String and (value as String).strip_edges().is_empty():
			errors.append("%s 的属性 %s 为空" % [actor.profile_id, field])
		elif value is float and not is_finite(float(value)):
			errors.append("%s 的属性 %s 不是有限数" % [actor.profile_id, field])
		elif field in ["sheet", "row"] and int(value) not in [0, 1, 2]:
			errors.append("%s 的图集属性 %s 越界（0–2）" % [actor.profile_id, field])
		elif field in ["height", "speed"] and float(value) <= 0.0:
			errors.append("%s 的属性 %s 必须大于零" % [actor.profile_id, field])
		elif field == "social" and (float(value) < 0.0 or float(value) > 1.0):
			errors.append("%s 的社交倾向超出 0–1" % actor.profile_id)
		elif field == "warmup" and float(value) < 0.0:
			errors.append("%s 的熟悉时间不能为负" % actor.profile_id)


static func profile(id: String) -> Dictionary:
	return PROFILES.get(id, _fallback_profile)


static func is_customer(id: String) -> bool:
	return id in CUSTOMER_IDS


static func all_ids() -> Array[String]:
	var result: Array[String] = CUSTOMER_IDS.duplicate()
	result.append_array(STAFF_IDS)
	return result

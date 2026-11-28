extends Resource
class_name PatronAmbienceConfig

@export var actor_library: GDActorLibraryRes
## 兼容接入演员库前保存的自定义氛围配置。
@export_storage var prototypes: Array[PatronPrototype] = []
@export var seats: Array[PatronSeatDefinition] = []
@export_range(0.1, 120.0, 0.1) var spawn_interval_seconds: float = 3.0
@export_range(0.1, 600.0, 0.1) var stay_seconds: float = 9.0
@export_range(1, 32, 1) var max_active: int = 4
@export var random_seed: int = 20260903


func resolve_prototypes() -> Array[PatronPrototype]:
	if actor_library == null:
		return prototypes
	var result: Array[PatronPrototype] = []
	var actor_ids: Dictionary[int, bool] = {}
	var patron_ids: Dictionary[StringName, bool] = {}
	for entry: Variant in actor_library.archetypes:
		var patron: PatronPrototype = entry as PatronPrototype
		if patron == null or patron.stable_id < GDActorLibraryRes.STABLE_ID_START or patron.patron_id.is_empty():
			push_warning("卡座演员库中的条目缺少有效的顾客原型或标识。")
			continue
		if actor_ids.has(patron.stable_id) or patron_ids.has(patron.patron_id):
			push_warning("卡座演员编号或顾客标识重复：%s / %s" % [patron.stable_id, patron.patron_id])
			continue
		actor_ids[patron.stable_id] = true
		patron_ids[patron.patron_id] = true
		result.append(patron)
	return result


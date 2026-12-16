extends Node2D
class_name PatronAmbienceController

signal patron_entered(visitor_id: int, prototype_id: StringName, seat_id: StringName)
signal patron_left(visitor_id: int)

const DEFAULT_CONFIG: PatronAmbienceConfig = preload("res://features/cat_bar/patrons/configs/default_patron_ambience.tres")

@export var config: PatronAmbienceConfig = DEFAULT_CONFIG
## 独立使用时读取关卡；CatBar 会在装配后传入营业节点的实际位置。
@export var standalone_layout: GDLevelSceneRes = preload("res://game_res/level/cat_bar_hall.tres")

var _leases := SeatLeaseService.new()
var _rng := RandomNumberGenerator.new()
var _prototypes: Array[PatronPrototype] = []
var _active: Array[PatronAmbienceActor] = []
var _pool: Array[PatronAmbienceActor] = []
var _next_visitor_id: int = 1
var activity := PatronActivitySystem.new()
var _seat_positions: Dictionary[StringName, Vector2] = {}
var _business_open: bool = true
var _ui_suspended: bool = false
var _menu_colors: Array[Color] = [Color("e0a43a")]


func _ready() -> void:
	activity.spawn_interval = config.spawn_interval_seconds
	activity.arrival_due.connect(spawn_now)
	activity.visitors_advanced.connect(_advance_visitors)
	_prototypes = config.resolve_prototypes()
	_rng.seed = config.random_seed
	var positions: Dictionary[StringName, Vector2] = {}
	for seat: PatronSeatDefinition in config.seats:
		if seat == null or not seat.enabled:
			continue
		if seat.placement_id == 0:
			positions[seat.seat_id] = seat.position_pixels
		elif standalone_layout != null:
			var point := standalone_layout.editor_try_get_placement(seat.placement_id).get("inst") as GDPlacementData.PlacementInstance
			if point != null:
				positions[seat.seat_id] = Vector2(point.position.x, point.position.y)
	configure_seat_positions(positions)


func configure_seat_positions(positions: Dictionary[StringName, Vector2]) -> void:
	_seat_positions = positions
	var available: Array[PatronSeatDefinition] = []
	for seat: PatronSeatDefinition in config.seats:
		if seat != null and positions.has(seat.seat_id):
			available.append(seat)
	_leases.configure(available)


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	activity.on_update(delta)


func _advance_visitors(delta: float) -> void:
	for actor: PatronAmbienceActor in _active.duplicate():
		if actor.advance(delta):
			_release_actor(actor)


func spawn_now() -> PatronAmbienceActor:
	if not _business_open:
		return null
	if _active.size() >= mini(config.max_active, _leases.enabled_capacity()) or _prototypes.is_empty():
		return null
	var visitor_id := _next_visitor_id
	var seat_id := _leases.try_lease(visitor_id)
	if seat_id.is_empty():
		return null
	_next_visitor_id += 1
	var prototype := _prototypes[_rng.randi_range(0, _prototypes.size() - 1)]
	var actor := _obtain_actor()
	actor.activate(visitor_id, prototype, seat_id, _seat_positions[seat_id], config.stay_seconds)
	actor.set_drink_color(_color_for_visitor(visitor_id))
	_active.append(actor)
	patron_entered.emit(visitor_id, prototype.patron_id, seat_id)
	return actor


func set_suspended(value: bool) -> void:
	_ui_suspended = value
	activity.set_suspended(_ui_suspended or not _business_open)


func trigger_cheers(gold_bonus: bool = false) -> int:
	if not _business_open:
		return 0
	var count := 0
	for actor: PatronAmbienceActor in _active:
		actor.trigger_cheer(gold_bonus)
		if actor.is_cheering():
			count += 1
	return count


func set_business_open(value: bool) -> void:
	if _business_open == value:
		return
	_business_open = value
	if not _business_open:
		for actor: PatronAmbienceActor in _active.duplicate():
			_release_actor(actor)
	activity.set_suspended(_ui_suspended or not _business_open)


func is_business_open() -> bool:
	return _business_open


func set_menu_colors(colors: Array[Color]) -> void:
	_menu_colors = colors.duplicate() if not colors.is_empty() else [Color("e0a43a")]
	for actor: PatronAmbienceActor in _active:
		actor.set_drink_color(_color_for_visitor(actor.visitor_id))


func get_menu_colors() -> Array[Color]:
	return _menu_colors.duplicate()


func _color_for_visitor(vid: int) -> Color:
	if _menu_colors.is_empty():
		return Color("e0a43a")
	return _menu_colors[posmod(vid - 1, _menu_colors.size())]


func active_count() -> int:
	return _active.size()


func pooled_count() -> int:
	return _pool.size()


func active_signature() -> PackedStringArray:
	var result := PackedStringArray()
	for actor: PatronAmbienceActor in _active:
		result.append("%s@%s" % [actor.prototype_id, actor.seat_id])
	return result


func get_actor(visitor_id: int) -> PatronAmbienceActor:
	for actor: PatronAmbienceActor in _active:
		if actor.visitor_id == visitor_id:
			return actor
	return null


func get_active_actors() -> Array[PatronAmbienceActor]:
	return _active.duplicate()


func _obtain_actor() -> PatronAmbienceActor:
	if not _pool.is_empty():
		return _pool.pop_back()
	var actor := PatronAmbienceActor.new()
	actor.name = "AmbiencePatron"
	add_child(actor)
	return actor


func _release_actor(actor: PatronAmbienceActor) -> void:
	var visitor_id := actor.visitor_id
	_leases.release(actor.seat_id, visitor_id)
	_active.erase(actor)
	actor.deactivate()
	_pool.append(actor)
	patron_left.emit(visitor_id)

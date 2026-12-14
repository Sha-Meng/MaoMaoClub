extends RefCounted
class_name TavernSimulation

## 营地小酒馆的营业模拟：路人流、点酒入座、猫猫工位与待机、保洁、掉落、昼夜和建造操作。
## 不依赖节点树，固定种子下可在无窗口测试中复现。

signal reward_earned(coins: int, xp: int, position: Vector2)
signal bonus_earned(bonus_coins: int, material: String, count: int, position: Vector2)
signal tip_earned(coins: int, position: Vector2)
signal material_dropped(material: String, position: Vector2)
signal material_collected(material: String, position: Vector2)
signal visitor_arrived(person_id: String)
signal cat_recruited(person_id: String)
signal layout_changed
signal notice(text: String)

const SCHEMA: int = 3
const STAMPS_PER_BONUS: int = 5
const RECEIPT_DURATION: float = 2.6
const CYCLE: float = 3600.0
const NIGHT: float = 2700.0
const SPAWN_MIN: float = 2.5
const SPAWN_MAX: float = 9.5
const DAY_TRAFFIC: float = 0.3
const GUEST_PACE: float = 1.5
const PATIENCE: float = 45.0
const ORDER_TIME: float = 0.9
const DRINK_DURATION: float = 16.0
const SIP_PERIOD: float = 6.0
const AUTO_CLEAN: float = 16.0
const CLEAN_TIME: float = 1.4
const DROP_COLLECT: float = 3.0
const MAX_DROPS: int = 16
const STATION_SNAP: float = 46.0
const DUTY_PACE: float = 2.0
const MAX_STREET: int = 36
const MAX_LIFT: float = 150.0
const GUEST_STATES: Array[String] = ["passing", "queueing", "to_counter", "ordering", "waiting", "to_seat",
	"seating", "drinking", "standing", "leaving"]
const SEATED_STATES: Array[String] = ["seating", "drinking", "standing"]

var progress: TavernProgress
var layout: TavernLayout
var people: Dictionary = {}
var queue: Array[String] = []
var slot_guests: Array[String] = ["", ""]
var drops: Array[Dictionary] = []
var clock: float = 0.0
var day_clock: float = 0.0
var display_scale: float = 1.0
var auto_spawn: bool = true
var last_sold_drink: String = ""
var _last_sale_at: float = -INF
var spawn_in: float = 2.0
var next_guest_id: int = 1
var next_drop_id: int = 1
var dragged_object: String = ""
var seen_actions: Dictionary = {}
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _drag_origin: float = 0.0
var _pointer: Vector2 = Vector2.ZERO
var _pointer_active: bool = false
var _pointer_travel: float = 0.0


func _init(random_seed: int = 17, level: GDLevelSceneRes = TavernLayout.DEFAULT_LEVEL, canvas_width: float = TavernLayout.DEFAULT_WIDTH) -> void:
	layout = TavernLayout.new(level, canvas_width)
	rng.seed = random_seed
	progress = TavernProgress.new()
	progress.level_up.connect(_on_level_up)
	restore({})


# --- 时间 ---------------------------------------------------------------------

func advance(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0:
		return
	var remaining: float = minf(delta, 60.0)
	while remaining > 0.00001:
		var step: float = minf(remaining, 0.1)
		_tick(step)
		remaining -= step


func is_night() -> bool:
	return day_clock < NIGHT


## 当前昼或夜剩余的秒数。
func phase_left() -> float:
	return NIGHT - day_clock if is_night() else CYCLE - day_clock


func skip_day() -> bool:
	if is_night():
		return false
	day_clock = 0.0
	spawn_in = minf(spawn_in, 2.0)
	notice.emit("夜幕降临，营地开张")
	return true


func _tick(delta: float) -> void:
	clock += delta
	var was_night: bool = is_night()
	day_clock = fposmod(day_clock + delta, CYCLE)
	if was_night != is_night():
		notice.emit("夜幕降临，营地开张" if is_night() else "天亮了，路人变少，可以跳过白天")
	_pointer_travel *= exp(-delta * 3.0)
	for person: TavernPerson in people.values():
		person.walking = false
		person.visit_time += delta
		person.cooldown = maxf(0.0, person.cooldown - delta)
		if person.speech_left > 0.0:
			person.speech_left = maxf(0.0, person.speech_left - delta)
			if person.speech_left == 0.0:
				person.speech = ""
		if person.dragging:
			person.set_action("drag_hold")
			person.action_time += delta
		elif person.landing > 0.0:
			person.landing = maxf(0.0, person.landing - delta)
			person.lift = maxf(0.0, person.lift - delta * 900.0)
			person.set_action("land")
		else:
			person.lift = 0.0
			person.animation_time += delta
			person.action_time += delta
			person.state_time += delta
	if auto_spawn:
		spawn_in -= delta
		if spawn_in <= 0.0:
			if clock < 1.0 and progress.served_total == 0 and next_guest_id == 1:
				# 第一次开门，熟客已经走到店前。切场与读档不重新生成这位熟客。
				var regular: TavernPerson = spawn_passerby("customer_squirrel")
				regular.position.x = layout.order_x(0) + 44.0
			else:
				spawn_passerby()
			spawn_in = rng.randf_range(SPAWN_MIN, SPAWN_MAX) / (1.0 if is_night() else DAY_TRAFFIC)
	for id: String in people.keys():
		var person: TavernPerson = people.get(id) as TavernPerson
		if person == null or person.dragging or person.landing > 0.0:
			continue
		if person.is_cat():
			_update_cat(person, delta)
		else:
			_update_guest(person, delta)
	_update_seats(delta)
	_update_drops(delta)
	_update_tutorial()
	_sample_stats(delta)
	progress.tick_stats(delta)
	for person: TavernPerson in people.values():
		seen_actions[person.action] = int(seen_actions.get(person.action, 0)) + 1
		person.settle_gait(delta)


func _set_state(person: TavernPerson, value: String) -> void:
	person.state = value
	person.state_time = 0.0
	person.gesture_left = 0.0


func _pick(lines: Array) -> String:
	return str(lines[rng.randi_range(0, lines.size() - 1)]) if not lines.is_empty() else ""


# --- 猫与工位 -----------------------------------------------------------------

## 初次营业与旧版从未开张的默认档。玩家后来主动撤岗或收桌时不替他重排。
func _prepare_opening() -> void:
	if progress.tutorial_step != 0 or not layout.sets.is_empty() or progress.cats.size() != TavernCatalog.STARTER_CATS.size():
		return
	for index: int in range(progress.cats.size()):
		var cat: TavernCat = progress.cats[index]
		if not cat.station.is_empty() or cat.body != str(TavernCatalog.STARTER_CATS[index]["body"]):
			return
	progress.cats[1].station = "bar_0"
	progress.cats[2].station = "clean_0"
	for index: int in range(mini(2, progress.table_sets_owned)):
		layout.place_set(progress.max_table_look())


func _add_cat_person(cat: TavernCat, x: float) -> TavernPerson:
	var person := TavernPerson.new()
	person.id = cat.person_id()
	person.kind = "cat"
	person.cat = cat
	person.profile_id = cat.body
	person.tint = cat.tint_color()
	person.position = Vector2(layout.clamp_x(x), TavernLayout.GROUND)
	person.home = person.position
	person.target = person.position
	person.facing = -1.0 if rng.randf() < 0.5 else 1.0
	person.next_gesture = rng.randf_range(3.0, 8.0)
	person.cooldown = rng.randf_range(2.0, 6.0)
	people[person.id] = person
	return person


func cat_person(uid: int) -> TavernPerson:
	return people.get("cat_%d" % uid) as TavernPerson


func cat_ids() -> Array[String]:
	var result: Array[String] = []
	for cat: TavernCat in progress.cats:
		result.append(cat.person_id())
	return result


func guest_count() -> int:
	return people.size() - progress.cats.size()


func station_unlocked(station: String) -> bool:
	return TavernCatalog.STATIONS.has(station) and progress.level() >= int(TavernCatalog.STATIONS[station]["level"])


func station_cat(station: String) -> TavernPerson:
	for cat: TavernCat in progress.cats:
		if cat.station == station:
			return people.get(cat.person_id()) as TavernPerson
	return null


## 工位有猫在岗且正站在位置上。
func station_staffed(station: String) -> bool:
	var person: TavernPerson = station_cat(station)
	return person != null and person.at_station and not person.dragging and person.landing <= 0.0


func _bar_station(slot: int) -> String:
	return "bar_%d" % slot


func open_bar_slots() -> int:
	var count: int = 0
	for slot: int in range(2):
		if station_cat(_bar_station(slot)) != null:
			count += 1
	return count


func _free_slot() -> int:
	for slot: int in range(2):
		if slot_guests[slot].is_empty() and station_cat(_bar_station(slot)) != null:
			return slot
	return -1


## 离 x 最近、已开放且在吸附范围内的工位；没有时返回空串。
func station_near(x: float) -> String:
	var best: String = ""
	var best_distance: float = STATION_SNAP
	for station: String in TavernCatalog.STATION_ORDER:
		var distance: float = absf(layout.station_x(station) - x)
		if station_unlocked(station) and distance <= best_distance:
			best = station
			best_distance = distance
	return best


## 拖猫时展示的工位信息。
func station_hints() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for station: String in TavernCatalog.STATION_ORDER:
		var entry: Dictionary = TavernCatalog.STATIONS[station]
		var occupant: TavernPerson = station_cat(station)
		result.append({"id": station, "x": layout.station_x(station), "name": str(entry["name"]), "skill": str(entry["skill"]),
			"level": int(entry["level"]), "locked": not station_unlocked(station),
			"occupant": occupant.cat.name if occupant != null else ""})
	return result


func assign_cat(uid: int, station: String) -> bool:
	var cat: TavernCat = progress.cat_by_uid(uid)
	if cat == null or not station_unlocked(station):
		return false
	if cat.station == station:
		return true
	var previous: TavernPerson = station_cat(station)
	if previous != null:
		_leave_station(previous)
	var person: TavernPerson = people[cat.person_id()] as TavernPerson
	_leave_station(person)
	cat.station = station
	_set_state(person, "to_station")
	progress.changed.emit()
	return true


func unassign_cat(uid: int) -> bool:
	var cat: TavernCat = progress.cat_by_uid(uid)
	if cat == null or cat.station.is_empty():
		return false
	_leave_station(people[cat.person_id()] as TavernPerson)
	progress.changed.emit()
	return true


func _leave_station(person: TavernPerson) -> void:
	person.cat.station = ""
	person.at_station = false
	person.work_seat = ""
	person.home = person.position
	_set_state(person, "idle")
	person.cooldown = 2.0


func charm_bonus() -> float:
	var total: float = 0.0
	for cat: TavernCat in progress.cats:
		var person: TavernPerson = people.get(cat.person_id()) as TavernPerson
		if cat.station.is_empty() and person != null and not person.dragging:
			total += cat.work_speed("charm") * TavernCatalog.CHARM_APPEAL
	return minf(TavernCatalog.CHARM_APPEAL_CAP, total)


func recruit() -> TavernCat:
	var cat: TavernCat = progress.recruit(rng)
	if cat == null:
		return null
	var person: TavernPerson = _add_cat_person(cat, layout.queue_x(TavernLayout.QUEUE_MAX) + rng.randf_range(-60.0, 80.0))
	person.landing = 0.35
	person.lift = 40.0
	person.say("喵！", 2.0)
	cat_recruited.emit(person.id)
	return cat


func _update_cat(person: TavernPerson, delta: float) -> void:
	var station: String = person.cat.station
	if station.is_empty():
		_update_idle_cat(person, delta)
	elif station.begins_with("bar"):
		_update_bar_cat(person, station, delta)
	else:
		_update_cleaner(person, station, delta)


func _update_bar_cat(person: TavernPerson, station: String, delta: float) -> void:
	var spot := Vector2(layout.station_x(station), TavernLayout.GROUND)
	if not person.at_station:
		if person.walk_to(spot, delta, DUTY_PACE):
			person.at_station = true
			_set_state(person, "working")
		return
	person.position = spot
	person.facing = 1.0
	var guest: TavernPerson = people.get(slot_guests[station.trim_prefix("bar_").to_int()]) as TavernPerson
	if guest != null and guest.state == "waiting":
		var need: float = guest.mix_seconds
		person.set_action("mix_drink" if guest.mix_progress < need * 0.72 else "pour_drink")
	elif person.gesture_left > 0.0 and person.action == "place_drink":
		person.gesture_left -= delta
	else:
		_idle_gesture(person, delta, "idle_work")


func _update_cleaner(person: TavernPerson, station: String, delta: float) -> void:
	if not person.work_seat.is_empty() and (not layout.has_seat(person.work_seat) or not bool(layout.seat(person.work_seat)["dirty"])):
		person.work_seat = ""
		_set_state(person, "standby")
	if person.work_seat.is_empty():
		var oldest: float = -1.0
		for seat_id: String in layout.seat_ids():
			var seat: Dictionary = layout.seat(seat_id)
			if bool(seat["dirty"]) and float(seat["dirty_time"]) > oldest and layout.seat_set(seat_id) != dragged_object:
				oldest = float(seat["dirty_time"])
				person.work_seat = seat_id
		if not person.work_seat.is_empty():
			person.at_station = false
			_set_state(person, "to_clean")
	if not person.work_seat.is_empty():
		var seat_point: Vector2 = layout.seat_position(person.work_seat)
		var spot := Vector2(layout.clamp_x(seat_point.x + 30.0 * layout.seat_side(person.work_seat)), TavernLayout.GROUND)
		if person.state != "cleaning":
			if person.walk_to(spot, delta, DUTY_PACE):
				_set_state(person, "cleaning")
				person.facing = -layout.seat_side(person.work_seat)
			return
		if absf(person.position.x - spot.x) > 2.0:
			_set_state(person, "to_clean")
			return
		person.set_action("collect_glass")
		if person.state_time >= CLEAN_TIME / person.cat.work_speed("tidy"):
			_clean_seat(person.work_seat)
			_cat_worked(person)
			person.work_seat = ""
			_set_state(person, "standby")
		return
	# 没有脏座位：有客人在座时就近待命，否则回保洁区。
	var busy: bool = false
	for seat_id: String in layout.seat_ids():
		if not str(layout.seat(seat_id)["occupant"]).is_empty():
			busy = true
			break
	if person.at_station:
		person.position.x = layout.station_x(station)
		_idle_gesture(person, delta, "idle_work")
	elif busy and person.state == "standby":
		_idle_gesture(person, delta, "idle_work")
	elif person.state == "standby" and person.state_time < 4.0:
		_idle_gesture(person, delta, "idle_work")
	elif person.walk_to(Vector2(layout.station_x(station), TavernLayout.GROUND), delta, DUTY_PACE if person.state == "to_station" else 1.2):
		person.at_station = true
		_set_state(person, "working")


func _cat_worked(person: TavernPerson) -> void:
	var before: int = person.cat.level()
	person.cat.works += 1
	if person.cat.level() > before:
		person.say("熟练了喵！", 2.2)
		notice.emit("%s 的熟练度升到 Lv.%d" % [person.cat.name, person.cat.level()])


func _idle_gesture(person: TavernPerson, delta: float, rest_action: String) -> void:
	if person.gesture_left > 0.0:
		person.gesture_left -= delta
		return
	person.next_gesture -= delta
	if person.next_gesture <= 0.0:
		person.next_gesture = rng.randf_range(6.0, 13.0)
		person.gesture_left = 1.8
		var variants: Array = {"bartender": ["align_glass", "wipe_glass", "wipe_counter", "pickup_bottle"],
			"manager": ["greet", "toast", "adjust_chain", "laugh"], "server": ["apron", "greet"]}.get(person.profile_id, ["greet"])
		person.gesture_action = str(variants[rng.randi_range(0, variants.size() - 1)])
		person.set_action(person.gesture_action)
	else:
		person.set_action(rest_action)


func _update_idle_cat(person: TavernPerson, delta: float) -> void:
	if person.state not in ["idle", "wander", "rest", "play", "pounce"]:
		_set_state(person, "idle")
	if person.state != "pounce" and _pointer_active and _pointer_travel > 24.0 and person.cooldown <= 0.0:
		var offset: Vector2 = _pointer - (person.position + Vector2(0.0, -30.0))
		if absf(offset.x) < 90.0 and absf(offset.y) < 90.0 and absf(offset.x) > 10.0:
			person.react_point = _pointer
			person.facing = signf(offset.x)
			person.speech = ""
			person.speech_left = 0.0
			_set_state(person, "pounce")
	match person.state:
		"pounce":
			person.set_action("pounce")
			if _pointer_active and absf(_pointer.x - person.position.x) < 130.0:
				person.react_point = _pointer
				if absf(_pointer.x - person.position.x) > 8.0:
					person.facing = signf(_pointer.x - person.position.x)
			if person.state_time >= 1.3:
				_set_state(person, "idle")
				person.cooldown = 2.5
				person.next_gesture = rng.randf_range(4.0, 8.0)
		"wander":
			if person.walk_to(person.target, delta):
				_set_state(person, "idle")
		"rest":
			person.set_action("nap")
			if person.speech.is_empty() and fmod(person.state_time, 5.0) < 0.2:
				person.say(TavernCatalog.CAT_NAP_LINE, 1.8)
			if person.state_time >= person.drink_time:
				_set_state(person, "idle")
		"play":
			person.set_action("play")
			if person.state_time >= person.drink_time:
				_set_state(person, "idle")
		_:
			_idle_gesture(person, delta, "idle" if person.profile_id == "manager" else "idle_stand")
			if person.state_time >= 3.0 and person.gesture_left <= 0.0 and rng.randf() < delta * 0.35:
				var roll: float = rng.randf()
				if roll < 0.55:
					person.target = Vector2(layout.clamp_x(person.home.x + rng.randf_range(-240.0, 240.0)), TavernLayout.GROUND)
					_set_state(person, "wander")
				elif roll < 0.75:
					# drink_time 在猫身上复用为本段小憩或玩耍的时长。
					person.drink_time = rng.randf_range(8.0, 16.0)
					_set_state(person, "rest")
				else:
					person.drink_time = rng.randf_range(2.4, 4.0)
					_set_state(person, "play")


## 表现层每帧上报指针位置；闲置猫会对附近移动的指针做扑蝴蝶反应。
func set_pointer(point: Vector2, active: bool) -> void:
	if active and _pointer_active and is_finite(point.x) and is_finite(point.y):
		_pointer_travel = minf(400.0, _pointer_travel + point.distance_to(_pointer))
	_pointer_active = active and is_finite(point.x) and is_finite(point.y)
	if _pointer_active:
		_pointer = point
	else:
		_pointer_travel = 0.0


func click_person(id: String) -> void:
	var person: TavernPerson = people.get(id) as TavernPerson
	if person == null or person.dragging or person.landing > 0.0:
		return
	if person.is_cat():
		if person.state == "rest":
			_set_state(person, "idle")
		person.say(_pick(TavernCatalog.CAT_LINES.get(person.profile_id, ["喵。"])), 2.4)
		if person.cat.station.is_empty() or person.at_station:
			person.set_action("react_click")
			person.gesture_left = 0.8
			person.next_gesture = maxf(person.next_gesture, 3.0)
	else:
		person.say(_pick(TavernCatalog.LINES[person.profile_id]["chat" if person.state in SEATED_STATES else "pass"]), 2.4)


# --- 顾客 ---------------------------------------------------------------------

func spawn_passerby(profile_id: String = "") -> TavernPerson:
	if guest_count() >= MAX_STREET:
		return null
	var chosen: String = profile_id if TavernCatalog.SPECIES.has(profile_id) else _roll_species()
	var person := TavernPerson.new()
	person.id = "guest_%d" % next_guest_id
	next_guest_id += 1
	person.kind = "guest"
	person.profile_id = chosen
	person.tier = TavernCatalog.species_tier(chosen)
	person.state = "passing"
	person.position = Vector2(layout.spawn_x(), TavernLayout.GROUND)
	person.target = person.position
	person.facing = -1.0
	person.pace = GUEST_PACE * rng.randf_range(0.92, 1.12)
	# 进场时已经在走，跳过起步时的双脚对齐阶段。
	person.walk_cycles = 1.0
	person.walk_phase = rng.randf()
	person.gait_lift = 1.0
	person.cooldown = rng.randf_range(5.0, 40.0)
	people[person.id] = person
	return person


func _roll_species() -> String:
	var level: int = progress.prosperity_level()
	var total: int = 0
	for id: String in TavernCatalog.SPECIES_ORDER:
		total += int(TavernCatalog.SPECIES[id]["weights"][level])
	var pick: int = rng.randi_range(1, total)
	for id: String in TavernCatalog.SPECIES_ORDER:
		pick -= int(TavernCatalog.SPECIES[id]["weights"][level])
		if pick <= 0:
			return id
	return TavernCatalog.SPECIES_ORDER[0]


## 不掷骰直接让路人进店。返回流失原因；成功时返回空串。
func admit(person: TavernPerson) -> String:
	if person == null or person.is_cat() or person.state != "passing":
		return "invalid"
	if open_bar_slots() == 0:
		return "lost_closed"
	var seats: Array[String] = layout.free_seats(dragged_object)
	if seats.is_empty():
		return "lost_seat"
	if queue.size() >= TavernLayout.QUEUE_MAX:
		return "lost_queue"
	# 优先坐到已有客人的桌边，方便闲聊。
	var chosen: String = seats[0]
	for seat_id: String in seats:
		if not str(layout.seat(layout.partner_seat(seat_id))["occupant"]).is_empty():
			chosen = seat_id
			break
	layout.seat(chosen)["occupant"] = person.id
	person.seat_id = chosen
	person.decided = true
	person.patience = PATIENCE
	queue.append(person.id)
	_set_state(person, "queueing")
	progress.note("entered")
	visitor_arrived.emit(person.id)
	return ""


func _decide(person: TavernPerson) -> void:
	person.decided = true
	progress.note("seen")
	var chance: float = progress.entry_chance(person.tier, person.profile_id, charm_bonus())
	var reason: String = ""
	if open_bar_slots() == 0:
		reason = "lost_closed"
	elif layout.free_seats(dragged_object).is_empty():
		reason = "lost_seat"
	elif queue.size() >= TavernLayout.QUEUE_MAX:
		reason = "lost_queue"
	elif progress.served_total >= 2 and rng.randf() >= chance:
		reason = "lost_interest"
	else:
		reason = admit(person)
	if not reason.is_empty():
		progress.note(reason)


func _update_guest(person: TavernPerson, delta: float) -> void:
	match person.state:
		"passing":
			if not person.decided and person.position.x <= layout.decision_x():
				_decide(person)
				if person.state != "passing":
					return
			if person.cooldown <= 0.0 and person.speech.is_empty():
				person.cooldown = 999.0
				if rng.randf() < 0.4:
					person.say(_pick(TavernCatalog.LINES[person.profile_id]["pass"]), 2.4)
			if person.walk_to(Vector2(layout.exit_x(), TavernLayout.GROUND), delta):
				_remove_guest(person)
		"queueing":
			if _lose_patience(person, delta):
				return
			var index: int = queue.find(person.id)
			if index < 0:
				queue.append(person.id)
				index = queue.size() - 1
			if index == 0:
				var slot: int = _free_slot()
				if slot >= 0:
					queue.pop_front()
					slot_guests[slot] = person.id
					person.slot = slot
					_set_state(person, "to_counter")
					return
			if person.walk_to(Vector2(layout.queue_x(index), TavernLayout.GROUND), delta):
				person.facing = -1.0
		"to_counter":
			if _lose_patience(person, delta):
				return
			if person.walk_to(Vector2(layout.order_x(person.slot), TavernLayout.GROUND), delta):
				person.facing = -1.0
				person.drink_id = progress.pick_drink(person.tier, person.profile_id, rng)
				person.price = progress.sale_price(person.drink_id, person.tier, person.profile_id)
				person.mix_seconds = progress.mix_seconds(person.drink_id)
				person.mix_progress = 0.0
				person.say(_pick(TavernCatalog.ORDER_LINES) % progress.drink_name(person.drink_id), 2.0)
				_set_state(person, "ordering")
				person.set_action("order")
		"ordering":
			person.set_action("order")
			if person.state_time >= ORDER_TIME:
				_set_state(person, "waiting")
		"waiting":
			person.set_action("idle_stand")
			var station: String = _bar_station(person.slot)
			if station_staffed(station):
				var bartender: TavernPerson = station_cat(station)
				person.mix_progress += delta * bartender.cat.work_speed("craft")
				if person.mix_progress >= person.mix_seconds:
					_complete_sale(person, bartender)
					return
			_lose_patience(person, delta)
		"to_seat":
			if not layout.has_seat(person.seat_id):
				_set_state(person, "leaving")
				return
			if person.walk_to(layout.seat_position(person.seat_id), delta):
				_set_state(person, "seating")
		"seating":
			_sit(person)
			person.set_action("sit_down")
			if person.state_time >= 0.55:
				person.holding_drink = false
				var seat: Dictionary = layout.seat(person.seat_id)
				seat["cup"] = "full"
				seat["drink"] = person.drink_id
				person.drink_time = 0.0
				person.next_chat = rng.randf_range(2.0, 5.0)
				_set_state(person, "drinking")
		"drinking":
			_sit(person)
			person.drink_time += delta
			if person.drink_time >= DRINK_DURATION:
				_pay_tip(person)
				if rng.randf() < 0.5:
					person.say(_pick(TavernCatalog.LINES[person.profile_id]["leave"]), 2.2)
				_set_state(person, "standing")
			elif fmod(person.drink_time, SIP_PERIOD) < TavernDrinkArt.DURATION and person.gesture_left <= 0.0:
				person.set_action("drink")
			else:
				_table_talk(person, delta)
		"standing":
			_sit(person)
			person.set_action("stand_up")
			if person.state_time >= 0.5:
				_release_seat(person, true)
				_roll_drop(person)
				_set_state(person, "leaving")
		"leaving":
			if person.walk_to(Vector2(layout.exit_x(), TavernLayout.GROUND), delta):
				_remove_guest(person)
	person.relaxed = person.visit_time > 8.0


func _sit(person: TavernPerson) -> void:
	person.position = layout.seat_position(person.seat_id)
	person.facing = -layout.seat_side(person.seat_id)


func _table_talk(person: TavernPerson, delta: float) -> void:
	if person.gesture_left > 0.0:
		person.gesture_left -= delta
		return
	person.next_chat -= delta
	if person.next_chat > 0.0:
		person.set_action("idle_sit")
		return
	var partner: TavernPerson = people.get(str(layout.seat(layout.partner_seat(person.seat_id))["occupant"])) as TavernPerson
	if partner != null and partner.state == "drinking" and partner.action != "drink" and partner.gesture_left <= 0.0:
		person.say(_pick(TavernCatalog.LINES[person.profile_id]["chat"]), 2.4)
		person.set_action("chat")
		person.gesture_left = 2.4
		person.next_chat = rng.randf_range(6.0, 10.0)
		partner.set_action("listen")
		partner.gesture_left = 2.4
		partner.speech = ""
		partner.speech_left = 0.0
		partner.next_chat = maxf(partner.next_chat, rng.randf_range(0.4, 1.6))
	else:
		person.gesture_action = str(CastCatalog.profile(person.profile_id)["gesture"])
		person.set_action(person.gesture_action)
		person.gesture_left = 1.8
		person.next_chat = rng.randf_range(4.0, 8.0)
		if partner == null and rng.randf() < 0.3:
			person.say(_pick(TavernCatalog.LINES[person.profile_id]["chat"]), 2.2)


func _lose_patience(person: TavernPerson, delta: float) -> bool:
	person.patience -= delta
	if person.patience > 0.0:
		return false
	_abandon(person)
	person.say(_pick(TavernCatalog.GIVE_UP_LINES), 2.2)
	progress.note("gave_up")
	return true


func _abandon(person: TavernPerson) -> void:
	queue.erase(person.id)
	if person.slot >= 0 and slot_guests[person.slot] == person.id:
		slot_guests[person.slot] = ""
	person.slot = -1
	_release_seat(person, false)
	_set_state(person, "leaving")


## 进度只取决于已结账杯数，切换场景、退出和进入研发台都不会清零。
func sale_stamp() -> int:
	return progress.served_total % STAMPS_PER_BONUS


## 收据出现时先展示五灯齐亮，随后回到下一轮零进度。
func lit_lamps() -> int:
	var stamp: int = sale_stamp()
	return STAMPS_PER_BONUS if stamp == 0 and clock - _last_sale_at < RECEIPT_DURATION else stamp


func _complete_sale(person: TavernPerson, bartender: TavernPerson) -> void:
	# 记录销售可能同步触发升级存档。先将奖励入账，保证该快照包含整笔交易。
	var opening: bool = progress.served_total == 0
	var jackpot: bool = sale_stamp() == STAMPS_PER_BONUS - 1
	var extra: int = person.price if jackpot else 0
	var material: String = "pine_bark" if opening else TavernCatalog.species_material(person.profile_id)
	var count: int = 2 if opening else (1 if jackpot else 0)
	if extra > 0:
		progress.add_coins(extra)
	if count > 0:
		progress.add_material(material, count)
	last_sold_drink = person.drink_id
	_last_sale_at = clock
	var xp: int = progress.record_sale(person.price, person.drink_id)
	slot_guests[person.slot] = ""
	var point := Vector2(layout.order_x(person.slot), TavernLayout.GROUND - 96.0)
	person.slot = -1
	person.holding_drink = true
	_set_state(person, "to_seat")
	bartender.set_action("place_drink")
	bartender.gesture_left = 0.6
	_cat_worked(bartender)
	reward_earned.emit(person.price, xp, point)
	if count > 0:
		bonus_earned.emit(extra, material, count, point)


func _pay_tip(person: TavernPerson) -> void:
	var look: int = int(layout.sets[layout.seat_set(person.seat_id)]["look"])
	var rate: float = float(TavernCatalog.TABLE_LOOKS[look]["tip"])
	if rate <= 0.0:
		return
	var tip: int = maxi(1, roundi(float(person.price) * rate))
	progress.add_coins(tip)
	tip_earned.emit(tip, person.position + Vector2(0.0, -70.0))


func _release_seat(person: TavernPerson, leave_cup: bool) -> void:
	if layout.has_seat(person.seat_id):
		var seat: Dictionary = layout.seat(person.seat_id)
		if str(seat["occupant"]) == person.id:
			seat["occupant"] = ""
			seat["dirty"] = leave_cup
			seat["dirty_time"] = 0.0
			seat["cup"] = "empty" if leave_cup else "none"
	person.seat_id = ""


func _clean_seat(seat_id: String) -> void:
	var seat: Dictionary = layout.seat(seat_id)
	seat["dirty"] = false
	seat["dirty_time"] = 0.0
	seat["cup"] = "none"
	seat["drink"] = ""


func _update_seats(delta: float) -> void:
	var cleaner: TavernPerson = station_cat("clean_0")
	var on_duty: bool = cleaner != null and not cleaner.dragging
	for seat_id: String in layout.seat_ids():
		var seat: Dictionary = layout.seat(seat_id)
		if not bool(seat["dirty"]):
			continue
		seat["dirty_time"] = float(seat["dirty_time"]) + delta
		# 没有保洁猫时空杯要等很久才被收走；有保洁猫但迟迟到不了时也兜底清掉。
		if float(seat["dirty_time"]) >= (AUTO_CLEAN * 3.0 if on_duty else AUTO_CLEAN):
			_clean_seat(seat_id)


func _remove_guest(person: TavernPerson) -> void:
	queue.erase(person.id)
	for slot: int in range(2):
		if slot_guests[slot] == person.id:
			slot_guests[slot] = ""
	_release_seat(person, false)
	people.erase(person.id)


# --- 掉落 ---------------------------------------------------------------------

func _roll_drop(person: TavernPerson) -> void:
	if drops.size() >= MAX_DROPS or rng.randf() >= progress.drop_chance():
		return
	var material: String = TavernCatalog.species_material(person.profile_id)
	if material.is_empty():
		return
	var drop := {"id": next_drop_id, "material": material, "age": 0.0,
		"x": layout.clamp_x(person.position.x + rng.randf_range(-16.0, 16.0), 8.0)}
	next_drop_id += 1
	drops.append(drop)
	material_dropped.emit(material, Vector2(float(drop["x"]), TavernLayout.GROUND))


func _update_drops(delta: float) -> void:
	for index: int in range(drops.size() - 1, -1, -1):
		drops[index]["age"] = float(drops[index]["age"]) + delta
		if float(drops[index]["age"]) >= DROP_COLLECT:
			collect_drop(int(drops[index]["id"]))


func collect_drop(drop_id: int) -> bool:
	for index: int in range(drops.size()):
		if int(drops[index]["id"]) == drop_id:
			var drop: Dictionary = drops[index]
			drops.remove_at(index)
			progress.add_material(str(drop["material"]))
			material_collected.emit(str(drop["material"]), Vector2(float(drop["x"]), TavernLayout.GROUND - 10.0))
			return true
	return false


# --- 引导、统计与升级 ---------------------------------------------------------

func _update_tutorial() -> void:
	var before: int = progress.tutorial_step
	var done: bool = true
	while done and progress.tutorial_active():
		match progress.tutorial_step:
			0: done = progress.served_total > 0
			1: done = progress.recipes.size() >= 2
			2: done = progress.menu.size() > 1 or progress.menu[0] != TavernCatalog.BASE_DRINK
			3: done = not progress.decor_owned.is_empty()
			4: done = progress.served_total >= STAMPS_PER_BONUS
			_: done = false
		if done:
			progress.tutorial_step += 1
	if progress.tutorial_step != before:
		if not progress.tutorial_active():
			notice.emit("开店顺利！每卖五杯都有满堂彩")
		progress.changed.emit()


func _sample_stats(delta: float) -> void:
	var busy: int = 0
	for slot: int in range(2):
		if not slot_guests[slot].is_empty():
			busy += 1
	var used: int = 0
	var waiting: int = 0
	var dirty: int = 0
	var seats: Array[String] = layout.seat_ids()
	for seat_id: String in seats:
		var seat: Dictionary = layout.seat(seat_id)
		var occupant: TavernPerson = people.get(str(seat["occupant"])) as TavernPerson
		if occupant != null:
			used += 1
			if occupant.state in ["queueing", "to_counter", "ordering", "waiting"]:
				waiting += 1
		elif bool(seat["dirty"]):
			used += 1
			dirty += 1
	progress.note("bar_busy", float(busy) * delta)
	progress.note("bar_slots", float(open_bar_slots()) * delta)
	progress.note("seats_used", float(used) * delta)
	progress.note("seats_waiting", float(waiting) * delta)
	progress.note("seats_dirty", float(dirty) * delta)
	progress.note("seats_total", float(seats.size()) * delta)


func _on_level_up(level: int) -> void:
	var unlocks: PackedStringArray = TavernCatalog.unlocks_at(level)
	var text: String = "酒馆升到 %d 级" % level
	if not unlocks.is_empty():
		text += "，解锁" + "、".join(unlocks)
	if level >= TavernCatalog.MAX_LEVEL:
		text += "。demo 目标达成！"
	notice.emit(text)


# --- 建造 ---------------------------------------------------------------------

func _refresh_prosperity() -> void:
	var before: int = progress.prosperity_level()
	progress.prosperity = layout.prosperity()
	var now: int = progress.prosperity_level()
	if now > before:
		notice.emit("繁荣度升到 %d 级，解锁桌椅外观「%s」" % [now, str(TavernCatalog.TABLE_LOOKS[progress.max_table_look()]["name"])])
	progress.changed.emit()
	layout_changed.emit()


func stored_table_sets() -> int:
	return maxi(0, progress.table_sets_owned - layout.sets.size())


## 把库存里的一套桌椅摆到场上，返回桌椅 id。
func place_table_set() -> String:
	if stored_table_sets() <= 0:
		return ""
	var id: String = layout.place_set(progress.max_table_look())
	if not id.is_empty():
		layout_changed.emit()
		progress.changed.emit()
	return id


func buy_table_set() -> String:
	if not progress.buy_table_set():
		return ""
	return place_table_set()


func store_table_set(set_id: String) -> bool:
	if dragged_object == set_id or not layout.remove_set(set_id):
		return false
	layout_changed.emit()
	progress.changed.emit()
	return true


func set_table_look(set_id: String, look: int) -> bool:
	if not layout.sets.has(set_id) or look < 0 or look > progress.max_table_look():
		return false
	layout.sets[set_id]["look"] = look
	layout_changed.emit()
	return true


func buy_decor(decor_id: String) -> bool:
	if not progress.buy_decor(decor_id):
		return false
	layout.place_decor(decor_id)
	_refresh_prosperity()
	return true


func place_decor(decor_id: String) -> bool:
	if decor_id not in progress.decor_owned or not layout.place_decor(decor_id):
		return false
	_refresh_prosperity()
	return true


func store_decor(decor_id: String) -> bool:
	if dragged_object == decor_id or not layout.remove_decor(decor_id):
		return false
	_refresh_prosperity()
	return true


# --- 拖拽 ---------------------------------------------------------------------

func can_drag(id: String, build_mode: bool = false) -> bool:
	var person: TavernPerson = people.get(id) as TavernPerson
	if person != null:
		return person.is_cat()
	return build_mode and (layout.sets.has(id) or layout.decor.has(id))


func begin_drag(id: String, build_mode: bool = false) -> bool:
	if not dragged_object.is_empty() or not can_drag(id, build_mode):
		return false
	dragged_object = id
	var person: TavernPerson = people.get(id) as TavernPerson
	if person != null:
		person.dragging = true
		person.walking = false
		person.at_station = false
		person.work_seat = ""
		person.speech = ""
		person.speech_left = 0.0
		person.set_action("drag_hold")
	elif layout.sets.has(id):
		_drag_origin = float(layout.sets[id]["x"])
	else:
		_drag_origin = float(layout.decor[id]["x"])
	return true


func drag_to(point: Vector2) -> void:
	if dragged_object.is_empty() or not is_finite(point.x) or not is_finite(point.y):
		return
	var person: TavernPerson = people.get(dragged_object) as TavernPerson
	if person != null:
		person.position = Vector2(layout.clamp_x(point.x), TavernLayout.GROUND)
		person.lift = clampf(TavernLayout.GROUND - point.y, 0.0, MAX_LIFT)
	elif layout.sets.has(dragged_object):
		layout.sets[dragged_object]["x"] = layout.clamp_x(point.x, TavernLayout.SET_HALF)
	elif layout.decor.has(dragged_object):
		layout.decor[dragged_object]["x"] = layout.clamp_x(point.x, float(TavernCatalog.DECOR[dragged_object]["half"]))


## 拖猫时，松手会落入的工位；不在任何工位范围内时返回空串。
func drop_station() -> String:
	var person: TavernPerson = people.get(dragged_object) as TavernPerson
	return station_near(person.position.x) if person != null else ""


func end_drag() -> void:
	if dragged_object.is_empty():
		return
	var id: String = dragged_object
	dragged_object = ""
	var person: TavernPerson = people.get(id) as TavernPerson
	if person != null:
		person.dragging = false
		person.landing = 0.3
		person.home = person.position
		person.target = person.position
		person.set_action("land")
		var station: String = station_near(person.position.x)
		if station.is_empty():
			if not person.cat.station.is_empty():
				unassign_cat(person.cat.uid)
			else:
				_set_state(person, "idle")
				person.cooldown = 2.0
		elif person.cat.station == station:
			_set_state(person, "to_station")
		else:
			assign_cat(person.cat.uid, station)
	elif layout.sets.has(id):
		var settled: float = layout.resolve_set_x(float(layout.sets[id]["x"]), id)
		layout.sets[id]["x"] = _drag_origin if is_nan(settled) else settled
	elif layout.decor.has(id):
		layout.decor[id]["x"] = layout.resolve_decor_x(float(layout.decor[id]["x"]), id)
	layout_changed.emit()


func set_canvas_width(canvas_width: float) -> void:
	var before: float = layout.shop_left
	layout.set_width(canvas_width)
	var shift: float = layout.shop_left - before
	for person: TavernPerson in people.values():
		person.position.x += shift
		person.home.x += shift
		person.target.x += shift
		if person.is_cat():
			person.position.x = layout.clamp_x(person.position.x)
			person.home.x = layout.clamp_x(person.home.x)
	for drop: Dictionary in drops:
		drop["x"] = layout.clamp_x(float(drop["x"]) + shift, 8.0)
	layout_changed.emit()


# --- 存档 ---------------------------------------------------------------------

func to_snapshot() -> Dictionary:
	var homes: Dictionary = {}
	for cat: TavernCat in progress.cats:
		var person: TavernPerson = people.get(cat.person_id()) as TavernPerson
		if person != null:
			homes[str(cat.uid)] = person.home.x - layout.shop_left
	# 未拾取的掉落直接入库，避免退出时丢材料。
	var saved: Dictionary = progress.to_data()
	var materials: Dictionary = (saved["materials"] as Dictionary).duplicate()
	for drop: Dictionary in drops:
		materials[drop["material"]] = int(materials.get(drop["material"], 0)) + 1
	saved["materials"] = materials
	return {"coins": progress.coins, "business_xp": progress.business_xp, "served_customers_total": progress.served_total,
		"tavern": {"schema": SCHEMA, "opening_prepared": true, "progress": saved, "layout": layout.to_data(), "cat_homes": homes,
			"day_clock": day_clock, "clock": clock, "scale": display_scale, "rng_state": rng.state}}


func restore(snapshot: Dictionary) -> void:
	var raw: Variant = snapshot.get("tavern", {})
	var data: Dictionary = raw as Dictionary if raw is Dictionary else {}
	# 旧结构只保留顶层资产。
	if TavernData.integer(data.get("schema", 0)) != SCHEMA:
		data = {}
	var saved_progress: Variant = data.get("progress")
	progress.restore(snapshot, saved_progress as Dictionary if saved_progress is Dictionary else {})
	for cat: TavernCat in progress.cats:
		if not cat.station.is_empty() and not station_unlocked(cat.station):
			cat.station = ""
	var saved_layout: Variant = data.get("layout")
	layout.restore(saved_layout as Dictionary if saved_layout is Dictionary else {}, progress.table_sets_owned, progress.decor_owned)
	if not data.has("opening_prepared"):
		if data.is_empty() or progress.served_total == 0:
			_prepare_opening()
		# 旧引导的第一、二步是手动排班摆桌。重新按已有进度推导未完成的新引导。
		if progress.tutorial_active():
			progress.tutorial_step = 0
	progress.prosperity = layout.prosperity()
	people.clear()
	queue.clear()
	slot_guests = ["", ""]
	drops.clear()
	dragged_object = ""
	next_guest_id = 1
	last_sold_drink = ""
	_last_sale_at = -INF
	clock = TavernData.number(data.get("clock", 0.0))
	day_clock = TavernData.number(data.get("day_clock", 0.0), 0.0, 0.0, CYCLE - 0.001)
	display_scale = TavernData.number(data.get("scale", 1.0), 1.0, 0.8, 1.2)
	spawn_in = 0.0 if clock == 0.0 and progress.served_total == 0 else 2.0
	if data.get("rng_state") is int:
		rng.state = int(data["rng_state"])
	var homes: Variant = data.get("cat_homes")
	var index: int = 0
	for cat: TavernCat in progress.cats:
		var x: float = layout.cat_spot_x(index)
		if homes is Dictionary and (homes as Dictionary).has(str(cat.uid)):
			x = layout.shop_left + TavernData.number(homes[str(cat.uid)], 0.0, -TavernLayout.MAX_WIDTH, TavernLayout.MAX_WIDTH)
		var person: TavernPerson = _add_cat_person(cat, x)
		if not cat.station.is_empty():
			# 在岗的猫直接出现在工位上。
			person.position.x = layout.station_x(cat.station)
			person.at_station = true
			_set_state(person, "working")
		index += 1
	layout_changed.emit()
	progress.changed.emit()


func validate_invariants() -> Array[String]:
	var errors: Array[String] = []
	var occupants: Dictionary = {}
	for seat_id: String in layout.seat_ids():
		var seat: Dictionary = layout.seat(seat_id)
		var occupant: String = str(seat["occupant"])
		if occupant.is_empty():
			continue
		var person: TavernPerson = people.get(occupant) as TavernPerson
		if occupants.has(occupant) or person == null or person.seat_id != seat_id:
			errors.append("座位占用不唯一或人物不存在: " + seat_id)
		if bool(seat["dirty"]):
			errors.append("有人的座位仍标记为待清理: " + seat_id)
		occupants[occupant] = true
	var stations: Dictionary = {}
	for cat: TavernCat in progress.cats:
		if not people.has(cat.person_id()):
			errors.append("名册中的猫不在场上: " + cat.name)
		if cat.station.is_empty():
			continue
		if stations.has(cat.station) or not station_unlocked(cat.station):
			errors.append("工位被重复占用或尚未开放: " + cat.station)
		stations[cat.station] = true
	if progress.cats.size() > TavernCatalog.MAX_CATS:
		errors.append("猫的数量超过上限")
	for person: TavernPerson in people.values():
		if not is_finite(person.position.x) or not is_finite(person.position.y):
			errors.append("位置非有限值: " + person.id)
		if person.position.y != TavernLayout.GROUND:
			errors.append("人物离开水平基线: " + person.id)
		if person.dragging and dragged_object != person.id:
			errors.append("遗留拖动锁: " + person.id)
		if person.is_cat():
			if person.cat == null or progress.cat_by_uid(person.cat.uid) != person.cat:
				errors.append("场上的猫不在名册中: " + person.id)
			continue
		if person.state not in GUEST_STATES:
			errors.append("未知的顾客状态: " + person.state)
		if not person.seat_id.is_empty() and (not layout.has_seat(person.seat_id) or str(layout.seat(person.seat_id)["occupant"]) != person.id):
			errors.append("人物座位引用失效: " + person.id)
		if person.state in ["queueing", "to_counter", "ordering", "waiting", "to_seat", "seating", "drinking", "standing"] and person.seat_id.is_empty():
			errors.append("店内顾客没有预占座位: " + person.id)
		if (person.state == "queueing") != (person.id in queue):
			errors.append("排队名单与顾客状态不一致: " + person.id)
		if (person.state in ["to_counter", "ordering", "waiting"]) != (person.id in slot_guests):
			errors.append("点酒位与顾客状态不一致: " + person.id)
	if queue.size() > TavernLayout.QUEUE_MAX:
		errors.append("排队人数超过上限")
	if layout.sets.size() > progress.table_sets_owned or progress.table_sets_owned > progress.max_table_sets():
		errors.append("桌椅套数超过拥有数或等级上限")
	for decor_id: String in layout.decor:
		if decor_id not in progress.decor_owned:
			errors.append("摆放了未购买的装饰: " + decor_id)
	if progress.menu.is_empty() or progress.menu.size() > TavernCatalog.MENU_LIMIT:
		errors.append("今日菜单数量越界")
	for drink_id: String in progress.menu:
		if drink_id not in progress.recipes:
			errors.append("菜单包含未研发的酒: " + drink_id)
	if progress.coins < 0 or progress.business_xp < 0 or progress.served_total < 0:
		errors.append("经济数值为负")
	for material: String in progress.materials:
		if int(progress.materials[material]) < 0:
			errors.append("材料数量为负: " + material)
	return errors

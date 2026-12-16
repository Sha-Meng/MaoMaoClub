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
signal cat_leveled_up(cat_uid: int, new_level: int, position: Vector2)
signal cat_petted(person_id: String, position: Vector2)
signal purr_choir_triggered(duty_count: int, center: Vector2)
signal cat_socialized(cat_a_id: String, cat_b_id: String, midpoint: Vector2)
signal vip_guest_arrived(vip_id: String, person_id: String, position: Vector2)
signal vip_served(vip_id: String, drink_id: String, wish_unlocked: bool, position: Vector2)
signal focus_session_completed(minutes: int, reward_coins: int)
signal layout_changed
signal notice(text: String)

const SCHEMA: int = 3
const STAMPS_PER_BONUS: int = 5
const RECEIPT_DURATION: float = 2.6
const CYCLE: float = 3600.0
const NIGHT: float = 2700.0
const SPAWN_MIN: float = 2.5
const SPAWN_MAX: float = 9.5
const DAY_TRAFFIC: float = 0.38
const GUEST_PACE: float = 1.5
const PATIENCE: float = 45.0
const ORDER_TIME: float = 0.9
const DRINK_DURATION: float = 16.0
const SIP_PERIOD: float = 6.0
const AUTO_CLEAN: float = 16.0
const CLEAN_TIME: float = 1.4
const DROP_COLLECT: float = 3.0
const MAX_DROPS: int = 16
const OFFLINE_MIN_SECONDS: int = 180
const OFFLINE_MAX_SECONDS: int = 28800
const OFFLINE_EFFICIENCY: float = 0.55
const VIP_TAXI_COOLDOWN: float = 45.0
const STATION_SNAP: float = 46.0
const DUTY_PACE: float = 2.0
const MAX_STREET: int = 36
const MAX_LIFT: float = 150.0
const GUEST_STATES: Array[String] = ["passing", "queueing", "to_counter", "ordering", "waiting", "to_seat",
	"seating", "drinking", "standing", "leaving"]
const SEATED_STATES: Array[String] = ["seating", "drinking", "standing"]
const LEGACY_CHAT_COUNTS: Dictionary = {
	"customer_squirrel": 8,
	"customer_dog": 8,
	"customer_capybara": 8,
	"customer_rabbit": 7,
	"customer_raccoon": 7,
	"customer_fox": 7,
}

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
var speech_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _drag_origin: float = 0.0
var _pointer: Vector2 = Vector2.ZERO
var _pointer_active: bool = false
var _pointer_travel: float = 0.0
var _street_warmed: bool = false
var _recent_speeches: Array[String] = []
var _pass_rng_done: Dictionary = {}
var _turnaway_spoken: Dictionary = {}
var _turnaway_cooldown: float = 0.0
var _interest_cooldown: float = 0.0
var _cat_social_cooldown: float = 6.0
var _vip_cooldown: float = 20.0
var _vip_taxi_cooldown: float = 0.0
var _hospitality_sales: int = 0


func _init(random_seed: int = 17, level: GDLevelSceneRes = TavernLayout.DEFAULT_LEVEL, canvas_width: float = TavernLayout.DEFAULT_WIDTH) -> void:
	layout = TavernLayout.new(level, canvas_width)
	rng.seed = random_seed
	speech_rng.seed = int(random_seed) ^ 0x6C8E9CF5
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


## 当前街区天气（"clear" | "rain" | "firefly"）：纯时钟算术推导或按玩家偏好锁定，绝不消耗模拟 rng。
func current_weather() -> String:
	if progress != null:
		match progress.weather_mode:
			TavernProgress.WEATHER_CLEAR:
				return "clear"
			TavernProgress.WEATHER_RAIN:
				return "rain"
			TavernProgress.WEATHER_FIREFLY:
				return "firefly"
	if clock < 180.0:
		return "clear"
	const ROTATION: Array[String] = ["rain", "firefly", "clear", "rain", "clear", "firefly"]
	var seg: int = int(floor((clock - 180.0) / 360.0)) + absi(int(rng.seed)) % ROTATION.size()
	return ROTATION[posmod(seg, ROTATION.size())]


func weather_display_name() -> String:
	var night := is_night()
	match current_weather():
		"rain":
			return "微雨夜巷" if night else "太阳微雨"
		"firefly":
			return "星尘萤火" if night else "花风微尘"
		_:
			return "晴夜霓虹" if night else "暖阳微风"


func _phase_notice(entering_night: bool) -> String:
	var has_bar: bool = open_bar_slots() > 0
	var has_tables: bool = not layout.sets.is_empty()
	if entering_night:
		if has_bar and has_tables:
			return "夜幕降临，晚间熟客多了起来"
		if not has_bar and not has_tables:
			return "入夜了，还没摆桌也没猫看吧台，暂不迎客"
		if not has_bar:
			return "入夜了，吧台还没猫当班，暂不迎客"
		return "入夜了，露台还没摆桌椅，暂不迎客"
	if has_bar and has_tables:
		return "天亮了，街上清静下来，可随时跳到夜晚"
	if not has_bar and not has_tables:
		return "天亮了，店铺仍收着摊，摆桌派猫后迎客"
	if not has_bar:
		return "天亮了，吧台仍空着，派猫当班才迎客"
	return "天亮了，露台还没摆桌椅，暂不迎客"


func skip_day() -> bool:
	if is_night():
		return false
	day_clock = 0.0
	_street_warmed = false
	spawn_in = 0.0
	notice.emit(_phase_notice(true))
	return true


func _tick(delta: float) -> void:
	clock += delta
	_turnaway_cooldown = maxf(0.0, _turnaway_cooldown - delta)
	_interest_cooldown = maxf(0.0, _interest_cooldown - delta)
	_cat_social_cooldown = maxf(0.0, _cat_social_cooldown - delta)
	_vip_cooldown = maxf(0.0, _vip_cooldown - delta)
	_vip_taxi_cooldown = maxf(0.0, _vip_taxi_cooldown - delta)
	for cat_entry: TavernCat in progress.cats:
		if cat_entry.purr_left > 0.0:
			var before_purr := cat_entry.purr_left
			cat_entry.purr_left = maxf(0.0, cat_entry.purr_left - delta)
			if before_purr > 0.0 and cat_entry.purr_left == 0.0:
				progress.changed.emit()
	if progress.focus_left > 0.0:
		var fin := progress.tick_focus_timer(delta)
		if not fin.is_empty():
			focus_session_completed.emit(int(fin["minutes"]), int(fin["coins"]))
	var was_night: bool = is_night()
	day_clock = fposmod(day_clock + delta, CYCLE)
	if was_night != is_night():
		notice.emit(_phase_notice(is_night()))
	_pointer_travel *= exp(-delta * 3.0)
	for person: TavernPerson in people.values():
		person.walking = false
		person.visit_time += delta
		person.cooldown = maxf(0.0, person.cooldown - delta)
		person.boop_left = maxf(0.0, person.boop_left - delta)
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
				_street_warmed = true
				spawn_in = _prewarm_street()
			elif not _street_warmed:
				_street_warmed = true
				spawn_in = _prewarm_street()
			else:
				spawn_passerby()
				spawn_in = _next_spawn_interval()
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
	_update_cat_social()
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
	return str(lines[speech_rng.randi_range(0, lines.size() - 1)]) if not lines.is_empty() else ""


func _say_unique(person: TavernPerson, candidates: Array[String], duration: float) -> void:
	if candidates.is_empty():
		return
	var active_on_screen: Dictionary = {}
	for other: TavernPerson in people.values():
		if not other.speech.is_empty():
			active_on_screen[other.speech] = true
	var fresh: Array[String] = []
	var non_active: Array[String] = []
	for line: String in candidates:
		if not active_on_screen.has(line):
			non_active.append(line)
			if line not in _recent_speeches:
				fresh.append(line)
	var pool: Array[String] = fresh if not fresh.is_empty() else (non_active if not non_active.is_empty() else candidates)
	var chosen: String = pool[speech_rng.randi_range(0, pool.size() - 1)]
	person.say(chosen, duration)
	_recent_speeches.append(chosen)
	while _recent_speeches.size() > 12:
		_recent_speeches.pop_front()


func _has_dirty_unoccupied_seat() -> bool:
	for seat_id: String in layout.seat_ids():
		var seat: Dictionary = layout.seat(seat_id)
		if str(seat["occupant"]).is_empty() and bool(seat["dirty"]):
			return true
	return false


func _maybe_say_turnaway(person: TavernPerson, reason: String) -> void:
	if reason in ["lost_closed", "lost_seat", "lost_queue"]:
		_turnaway_spoken[person.id] = clock
		if _turnaway_cooldown > 0.0:
			person.speech = ""
			person.speech_left = 0.0
			return
		var key: String = "full_queue"
		if reason == "lost_closed":
			key = "no_table" if layout.sets.is_empty() and speech_rng.randf() < 0.4 else "no_bartender"
		elif reason == "lost_seat":
			if layout.sets.is_empty():
				key = "no_table"
			elif _has_dirty_unoccupied_seat():
				key = "dirty_seat"
			else:
				key = "full_seat"
		var lines: Array[String] = []
		for s: Variant in TavernCatalog.TURNAWAY_LINES.get(key, []):
			lines.append(str(s))
		_say_unique(person, lines, 2.4)
		_turnaway_cooldown = 2.6
	elif reason == "lost_interest":
		if _interest_cooldown <= 0.0 and _turnaway_cooldown <= 0.0 and speech_rng.randf() < 0.35:
			_turnaway_spoken[person.id] = clock
			var lines: Array[String] = []
			for s: Variant in TavernCatalog.TURNAWAY_LINES["not_interested"]:
				lines.append(str(s))
			_say_unique(person, lines, 2.2)
			_interest_cooldown = 5.5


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


func unlocked_station_count() -> int:
	var cnt: int = 0
	for st_id: String in TavernCatalog.STATION_ORDER:
		if station_unlocked(st_id):
			cnt += 1
	return cnt


func _pick_best_cat_for_skill(pool: Array[TavernCat], skill: String, used_uids: Dictionary, avoid_station: String = "") -> TavernCat:
	var best: TavernCat = null
	var best_score: float = -1e9
	for cat: TavernCat in pool:
		if used_uids.has(cat.uid):
			continue
		var score: float = cat.work_speed(skill) * 1000.0 + float(mini(cat.works, 500)) * 0.1 - float(cat.uid) * 0.001
		if not avoid_station.is_empty() and cat.station == avoid_station:
			score -= 5000.0
		if score > best_score:
			best_score = score
			best = cat
	return best


## 智能一键排班与两班倒轮换（零消耗主经济随机流，绝不因轮班留空调酒窗导致误停业）。
func auto_assign_best_roster(rotate_shift: bool = false) -> Dictionary:
	if progress == null or progress.cats.is_empty():
		return {"changed": 0, "summary": ""}
	var active_stations: Array[String] = []
	for st_id: String in ["bar_0", "bar_1", "clean_0"]:
		if station_unlocked(st_id):
			active_stations.append(st_id)
	var reserve_pool: Array[TavernCat] = []
	var all_pool: Array[TavernCat] = []
	var prev_station_by_uid: Dictionary = {}
	for cat: TavernCat in progress.cats:
		all_pool.append(cat)
		prev_station_by_uid[cat.uid] = cat.station
		if cat.station.is_empty():
			reserve_pool.append(cat)

	var plan_uid_by_station: Dictionary = {}
	var used_uids: Dictionary = {}
	for st_id: String in active_stations:
		var skill: String = str(TavernCatalog.STATIONS[st_id]["skill"])
		var chosen: TavernCat = null
		if rotate_shift and not reserve_pool.is_empty():
			chosen = _pick_best_cat_for_skill(reserve_pool, skill, used_uids)
		if chosen == null:
			chosen = _pick_best_cat_for_skill(all_pool, skill, used_uids, st_id if rotate_shift else "")
		if chosen != null:
			plan_uid_by_station[st_id] = chosen.uid
			used_uids[chosen.uid] = true

	var target_station_by_uid: Dictionary = {}
	for st_id2: String in plan_uid_by_station:
		target_station_by_uid[int(plan_uid_by_station[st_id2])] = st_id2

	var changed_cnt: int = 0
	for cat2: TavernCat in progress.cats:
		var want_st: String = str(target_station_by_uid.get(cat2.uid, ""))
		if want_st.is_empty() and not cat2.station.is_empty():
			if unassign_cat(cat2.uid):
				changed_cnt += 1
	for st_id3: String in active_stations:
		if not plan_uid_by_station.has(st_id3):
			continue
		var uid_pick: int = int(plan_uid_by_station[st_id3])
		if str(prev_station_by_uid.get(uid_pick, "")) != st_id3:
			changed_cnt += 1
		assign_cat(uid_pick, st_id3)

	var parts := PackedStringArray()
	for st_id4: String in active_stations:
		var p_cat := station_cat(st_id4)
		if p_cat != null and p_cat.cat != null:
			var s_short := "1号" if st_id4 == "bar_0" else ("2号" if st_id4 == "bar_1" else "保洁")
			parts.append("%s%s" % [s_short, p_cat.cat.name])
	return {
		"changed": changed_cnt,
		"mode": "rotate" if rotate_shift else "best",
		"summary": " · ".join(parts),
	}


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


func on_duty_cat_count() -> int:
	var count: int = 0
	for cat: TavernCat in progress.cats:
		if not cat.station.is_empty():
			count += 1
	return count


func is_purr_choir_active() -> bool:
	var duty: int = 0
	for cat: TavernCat in progress.cats:
		if not cat.station.is_empty():
			duty += 1
			if not cat.is_purring():
				return false
	return duty >= 2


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


func _idle_charm_sum() -> float:
	var total: float = 0.0
	for cat: TavernCat in progress.cats:
		var person: TavernPerson = people.get(cat.person_id()) as TavernPerson
		if cat.station.is_empty() and person != null and not person.dragging:
			total += cat.work_speed("charm")
	return total


func _raw_charm_appeal() -> float:
	return _idle_charm_sum() * TavernCatalog.CHARM_APPEAL


func charm_bonus() -> float:
	return minf(TavernCatalog.CHARM_APPEAL_CAP, _raw_charm_appeal())


func hospitality_tip_rate() -> float:
	var overflow: float = maxf(0.0, _raw_charm_appeal() - TavernCatalog.CHARM_APPEAL_CAP)
	if overflow <= 0.0:
		return 0.0
	return minf(TavernCatalog.CHARM_OVERFLOW_TIP_CAP, TavernCatalog.CHARM_OVERFLOW_TIP_CAP * overflow / (overflow + TavernCatalog.CHARM_OVERFLOW_TIP_PIVOT))


func club_morale_bonus() -> float:
	var extra_charm: float = maxf(0.0, _idle_charm_sum() - TavernCatalog.CLUB_MORALE_BASE_OFFSET)
	return minf(TavernCatalog.CLUB_MORALE_CAP, extra_charm * TavernCatalog.CLUB_MORALE_PER_CHARM)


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
		if person.state_time >= CLEAN_TIME / (person.cat.work_speed("tidy") * (1.0 + club_morale_bonus())):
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
		var new_lv: int = person.cat.level()
		person.say("熟练了喵！", 2.2)
		cat_leveled_up.emit(person.cat.uid, new_lv, person.position + Vector2(0.0, -56.0))
		notice.emit("%s 的熟练度升到 Lv.%d" % [person.cat.name, new_lv])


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
		var choir_before := is_purr_choir_active()
		var was_purring := person.cat.is_purring()
		person.cat.pet()
		var shop_open: bool = open_bar_slots() > 0 and not layout.sets.is_empty()
		_say_unique(person, TavernCatalog.cat_lines(person.profile_id, person.cat.station, shop_open, is_night(), person.cat.ensure_personality()), 2.4)
		if person.cat.station.is_empty() or person.at_station:
			person.set_action("react_click")
			person.gesture_left = 0.8
			person.next_gesture = maxf(person.next_gesture, 3.0)
		cat_petted.emit(person.id, person.position + Vector2(0.0, -58.0))
		if not choir_before and is_purr_choir_active():
			purr_choir_triggered.emit(on_duty_cat_count(), layout.shop_bounds().get_center())
		if not was_purring:
			progress.changed.emit()
	else:
		if person.is_vip() and person.state in SEATED_STATES:
			var v_chat: Array[String] = []
			for s_line: Variant in TavernCatalog.VIP_REGULARS[person.vip_id].get("chat", []):
				v_chat.append(str(s_line))
			if not v_chat.is_empty():
				_say_unique(person, v_chat, 2.5)
				return
		if person.state in SEATED_STATES:
			_say_unique(person, TavernCatalog.guest_lines(person.profile_id, "chat", is_night()), 2.4)
		elif person.state in ["queueing", "to_counter", "ordering", "waiting"]:
			_say_unique(person, TavernCatalog.WAITING_CLICK_LINES, 2.4)
		elif person.state == "leaving":
			_say_unique(person, TavernCatalog.guest_lines(person.profile_id, "leave", is_night()), 2.4)
		else:
			_say_unique(person, TavernCatalog.guest_lines(person.profile_id, "pass", is_night()), 2.4)


# --- 顾客 ---------------------------------------------------------------------

func _next_spawn_interval(source_rng: RandomNumberGenerator = null) -> float:
	var active_rng: RandomNumberGenerator = source_rng if source_rng != null else rng
	return active_rng.randf_range(SPAWN_MIN, SPAWN_MAX) / (1.0 if is_night() else DAY_TRAFFIC)


## 按 1.0× 恒定原生步速的平稳到达流（从右缘出生点沿历史生成时刻向回采样 x = edge_x - v * S_k），
## 在 [reference_spawn_x, spawn_x) 预置已在途路人：消除快慢物种截断偏差与入夜重复叠客，且使用独立派生随机流不扰动主序列。
func _prewarm_street() -> float:
	var ref_x: float = layout.reference_spawn_x()
	var edge_x: float = layout.spawn_x()
	var first_interval: float = _next_spawn_interval()
	for existing: TavernPerson in people.values():
		if not existing.is_cat() and existing.state == "passing":
			ref_x = maxf(ref_x, existing.position.x + 72.0)
	if edge_x <= ref_x + 1.0:
		return first_interval
	var pre_rng := RandomNumberGenerator.new()
	pre_rng.seed = int(rng.seed) ^ int(roundi(clock * 131.0)) ^ 0x5A3C9E17
	var min_possible_speed: float = 20.0 * GUEST_PACE * 0.92
	var horizon_seconds: float = (edge_x - ref_x) / maxf(1.0, min_possible_speed)
	var elapsed_before_now: float = _next_spawn_interval(pre_rng)
	while elapsed_before_now <= horizon_seconds and guest_count() < layout.max_street_guests():
		var chosen: String = _roll_species(pre_rng)
		var guest_pace: float = GUEST_PACE * pre_rng.randf_range(0.92, 1.12)
		var base_speed: float = maxf(1.0, TavernGroundedGait.speed_for(chosen) * guest_pace)
		var x: float = edge_x - base_speed * elapsed_before_now
		if x > ref_x and x < edge_x:
			var person: TavernPerson = _spawn_passerby_with_rng(chosen, pre_rng)
			if person == null:
				break
			person.pace = guest_pace
			person.position.x = x
			person.target.x = x
		elapsed_before_now += _next_spawn_interval(pre_rng)
	return first_interval


func spawn_passerby(profile_id: String = "") -> TavernPerson:
	return _spawn_passerby_with_rng(profile_id, rng)


func _spawn_passerby_with_rng(profile_id: String, source_rng: RandomNumberGenerator) -> TavernPerson:
	if guest_count() >= layout.max_street_guests():
		return null
	var chosen: String = profile_id if TavernCatalog.SPECIES.has(profile_id) else _roll_species(source_rng)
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
	person.pace = GUEST_PACE * source_rng.randf_range(0.92, 1.12)
	# 进场时已经在走，跳过起步时的双脚对齐阶段。
	person.walk_cycles = 1.0
	person.walk_phase = source_rng.randf()
	person.gait_lift = 1.0
	person.cooldown = source_rng.randf_range(5.0, 40.0)
	if source_rng == rng and progress.served_total >= 8 and _vip_cooldown <= 0.0 and not _has_active_vip():
		var cand_vip := TavernCatalog.vip_for_species(chosen)
		if not cand_vip.is_empty():
			person.vip_id = cand_vip
			_vip_cooldown = 72.0 + speech_rng.randf_range(0.0, 32.0)
	people[person.id] = person
	return person


func _has_active_vip() -> bool:
	for p: TavernPerson in people.values():
		if not p.is_cat() and p.is_vip():
			return true
	return false


func spawn_vip_guest(vip_id: String) -> TavernPerson:
	if not TavernCatalog.VIP_REGULARS.has(vip_id):
		return null
	var sp := str(TavernCatalog.VIP_REGULARS[vip_id]["species"])
	var p := _spawn_passerby_with_rng(sp, speech_rng)
	if p != null:
		p.vip_id = vip_id
	return p


func can_dispatch_vip_taxi(vip_id: String) -> Dictionary:
	if not TavernCatalog.VIP_REGULARS.has(vip_id) or progress == null:
		return {"ready": false, "label": "未知站点"}
	var sp_id := str(TavernCatalog.VIP_REGULARS[vip_id]["species"])
	var weights: Array = TavernCatalog.SPECIES.get(sp_id, {}).get("weights", [1])
	var req_pros: int = TavernCatalog.PROSPERITY_STEPS[0] if int(weights[0]) == 0 else 0
	if progress.prosperity < req_pros:
		return {"ready": false, "label": "满%d繁荣通车" % req_pros}
	for p_chk: TavernPerson in people.values():
		if not p_chk.is_cat() and p_chk.vip_id == vip_id:
			return {"ready": false, "label": "在店小酌中"}
	if open_bar_slots() == 0 or layout.sets.is_empty():
		return {"ready": false, "label": "外场歇业中"}
	if _has_active_vip():
		return {"ready": false, "label": "熟客接待中"}
	if _vip_taxi_cooldown > 0.05:
		return {"ready": false, "label": "调度%ds" % ceili(_vip_taxi_cooldown)}
	if layout.free_seats(dragged_object).is_empty() or queue.size() >= TavernLayout.QUEUE_MAX:
		return {"ready": false, "label": "满座稍候"}
	if guest_count() >= layout.max_street_guests():
		return {"ready": false, "label": "街面繁忙"}
	return {"ready": true, "label": "专车邀约"}


func dispatch_vip_taxi(vip_id: String) -> TavernPerson:
	var gate := can_dispatch_vip_taxi(vip_id)
	if not bool(gate.get("ready", false)):
		return null
	var p := spawn_vip_guest(vip_id)
	if p == null:
		return null
	p.position = Vector2(layout.decision_x() + 14.0, TavernLayout.GROUND)
	p.target = p.position
	_pass_rng_done[p.id] = true
	p.cooldown = 999.0
	if not admit(p).is_empty():
		_remove_guest(p)
		return null
	_vip_taxi_cooldown = VIP_TAXI_COOLDOWN
	_vip_cooldown = maxf(_vip_cooldown, VIP_TAXI_COOLDOWN)
	p.say("搭夜巷专车来喝一杯招牌喵！", 2.6)
	return p


func _roll_species(source_rng: RandomNumberGenerator = null) -> String:
	var active_rng: RandomNumberGenerator = source_rng if source_rng != null else rng
	var level: int = progress.prosperity_level()
	var total: int = 0
	for id: String in TavernCatalog.SPECIES_ORDER:
		total += int(TavernCatalog.SPECIES[id]["weights"][level])
	var pick: int = active_rng.randi_range(1, total)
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
	if person.is_vip():
		vip_guest_arrived.emit(person.vip_id, person.id, person.position + Vector2(0.0, -56.0))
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
		_maybe_say_turnaway(person, reason)


func _queue_ahead_guest(index: int) -> TavernPerson:
	if index > 0:
		return people.get(queue[index - 1]) as TavernPerson
	var best: TavernPerson = null
	var g1: TavernPerson = people.get(slot_guests[1]) as TavernPerson
	if g1 != null and g1.state in ["to_counter", "ordering", "waiting"]:
		best = g1
	var g0: TavernPerson = people.get(slot_guests[0]) as TavernPerson
	if g0 != null and g0.state == "to_counter" and g0.position.x > layout.order_x(1) - 10.0:
		if best == null or g0.position.x > best.position.x:
			best = g0
	return best


func _walk_left_with_headway(person: TavernPerson, final_x: float, ahead: TavernPerson, delta: float) -> bool:
	var desired_x: float = final_x
	var ahead_moving: bool = false
	if ahead != null:
		var gap: float = TavernLayout.min_queue_spacing(ahead.profile_id, person.profile_id)
		var follow_x: float = ahead.position.x + gap
		if follow_x > desired_x:
			desired_x = follow_x
			ahead_moving = ahead.state in ["queueing", "to_counter"] and ahead.position.x > layout.queue_x(0) - 4.0 and ahead.walking
	if person.position.x > desired_x + 0.5:
		var reached: bool = person.walk_to(Vector2(desired_x, TavernLayout.GROUND), delta)
		person.facing = -1.0
		return reached and absf(person.position.x - final_x) <= 0.6
	if ahead_moving and person.position.x > final_x + 0.5:
		# 前车仍在入队行进且后车尚未抵达目标队位时，以低速缓步跟进迅速拉开间距，绝不在首桌餐椅前驻足叠站。
		person.walk_to(Vector2(final_x, TavernLayout.GROUND), delta, 0.18)
		person.facing = -1.0
		return absf(person.position.x - final_x) <= 0.6
	person.target = Vector2(desired_x, TavernLayout.GROUND)
	person.walking = false
	person.facing = -1.0
	person.set_action("idle_stand")
	return absf(person.position.x - final_x) <= 0.6


func _update_guest(person: TavernPerson, delta: float) -> void:
	match person.state:
		"passing":
			if not person.decided and person.position.x <= layout.decision_x():
				_decide(person)
				if person.state != "passing":
					_update_guest(person, delta)
					return
			if person.cooldown <= 0.0 and not _pass_rng_done.has(person.id):
				_pass_rng_done[person.id] = true
				person.cooldown = 999.0
				if rng.randf() < 0.4:
					rng.randi_range(0, 1) # 严格对齐原 2 句池单次抽样，保证主经济随机流逐帧零偏移
					var recent_turnaway: bool = _turnaway_spoken.has(person.id) and (clock - float(_turnaway_spoken[person.id]) < 8.0)
					var in_doorway_zone: bool = not person.decided and person.position.x <= layout.decision_x() + 96.0
					if person.speech.is_empty() and not recent_turnaway and not in_doorway_zone:
						_say_unique(person, TavernCatalog.guest_lines(person.profile_id, "pass", is_night()), 2.4)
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
					# 若左窗(0)刚空出，而前方已有另一名尚未到台的右窗(1)行进顾客，让前车顺势接左窗、后车接右窗，避免后车穿人超车。
					if slot == 0 and not slot_guests[1].is_empty():
						var lead: TavernPerson = people.get(slot_guests[1]) as TavernPerson
						if lead != null and lead.state == "to_counter" and lead.position.x < person.position.x:
							slot_guests[0] = lead.id
							lead.slot = 0
							slot = 1
					slot_guests[slot] = person.id
					person.slot = slot
					_set_state(person, "to_counter")
					_update_guest(person, delta)
					return
			var queue_target_x: float = layout.queue_x(index)
			var ahead_q: TavernPerson = _queue_ahead_guest(index)
			_walk_left_with_headway(person, queue_target_x, ahead_q, delta)
		"to_counter":
			if _lose_patience(person, delta):
				return
			var order_target_x: float = layout.order_x(person.slot)
			var ahead_c: TavernPerson = null
			if person.slot == 1:
				var g0: TavernPerson = people.get(slot_guests[0]) as TavernPerson
				if g0 != null and g0.state == "to_counter":
					ahead_c = g0
			if _walk_left_with_headway(person, order_target_x, ahead_c, delta):
				person.facing = -1.0
				person.drink_id = progress.pick_drink(person.tier, person.profile_id, rng)
				person.price = progress.sale_price(person.drink_id, person.tier, person.profile_id)
				person.mix_seconds = progress.mix_seconds(person.drink_id)
				person.mix_progress = 0.0
				rng.randi_range(0, 3) # 严格对齐原 4 句点单池单次抽样
				var d_title: String = progress.drink_name(person.drink_id)
				var order_candidates: Array[String] = []
				for tpl: String in TavernCatalog.order_templates(is_night()):
					order_candidates.append(tpl % d_title)
				_say_unique(person, order_candidates, 2.0)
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
				var day_craft: float = 1.0 if is_night() else TavernCatalog.DAY_CRAFT_BONUS
				person.mix_progress += delta * bartender.cat.work_speed("craft") * day_craft * (1.0 + club_morale_bonus())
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
					rng.randi_range(0, 1) # 严格对齐原 2 句离店池单次抽样
					if person.is_vip():
						var v_leave: Array[String] = []
						for lv_s: Variant in TavernCatalog.VIP_REGULARS[person.vip_id].get("leave", []):
							v_leave.append(str(lv_s))
						_say_unique(person, v_leave if not v_leave.is_empty() else TavernCatalog.guest_lines(person.profile_id, "leave", is_night()), 2.4)
					else:
						_say_unique(person, TavernCatalog.guest_lines(person.profile_id, "leave", is_night()), 2.2)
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
	var legacy_chat_max: int = maxi(0, int(LEGACY_CHAT_COUNTS.get(person.profile_id, 8)) - 1)
	if partner != null and partner.state == "drinking" and partner.action != "drink" and partner.gesture_left <= 0.0:
		rng.randi_range(0, legacy_chat_max)
		_say_unique(person, TavernCatalog.guest_lines(person.profile_id, "chat", is_night()), 2.4)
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
			rng.randi_range(0, legacy_chat_max)
			_say_unique(person, TavernCatalog.guest_lines(person.profile_id, "chat", is_night()), 2.2)


func _lose_patience(person: TavernPerson, delta: float) -> bool:
	person.patience -= delta
	if person.patience > 0.0:
		return false
	var bar_cat_missing: bool = person.state == "waiting" and person.slot >= 0 and not station_staffed(_bar_station(person.slot))
	_abandon(person)
	rng.randi_range(0, 2) # 严格对齐原 3 句放弃池单次抽样
	_say_unique(person, TavernCatalog.GIVE_UP_NO_CAT_LINES if bar_cat_missing else TavernCatalog.GIVE_UP_LINES, 2.2)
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
	_reward_idle_cats_hospitality()
	reward_earned.emit(person.price, xp, point)
	if count > 0:
		bonus_earned.emit(extra, material, count, point)
	if person.is_vip():
		var newly_wished := progress.record_vip_service(person.vip_id, person.drink_id)
		vip_served.emit(person.vip_id, person.drink_id, newly_wished, point)
		if newly_wished:
			var ve: Dictionary = TavernCatalog.VIP_REGULARS[person.vip_id]
			notice.emit("街区熟客「%s」尝到称心好酒，在经营勋章册留下了谢礼！" % str(ve["name"]))
	_maybe_auto_infuse()


func _reward_idle_cats_hospitality() -> void:
	_hospitality_sales += 1
	if _hospitality_sales < TavernCatalog.IDLE_SALES_PER_CAT_WORK:
		return
	_hospitality_sales = 0
	for cat: TavernCat in progress.cats:
		var idle_person: TavernPerson = people.get(cat.person_id()) as TavernPerson
		if cat.station.is_empty() and idle_person != null and not idle_person.dragging:
			_cat_worked(idle_person)


func _maybe_auto_infuse() -> void:
	var infused_id: String = progress.try_auto_infuse_menu()
	if not infused_id.is_empty():
		notice.emit("余料自动精酿：「%s」升至 %d 星" % [progress.drink_name(infused_id), progress.infusion_stars(infused_id)])


func set_auto_infuse(enabled: bool) -> void:
	progress.set_auto_infuse(enabled)
	if enabled:
		_maybe_auto_infuse()


func infuse_drink(drink_id: String) -> bool:
	if not progress.infuse_drink(drink_id):
		return false
	notice.emit("精酿完成：「%s」升至 %d 星" % [progress.drink_name(drink_id), progress.infusion_stars(drink_id)])
	return true


func _pay_tip(person: TavernPerson) -> void:
	var unlocked_look: int = progress.max_table_look()
	var rate: float = float(TavernCatalog.TABLE_LOOKS[unlocked_look]["tip"]) + hospitality_tip_rate()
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
	_pass_rng_done.erase(person.id)
	_turnaway_spoken.erase(person.id)
	people.erase(person.id)


# --- 掉落 ---------------------------------------------------------------------

func _roll_drop(person: TavernPerson) -> void:
	if drops.size() >= MAX_DROPS or rng.randf() >= progress.drop_chance(not is_night()):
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


## 待机双猫在街面漫步偶遇时触发非阻塞蹭鼻贴贴表现（仅走 speech_rng，不改变状态机耗时与主经济随机流）。
func _update_cat_social() -> void:
	if _cat_social_cooldown > 0.0 or not dragged_object.is_empty():
		return
	var idle_cats: Array[TavernPerson] = []
	for cat: TavernCat in progress.cats:
		if not cat.station.is_empty():
			continue
		var p := people.get(cat.person_id()) as TavernPerson
		if p != null and not p.dragging and p.landing <= 0.0 and p.state in ["idle", "wander"] and p.boop_left <= 0.0:
			idle_cats.append(p)
	if idle_cats.size() < 2:
		return
	for i: int in range(idle_cats.size() - 1):
		var a: TavernPerson = idle_cats[i]
		for j: int in range(i + 1, idle_cats.size()):
			var b: TavernPerson = idle_cats[j]
			var dx: float = b.position.x - a.position.x
			if absf(dx) >= 8.0 and absf(dx) <= 34.0:
				_cat_social_cooldown = 16.0 + speech_rng.randf_range(0.0, 8.0)
				a.boop_left = 1.35
				b.boop_left = 1.35
				a.boop_facing = 1.0 if dx >= 0.0 else -1.0
				b.boop_facing = -a.boop_facing
				if a.speech.is_empty():
					_say_unique(a, TavernCatalog.CAT_SOCIAL_LINES, 2.0)
				cat_socialized.emit(a.id, b.id, Vector2((a.position.x + b.position.x) * 0.5, TavernLayout.GROUND - 48.0))
				return


func collect_drop(drop_id: int) -> bool:
	for index: int in range(drops.size()):
		if int(drops[index]["id"]) == drop_id:
			var drop: Dictionary = drops[index]
			drops.remove_at(index)
			progress.add_material(str(drop["material"]))
			material_collected.emit(str(drop["material"]), Vector2(float(drop["x"]), TavernLayout.GROUND - 10.0))
			_maybe_auto_infuse()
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
		var unlocked_entry: Dictionary = TavernCatalog.TABLE_LOOKS[progress.max_table_look()]
		var tip_pct: int = roundi(float(unlocked_entry["tip"]) * 100.0)
		notice.emit("繁荣度升到 %d 级，全桌小费升至 +%d%%，解锁外观「%s」" % [now, tip_pct, str(unlocked_entry["name"])])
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


func has_expandable_street_items() -> bool:
	if progress == null or layout == null:
		return false
	if stored_table_sets() > 0 or progress.can_buy_table_set():
		return true
	for did: String in TavernCatalog.DECOR_ORDER:
		if (did in progress.decor_owned and not layout.decor.has(did)) or progress.can_buy_decor(did):
			return true
	return false


func auto_expand_affordable_street() -> Dictionary:
	var tables_added: int = 0
	var decor_added: int = 0
	var pros_before: int = progress.prosperity if progress != null else 0
	while stored_table_sets() > 0:
		if place_table_set().is_empty():
			break
		tables_added += 1
	while progress != null and progress.can_buy_table_set():
		if buy_table_set().is_empty():
			break
		tables_added += 1
	if progress != null:
		for did: String in TavernCatalog.DECOR_ORDER:
			if did in progress.decor_owned and not layout.decor.has(did):
				if place_decor(did):
					decor_added += 1
		for did2: String in TavernCatalog.DECOR_ORDER:
			if progress.can_buy_decor(did2):
				if buy_decor(did2):
					decor_added += 1
	return {
		"tables_added": tables_added,
		"decor_added": decor_added,
		"prosperity_gain": (progress.prosperity if progress != null else 0) - pros_before,
	}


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
			"day_clock": day_clock, "clock": clock, "scale": display_scale, "rng_state": rng.state,
			"hospitality_sales": _hospitality_sales}}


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
	_street_warmed = false
	_recent_speeches.clear()
	_pass_rng_done.clear()
	_turnaway_spoken.clear()
	_turnaway_cooldown = 0.0
	_interest_cooldown = 0.0
	_cat_social_cooldown = 6.0
	_vip_cooldown = 20.0
	_hospitality_sales = TavernData.integer(data.get("hospitality_sales", 0), 0, 0, 2000000000)
	spawn_in = 0.0 if clock == 0.0 and progress.served_total == 0 else 2.0
	if data.get("rng_state") is int:
		rng.state = int(data["rng_state"])
	speech_rng.seed = int(rng.seed) ^ int(roundi(clock * 97.0)) ^ 0x6C8E9CF5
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
	for drink_id: String in progress.infusions:
		var stars: int = int(progress.infusions[drink_id])
		if drink_id not in progress.recipes or stars < 0 or stars > TavernCatalog.MAX_INFUSION_STARS:
			errors.append("酒水精酿星级异常: " + drink_id)
	if progress.coins < 0 or progress.business_xp < 0 or progress.served_total < 0:
		errors.append("经济数值为负")
	for material: String in progress.materials:
		if int(progress.materials[material]) < 0:
			errors.append("材料数量为负: " + material)
	return errors


## 评估离线挂机值守收益（满 180 秒起算，8 小时封顶；硬性歇业时零收益；零消耗主经济随机流）。
func evaluate_offline_shift(last_saved_unix: int, now_unix: int) -> Dictionary:
	if progress == null or layout == null or last_saved_unix <= 0 or now_unix <= last_saved_unix:
		return {}
	var elapsed: int = now_unix - last_saved_unix
	if elapsed < OFFLINE_MIN_SECONDS:
		return {}
	if open_bar_slots() <= 0 or layout.sets.is_empty():
		return {}
	var clamped_sec: int = mini(elapsed, OFFLINE_MAX_SECONDS)
	var craft_throughput: float = 0.0
	for st_id: String in ["bar_0", "bar_1"]:
		var worker: TavernPerson = station_cat(st_id)
		if worker != null and worker.cat != null:
			craft_throughput += worker.cat.work_speed("craft")
	craft_throughput = maxf(0.6, craft_throughput)
	var avg_mix: float = 8.0
	if not progress.menu.is_empty():
		var sum_mix: float = 0.0
		for did: String in progress.menu:
			sum_mix += progress.mix_seconds(did)
		avg_mix = maxf(4.5, sum_mix / float(progress.menu.size()))
	var seat_cap: float = float(maxi(2, layout.sets.size() * 2))
	var cleaner_factor: float = 1.0 if station_cat("clean_0") != null else 0.72
	var cycle_per_cup: float = maxf(avg_mix / craft_throughput + 5.5, (DRINK_DURATION + (2.0 if cleaner_factor >= 1.0 else AUTO_CLEAN)) / seat_cap)
	var cups: int = clampi(int(floor(float(clamped_sec) / cycle_per_cup * cleaner_factor * OFFLINE_EFFICIENCY)), 1, 360)

	var p_lv: int = clampi(progress.prosperity_level(), 0, 3)
	var tier_weights: Array[float] = [1.0, 0.0, 0.0]
	for sp_id: String in TavernCatalog.SPECIES_ORDER:
		var sp_def: Dictionary = TavernCatalog.SPECIES[sp_id]
		var t_idx: int = clampi(int(sp_def["tier"]), 0, 2)
		var w_arr: Array = sp_def["weights"]
		tier_weights[t_idx] += float(w_arr[p_lv])
	var w_sum: float = maxf(1.0, tier_weights[0] + tier_weights[1] + tier_weights[2])
	var avg_ticket: float = (
		progress.expected_ticket(0) * tier_weights[0]
		+ progress.expected_ticket(1) * tier_weights[1]
		+ progress.expected_ticket(2) * tier_weights[2]
	) / w_sum
	avg_ticket = maxf(6.0, avg_ticket)
	var bonus_multiplier: float = 1.18 # 含每五杯满堂彩平均增幅折算
	var earned_coins: int = maxi(cups * 5, roundi(float(cups) * avg_ticket * bonus_multiplier))
	var earned_xp: int = TavernProgress.xp_for_price(earned_coins)

	var unlocked_pool: Array[String] = ["pine_bark", "goji", "black_pepper"]
	if p_lv >= 1:
		unlocked_pool.append_array(["mint_leaf", "coffee_bean"])
	if p_lv >= 2:
		unlocked_pool.append("smoked_plum")
	var mat_id: String = unlocked_pool[(progress.served_total + clamped_sec / 60) % unlocked_pool.size()]
	var mat_qty: int = clampi(int(floor(float(cups) * progress.drop_chance(false) * 0.65)) + (cups / 5), 1, 28)

	var prev: Dictionary = progress.pending_offline_report
	var report := {
		"seconds": mini(int(prev.get("seconds", 0)) + clamped_sec, OFFLINE_MAX_SECONDS),
		"cups": mini(int(prev.get("cups", 0)) + cups, 720),
		"coins": mini(int(prev.get("coins", 0)) + earned_coins, 10000000),
		"xp": mini(int(prev.get("xp", 0)) + earned_xp, 10000000),
		"material": mat_id,
		"qty": mini(int(prev.get("qty", 0)) + mat_qty, 99),
	}
	progress.pending_offline_report = report
	progress.changed.emit()
	return report.duplicate()


## 生成可一键复制分享给好友的纯文本像素风【猫猫酒馆·街角名片】（零状态修改、零随机流消耗）。
func build_shareable_business_card() -> String:
	if progress == null:
		return "【猫猫酒馆 · 街角夜巷名片】"
	var lv: int = progress.level()
	var rep: int = progress.reputation_rank()
	var lv_str := ("Lv.5 · 名店声望★%d" % rep) if rep > 0 else ("Lv.%d" % lv)
	var music_str := "静音陪伴" if progress.is_audio_muted() else (
		("♪" + progress.bgm_track_name()) if progress.bgm_enabled else "环境静听"
	)
	var sig_id: String = TavernCatalog.BASE_DRINK
	var top_list: Array[Dictionary] = progress.top_selling_drinks(1)
	if not top_list.is_empty():
		sig_id = str(top_list[0]["id"])
	elif not progress.menu.is_empty():
		var best_p := -1
		for mid: String in progress.menu:
			var mp := progress.list_price(mid)
			if mp > best_p:
				best_p = mp
				sig_id = mid
	var sig_name := progress.drink_name(sig_id)
	var sig_stars := progress.infusion_stars(sig_id)
	var sig_badges := PackedStringArray()
	if sig_stars > 0:
		sig_badges.append("★".repeat(sig_stars))
	if progress.is_unlocked(sig_id) and progress.rating(sig_id) >= 100:
		sig_badges.append("宗师印")
	var sig_suffix := ("（%s）" % "·".join(sig_badges)) if not sig_badges.is_empty() else ""

	var ace_cat: TavernCat = progress.mvp_cat()
	var cat_str := "元宝（招财店长）"
	if ace_cat != null:
		cat_str = "%s（%s·%s）" % [ace_cat.name, ace_cat.personality_title(), ace_cat.career_badge()]

	var h_sum: Dictionary = progress.unclaimed_honor_summary()
	var h_str := "%d/%d" % [int(h_sum.get("unlocked_total", 0)), int(h_sum.get("total_entries", 18))]
	var lines := PackedStringArray([
		"【猫猫酒馆 · 街角夜巷名片】",
		"店级：%s ｜ 氛围：%s · %s" % [lv_str, weather_display_name(), music_str],
		"头牌：%s%s ｜ 累计奉客：%d 杯 · 宗师金印：%d 款" % [sig_name, sig_suffix, progress.served_total, progress.mastered_recipe_count()],
		"王牌猫：%s ｜ 熟客与荣誉勋章：%s" % [cat_str, h_str],
	])
	return "\n".join(lines)

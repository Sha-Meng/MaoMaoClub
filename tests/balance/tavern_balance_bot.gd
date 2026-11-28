extends RefCounted
class_name TavernBalanceBot

## 脚本玩家：按“先上岗与摆桌，再研发、装饰、招募”的顺序经营，用于验证 demo 数值节奏。
## 每秒决策一次，只调用玩家在界面上能做的操作。

const MAX_RECRUITS: int = 5
## 模拟真人的反应：每次花钱后隔几秒才做下一个决定。
const THINK_TIME: float = 4.0

var simulation: TavernSimulation
var level_times: Dictionary = {1: 0.0}
var timeline: Array[String] = []
var bottlenecks: Dictionary = {}
var _think: float = 0.0
var _second: float = 0.0


func _init(target: TavernSimulation) -> void:
	simulation = target
	simulation.progress.level_up.connect(func(level: int) -> void:
		level_times[level] = simulation.clock
		_log("升到 %d 级" % level))


func _log(text: String) -> void:
	var progress: TavernProgress = simulation.progress
	timeline.append("%5.1f 分 | %s | 金币 %d 经营 %d 繁荣 %d 猫 %d" % [simulation.clock / 60.0, text,
		progress.coins, progress.business_xp, progress.prosperity, progress.cats.size()])


## 推进到指定的游戏内秒数，或达到满级为止。
func play(seconds: float) -> void:
	while simulation.clock < seconds and not simulation.progress.demo_cleared:
		simulation.advance(0.1)
		_second += 0.1
		if _second >= 1.0:
			_second = 0.0
			_decide()


func _decide() -> void:
	var progress: TavernProgress = simulation.progress
	if not simulation.is_night():
		simulation.skip_day()
	_staff()
	while simulation.stored_table_sets() > 0 and not simulation.place_table_set().is_empty():
		pass
	if int(simulation.clock) % 30 == 0:
		var short: String = str(progress.summary()["bottleneck"])
		var stage: Dictionary = bottlenecks.get_or_add("Lv%d" % progress.level(), {})
		stage[short] = int(stage.get(short, 0)) + 1
	_think -= 1.0
	if _think > 0.0:
		return
	for drink_id: String in TavernCatalog.DRINK_ORDER:
		if progress.research(drink_id):
			_think = THINK_TIME
			_log("研发 " + TavernCatalog.drink_name(drink_id))
			return
	if progress.can_buy_table_set():
		simulation.buy_table_set()
		_think = THINK_TIME
		_log("买第 %d 套桌椅" % progress.table_sets_owned)
		return
	for decor_id: String in TavernCatalog.DECOR_ORDER:
		if simulation.buy_decor(decor_id):
			_think = THINK_TIME
			_log("买装饰 " + str(TavernCatalog.DECOR[decor_id]["name"]))
			return
	# 买不起下一件开放的装饰时才考虑招募，避免抽猫挤占繁荣度投入。
	if progress.gacha_pulls < MAX_RECRUITS and progress.can_recruit() and _next_decor_cost() > progress.coins + progress.gacha_cost():
		var cat: TavernCat = simulation.recruit()
		_think = THINK_TIME
		_log("招募 %s（%s 调酒 %.2f 保洁 %.2f 魅力 %.2f）" % [cat.name, TavernCatalog.RARITY_NAMES[cat.rarity], cat.craft, cat.tidy, cat.charm])


func _next_decor_cost() -> int:
	for decor_id: String in TavernCatalog.DECOR_ORDER:
		var entry: Dictionary = TavernCatalog.DECOR[decor_id]
		if decor_id not in simulation.progress.decor_owned and simulation.progress.level() >= int(entry["level"]):
			return int(entry["cost"])
	return 2000000000


## 调酒位放调酒最强的猫，保洁位放剩下的猫里保洁最强的。
func _staff() -> void:
	var pool: Array[TavernCat] = simulation.progress.cats.duplicate()
	for station: String in ["bar_0", "bar_1", "clean_0"]:
		if not simulation.station_unlocked(station) or pool.is_empty():
			continue
		var skill: String = str(TavernCatalog.STATIONS[station]["skill"])
		var best: TavernCat = pool[0]
		for cat: TavernCat in pool:
			if cat.work_speed(skill) > best.work_speed(skill) + 0.1:
				best = cat
		pool.erase(best)
		if best.station != station:
			simulation.assign_cat(best.uid, station)


func report() -> Dictionary:
	var progress: TavernProgress = simulation.progress
	return {"minutes": simulation.clock / 60.0, "level": progress.level(), "level_minutes": _minutes(level_times),
		"coins": progress.coins, "xp": progress.business_xp, "served": progress.served_total,
		"prosperity": progress.prosperity, "recipes": progress.recipes.size(), "decor": progress.decor_owned.size(),
		"sets": progress.table_sets_owned, "cats": progress.cats.size(), "bottlenecks": bottlenecks}


func _minutes(times: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for level: int in times:
		result[level] = snappedf(float(times[level]) / 60.0, 0.1)
	return result

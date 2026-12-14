extends SceneTree

## 五个固定种子。优先研发消耗材料的新品，全部用目标比例与力度，按到手顺序上架。
## 每 5 秒最多执行一次操作。开第二工位、扩充桌椅、买装饰和招募，保留开张麦酒。
const SEEDS: Array[int] = [17, 101, 2026, 4242, 90210]


func _initialize() -> void:
	var times: Array[float] = []
	for random_seed: int in SEEDS:
		var shop := TavernSimulation.new(random_seed)
		while shop.clock < 2100.0 and not shop.progress.demo_cleared:
			shop.advance(5.0)
			_act(shop)
		if not shop.progress.demo_cleared or not shop.validate_invariants().is_empty():
			push_error("种子 %d 未完成正常营业" % random_seed)
			quit(1)
			return
		times.append(shop.clock / 60.0)
		print("种子 %d，五级 %.2f 分，售出 %d 杯，菜单 %d 款，繁荣 %d" % [
			random_seed, times.back(), shop.progress.served_total, shop.progress.menu.size(), shop.progress.prosperity])
	times.sort()
	print("五级用时中位数 %.2f 分钟" % times[2])
	quit(0 if times.front() >= 18.0 and times.back() <= 30.0 else 1)


func _act(shop: TavernSimulation) -> void:
	var progress: TavernProgress = shop.progress
	if shop.station_unlocked("bar_1") and shop.station_cat("bar_1") == null:
		shop.assign_cat(progress.cats[0].uid, "bar_1")
		return
	for id: String in TavernCatalog.DRINK_ORDER:
		if id in DrinkTrial.HOUSE or not progress.can_research(id):
			continue
		var trial := DrinkTrial.new()
		trial.choose(id)
		trial.doses.assign(trial.target().slice(1, 5))
		trial.strength = trial.goal()
		if progress.publish(trial, "", true):
			return
	if progress.can_buy_table_set():
		shop.buy_table_set()
		return
	for decor_id: String in TavernCatalog.DECOR_ORDER:
		if shop.buy_decor(decor_id):
			return
	if progress.gacha_pulls < 5 and progress.coins >= progress.gacha_cost() + 100:
		shop.recruit()

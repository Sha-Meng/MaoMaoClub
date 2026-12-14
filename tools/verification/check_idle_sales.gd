extends SceneTree

## 仅在内存中运行真实营业循环，不读写玩家存档。
var _failures: Array[String] = []
var _bonuses: Array[Dictionary] = []


func _initialize() -> void:
	_check_opening()
	_check_restoration()
	_check_level_checkpoint()
	if _failures.is_empty():
		print("通过：自动开店、首次研发材料、五杯奖励、读档、升级快照与停业。")
	for failure: String in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _on_bonus(coins: int, material: String, count: int, _point: Vector2) -> void:
	_bonuses.append({"coins": coins, "material": material, "count": count})


func _check_opening() -> void:
	for width: float in [1280.0, 1920.0, 4096.0]:
		var shop := TavernSimulation.new(int(width), TavernLayout.DEFAULT_LEVEL, width)
		shop.restore({})
		var progress: TavernProgress = shop.progress
		_bonuses.clear()
		shop.bonus_earned.connect(_on_bonus)
		_expect(shop.station_staffed("bar_0") and shop.station_staffed("clean_0"), "开局缺少出杯或保洁岗位")
		_expect(shop.layout.sets.size() == 2, "开局应摆好两桌")
		while progress.served_total == 0 and shop.clock < 15.0:
			shop.advance(0.1)
		var first: float = shop.clock
		_expect(progress.served_total == 1 and first < 9.0, "新店等待首单过久")
		_expect(progress.materials["pine_bark"] == 2 and progress.can_research("pine_lager"), "首单材料不足以研发松香拉格")
		_expect(shop.last_sold_drink == TavernCatalog.BASE_DRINK and progress.tutorial_step == 1, "未引导新品研发")
		_expect(_bonuses == [{"coins": 0, "material": "pine_bark", "count": 2}], "首杯奖励不正确")
		while progress.served_total < 5 and shop.clock < 240.0:
			shop.advance(0.5)
		_expect(progress.served_total == 5 and shop.sale_stamp() == 0, "挂机 4 分钟没有触发满堂彩")
		_expect(shop.lit_lamps() == 5, "达成满堂彩时应当五灯齐亮")
		_expect(progress.coins == 48 and progress.business_xp == 20, "额外金币不得重复发放经营值")
		_expect(_bonuses.size() == 2 and _bonuses.back().coins == 8 and _bonuses.back().count == 1, "第五杯漏发或重复发奖")
		_expect(shop.validate_invariants().is_empty(), "挂机后占座、排队或岗位不一致")
		print("%d 宽度，首单 %.1f 秒，第五单 %.1f 秒" % [int(width), first, shop.clock])
		shop.advance(TavernSimulation.RECEIPT_DURATION + 0.1)
		_expect(shop.lit_lamps() == 0, "满堂彩展示后没有开始下一轮")
		var resumed := TavernSimulation.new(19)
		resumed.restore(shop.to_snapshot())
		resumed.bonus_earned.connect(_on_bonus)
		resumed.auto_spawn = false
		resumed.advance(60.0)
		_expect(resumed.progress.coins == 48 and _bonuses.size() == 2 and resumed.guest_count() == 0, "读档重复创建客人或发奖")
		resumed.auto_spawn = true
		while resumed.progress.served_total < 10 and resumed.clock < shop.clock + 300.0:
			resumed.advance(0.5)
		_expect(resumed.progress.coins == 96 and _bonuses.size() == 3, "第二轮满堂彩不正确")


func _check_restoration() -> void:
	var closed := TavernSimulation.new()
	closed.unassign_cat(closed.station_cat("bar_0").cat.uid)
	closed.unassign_cat(closed.station_cat("clean_0").cat.uid)
	for id: String in closed.layout.set_ids():
		closed.store_table_set(id)
	var snapshot: Dictionary = closed.to_snapshot()
	var resumed := TavernSimulation.new()
	resumed.restore(snapshot)
	resumed.advance(60.0)
	_expect(resumed.open_bar_slots() == 0 and resumed.layout.sets.is_empty() and resumed.progress.coins == 0,
		"不得覆盖玩家主动停业")
	snapshot.tavern.erase("opening_prepared")
	resumed.restore(snapshot)
	_expect(resumed.station_staffed("bar_0") and resumed.layout.sets.size() == 2, "旧版未开张默认档未迁移")
	closed.assign_cat(closed.progress.cats[0].uid, "bar_0")
	closed.place_table_set()
	snapshot = closed.to_snapshot()
	snapshot.tavern.erase("opening_prepared")
	resumed.restore(snapshot)
	_expect(resumed.station_cat("bar_0").cat.name == "元宝" and resumed.layout.sets.size() == 1, "旧版自定义排班或布局被覆盖")
	resumed.restore({"coins": 100, "business_xp": 60, "served_customers_total": 11})
	_expect(resumed.progress.coins == 100 and resumed.sale_stamp() == 1 and resumed.open_bar_slots() == 1, "旧经济档未保留进度")


func _check_level_checkpoint() -> void:
	var shop := TavernSimulation.new()
	shop.restore({"coins": 100, "business_xp": 48, "served_customers_total": 4})
	var checkpoint: Dictionary = {}
	shop.progress.level_up.connect(func(_level: int) -> void:
		checkpoint.merge(shop.to_snapshot()), CONNECT_ONE_SHOT)
	shop.auto_spawn = false
	shop.admit(shop.spawn_passerby("customer_dog"))
	shop.advance(40.0)
	_expect(checkpoint.get("coins") == 116 and checkpoint.get("served_customers_total") == 5, "升级存档缺少满堂彩金币")
	if not checkpoint.is_empty():
		_expect(checkpoint.tavern.progress.materials.goji == 1, "升级存档缺少满堂彩赠料")

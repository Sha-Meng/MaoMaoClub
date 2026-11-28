extends RefCounted


func run(test: SceneTree) -> void:
	var methods: Array[Callable] = [_test_malformed_data, _test_dirty_seat_checkpoint, _test_drag_checkpoint,
		_test_no_seats, _test_drop_and_day, _test_invalid_time, _test_random_edits,
		_test_files_and_backup, _test_session_guard, _test_idle_gestures, _test_determinism]
	for method: Callable in methods:
		var before: int = test.failures.size()
		method.call(test)
		test.case_done(str(method.get_method()), before)


func _advance_until(model: TavernSimulation, predicate: Callable, seconds: float = 180.0) -> bool:
	for _tick: int in range(int(seconds * 10.0)):
		if predicate.call():
			return true
		model.advance(0.1)
	return bool(predicate.call())


func _single(seed_value: int = 411) -> TavernSimulation:
	var model: TavernSimulation = TavernSimulation.new(seed_value)
	model.auto_spawn = false
	return model


func _open_shop(model: TavernSimulation) -> void:
	while model.stored_table_sets() > 0 and not model.place_table_set().is_empty():
		pass
	var best: TavernCat = model.progress.cats[0]
	for cat: TavernCat in model.progress.cats:
		if cat.craft > best.craft:
			best = cat
	model.assign_cat(best.uid, "bar_0")


func _test_malformed_data(test: SceneTree) -> void:
	var model: TavernSimulation = _single()
	for bad: Variant in [null, [], "broken", NAN, INF, -100.0, {}]:
		model.restore({"coins": bad, "business_xp": bad, "served_customers_total": bad,
			"tavern": {"schema": 3, "progress": {"materials": bad, "recipes": bad, "menu": bad, "cats": bad},
			"layout": {"sets": bad, "decor": bad}, "day_clock": bad, "clock": bad, "rng_state": bad}})
		test.check(model.validate_invariants().is_empty(), "损坏字段安全恢复: " + str(bad))
		model.advance(1.0)
	model.restore({"tavern": "wrong type"})
	test.check(model.progress.cats.size() == 3, "错误检查点类型安全回到默认猫名册")


func _test_dirty_seat_checkpoint(test: SceneTree) -> void:
	var model: TavernSimulation = _single()
	_open_shop(model)
	var guest: TavernPerson = model.spawn_passerby("customer_dog")
	model.admit(guest)
	_advance_until(model, func() -> bool: return model.progress.served_total == 1 and guest.state == "leaving")
	var copy: Dictionary = model.to_snapshot()
	var resumed: TavernSimulation = _single()
	resumed.restore(copy)
	# schema 3 不持久化在场顾客，恢复后座位应干净、可继续营业。
	for seat_id: String in resumed.layout.seat_ids():
		test.check(not bool(resumed.layout.seat(seat_id)["dirty"]), "恢复后座位清洁: " + seat_id)
	_open_shop(resumed)
	var next: TavernPerson = resumed.spawn_passerby("customer_squirrel")
	test.check(resumed.admit(next).is_empty(), "恢复后可再次进店")


func _test_drag_checkpoint(test: SceneTree) -> void:
	var model: TavernSimulation = _single(77)
	_open_shop(model)
	var cat: TavernCat = model.progress.cats[0]
	for candidate: TavernCat in model.progress.cats:
		if candidate.station == "bar_0":
			cat = candidate
	var person: TavernPerson = model.cat_person(cat.uid)
	var guest: TavernPerson = model.spawn_passerby("customer_dog")
	model.admit(guest)
	_advance_until(model, func() -> bool: return guest.state in ["waiting", "ordering", "to_counter", "queueing"])
	model.begin_drag(person.id)
	model.drag_to(Vector2(600.0, 120.0))
	var resumed: TavernSimulation = _single()
	resumed.restore(model.to_snapshot())
	test.check(resumed.dragged_object.is_empty(), "保存于拖动时不会恢复拖动锁")
	test.check(resumed.validate_invariants().is_empty(), "拖动检查点引用正确")


func _test_no_seats(test: SceneTree) -> void:
	var model: TavernSimulation = _single()
	var best: TavernCat = model.progress.cats[0]
	for cat: TavernCat in model.progress.cats:
		if cat.craft > best.craft:
			best = cat
	model.assign_cat(best.uid, "bar_0")
	var guest: TavernPerson = model.spawn_passerby("customer_dog")
	test.check(model.admit(guest) == "lost_seat", "没有桌椅时不能进店")
	test.check(model.place_table_set() != "", "摆放桌椅后有空位")
	guest = model.spawn_passerby("customer_dog")
	test.check(model.admit(guest).is_empty(), "有座位后可进店")
	test.check(_advance_until(model, func() -> bool: return model.progress.served_total > 0), "有座位后可完成消费")


func _test_drop_and_day(test: SceneTree) -> void:
	var model: TavernSimulation = _single(88)
	_open_shop(model)
	model.progress.served_total = 100
	var guest: TavernPerson = model.spawn_passerby("customer_squirrel")
	model.admit(guest)
	_advance_until(model, func() -> bool: return model.progress.served_total >= 101 and not model.people.has(guest.id))
	var pine: int = int(model.progress.materials["pine_bark"])
	test.check(pine >= 0, "离店后材料库存非负")
	test.check(model.is_night(), "新开局为夜晚")
	model.day_clock = TavernSimulation.NIGHT + 1.0
	test.check(not model.is_night() and model.skip_day(), "白天可跳过进入夜晚")


func _test_invalid_time(test: SceneTree) -> void:
	var model: TavernSimulation = _single()
	for value: float in [-1.0, 0.0, INF, NAN]:
		model.advance(value)
	test.check(model.clock == 0.0, "非法时间步不会推进或破坏状态")


func _test_random_edits(test: SceneTree) -> void:
	var model: TavernSimulation = TavernSimulation.new(81)
	_open_shop(model)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 610
	var last_served: int = 0
	for tick: int in range(6000):
		if tick % 40 == 0:
			var ids: Array = model.cat_ids()
			if not ids.is_empty():
				var id: String = str(ids[random.randi_range(0, ids.size() - 1)])
				if model.begin_drag(id):
					model.drag_to(Vector2(random.randf_range(200.0, model.layout.width - 200.0), random.randf_range(80.0, 250.0)))
					model.advance(0.3)
					model.end_drag()
					_open_shop(model)
		if tick % 500 == 0 and model.layout.sets.size() > 1:
			var set_ids: Array = model.layout.sets.keys()
			model.store_table_set(str(set_ids[0]))
			model.place_table_set()
		if tick % 700 == 0:
			model.restore(model.to_snapshot())
			_open_shop(model)
		if not model.is_night():
			model.skip_day()
		model.advance(0.1)
		if tick % 100 == 0:
			test.check(model.validate_invariants().is_empty(), "随机编辑后不变量: %d" % tick)
		last_served = model.progress.served_total
	test.check(last_served > 5, "持续随机编辑时营业仍能前进")


func _test_files_and_backup(test: SceneTree) -> void:
	var directory: String = "user://maomao_test_saves"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	var save: SaveService = SaveService.new()
	save.save_path = directory + "/atomic.cfg"
	var model: TavernSimulation = _single()
	model.progress.coins = 43
	test.check(save.save_game(model.to_snapshot()) == OK, "首次原子保存成功")
	model.progress.coins = 57
	test.check(save.save_game(model.to_snapshot()) == OK, "再次保存保留上一份备份")
	var damaged: ConfigFile = ConfigFile.new()
	damaged.set_value("meta", "save_version", 2)
	damaged.save(save.save_path)
	var loaded: Dictionary = save.load_game()
	test.check(save.recovered_from_backup and int(loaded["coins"]) == 43, "主档结构损坏时恢复最后有效备份")
	model.progress.coins = 61
	test.check(save.save_game(model.to_snapshot()) == OK, "损坏主档后可安全重新保存")
	test.check(int(save.load_game()["coins"]) == 61, "重新保存后读取新档")
	var old: ConfigFile = ConfigFile.new()
	for key: String in ["coins", "business_xp", "served_customers_total"]:
		old.set_value("economy", key, 25)
	old.set_value("meta", "save_version", 1)
	old.save(directory + "/legacy.cfg")
	save.save_path = directory + "/legacy.cfg"
	loaded = save.load_game()
	test.check(int(loaded["coins"]) == 25 and int(loaded["save_version"]) == 1, "真实旧版 cfg 能迁移读取")
	var failures: Array[String] = []
	save.save_failed.connect(func(message: String) -> void: failures.append(message))
	save.save_path = directory + "/does_not_exist/never.cfg"
	test.check(save.save_game(model.to_snapshot()) != OK and not failures.is_empty(), "保存失败返回错误且通知用户")
	save.free()


func _test_session_guard(test: SceneTree) -> void:
	var first: SessionGuard = SessionGuard.new()
	var second: SessionGuard = SessionGuard.new()
	test.check(first.acquire(44330), "首个实例可获取运行锁")
	test.check(not second.acquire(44330), "第二实例不能并发写入同一存档")
	first.release()
	test.check(second.acquire(44330), "实例退出后锁可重获")
	second.release()


func _test_idle_gestures(test: SceneTree) -> void:
	var model: TavernSimulation = _single()
	for _index: int in range(8):
		model.advance(60.0)
	var found: bool = false
	for action: String in ["nap", "play", "wipe_glass", "wipe_counter", "pickup_bottle", "align_glass", "apron", "greet"]:
		if model.seen_actions.has(action):
			found = true
	test.check(found, "闲置猫会出现待机动作")
	_open_shop(model)
	var guest: TavernPerson = model.spawn_passerby("customer_dog")
	model.admit(guest)
	test.check(_advance_until(model, func() -> bool: return model.progress.served_total == 1), "待机可被营业任务打断")


func _test_determinism(test: SceneTree) -> void:
	var first: TavernSimulation = TavernSimulation.new(566)
	var second: TavernSimulation = TavernSimulation.new(566)
	_open_shop(first)
	_open_shop(second)
	for _index: int in range(1800):
		first.advance(0.1)
		second.advance(0.1)
		if not first.is_night():
			first.skip_day()
		if not second.is_night():
			second.skip_day()
	test.check(first.progress.served_total == second.progress.served_total
		and first.progress.coins == second.progress.coins
		and first.progress.business_xp == second.progress.business_xp, "固定种子和时间步产生相同经营结果")
	for action: String in first.seen_actions:
		test.check(action in TavernArt.SUPPORTED_ACTIONS, "实际行为均有动画映射: " + action)

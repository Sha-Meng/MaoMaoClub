extends RefCounted


func run(test: SceneTree) -> void:
	var checks: Array[Callable] = [_test_catalog, _test_designer_cast, _test_layout, _test_cycle,
		_test_reward_once, _test_drag_worker, _test_research_menu, _test_build_and_prosperity,
		_test_checkpoint, _test_legacy_save, _test_soak]
	for method: Callable in checks:
		var before: int = test.failures.size()
		method.call(test)
		test.case_done(str(method.get_method()), before)


func _model(seed_value: int = 19) -> TavernSimulation:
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


func _until(model: TavernSimulation, predicate: Callable, duration: float = 180.0) -> bool:
	for _tick: int in range(int(duration * 10.0)):
		if predicate.call():
			return true
		model.advance(0.1)
	return bool(predicate.call())


func _serve_one(model: TavernSimulation, species: String = "customer_dog") -> TavernPerson:
	_open_shop(model)
	var guest: TavernPerson = model.spawn_passerby(species)
	model.admit(guest)
	return guest


func _test_catalog(test: SceneTree) -> void:
	test.check(CastCatalog.all_ids().size() == 9, "六位顾客和三位猫体型齐全")
	test.check(TavernCatalog.SPECIES_ORDER.size() == 6, "经营目录含六种物种")
	test.check(TavernCatalog.DRINK_ORDER.size() == 11, "十一款酒水")
	test.check(TavernCatalog.DECOR_ORDER.size() == 10, "十种装饰")
	test.check(TavernCatalog.TIER_SPEND[2] == 2.25, "总监级消费倍率 2.25")
	test.check(TavernCatalog.level_for_xp(1000) == 5, "1000 经营值满级")
	test.check(TavernCatalog.prosperity_level(210) == 3, "繁荣度三档门槛")
	for id: String in CastCatalog.all_ids():
		var profile: Dictionary = CastCatalog.profile(id)
		test.check(not str(profile["trait"]).is_empty() and not str(profile["gesture"]).is_empty(), "人物有性格和特征动作: " + id)


func _test_designer_cast(test: SceneTree) -> void:
	var library: GDActorLibraryRes = CastCatalog.LIBRARY
	var roster: Array[String] = CastCatalog.all_ids()
	test.check(CastCatalog.validation_errors.is_empty(), "正式演员库通过运行时校验")
	test.check(library.archetypes.size() == roster.size() and CastCatalog.PROFILES.size() == roster.size(), "演员库完整覆盖顾客和猫体型")
	for actor: TavernCastActor in library.archetypes:
		test.check(actor.profile_id in roster and actor.stable_id == 1000 + roster.find(actor.profile_id), "演员编号与存档键配对：" + actor.profile_id)
		var data: Dictionary = CastCatalog.profile(actor.profile_id)
		test.check(data["name"] == actor.display_name and data["portrait"] == actor.character_texture, "游戏使用演员库的显示名和站姿")


func _test_layout(test: SceneTree) -> void:
	var layout: TavernLayout = TavernLayout.new()
	test.check(absf(layout.shop_center() - layout.width * TavernLayout.GOLDEN) < 1.0, "酒摊中心落在黄金分割点附近")
	test.check(TavernLayout.validate_level(TavernLayout.DEFAULT_LEVEL).is_empty(), "默认关卡通过校验")
	var model: TavernSimulation = _model()
	test.check(model.place_table_set() != "" and model.place_table_set() != "", "开局可摆两套桌椅")
	test.check(model.layout.seat_ids().size() == 4, "两套桌椅共四个座位")
	test.check(model.place_table_set().is_empty(), "未购买时不能摆第三套")
	var wide: TavernLayout = TavernLayout.new(TavernLayout.DEFAULT_LEVEL, 2560.0)
	test.check(wide.width == 2560.0 and wide.shop_left > layout.shop_left, "画布变宽时酒摊右移")


func _test_cycle(test: SceneTree) -> void:
	var model: TavernSimulation = _model()
	var guest: TavernPerson = _serve_one(model, "customer_squirrel")
	var completed: bool = _until(model, func() -> bool: return model.progress.served_total == 1 and not model.people.has(guest.id))
	test.check(completed, "从进店到离店能完整完成")
	test.check(model.progress.coins >= 8 and model.progress.business_xp >= 4, "一次消费产生金币与经营值")
	for action: String in ["order", "mix_drink", "pour_drink", "place_drink", "sit_down", "drink", "stand_up"]:
		test.check(model.seen_actions.has(action), "完整流程包含动作: " + action)
	test.check(model.validate_invariants().is_empty(), "消费闭环无引用错误")


func _test_reward_once(test: SceneTree) -> void:
	var model: TavernSimulation = _model(31)
	_serve_one(model)
	test.check(_until(model, func() -> bool: return model.progress.served_total == 1), "交付后结算一次")
	var coins: int = model.progress.coins
	var xp: int = model.progress.business_xp
	model.advance(30.0)
	test.check(model.progress.coins == coins and model.progress.business_xp == xp and model.progress.served_total == 1, "无重复结算")
	var resumed: TavernSimulation = _model(41)
	resumed.restore(model.to_snapshot())
	resumed.advance(20.0)
	test.check(resumed.progress.served_total == 1 and resumed.progress.coins == coins, "重启后不重复发奖")


func _test_drag_worker(test: SceneTree) -> void:
	var model: TavernSimulation = _model(53)
	_open_shop(model)
	var cat: TavernCat = model.progress.cats[0]
	for candidate: TavernCat in model.progress.cats:
		if candidate.station == "bar_0":
			cat = candidate
			break
	var person: TavernPerson = model.cat_person(cat.uid)
	var guest: TavernPerson = model.spawn_passerby("customer_dog")
	model.admit(guest)
	_until(model, func() -> bool: return guest.state == "waiting" and guest.mix_progress > 0.0)
	test.check(model.begin_drag(person.id), "调酒中的猫可拖离工位")
	var progress_before: float = guest.mix_progress
	model.advance(4.0)
	test.check(is_equal_approx(guest.mix_progress, progress_before) or guest.mix_progress == progress_before, "拖离后制作暂停")
	model.drag_to(Vector2(person.position.x + 120.0, 100.0))
	model.end_drag()
	test.check(cat.station.is_empty(), "松手在空地则下岗")
	model.assign_cat(cat.uid, "bar_0")
	test.check(_until(model, func() -> bool: return model.progress.served_total == 1), "重新上岗后订单可完成")


func _test_research_menu(test: SceneTree) -> void:
	var progress: TavernProgress = TavernProgress.new()
	progress.add_starter_cats()
	test.check(not progress.can_research("pine_lager"), "材料不足不能研发")
	progress.add_material("pine_bark", 2)
	test.check(progress.research("pine_lager"), "材料够时可研发")
	test.check("pine_lager" in progress.recipes and "pine_lager" in progress.menu, "研发成功并自动上菜单")
	test.check(not progress.set_on_menu("camp_ale", false) or progress.menu.size() >= 1, "菜单至少保留一款")
	test.check(progress.sale_price("camp_ale", 0, "") == 8, "员工级基础价")
	test.check(progress.sale_price("camp_ale", 1, "") == 12, "组长级 1.5 倍")
	test.check(progress.sale_price("camp_ale", 2, "") == 18, "总监级 2.25 倍")
	test.check(progress.sale_price("pine_lager", 0, "customer_squirrel") == roundi(12 * 1.2), "专属偏好加价")
	var chance: float = progress.entry_chance(0, "customer_squirrel")
	test.check(chance >= 0.05 and chance <= 0.95, "进店概率夹在 5%–95%")


func _test_build_and_prosperity(test: SceneTree) -> void:
	var model: TavernSimulation = _model(71)
	_open_shop(model)
	model.progress.add_coins(2000)
	model.progress.business_xp = 200
	model.progress.changed.emit()
	test.check(model.progress.level() >= 3, "抬高经营值后达到三级")
	test.check(model.buy_decor("camp_flags"), "可购买装饰并自动摆放")
	test.check(model.layout.decor.has("camp_flags") and model.progress.prosperity >= 6, "装饰提升繁荣度")
	test.check(model.buy_table_set() != "", "三级可买第三套桌椅并摆放")
	test.check(model.progress.table_sets_owned == 3 and model.layout.sets.size() == 3, "第三套桌椅在场")
	var cat: TavernCat = model.recruit()
	test.check(cat != null and model.progress.cats.size() == 4, "可招募第四只猫")
	test.check(model.validate_invariants().is_empty(), "建造与招募后引用正确")


func _test_checkpoint(test: SceneTree) -> void:
	var model: TavernSimulation = _model(83)
	_serve_one(model)
	_until(model, func() -> bool: return model.progress.served_total == 1)
	model.progress.add_material("goji", 4)
	model.progress.research("goji_tonic")
	model.progress.add_coins(500)
	model.buy_decor("barrel")
	model.place_decor("barrel")
	var snapshot: Dictionary = model.to_snapshot()
	test.check(int(snapshot["tavern"]["schema"]) == TavernSimulation.SCHEMA, "检查点写入 schema 3")
	var resumed: TavernSimulation = _model(91)
	resumed.restore(snapshot)
	test.check(resumed.progress.coins == model.progress.coins, "恢复金币")
	test.check("goji_tonic" in resumed.progress.recipes, "恢复已研发酒")
	test.check("barrel" in resumed.progress.decor_owned and resumed.layout.decor.has("barrel"), "恢复装饰摆放")
	test.check(resumed.progress.cats.size() == model.progress.cats.size(), "恢复猫名册")
	test.check(resumed.validate_invariants().is_empty(), "恢复后引用正确")
	_open_shop(resumed)
	var guest: TavernPerson = resumed.spawn_passerby("customer_capybara")
	test.check(resumed.admit(guest).is_empty(), "恢复后仍可进店")
	test.check(_until(resumed, func() -> bool: return resumed.progress.served_total >= 2), "恢复后可再完成订单")


func _test_legacy_save(test: SceneTree) -> void:
	var model: TavernSimulation = _model()
	model.restore({"coins": 123, "business_xp": 9, "served_customers_total": 8})
	test.check(model.progress.coins == 123 and model.progress.business_xp == 9 and model.progress.served_total == 8, "旧版经济迁移保留")
	test.check(model.progress.cats.size() == 3, "旧档补齐三只初始猫")
	test.check(model.progress.menu == [TavernCatalog.BASE_DRINK], "旧档菜单回落到基础酒")


func _test_soak(test: SceneTree) -> void:
	var model: TavernSimulation = TavernSimulation.new(941)
	_open_shop(model)
	var visitor_profiles: Dictionary = {}
	for tick: int in range(12000):
		model.advance(0.1)
		for person: TavernPerson in model.people.values():
			visitor_profiles[person.profile_id] = true
		if tick % 200 == 0:
			test.check(model.validate_invariants().is_empty(), "长时模拟引用正确 %d" % tick)
		if tick % 800 == 0:
			model.restore(model.to_snapshot())
			_open_shop(model)
		if not model.is_night():
			model.skip_day()
	test.check(model.progress.served_total > 20, "二十分钟营业持续有收益")
	test.check(visitor_profiles.size() >= 6, "多种顾客与猫体型进入运行")
	test.check(model.people.size() <= 40 and model.queue.size() <= TavernLayout.QUEUE_MAX, "营业对象数量有界")

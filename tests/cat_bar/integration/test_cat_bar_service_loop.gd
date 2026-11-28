extends RefCounted

const CAT_BAR_SCENE: PackedScene = preload("res://features/cat_bar/cat_bar.tscn")


func run(suite: CatBarTestSuite, tree: SceneTree) -> void:
	var before := suite.failures.size()
	await _test_manual_drink_delivery_and_progression(suite, tree)
	_complete_async_case(suite, before, "调酒师放杯、打工猫送达与经营单次结算")


func _test_manual_drink_delivery_and_progression(suite: CatBarTestSuite, tree: SceneTree) -> void:
	var cat_bar := CAT_BAR_SCENE.instantiate() as CatBarController
	# 修改关卡副本，覆盖演员生成、卡座和送达交接。
	cat_bar.service_layout = cat_bar.service_layout.duplicate(true) as GDLevelSceneRes
	var positions: Dictionary[int, Vector3] = {
		10000: Vector3(596, 189, 0), 10001: Vector3(731, 378, 0), 10002: Vector3(261, 384, 0),
		10004: Vector3(680, 237, 0),
	}
	for point: GDPlacementInstanceRes in cat_bar.service_layout.placements:
		if positions.has(point.instance_id):
			point.position = positions[point.instance_id]
	tree.root.add_child(cat_bar)
	await tree.process_frame
	var worker := cat_bar.get_worker_cat()
	suite.expect_equal(cat_bar.to_local(worker.global_position), Vector2(680, 237), "打工猫从移动后的演员生成点出现")
	suite.expect_true(worker.character_texture != null and worker.display_name == "打工猫猫", "生成的店员使用演员原型的形象与名字")
	var patrons := cat_bar.get_node("PatronAmbience") as PatronAmbienceController
	var first := patrons.spawn_now()
	var second := patrons.spawn_now()
	suite.expect_true(first != null and first.position == Vector2(731, 378), "移动卡座 A 后，第一位顾客应坐在新位置")
	suite.expect_true(second != null and second.position == Vector2(261, 384), "移动卡座 B 后，第二位顾客应坐在新位置")
	suite.expect_equal(cat_bar.get_counter_drink().position, Vector2(596, 183), "杯子应显示在新取杯点上方")
	cat_bar.set_delivery_instant_for_test(true)
	cat_bar.get_worker_cat().instant_delivery = false
	cat_bar.get_worker_cat().movement_seconds = 0.05
	cat_bar.get_worker_cat().timeout_seconds = 0.5
	cat_bar.enter_mixing(true)
	var station := cat_bar.get_bartending_station()
	var delivery_count: Array[int] = [0]
	var service_events: PackedStringArray = PackedStringArray()
	cat_bar.bartender_placed_drink.connect(func(_delivery_key: StringName) -> void:
		service_events.append("bartender_placed")
	)
	cat_bar.worker_picked_drink.connect(func(_delivery_key: StringName) -> void:
		service_events.append("worker_picked")
		suite.expect_equal(cat_bar.to_local(cat_bar.get_worker_cat().global_position), Vector2(596, 189), "打工猫抵达关卡的新取杯点")
	)
	cat_bar.drink_delivered.connect(func(_order_id: int, _drink: DrinkResult, _rewards: Dictionary) -> void:
		service_events.append("delivered")
		suite.expect_equal(cat_bar.to_local(cat_bar.get_worker_cat().global_position), Vector2(731, 378), "打工猫在关卡的新卡座 A 完成交付")
		delivery_count[0] += 1
	)

	station.simulate_drop_for_test(&"moon_gin", &"jigger")
	station.simulate_drop_for_test(&"jigger", &"shaker")
	station.simulate_drop_for_test(&"dusk_liqueur", &"jigger")
	station.simulate_drop_for_test(&"jigger", &"shaker")
	station.simulate_drop_for_test(&"clear_ice", &"shaker")
	station.simulate_drop_for_test(&"clear_ice", &"shaker")
	station.simulate_drop_for_test(&"catnip_spice", &"shaker")
	station.submit_stir_gesture(120.0, 2.0)
	station.toggle_seal()
	station.complete_shake_for_test({&"duration": 4.0, &"distance": 320.0, &"reversals": 8.0, &"peak_speed": 420.0})
	var pour_result := station.pour_to_glass()
	suite.expect_true(pour_result.success, "完整闭环应成功倒杯")
	suite.expect_true(cat_bar.get_counter_drink().has_drink(), "调酒师放杯后成品应暂时显示在吧台交接点")
	suite.expect_equal(service_events, PackedStringArray(["bartender_placed"]), "打工猫抵达前只能完成调酒师放杯阶段")
	tree.paused = true
	await tree.create_timer(0.6).timeout
	suite.expect_equal(service_events, PackedStringArray(["bartender_placed"]), "暂停营业时，送达和超时保护也须暂停")
	tree.paused = false
	await tree.create_timer(0.55).timeout
	suite.expect_equal(service_events, PackedStringArray(["bartender_placed", "worker_picked", "delivered"]), "服务阶段必须按调酒师放杯、打工猫取杯、卡座送达执行")
	suite.expect_equal(delivery_count[0], 1, "打工猫降级路径只应发出一次送达")
	suite.expect_true(not cat_bar.get_counter_drink().has_drink(), "打工猫取杯后吧台交接点不应残留成品")
	suite.expect_equal(cat_bar.get_economy().served_customers_total, 1, "奖励只能在送达后结算")
	suite.expect_true(cat_bar.get_economy().coins > 0, "送达品质应产生金币奖励")
	suite.expect_equal(cat_bar.get_progression().materials.get(&"catnip_leaf", 0), 1, "送达应掉落研发材料")
	suite.expect_true(cat_bar.get_progression().research(&"starlight_fizz"), "材料应可研发新酒水")
	var before_multiplier := cat_bar.get_progression().reward_multiplier()
	suite.expect_true(cat_bar.get_progression().add_to_menu(&"starlight_fizz"), "已研发酒水应可加入今日菜单")
	suite.expect_true(cat_bar.get_progression().reward_multiplier() > before_multiplier, "菜单变化应影响后续收益结果")
	suite.expect_true(not station.get_session().mark_delivered(station.get_session().make_delivery_key()), "重复送达不得再次提交")
	suite.expect_equal(cat_bar.get_economy().served_customers_total, 1, "重复送达不得重复结算")
	cat_bar.queue_free()
	await tree.process_frame


func _complete_async_case(suite: CatBarTestSuite, failure_count_before: int, test_name: String) -> void:
	if suite.failures.size() == failure_count_before:
		suite.passed += 1
		print("PASS: %s" % test_name)
	else:
		suite.failed += 1
		print("FAIL: %s" % test_name)

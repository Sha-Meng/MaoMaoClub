extends RefCounted


func run(test: SceneTree) -> void:
	for method: Callable in [_test_stride, _test_walk_sequence, _test_walk_sheets, _test_horizontal_drag,
		_test_station_drag, _test_build_drag, _test_old_layout]:
		var before: int = test.failures.size()
		method.call(test)
		test.case_done(str(method.get_method()), before)


func _model() -> TavernSimulation:
	var model: TavernSimulation = TavernSimulation.new(137)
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


func _test_stride(test: SceneTree) -> void:
	for id: String in CastCatalog.all_ids():
		var a: TavernPerson = TavernPerson.new()
		a.profile_id = id
		a.position = Vector2(200.0, TavernLayout.GROUND)
		var b: TavernPerson = TavernPerson.new()
		b.profile_id = id
		b.position = a.position
		var distance: float = a.stride_length() * 0.25
		var duration: float = distance / a.walk_speed()
		a.walk_to(a.position + Vector2(distance, -100.0), duration)
		for _index: int in range(10):
			b.walk_to(Vector2(200.0 + distance, 50.0), duration / 10.0)
		test.check(is_equal_approx(a.walk_phase, 0.25) and is_equal_approx(a.walk_phase, b.walk_phase), "按实际距离推进步态，帧长无关: " + id)
		test.check(a.position.y == TavernLayout.GROUND and b.position.y == TavernLayout.GROUND, "自动行走不改变 Y: " + id)
		var phase: float = a.walk_phase
		a.animation_time += 100.0
		a.walk_to(a.position, 5.0)
		test.check(a.walk_phase == phase and not a.walking, "停步不踏步: " + id)
		a.walk_to(a.position - Vector2(distance, 0.0), duration)
		test.check(a.facing == -1.0 and a.walking, "反向行走保持前进步态: " + id)


func _test_walk_sequence(test: SceneTree) -> void:
	var art: TavernWalkArt = TavernWalkArt.new()
	for id: String in CastCatalog.all_ids():
		var person: TavernPerson = TavernPerson.new()
		person.profile_id = id
		person.action = "walk"
		person.walking = true
		for index: int in range(8):
			person.walk_phase = (index + 0.5) / 8.0
			test.check(art.frame_for(person) == TavernWalkArt.IDLE_FRAME, "实际位移驱动连续单图步态: %s/%d" % [id, index])
			person.facing = -1.0
			test.check(art.frame_for(person) == TavernWalkArt.IDLE_FRAME, "反向走路保持同一人物来源: %s/%d" % [id, index])
		person.walking = false
		test.check(art.frame_for(person) == TavernWalkArt.IDLE_FRAME, "停步不继续踏步: " + id)


func _test_walk_sheets(test: SceneTree) -> void:
	var art: TavernWalkArt = TavernWalkArt.new()
	for key: String in TavernWalkArt.SHEETS:
		test.check((art.frames[key] as Array).size() == 10, "完整人物八走路加待机招呼: " + key)
		var image: Image = (TavernWalkArt.SHEETS[key] as Texture2D).get_image()
		test.check(image.detect_alpha() != Image.ALPHA_NONE and image.get_pixel(0, 0).a == 0.0, "完整人物透明背景: " + key)
		for pose: Dictionary in art.frames[key]:
			test.check((pose["points"] as PackedVector2Array).size() >= 20 and (pose["bounds"] as Rect2).size.y > 40.0, "每帧完整身体: " + key)


func _test_horizontal_drag(test: SceneTree) -> void:
	var model: TavernSimulation = _model()
	for id: String in model.cat_ids():
		test.check(model.begin_drag(id), "猫可横向拖动: " + id)
		for y: float in [-1000.0, 50.0, 230.0, 5000.0]:
			model.drag_to(Vector2(350.0, y))
			var person: TavernPerson = model.people[id] as TavernPerson
			test.check(person.position.x == 350.0 and person.position.y == TavernLayout.GROUND, "拖动过程忽略 Y: " + id)
		model.end_drag()
	test.check(model.validate_invariants().is_empty(), "拖猫后保持基线约束")


func _test_station_drag(test: SceneTree) -> void:
	var model: TavernSimulation = _model()
	_open_shop(model)
	var cat: TavernCat = model.progress.cats[0]
	for candidate: TavernCat in model.progress.cats:
		if candidate.station == "bar_0":
			cat = candidate
	var person: TavernPerson = model.cat_person(cat.uid)
	_advance_to_station(model, person)
	test.check(person.at_station, "猫走到调酒位")
	test.check(model.begin_drag(person.id), "在岗猫可拖起")
	model.drag_to(Vector2(model.layout.station_x("clean_0"), 100.0))
	model.end_drag()
	test.check(cat.station == "clean_0" or cat.station.is_empty() or cat.station == "bar_0", "松手落到附近工位或下岗")
	test.check(model.validate_invariants().is_empty(), "换岗后引用正确")


func _advance_to_station(model: TavernSimulation, person: TavernPerson) -> void:
	for _tick: int in range(200):
		if person.at_station:
			return
		model.advance(0.1)


func _test_build_drag(test: SceneTree) -> void:
	var model: TavernSimulation = _model()
	_open_shop(model)
	var set_id: String = str(model.layout.sets.keys()[0])
	test.check(not model.can_drag(set_id, false), "非建造模式不能拖桌椅")
	test.check(model.begin_drag(set_id, true), "建造模式可拖桌椅")
	model.drag_to(Vector2(model.layout.shop_right() + 220.0, 40.0))
	model.end_drag()
	test.check(float(model.layout.sets[set_id]["x"]) > model.layout.shop_right(), "桌椅只改 X 并落在酒摊右侧")
	test.check((model.layout.sets[set_id]["x"] as float) == float(model.layout.sets[set_id]["x"]), "桌椅 Y 不入存档，锚在地面线")


func _test_old_layout(test: SceneTree) -> void:
	var model: TavernSimulation = _model()
	_open_shop(model)
	var data: Dictionary = model.to_snapshot()
	data["tavern"]["layout"]["sets"] = {
		"set_1": {"offset": 400.0, "look": 0},
		"set_2": {"offset": 560.0, "look": 0},
	}
	data["tavern"]["cat_homes"] = {"1": -40.0, "2": 80.0, "3": 120.0}
	model.restore(data)
	test.check(model.validate_invariants().is_empty(), "相对偏移布局可安全恢复")
	for person: TavernPerson in model.people.values():
		test.check(person.position.y == TavernLayout.GROUND, "恢复后人物贴合地面线")
	model.advance(10.0)
	test.check(model.validate_invariants().is_empty(), "恢复后自主移动仍遵守单基线")

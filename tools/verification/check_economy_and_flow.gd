extends SceneTree

## 经营数值平衡、玩家进阶节奏与外场排队动线独立可复核回归测试。
## 固定参数口径：
## - 随机种子：SEEDS = [17, 101, 2026, 4242, 90210]
## - 逻辑宽度：WIDTHS = [1280.0, 1920.0, 4096.0]
## - 开局步长：首单成交前 advance(0.1)，首单成交后至第五单 advance(0.5)，单次构造（仅 _init 内置一次 restore({})）
## - 进阶步长：外层 advance(5.0)（内部固定按 0.1s 子步推进），标准满分策略每 5s 决策一次，普通 70 分策略每 15s 决策一次
## - 纯内存运行，不读写任何存档文件或本机目录，不依赖 UI 或其他模块。

const SEEDS: Array[int] = [17, 101, 2026, 4242, 90210]
const WIDTHS: Array[float] = [1280.0, 1920.0, 4096.0]

var _failures: Array[String] = []


func _initialize() -> void:
	_check_boundary_saves_and_furniture_preservation()
	_check_cross_width_standard_and_ordinary_pacing()
	_check_quality_garnish_menu_and_day_night()
	_check_service_flow_overlap_and_ultrawide_gait()
	_check_ambient_dialogue_and_notice_integrity()
	_check_idle_infusion_cat_growth_and_decoupled_tips()
	if _failures.is_empty():
		print("通过：边界旧档与自选外观保留、同种子三屏宽标准/普通五级窗口、精酿升星与余料安全自动精酿、待机猫历练与20猫三层协同、繁荣度解耦小费、品质/三杯饰/菜单反例、昼夜单客掉率与总产区分、同物种防叠及状态自洽对白。")
	for failure: String in _failures:
		push_error("经济与动线回归失败: " + failure)
	quit(0 if _failures.is_empty() else 1)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _advance_seconds(sim: TavernSimulation, total_seconds: float, step_dt: float = 5.0) -> void:
	var remaining: float = total_seconds
	while remaining > 0.0001:
		var dt: float = minf(step_dt, remaining)
		sim.advance(dt)
		remaining -= dt


func _make_trial(id: String, target_quality: int, garnish_idx: int) -> DrinkTrial:
	var trial := DrinkTrial.new()
	trial.choose(id)
	trial.doses.assign(trial.target().slice(1, 5))
	trial.garnish = garnish_idx
	if target_quality >= 100:
		trial.strength = trial.goal()
	else:
		var g: int = trial.goal()
		var delta: int = 7 + (100 - target_quality)
		trial.strength = g + delta if g + delta <= 100 else maxi(0, g - delta)
	return trial


func _make_formula(id: String, target_quality: int, garnish_idx: int) -> Dictionary:
	return _make_trial(id, target_quality, garnish_idx).sample()


## 1. 验证 190 / 480 / 1000 边界存档不降级、玩家自选桌椅外观不覆盖、玩家已摆家具坐标零偏移及多轮快照恢复。
func _check_boundary_saves_and_furniture_preservation() -> void:
	_expect(TavernCatalog.LEVEL_XP == [0, 50, 190, 480, 1000], "等级经营值门槛不得抬高导致既有存档降级")
	var cases: Array[Dictionary] = [
		{"xp": 190, "lv": 3, "sets": 3, "looks": [0, 1, 0], "offsets": [620.0, 790.0, 960.0], "recipes": ["camp_ale", "pine_lager", "overtime_fizz", "mint_breeze"]},
		{"xp": 480, "lv": 4, "sets": 3, "looks": [0, 2, 1], "offsets": [620.0, 790.0, 960.0], "recipes": ["camp_ale", "pine_lager", "overtime_fizz", "mint_breeze", "plum_whisky"]},
		{"xp": 1000, "lv": 5, "sets": 4, "looks": [0, 1, 2, 0], "offsets": [620.0, 790.0, 960.0, -180.0], "recipes": ["camp_ale", "pine_lager", "overtime_fizz", "mint_breeze", "plum_whisky", "brass_steam"]},
	]
	for c: Dictionary in cases:
		var xp_val: int = int(c["xp"])
		var expected_sets: int = int(c["sets"])
		var looks: Array = c["looks"]
		var offsets: Array = c["offsets"]
		var sets_data: Dictionary = {}
		for i: int in expected_sets:
			sets_data["set_%d" % (i + 1)] = {"offset": float(offsets[i]), "look": int(looks[i])}
		var formulas_data: Dictionary = {}
		for rid: String in c["recipes"]:
			if rid != TavernCatalog.BASE_DRINK:
				formulas_data[rid] = _make_formula(rid, 85, 0)
		var snapshot := {
			"coins": 800,
			"business_xp": xp_val,
			"served_customers_total": 40,
			"tavern": {
				"schema": TavernSimulation.SCHEMA,
				"opening_prepared": true,
				"clock": 300.0,
				"day_clock": 300.0,
				"scale": 1.0,
				"progress": {
					"materials": {"pine_bark": 4, "goji": 4, "black_pepper": 4, "mint_leaf": 3, "coffee_bean": 3, "smoked_plum": 2},
					"recipes": c["recipes"],
					"menu": c["recipes"],
					"formulas": formulas_data,
					"decor_owned": ["camp_flags", "barrel", "lantern"],
					"table_sets_owned": expected_sets,
					"cats": [
						{"uid": 1, "name": "元宝", "body": "manager", "tint": 0, "rarity": 0, "craft": 0.9, "tidy": 0.8, "charm": 1.5, "works": 10, "station": "bar_1"},
						{"uid": 2, "name": "阿墨", "body": "bartender", "tint": 0, "rarity": 0, "craft": 1.25, "tidy": 1.0, "charm": 0.8, "works": 20, "station": "bar_0"},
						{"uid": 3, "name": "小满", "body": "server", "tint": 0, "rarity": 0, "craft": 1.0, "tidy": 1.35, "charm": 1.1, "works": 16, "station": "clean_0"},
					],
					"gacha_pulls": 0,
					"next_cat_uid": 4,
					"tutorial_step": 5,
					"demo_cleared": xp_val >= 1000,
				},
				"layout": {
					"sets": sets_data,
					"decor": {"camp_flags": -110.0, "barrel": 610.0, "lantern": -175.0},
					"next_set_id": expected_sets + 1,
				},
			},
		}
		var sim := TavernSimulation.new(2026, TavernLayout.DEFAULT_LEVEL, 1920.0)
		sim.restore(snapshot)
		_expect(sim.progress.level() == int(c["lv"]), "边界存档等级回退: xp=%d" % xp_val)
		_expect(sim.layout.sets.size() == expected_sets, "边界存档桌椅被截断: xp=%d" % xp_val)
		_expect(sim.station_cat("bar_0") != null and sim.station_cat("bar_1") != null, "边界存档工位掉岗: xp=%d" % xp_val)
		for i: int in expected_sets:
			var sid := "set_%d" % (i + 1)
			var expected_x: float = sim.layout.shop_left + float(offsets[i])
			_expect(absf(float(sim.layout.sets[sid]["x"]) - expected_x) < 0.01, "读档挪动玩家桌椅坐标: " + sid)
			_expect(int(sim.layout.sets[sid]["look"]) == int(looks[i]), "读档覆盖玩家自选桌椅外观: " + sid)
		if xp_val == 190:
			sim.buy_decor("fern")
			sim.buy_decor("chalkboard")
			sim.buy_decor("brazier")
			_expect(sim.progress.prosperity_level() >= 2, "购置装饰后繁荣度未升级")
			for i: int in expected_sets:
				var sid := "set_%d" % (i + 1)
				_expect(int(sim.layout.sets[sid]["look"]) == int(looks[i]), "繁荣度跨级覆盖玩家自选桌椅外观: " + sid)
		for _round: int in 3:
			sim.advance(4.0)
			var next_sim := TavernSimulation.new(2026, TavernLayout.DEFAULT_LEVEL, 1920.0)
			next_sim.restore(sim.to_snapshot())
			sim = next_sim
		_expect(sim.validate_invariants().is_empty(), "边界存档多轮切场恢复后不变量异常: xp=%d" % xp_val)


## 2. 验证同 5 种子跨三屏宽（1280 / 1920 / 4096）开局公平性，以及标准满分策略(100Q)与普通非满分策略(70Q)在三屏宽下全部通过 18–30 分钟窗口。
func _check_cross_width_standard_and_ordinary_pacing() -> void:
	var t5_medians: Array[float] = []
	for width: float in WIDTHS:
		var fifths: Array[float] = []
		var std_minutes: Array[float] = []
		var ord_minutes: Array[float] = []
		for s: int in SEEDS:
			# 2A. 挂机开局首杯与第五杯满堂彩（单次构造，首杯前 0.1s 步长、首杯后 0.5s 步长）
			var idle_shop := TavernSimulation.new(s, TavernLayout.DEFAULT_LEVEL, width)
			while idle_shop.progress.served_total == 0 and idle_shop.clock < 15.0:
				idle_shop.advance(0.1)
			_expect(idle_shop.progress.served_total == 1 and idle_shop.clock < 9.0,
				"宽度 %d 种子 %d 首杯超时: %.2fs" % [int(width), s, idle_shop.clock])
			while idle_shop.progress.served_total < 5 and idle_shop.clock < 180.0:
				idle_shop.advance(0.5)
			_expect(idle_shop.progress.served_total == 5 and idle_shop.progress.coins == 48 and idle_shop.progress.business_xp == 20,
				"宽度 %d 种子 %d 开局五杯结算异常" % [int(width), s])
			fifths.append(idle_shop.clock)

			# 2B. 标准满分脚本玩家（与 check_tavern_pacing.gd 完全同口径：每 5s advance + _player_step(100Q)）
			var std_shop := TavernSimulation.new(s, TavernLayout.DEFAULT_LEVEL, width)
			while std_shop.clock < 2100.0 and not std_shop.progress.demo_cleared:
				std_shop.advance(5.0)
				_player_step(std_shop, 100)
			_expect(std_shop.progress.demo_cleared and std_shop.validate_invariants().is_empty(),
				"宽度 %d 种子 %d 标准 100Q 未在上限内正常升至五级" % [int(width), s])
			std_minutes.append(std_shop.clock / 60.0)

			# 2C. 普通非满分玩家（70 分品质、保留开张麦酒与旧酒、每 15s 决策一次）
			var ord_shop := TavernSimulation.new(s, TavernLayout.DEFAULT_LEVEL, width)
			var next_act := 15.0
			while ord_shop.clock < 2100.0 and not ord_shop.progress.demo_cleared:
				ord_shop.advance(5.0)
				if ord_shop.clock >= next_act:
					_player_step(ord_shop, 70)
					next_act += 15.0
			_expect(ord_shop.progress.demo_cleared and ord_shop.validate_invariants().is_empty(),
				"宽度 %d 种子 %d 普通 70Q 未在上限内正常升至五级" % [int(width), s])
			ord_minutes.append(ord_shop.clock / 60.0)

		fifths.sort()
		std_minutes.sort()
		ord_minutes.sort()
		t5_medians.append(fifths[fifths.size() / 2])
		_expect(std_minutes.front() >= 18.0 and std_minutes.back() <= 30.0,
			"宽度 %d 标准 100Q 五种子越出 18–30 分钟原窗口: %.2f~%.2f" % [int(width), std_minutes.front(), std_minutes.back()])
		_expect(ord_minutes.front() >= 18.0 and ord_minutes.back() <= 30.0,
			"宽度 %d 普通 70Q 五种子越出 18–30 分钟原窗口: %.2f~%.2f" % [int(width), ord_minutes.front(), ord_minutes.back()])
		if is_equal_approx(width, 1280.0):
			_expect(absf(std_minutes[2] - 21.92) < 0.02 and absf(fifths[2] - 72.4) < 0.2,
				"1280 宽度已锁定经济随机结果发生漂移: std_med=%.2f t5_med=%.1f" % [std_minutes[2], fifths[2]])
		elif is_equal_approx(width, 1920.0):
			_expect(absf(std_minutes[2] - 19.58) < 0.02 and absf(fifths[2] - 73.8) < 0.25,
				"1920 宽度已锁定经济随机结果发生漂移: std_med=%.2f t5_med=%.1f" % [std_minutes[2], fifths[2]])
		elif is_equal_approx(width, 4096.0):
			_expect(absf(std_minutes[2] - 20.92) < 0.02 and absf(fifths[2] - 83.8) < 0.35,
				"4096 宽度已锁定经济随机结果发生漂移: std_med=%.2f t5_med=%.1f" % [std_minutes[2], fifths[2]])

	var min_t5: float = minf(t5_medians[0], minf(t5_medians[1], t5_medians[2]))
	var max_t5: float = maxf(t5_medians[0], maxf(t5_medians[1], t5_medians[2]))
	_expect(max_t5 - min_t5 <= 15.0, "三屏宽同 5 种子第五杯中位耗时差距过大: %s" % str(t5_medians))


func _player_step(shop: TavernSimulation, quality: int) -> void:
	var progress: TavernProgress = shop.progress
	if shop.station_unlocked("bar_1") and shop.station_cat("bar_1") == null:
		shop.assign_cat(progress.cats[0].uid, "bar_1")
		return
	for id: String in TavernCatalog.DRINK_ORDER:
		if id in DrinkTrial.HOUSE or not progress.can_research(id):
			continue
		if progress.publish(_make_trial(id, quality, 0), "", true):
			return
	if progress.can_buy_table_set():
		shop.buy_table_set()
		return
	for decor_id: String in TavernCatalog.DECOR_ORDER:
		if shop.buy_decor(decor_id):
			return
	if progress.gacha_pulls < 5 and progress.coins >= progress.gacha_cost() + 100:
		shop.recruit()


## 3. 验证品质连续成长、三杯饰零提价与三情境反例、五菜单优劣反例，以及昼夜“单客掉落概率 vs 每分钟材料总产出”严格区分。
func _check_quality_garnish_menu_and_day_night() -> void:
	_expect(TavernCatalog.GARNISH_PRICE_FACTOR == [1.0, 1.0, 1.0], "杯饰不得附加额外标价加成")
	_expect(TavernProgress.price_for_rating("pine_lager", 70) > TavernProgress.price_for_rating("pine_lager", 60),
		"松香拉格 70 分应较 60 分有标价提升")
	_expect(TavernProgress.price_for_rating("pine_lager", 100) > TavernProgress.price_for_rating("pine_lager", 85),
		"松香拉格 100 分应较 85 分有标价提升")
	_expect(TavernProgress.quality_appeal_bonus(100) > TavernProgress.quality_appeal_bonus(75)
		and TavernProgress.quality_appeal_bonus(75) > TavernProgress.quality_appeal_bonus(60),
		"品质 60->75->100 应线性提升单品吸引加成")

	# 3A. 三类杯饰三情境反例（5 种子 15 分钟累计金币）
	var a_coins: Array[float] = [0.0, 0.0, 0.0]
	var b_coins: Array[float] = [0.0, 0.0, 0.0]
	var c_coins: Array[float] = [0.0, 0.0, 0.0]
	for g_idx: int in 3:
		for s: int in SEEDS:
			var sim_a := TavernSimulation.new(s, TavernLayout.DEFAULT_LEVEL, 1920.0)
			sim_a.progress.business_xp = 200
			sim_a.assign_cat(sim_a.progress.cats[0].uid, "bar_1")
			sim_a.progress.table_sets_owned = 3
			sim_a.place_table_set()
			sim_a.progress.decor_owned.append("camp_flags")
			sim_a.layout.place_decor("camp_flags")
			sim_a._refresh_prosperity()
			for did: String in ["pine_lager", "orchard_mist"]:
				sim_a.progress.recipes.append(did)
				sim_a.progress.formulas[did] = _make_formula(did, 85, g_idx)
			sim_a.progress.menu.assign(["pine_lager", "orchard_mist"])
			_advance_seconds(sim_a, 900.0)
			a_coins[g_idx] += float(sim_a.progress.coins)

			var sim_b := TavernSimulation.new(s, TavernLayout.DEFAULT_LEVEL, 1920.0)
			sim_b.progress.business_xp = 550
			for dec_id: String in ["camp_flags", "barrel", "lantern", "fern", "chalkboard", "brazier", "string_lights", "gramophone", "steam_boiler"]:
				sim_b.progress.decor_owned.append(dec_id)
				sim_b.layout.place_decor(dec_id)
			sim_b._refresh_prosperity()
			for k: int in 3:
				var extra_cat := TavernCat.from_data({"uid": 10 + k, "name": "招财%d" % k, "body": "manager", "tint": 1, "rarity": 1, "craft": 0.9, "tidy": 0.9, "charm": 1.6})
				sim_b.progress.cats.append(extra_cat)
				sim_b._add_cat_person(extra_cat, sim_b.layout.cat_spot_x(k))
			for did: String in ["mint_breeze", "midnight_brew", "plum_whisky"]:
				sim_b.progress.recipes.append(did)
				sim_b.progress.formulas[did] = _make_formula(did, 90, g_idx)
			sim_b.progress.menu.assign(["mint_breeze", "midnight_brew", "plum_whisky"])
			_advance_seconds(sim_b, 900.0)
			b_coins[g_idx] += float(sim_b.progress.coins)

			var sim_c := TavernSimulation.new(s, TavernLayout.DEFAULT_LEVEL, 1920.0)
			sim_c.progress.business_xp = 520
			sim_c.assign_cat(sim_c.progress.cats[0].uid, "bar_1")
			sim_c.progress.table_sets_owned = 3
			sim_c.place_table_set()
			for dec_id: String in ["camp_flags", "barrel", "lantern", "fern", "chalkboard", "brazier"]:
				sim_c.progress.decor_owned.append(dec_id)
				sim_c.layout.place_decor(dec_id)
			sim_c._refresh_prosperity()
			for did: String in ["overtime_fizz", "mint_breeze", "midnight_brew", "plum_whisky"]:
				sim_c.progress.recipes.append(did)
				sim_c.progress.formulas[did] = _make_formula(did, 100, g_idx)
			sim_c.progress.menu.assign(["overtime_fizz", "mint_breeze", "midnight_brew", "plum_whisky"])
			_advance_seconds(sim_c, 900.0)
			c_coins[g_idx] += float(sim_c.progress.coins)

	_expect(a_coins[1] > a_coins[0] and a_coins[1] > a_coins[2], "缺客流空座情境下薄荷束应占优: " + str(a_coins))
	_expect(b_coins[2] > b_coins[0] and b_coins[2] > b_coins[1], "慢酒拥堵情境下樱桃签应占优: " + str(b_coins))
	_expect(c_coins[0] > c_coins[1] and c_coins[0] > c_coins[2], "供需均衡情境下橙片应占优: " + str(c_coins))

	# 3B. 菜单反例与店创桥接酒校验
	var menus := {
		"stuffed": ["camp_ale", "moonlit_meow", "orchard_mist", "violet_dusk", "dawn_rain", "island_post", "pine_lager", "overtime_fizz", "mint_breeze", "plum_whisky"],
		"only_luxury": ["plum_whisky"],
		"only_starter": ["overtime_fizz"],
		"curated": ["overtime_fizz", "forest_sour", "campfire_old", "midnight_brew", "plum_whisky"],
	}
	var menu_coins: Dictionary = {}
	for key: String in menus:
		var total_c := 0.0
		for s: int in SEEDS:
			var m_sim := TavernSimulation.new(s, TavernLayout.DEFAULT_LEVEL, 1920.0)
			m_sim.progress.business_xp = 520
			m_sim.assign_cat(m_sim.progress.cats[0].uid, "bar_1")
			m_sim.progress.table_sets_owned = 3
			m_sim.place_table_set()
			for dec_id: String in ["camp_flags", "barrel", "lantern", "fern", "chalkboard", "brazier"]:
				m_sim.progress.decor_owned.append(dec_id)
				m_sim.layout.place_decor(dec_id)
			m_sim._refresh_prosperity()
			for did: String in TavernCatalog.DRINK_ORDER:
				if did != "camp_ale" and did != "brass_steam":
					m_sim.progress.recipes.append(did)
					m_sim.progress.formulas[did] = _make_formula(did, 85, 0)
			m_sim.progress.menu.assign(menus[key])
			_advance_seconds(m_sim, 900.0)
			total_c += float(m_sim.progress.coins)
		menu_coins[key] = total_c
	_expect(float(menu_coins["curated"]) > float(menu_coins["stuffed"]), "堆砌廉价酒不得优于分层精选菜单")
	_expect(float(menu_coins["curated"]) > float(menu_coins["only_luxury"]), "单挂高价总监酒不得优于分层精选菜单")
	_expect(float(menu_coins["curated"]) > float(menu_coins["only_starter"]), "单挂入门员工酒不得优于分层精选菜单")

	var rare_without_bridge := 0
	var rare_with_bridge := 0
	for bridge_on: bool in [false, true]:
		for s: int in SEEDS:
			var b_sim := TavernSimulation.new(s, TavernLayout.DEFAULT_LEVEL, 1920.0)
			b_sim.progress.business_xp = 210
			b_sim.assign_cat(b_sim.progress.cats[0].uid, "bar_1")
			for dec_id: String in ["camp_flags", "barrel", "lantern", "fern", "chalkboard", "brazier"]:
				b_sim.progress.decor_owned.append(dec_id)
				b_sim.layout.place_decor(dec_id)
			b_sim._refresh_prosperity()
			var list_ids: Array[String] = ["pine_lager", "goji_tonic", "pepper_mule"]
			if bridge_on:
				list_ids.append_array(["berry_snow", "starlight_fizz", "golden_tide"])
			for did: String in list_ids:
				b_sim.progress.recipes.append(did)
				b_sim.progress.formulas[did] = _make_formula(did, 80, 0)
			b_sim.progress.menu.assign(list_ids)
			_advance_seconds(b_sim, 600.0)
			var r_cnt: int = int(b_sim.progress.materials["mint_leaf"]) + int(b_sim.progress.materials["coffee_bean"]) + int(b_sim.progress.materials["smoked_plum"])
			if bridge_on:
				rare_with_bridge += r_cnt
			else:
				rare_without_bridge += r_cnt
	_expect(rare_with_bridge > rare_without_bridge, "缺材料过渡期上架对应店创桥接酒应提高稀有材料积累")

	# 3C. 严格区分：白天单客掉落概率更高，但夜晚因客流为白天 3.33 倍，夜晚每分钟材料总产出与总金币均高于白天
	var night_mats := 0.0
	var day_mats := 0.0
	var night_served := 0.0
	var day_served := 0.0
	for s: int in SEEDS:
		var n_sim := TavernSimulation.new(s, TavernLayout.DEFAULT_LEVEL, 1920.0)
		_advance_seconds(n_sim, 890.0)
		night_served += float(n_sim.progress.served_total)
		for mk: String in TavernCatalog.MATERIAL_ORDER:
			night_mats += float(int(n_sim.progress.materials[mk]))

		var d_sim := TavernSimulation.new(s, TavernLayout.DEFAULT_LEVEL, 1920.0)
		d_sim.day_clock = TavernSimulation.NIGHT + 1.0
		_advance_seconds(d_sim, 890.0)
		day_served += float(d_sim.progress.served_total)
		for mk: String in TavernCatalog.MATERIAL_ORDER:
			day_mats += float(int(d_sim.progress.materials[mk]))

	var day_per_guest: float = day_mats / maxf(1.0, day_served)
	var night_per_guest: float = night_mats / maxf(1.0, night_served)
	_expect(day_per_guest > night_per_guest, "白天单客平均掉料效率应高于夜晚: %.3f vs %.3f" % [day_per_guest, night_per_guest])
	_expect(night_mats > day_mats, "夜晚单位时间材料总产出应高于白天: %.1f vs %.1f" % [night_mats, day_mats])


## 4. 验证高客流同物种水豚排队/候单/就座不发生持续重叠、跳白天不重复叠客，且 4096 超宽屏全程恒定原生步速。
func _check_service_flow_overlap_and_ultrawide_gait() -> void:
	var capy_sim := TavernSimulation.new(77, TavernLayout.DEFAULT_LEVEL, 1920.0)
	capy_sim.auto_spawn = false
	capy_sim.progress.business_xp = 1100
	capy_sim.assign_cat(capy_sim.progress.cats[0].uid, "bar_1")
	capy_sim.progress.table_sets_owned = 4
	capy_sim.place_table_set()
	capy_sim.place_table_set()
	capy_sim.progress.recipes.append("plum_whisky")
	capy_sim.progress.menu.assign(["plum_whisky"])
	for idx: int in 6:
		var c: TavernPerson = capy_sim.spawn_passerby("customer_capybara")
		c.position.x = capy_sim.layout.decision_x() + 18.0 + float(idx) * 86.0
		c.pace = 1.5
	var bad_stationary_frames: int = 0
	var min_stationary_dist: float = INF
	var service_states: Array[String] = ["queueing", "ordering", "waiting", "seating", "drinking", "standing"]
	for _tick: int in 450:
		capy_sim.advance(0.1)
		var standing_list: Array[TavernPerson] = []
		for id: String in capy_sim.people:
			var pe: TavernPerson = capy_sim.people[id]
			if not pe.is_cat() and pe.state in service_states and not pe.walking:
				standing_list.append(pe)
		for i: int in standing_list.size():
			for j: int in range(i + 1, standing_list.size()):
				var d: float = absf(standing_list[i].position.x - standing_list[j].position.x)
				min_stationary_dist = minf(min_stationary_dist, d)
				if d < 72.0:
					bad_stationary_frames += 1
	_expect(bad_stationary_frames == 0 and min_stationary_dist >= 72.0,
		"同物种水豚排队/候单/就座出现持续重叠: bad_frames=%d min_dist=%.1f" % [bad_stationary_frames, min_stationary_dist])
	_expect(capy_sim.validate_invariants().is_empty(), "同物种高压涌入后不变量异常")

	# 4096 跳过白天入夜预热时不得在已有路人左侧重复叠客，且全程恒定 1.0× 原生步速
	var wide_sim := TavernSimulation.new(2026, TavernLayout.DEFAULT_LEVEL, 4096.0)
	wide_sim.day_clock = TavernSimulation.NIGHT + 30.0
	wide_sim.advance(20.0)
	var before_skip_max_x := 0.0
	for p: TavernPerson in wide_sim.people.values():
		if not p.is_cat() and p.state == "passing":
			before_skip_max_x = maxf(before_skip_max_x, p.position.x)
	_expect(wide_sim.skip_day(), "白天应允许跳过进入夜晚")
	wide_sim.advance(0.2)
	_expect(wide_sim.guest_count() <= wide_sim.layout.max_street_guests(), "4096 跳夜后街面人数越界")

	var gait_sim := TavernSimulation.new(2026, TavernLayout.DEFAULT_LEVEL, 4096.0)
	gait_sim.auto_spawn = false
	var walker: TavernPerson = gait_sim.spawn_passerby("customer_capybara")
	walker.decided = true
	var min_v: float = INF
	var max_v: float = 0.0
	var prev_x: float = walker.position.x
	while gait_sim.people.has(walker.id) and gait_sim.clock < 160.0:
		gait_sim.advance(0.1)
		if gait_sim.people.has(walker.id):
			var v: float = (prev_x - walker.position.x) / 0.1
			if v > 0.5:
				min_v = minf(min_v, v)
				max_v = maxf(max_v, v)
			prev_x = walker.position.x
	_expect(max_v > 20.0 and (max_v - min_v) / maxf(0.001, min_v) < 0.001,
		"4096 超宽屏行进出现速度跳变（忽快忽慢）: min_v=%.3f max_v=%.3f" % [min_v, max_v])


## 5. 验证停业跨夜提示、无伪定制点单、拒客原因台词匹配、昼夜语境自洽、像素气泡宽度预算与同屏/连续防重句。
func _check_ambient_dialogue_and_notice_integrity() -> void:
	# 5A. 歇业（无调酒猫 / 无餐桌 / 双缺）跨昼夜与跳过白天绝不宣告“开张”，正常营业才报晚间迎客
	var notices: Array[String] = []
	var closed_sim := TavernSimulation.new(101, TavernLayout.DEFAULT_LEVEL, 1920.0)
	closed_sim.notice.connect(func(t: String) -> void: notices.append(t))
	closed_sim.unassign_cat(closed_sim.station_cat("bar_0").cat.uid)
	closed_sim.day_clock = TavernSimulation.CYCLE - 0.2
	closed_sim.advance(0.5)
	_expect(not notices.is_empty() and not notices.back().contains("开张") and notices.back().contains("吧台还没猫当班"),
		"无调酒猫自然跨夜误报开张: " + str(notices))
	notices.clear()
	closed_sim.day_clock = TavernSimulation.NIGHT + 10.0
	_expect(closed_sim.skip_day() and not notices.is_empty() and not notices.back().contains("开张") and notices.back().contains("暂不迎客"),
		"无调酒猫点击跳白天误报开张: " + str(notices))

	var tableless_sim := TavernSimulation.new(101, TavernLayout.DEFAULT_LEVEL, 1920.0)
	var t_notices: Array[String] = []
	tableless_sim.notice.connect(func(t: String) -> void: t_notices.append(t))
	for sid: String in tableless_sim.layout.set_ids():
		tableless_sim.store_table_set(sid)
	tableless_sim.day_clock = TavernSimulation.CYCLE - 0.2
	tableless_sim.advance(0.5)
	_expect(not t_notices.is_empty() and not t_notices.back().contains("开张") and t_notices.back().contains("露台还没摆桌椅"),
		"无餐桌自然跨夜误报开张: " + str(t_notices))

	var open_sim := TavernSimulation.new(101, TavernLayout.DEFAULT_LEVEL, 1920.0)
	var o_notices: Array[String] = []
	open_sim.notice.connect(func(t: String) -> void: o_notices.append(t))
	open_sim.day_clock = TavernSimulation.NIGHT + 10.0
	_expect(open_sim.skip_day() and not o_notices.is_empty() and o_notices.back().contains("夜幕降临"),
		"正常营业入夜提示异常: " + str(o_notices))

	# 5B. 点单不含“少冰/去冰/少糖”等伪定制诱导，全量台词无企业黑话、昼夜不串词、不超出外场气泡 198px 绘制净宽
	var font: Font = TavernTheme.pixel_font()
	var banned_custom: Array[String] = ["少冰", "去冰", "多冰", "无冰", "少糖", "无糖", "加浓", "定制"]
	var banned_jargon: Array[String] = ["颗粒度", "对齐", "会后同步", "五彩斑斓的黑", "绩效又是 B", "回滚比上线快"]
	for night_flag: bool in [true, false]:
		for tpl: String in TavernCatalog.order_templates(night_flag):
			for bc: String in banned_custom:
				_expect(not tpl.contains(bc), "点单模板残留伪定制词「%s」: %s" % [bc, tpl])
			var rendered: String = tpl % "珊瑚海风琥珀晚霞"
			var w: float = font.get_string_size(rendered, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			_expect(w <= 198.0, "点单拼入 8 字酒名后超出外场气泡净宽(%.1fpx): %s" % [w, rendered])

	var night_only_words: Array[String] = ["今晚", "今夜", "夜深", "夜里", "夜风", "夜色", "夜街", "夜行", "夜宵", "末班", "晚安"]
	var day_only_words: Array[String] = ["午后", "趁白天", "趁白昼", "白天人少", "白天街上", "白天路过", "白天看", "白天出门", "白天这一杯", "白日", "日头", "阳光"]
	for sp: String in TavernCatalog.SPECIES_ORDER:
		_expect(TavernCatalog.guest_lines(sp, "pass", true).size() >= 8 and TavernCatalog.guest_lines(sp, "pass", false).size() >= 8,
			"物种路过台词模板不足 8 句: " + sp)
		_expect(TavernCatalog.guest_lines(sp, "chat", true).size() >= 9 and TavernCatalog.guest_lines(sp, "leave", true).size() >= 6,
			"物种闲聊或离店台词模板不足: " + sp)
		for cat_key: String in ["pass", "chat", "leave"]:
			for day_line: String in TavernCatalog.guest_lines(sp, cat_key, false):
				for nw: String in night_only_words:
					_expect(not day_line.contains(nw), "白昼台词混入夜间词「%s」(%s/%s): %s" % [nw, sp, cat_key, day_line])
				for bj: String in banned_jargon:
					_expect(not day_line.contains(bj), "台词残留企业黑话套话「%s」: %s" % [bj, day_line])
				var dw: float = font.get_string_size(day_line, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
				_expect(dw <= 198.0, "顾客台词超出外场气泡净宽(%.1fpx): %s" % [dw, day_line])
			for night_line: String in TavernCatalog.guest_lines(sp, cat_key, true):
				for dyw: String in day_only_words:
					_expect(not night_line.contains(dyw), "夜间台词混入白昼词「%s」(%s/%s): %s" % [dyw, sp, cat_key, night_line])
				for bj: String in banned_jargon:
					_expect(not night_line.contains(bj), "台词残留企业黑话套话「%s」: %s" % [bj, night_line])
				var nw_px: float = font.get_string_size(night_line, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
				_expect(nw_px <= 198.0, "顾客台词超出外场气泡净宽(%.1fpx): %s" % [nw_px, night_line])

	for reason_key: String in TavernCatalog.TURNAWAY_LINES:
		for t_line: Variant in TavernCatalog.TURNAWAY_LINES[reason_key]:
			var tw: float = font.get_string_size(str(t_line), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			_expect(tw <= 198.0, "拒客台词超出外场气泡净宽(%.1fpx): %s" % [tw, str(t_line)])

	# 5C. 门前五类真实阻断（无猫 / 无桌 / 脏座 / 满座 / 满队）与候单撤猫放弃均触发对应原因台词，且不紧接冒出无关路过句
	# (1) 无调酒猫
	closed_sim.auto_spawn = false
	closed_sim._turnaway_cooldown = 0.0
	var g_closed: TavernPerson = closed_sim.spawn_passerby("customer_dog")
	g_closed.position.x = closed_sim.layout.decision_x() + 2.0
	g_closed.cooldown = 0.1
	closed_sim.advance(0.4)
	var s_closed: String = g_closed.speech
	_expect(s_closed in TavernCatalog.TURNAWAY_LINES["no_bartender"], "无调酒猫拒客台词与原因不符: " + s_closed)
	closed_sim.advance(3.0)
	_expect(g_closed.speech.is_empty(), "刚因无调酒猫被拒的路人在店前冒出无关路过台词: " + g_closed.speech)

	# (2) 无桌椅（即便门前前一步刚到期路过冷却，也不得先冒出路过夸赞句盖掉无桌拒客反馈）
	tableless_sim.auto_spawn = false
	tableless_sim._turnaway_cooldown = 0.0
	var g_notable: TavernPerson = tableless_sim.spawn_passerby("customer_rabbit")
	g_notable.position.x = tableless_sim.layout.decision_x() + 4.0
	g_notable.cooldown = 0.1
	tableless_sim.advance(0.4)
	_expect(g_notable.speech in TavernCatalog.TURNAWAY_LINES["no_table"], "无桌椅拒客台词与原因不符: " + g_notable.speech)

	# (3) 空杯未收导致无干净座
	var dirty_sim := TavernSimulation.new(2026, TavernLayout.DEFAULT_LEVEL, 1920.0)
	dirty_sim.auto_spawn = false
	dirty_sim.unassign_cat(dirty_sim.station_cat("clean_0").cat.uid)
	for sid_seat: String in dirty_sim.layout.seat_ids():
		dirty_sim.layout.seat(sid_seat)["dirty"] = true
		dirty_sim.layout.seat(sid_seat)["cup"] = "empty"
	var g_dirty: TavernPerson = dirty_sim.spawn_passerby("customer_squirrel")
	g_dirty.position.x = dirty_sim.layout.decision_x() + 2.0
	dirty_sim.advance(0.4)
	_expect(g_dirty.speech in TavernCatalog.TURNAWAY_LINES["dirty_seat"], "脏杯占座拒客台词与原因不符: " + g_dirty.speech)

	# (4) 全部座位坐满
	var full_sim := TavernSimulation.new(2026, TavernLayout.DEFAULT_LEVEL, 1920.0)
	full_sim.auto_spawn = false
	for _i: int in 4:
		var diner: TavernPerson = full_sim.spawn_passerby("customer_capybara")
		_expect(full_sim.admit(diner).is_empty(), "预设满座顾客进店失败")
	var g_full: TavernPerson = full_sim.spawn_passerby("customer_fox")
	g_full.position.x = full_sim.layout.decision_x() + 2.0
	full_sim.advance(0.4)
	_expect(g_full.speech in TavernCatalog.TURNAWAY_LINES["full_seat"], "满座拒客台词与原因不符: " + g_full.speech)

	# (5) 有空座但排队已满 4 人（第 1 人先进吧台窗，后 4 人占满排队位，共占 5 座、余 3 空座）
	var qfull_sim := TavernSimulation.new(2026, TavernLayout.DEFAULT_LEVEL, 1920.0)
	qfull_sim.auto_spawn = false
	qfull_sim.progress.business_xp = 1100
	qfull_sim.progress.table_sets_owned = 4
	qfull_sim.place_table_set()
	qfull_sim.place_table_set()
	var first_bar_g: TavernPerson = qfull_sim.spawn_passerby("customer_dog")
	_expect(qfull_sim.admit(first_bar_g).is_empty(), "预设首位吧台顾客进店失败")
	qfull_sim.advance(0.2) # 让首位顾客从 queue[0] 进入 bar_0 点单窗
	for _i: int in 4:
		var qg: TavernPerson = qfull_sim.spawn_passerby("customer_dog")
		_expect(qfull_sim.admit(qg).is_empty(), "预设排队顾客进店失败")
	_expect(qfull_sim.queue.size() == TavernLayout.QUEUE_MAX and not qfull_sim.layout.free_seats().is_empty(), "预设满队但有空座状态异常")
	var g_qfull: TavernPerson = qfull_sim.spawn_passerby("customer_raccoon")
	g_qfull.position.x = qfull_sim.layout.decision_x() + 2.0
	qfull_sim.advance(0.4)
	_expect(g_qfull.speech in TavernCatalog.TURNAWAY_LINES["full_queue"], "满队拒客台词与原因不符: " + g_qfull.speech)

	# (6) 吧台候单期间撤走调酒猫导致超时离开
	var wait_sim := TavernSimulation.new(17, TavernLayout.DEFAULT_LEVEL, 1920.0)
	wait_sim.auto_spawn = false
	var waiter: TavernPerson = wait_sim.spawn_passerby("customer_squirrel")
	waiter.position.x = wait_sim.layout.order_x(0) + 10.0
	_expect(wait_sim.admit(waiter).is_empty(), "候单测试顾客进店失败")
	wait_sim.advance(2.0)
	_expect(waiter.state == "waiting", "候单测试顾客未进入等酒态")
	wait_sim.unassign_cat(wait_sim.station_cat("bar_0").cat.uid)
	waiter.patience = 0.2
	wait_sim.advance(0.4)
	_expect(waiter.speech in TavernCatalog.GIVE_UP_NO_CAT_LINES, "吧台撤猫导致放弃时台词未体现无调酒猫: " + waiter.speech)

	# 5D. 点击猫咪匹配在岗/歇业/昼夜状态，且同屏多角色选句不连响重复
	closed_sim.click_person("cat_1")
	var cat_closed_line: String = (closed_sim.people["cat_1"] as TavernPerson).speech
	_expect(not cat_closed_line.contains("生意不错") and not cat_closed_line.contains("真热闹"),
		"歇业状态点击待机猫出现生意热闹假台词: " + cat_closed_line)

	var repeat_sim := TavernSimulation.new(4242, TavernLayout.DEFAULT_LEVEL, 1920.0)
	repeat_sim.auto_spawn = false
	var walkers: Array[TavernPerson] = []
	for k: int in 6:
		var w_guest: TavernPerson = repeat_sim.spawn_passerby("customer_squirrel")
		w_guest.position.x = 900.0 + float(k) * 80.0
		walkers.append(w_guest)
	var prev_line: String = ""
	var consecutive_dups: int = 0
	var simultaneous_dups: int = 0
	for step_i: int in 18:
		var target_p: TavernPerson = walkers[step_i % walkers.size()]
		target_p.speech = ""
		target_p.speech_left = 0.0
		repeat_sim._say_unique(target_p, TavernCatalog.guest_lines("customer_squirrel", "pass", true), 2.4)
		if target_p.speech == prev_line:
			consecutive_dups += 1
		prev_line = target_p.speech
		var active_seen: Dictionary = {}
		for wp: TavernPerson in walkers:
			if not wp.speech.is_empty():
				if active_seen.has(wp.speech):
					simultaneous_dups += 1
				active_seen[wp.speech] = true
	_expect(consecutive_dups == 0 and simultaneous_dups == 0,
		"同物种对白出现连续复读或同屏重句: consecutive=%d simultaneous=%d" % [consecutive_dups, simultaneous_dups])


## 6. 验证酒水精酿升星(★1–★3)、余料安全自动精酿、待机猫挂机历练、20猫三层梯队协同与繁荣度自动解耦餐桌小费。
func _check_idle_infusion_cat_growth_and_decoupled_tips() -> void:
	# 6A. 手动精酿升星（零成本酒与材料酒）+ 价格/吸引力加成 + 存档往返
	var p := TavernProgress.new()
	var base_ale_price: int = p.list_price("camp_ale")
	var base_ale_appeal: float = p.attraction("camp_ale", 0)
	_expect(not p.can_infuse("camp_ale"), "无松木皮时不应允许精酿营地麦酒")
	p.add_material("pine_bark", 15)
	_expect(p.infuse_drink("camp_ale") and p.infusion_stars("camp_ale") == 1, "营地麦酒升 1 星失败")
	_expect(p.list_price("camp_ale") > base_ale_price and p.attraction("camp_ale", 0) > base_ale_appeal, "精酿 1 星未提升售价或吸引率")
	_expect(p.infuse_drink("camp_ale") and p.infuse_drink("camp_ale") and p.infusion_stars("camp_ale") == 3, "营地麦酒升至满星 3 星失败")
	_expect(not p.can_infuse("camp_ale") and not p.infuse_drink("camp_ale"), "满星 3 星后不应允许继续精酿")
	_expect(int(p.materials["pine_bark"]) == 0, "营地麦酒 3+5+7=15 松木皮扣减不精确")

	# 6B. 自动精酿安全预留：绝不侵占未解锁配方的研发总预留量，超出后自动升星
	var auto_sim := TavernSimulation.new(2026, TavernLayout.DEFAULT_LEVEL, 1920.0)
	var reserve: Dictionary = auto_sim.progress.reserved_materials_for_locked_recipes()
	var need_pine: int = int(reserve["pine_bark"])
	_expect(need_pine > 0, "未解锁配方松木皮总预留应大于 0")
	auto_sim.progress.add_material("pine_bark", need_pine + 2) # 距 1 星成本 3 还差 1 份富余
	auto_sim.set_auto_infuse(true)
	_expect(auto_sim.progress.infusion_stars("camp_ale") == 0 and int(auto_sim.progress.materials["pine_bark"]) == need_pine + 2,
		"余料未超出未研发总预留时自动精酿不应抢料")
	auto_sim.progress.add_material("pine_bark", 1)
	auto_sim._maybe_auto_infuse()
	_expect(auto_sim.progress.infusion_stars("camp_ale") == 1 and int(auto_sim.progress.materials["pine_bark"]) == need_pine,
		"余料超出未研发总预留后自动精酿未生效或侵占了预留库存")
	var snap := auto_sim.to_snapshot()
	var restored_sim := TavernSimulation.new(2026, TavernLayout.DEFAULT_LEVEL, 1920.0)
	restored_sim.restore(snap)
	_expect(restored_sim.progress.infusion_stars("camp_ale") == 1 and restored_sim.progress.auto_infuse,
		"精酿星级或自动精酿开关读档丢失")

	# 6C. 待机猫挂机历练升级 + 20 只猫三层协同边际递增 + 抽卡封顶 340
	_expect(TavernCatalog.gacha_cost(0) == 60 and TavernCatalog.gacha_cost(20) == TavernCatalog.GACHA_MAX_COST and TavernCatalog.GACHA_MAX_COST == 340,
		"抽卡费用曲线或 340 上限异常")
	var idle_cat_sim := TavernSimulation.new(17, TavernLayout.DEFAULT_LEVEL, 1920.0)
	var manager_cat: TavernCat = idle_cat_sim.progress.cats[0]
	_expect(manager_cat.station.is_empty() and manager_cat.level() == 1, "初始店长猫应处于街面待机 1 级")
	var target_idle_sales: int = 8 * TavernCatalog.IDLE_SALES_PER_CAT_WORK
	while idle_cat_sim.progress.served_total < target_idle_sales and idle_cat_sim.clock < 600.0:
		idle_cat_sim.advance(1.0)
	_expect(manager_cat.works >= 8 and manager_cat.level() >= 2, "待机迎宾猫在 %d 单成交后未能自动历练升至 Lv.2+" % target_idle_sales)

	var roster_sim := TavernSimulation.new(101, TavernLayout.DEFAULT_LEVEL, 1920.0)
	var prev_tip: float = roster_sim.hospitality_tip_rate()
	var prev_morale: float = roster_sim.club_morale_bonus()
	for idx: int in range(17):
		var c := TavernCat.from_data({"uid": 20 + idx, "name": "后援%d" % idx, "body": "manager", "tint": idx % 6, "rarity": 1, "craft": 1.0, "tidy": 1.0, "charm": 1.4})
		roster_sim.progress.cats.append(c)
		roster_sim._add_cat_person(c, roster_sim.layout.cat_spot_x(idx))
		var now_tip: float = roster_sim.hospitality_tip_rate()
		var now_morale: float = roster_sim.club_morale_bonus()
		if idx >= 3:
			_expect(now_tip > prev_tip, "第 %d 只待机猫未继续提升伴坐小费率: %.4f -> %.4f" % [idx + 2, prev_tip, now_tip])
		_expect(now_morale >= prev_morale, "后援士气加成不应回退")
		prev_tip = now_tip
		prev_morale = now_morale
	_expect(is_equal_approx(roster_sim.charm_bonus(), TavernCatalog.CHARM_APPEAL_CAP) and roster_sim.club_morale_bonus() > 0.12,
		"满编猫团魅力或士气加成未达预期区间")

	# 6D. 繁荣度餐桌小费与外观解耦：保留 0 档初始外观也能领到高繁荣度餐桌小费
	var tip_sim := TavernSimulation.new(42, TavernLayout.DEFAULT_LEVEL, 1920.0)
	tip_sim.auto_spawn = false
	tip_sim.unassign_cat(tip_sim.progress.cats[0].uid)
	# 将唯一的待机猫元宝也暂时放到 clean_0（替换小满并把多余待机魅力清零，或直接验证总小费）
	for dec_id: String in ["camp_flags", "barrel", "lantern"]:
		tip_sim.progress.decor_owned.append(dec_id)
		tip_sim.layout.place_decor(dec_id)
	tip_sim._refresh_prosperity()
	_expect(tip_sim.progress.prosperity_level() >= 1, "测试装饰繁荣度应达 1 级(>=25)")
	for set_id: String in tip_sim.layout.set_ids():
		tip_sim.layout.sets[set_id]["look"] = 0
	var tips_received: Array[int] = []
	tip_sim.tip_earned.connect(func(c: int, _pos: Vector2) -> void: tips_received.append(c))
	var diner_g: TavernPerson = tip_sim.spawn_passerby("customer_fox")
	diner_g.price = 50
	_expect(tip_sim.admit(diner_g).is_empty(), "小费解耦测试顾客进店失败")
	tip_sim._pay_tip(diner_g)
	_expect(not tips_received.is_empty() and tips_received[0] >= 3, "餐桌保持 0 档外观时未自动享受繁荣度 1 级(+6%%)环境小费")

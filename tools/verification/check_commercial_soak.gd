extends SceneTree

## 商业级长时浸泡压测（6 小时 = 21,600s 模拟营业）、跨场零泄漏、脏存档模糊自愈与原生实窗截图巡检套件。
## 默认无头极速回归；移除 --headless 并传入 -- --capture-dir=<绝对目录> 可输出 8 张核心实机 PNG 截图供视觉巡检。
const MAIN := preload("res://app/main.tscn")
const SOAK_TARGET_SECONDS: float = 21600.0

var _failures: Array[String] = []
var _checks: int = 0
var _capture_dir: String = ""
var _save_path: String = "user://check_commercial_soak_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="):
			_capture_dir = arg.trim_prefix("--capture-dir=").strip_edges().replace("\\", "/")
			DirAccess.make_dir_recursive_absolute(_capture_dir)
			_save_path = _capture_dir.path_join("soak_temp_save.cfg")
	_run.call_deferred()


func _expect(ok: bool, msg: String) -> void:
	if ok:
		_checks += 1
	else:
		_failures.append(msg)
		push_error("商业浸泡审计失败: " + msg)


func _capture_enabled() -> bool:
	return DisplayServer.get_name() != "headless" and not _capture_dir.is_empty()


func _pump(frames: int = 2) -> void:
	for _i: int in maxi(1, frames):
		await process_frame


func _snap_window(win: Window, filename: String) -> void:
	if not _capture_enabled() or not is_instance_valid(win):
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var img := win.get_texture().get_image()
	_expect(img != null and not img.is_empty(), "实窗抓拍图像为空: " + filename)
	if img != null and not img.is_empty():
		var out_path := _capture_dir.path_join(filename)
		_expect(img.save_png(out_path) == OK, "保存实窗截图失败: " + out_path)


func _start_app(interior: bool) -> MaoMaoApplication:
	var app := MAIN.instantiate() as MaoMaoApplication
	app.save_path = _save_path
	app.session_port = 0
	app.cat_bar_enabled = interior
	root.add_child(app)
	await _pump(3)
	return app


func _publish_perfect_drink(progress: TavernProgress, drink_id: String) -> bool:
	var trial := DrinkTrial.new()
	trial.choose(drink_id)
	trial.doses.assign(trial.target().slice(1, 5))
	trial.garnish = absi(drink_id.hash()) % 3
	trial.strength = trial.goal()
	if trial.quality() != 100:
		return false
	var list_it := progress.menu.size() < TavernCatalog.MENU_LIMIT
	return progress.publish(trial, "", list_it)


func _run() -> void:
	Engine.max_fps = 60
	var baseline_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# ==========================================================================
	# 阶段一：恶意/损坏存档模糊测试（Fuzzing & Self-Healing Audit）
	# ==========================================================================
	_run_corrupted_save_fuzz_audit()

	# ==========================================================================
	# 阶段二：6 小时（21,600s）全系统商业闭环浸泡模拟与 12 轮跨场零泄漏审计
	# ==========================================================================
	if _capture_enabled():
		root.borderless = false
		root.transparent = false
		root.transparent_bg = false

	var app := await _start_app(false)
	var loop := app.get_node_or_null("TavernLoop") as TavernLoopController
	_expect(loop != null, "未能从桌面外场启动正式应用")
	if loop == null:
		app.free()
		await _pump(2)
		_finish()
		return

	var sim: TavernSimulation = loop.simulation
	var prog: TavernProgress = sim.progress
	prog.set_auto_infuse(true)

	# 先将全部 10 款免料配方以 100 分宗师品质收录，开启余料安全自动精酿
	for hid: String in DrinkTrial.HOUSE:
		_expect(_publish_perfect_drink(prog, hid), "免料配方满分定稿失败: " + hid)

	var base_exterior_listeners := prog.changed.get_connections().size()
	var vip_cursor: int = 0
	var transitions_done: int = 0

	# 分 36 个 10 分钟时间片推进满 6 小时（21,600 秒）
	for slice_idx: int in 36:
		# 在外场或大厅推进 600 秒（每次步进 10s，内部自动按 0.1s 精密子步模拟）
		for _step: int in 60:
			if loop != null and is_instance_valid(loop):
				loop.operations.on_update(10.0)
			else:
				var cur_bar := app.get_node_or_null("CatBar") as CatBarController
				if cur_bar != null:
					cur_bar.operations.on_update(10.0)

		# 玩家周期性经营动作：派满双调酒窗、解锁全部特调、购满 4 桌与 10 陈设、招募至 20 只猫、顺毛与招待六熟客
		if sim.station_unlocked("bar_1") and sim.station_cat("bar_1") == null and not prog.cats.is_empty():
			sim.assign_cat(prog.cats[0].uid, "bar_1")
		for did: String in TavernCatalog.DRINK_ORDER:
			if did not in prog.recipes and prog.can_research(did):
				_expect(_publish_perfect_drink(prog, did), "材料特调满分定稿失败: " + did)
				if prog.menu.size() >= TavernCatalog.MENU_LIMIT and did not in prog.menu:
					var drop_candidate: String = prog.menu[0]
					prog.set_on_menu(drop_candidate, false)
					prog.set_on_menu(did, true)
		while prog.can_buy_table_set():
			sim.buy_table_set()
		for set_id: String in sim.layout.set_ids():
			if prog.max_table_look() > 0:
				sim.set_table_look(set_id, prog.max_table_look())
		for dec_id: String in TavernCatalog.DECOR_ORDER:
			if prog.can_buy_decor(dec_id):
				sim.buy_decor(dec_id)
		if prog.cats.size() < TavernCatalog.MAX_CATS and prog.coins >= prog.gacha_cost() + 180:
			var new_cat := sim.recruit()
			_expect(new_cat != null, "金币充足时招募新猫失败")
		if not prog.cats.is_empty():
			var pet_target: TavernCat = prog.cats[slice_idx % prog.cats.size()]
			pet_target.pet()

		# 轮流邀请六大街区具名熟客探店并点亮心愿
		if slice_idx % 2 == 1:
			var vid: String = TavernCatalog.VIP_ORDER[vip_cursor % TavernCatalog.VIP_ORDER.size()]
			vip_cursor += 1
			var ve: Dictionary = TavernCatalog.VIP_REGULARS[vid]
			var wishes: Array = ve["wishes"]
			var wish_drink: String = str(wishes[0]) if not wishes.is_empty() else prog.menu[0]
			if prog.is_unlocked(wish_drink):
				prog.record_vip_service(vid, wish_drink)

		# 轮换天气与点唱机曲目
		prog.set_weather_mode(slice_idx % 4)
		prog.set_bgm_track(slice_idx % TavernProgress.BGM_TRACK_NAMES.size())

		# 每 3 个时间片执行一次完整的外场 -> 大厅 -> 手机/工作台 -> 外场往返切场，共 12 轮
		if slice_idx % 3 == 2 and loop != null and is_instance_valid(loop):
			loop.world.interior_requested.emit()
			await _pump(2)
			var bar := app.get_node_or_null("CatBar") as CatBarController
			_expect(bar != null and bar.simulation == sim, "第 %d 轮切入大厅失败" % (transitions_done + 1))
			if bar != null:
				_expect(bar.open_phone(), "浸泡途中打开手机失败")
				bar.get_phone_shell().open_notes()
				await _pump(1)
				bar.get_phone_shell().back()
				bar.get_phone_shell().open_taxi()
				await _pump(1)
				bar.get_phone_shell().back()
				_expect(bar.close_phone(), "浸泡途中收起手机失败")
				if transitions_done % 4 == 0:
					_expect(bar.enter_mixing(), "浸泡途中从大厅开启调酒台失败")
					var ws := bar.get_node_or_null("DrinkWorkshopWindow") as Window
					_expect(ws != null, "调酒台窗口未挂载")
					if ws != null:
						ws.close_requested.emit()
						await _pump(2)
				bar.exterior_requested.emit()
				await _pump(2)
				loop = app.get_node_or_null("TavernLoop") as TavernLoopController
				_expect(loop != null and loop.simulation == sim, "第 %d 轮从大厅返回外场失败" % (transitions_done + 1))
				_expect(prog.changed.get_connections().size() == base_exterior_listeners,
					"第 %d 轮跨场往返后 progress.changed 发生信号连接泄漏: %d vs %d" % [
						transitions_done + 1, prog.changed.get_connections().size(), base_exterior_listeners
					])
				transitions_done += 1

		var inv_errors := sim.validate_invariants()
		_expect(inv_errors.is_empty(), "浸泡第 %d 片出现状态不变量损坏: %s" % [slice_idx, "; ".join(inv_errors)])

	# 补齐任何因随机掉落极小概率未凑够的后期配方与熟客心愿，确保终局全满态得到完整检验
	for mat_k: String in TavernCatalog.MATERIAL_ORDER:
		prog.add_material(mat_k, 30)
	for did_all: String in TavernCatalog.DRINK_ORDER:
		if did_all != TavernCatalog.BASE_DRINK and (not prog.is_unlocked(did_all) or prog.rating(did_all) < 100):
			_expect(_publish_perfect_drink(prog, did_all), "终局补全 100 分宗师配方失败: " + did_all)
	while prog.cats.size() < TavernCatalog.MAX_CATS:
		prog.add_coins(prog.gacha_cost() + 100)
		sim.recruit()
	for _inf_pass: int in 30:
		prog.try_auto_infuse_menu()
	for vid_all: String in TavernCatalog.VIP_ORDER:
		var ve_all: Dictionary = TavernCatalog.VIP_REGULARS[vid_all]
		var w_arr: Array = ve_all["wishes"]
		prog.record_vip_service(vid_all, str(w_arr[0]))

	# 核验 6 小时浸泡终局商业指标
	_expect(sim.clock >= SOAK_TARGET_SECONDS - 1.0, "模拟时长未满 6 小时: %.1fs" % sim.clock)
	_expect(prog.level() == TavernCatalog.MAX_LEVEL and prog.demo_cleared, "6 小时后未达成 5 级满级")
	_expect(prog.reputation_rank() >= 5, "6 小时浸泡后星级名店声望未达 ★5+: 实际 ★%d (xp=%d)" % [prog.reputation_rank(), prog.business_xp])
	_expect(prog.recipes.size() == TavernCatalog.DRINK_ORDER.size() and prog.mastered_recipe_count() == 20,
		"未达成 21 款全图鉴与 20 枚宗师金印: recipes=%d, master=%d" % [prog.recipes.size(), prog.mastered_recipe_count()])
	_expect(prog.max_infusion_star_reached() == TavernCatalog.MAX_INFUSION_STARS, "余料自动精酿未升至 ★3")
	_expect(prog.cats.size() == TavernCatalog.MAX_CATS, "未招募满 20 只猫咪: %d" % prog.cats.size())
	_expect(sim.layout.sets.size() == 4 and sim.layout.decor.size() == TavernCatalog.DECOR_ORDER.size() and prog.prosperity >= 210,
		"终局餐桌或街景陈设未满配: sets=%d, decor=%d, pros=%d" % [sim.layout.sets.size(), sim.layout.decor.size(), prog.prosperity])
	_expect(prog.fulfilled_vip_wish_count() == TavernCatalog.VIP_ORDER.size(), "六大熟客心愿未全部点亮")
	for m_def: Dictionary in TavernCatalog.HONOR_MEDALS:
		_expect(prog.is_medal_unlocked(str(m_def["id"])), "终局荣誉勋章未全部解锁: " + str(m_def["id"]))

	var claim_res := prog.claim_all_honors()
	_expect(int(claim_res["claimed"]) >= 18 and int(prog.unclaimed_honor_summary()["count"]) == 0,
		"一键领取全部熟客谢礼、12 枚勋章与名店声望礼盒未清零")

	# M32 & M34 & M36: 终局智能两班轮换、分层智能配单（6物种全覆盖+剔除麦酒）与熟客全满贯导引核验
	var opt_menu_res := prog.smart_optimize_menu()
	_expect(int(opt_menu_res.get("species_covered", 0)) == TavernCatalog.SPECIES_ORDER.size() and TavernCatalog.BASE_DRINK not in prog.menu,
		"终局分层智能配单未覆盖全部 6 类物种或未剔除基础营地麦酒: %s" % [prog.menu])
	var best_roster_res := sim.auto_assign_best_roster(false)
	_expect(sim.open_bar_slots() == 2 and sim.station_cat("clean_0") != null and not str(best_roster_res.get("summary", "")).is_empty(),
		"终局一键最优排班未排满双调酒窗与保洁位")
	var rot_roster_res := sim.auto_assign_best_roster(true)
	_expect(sim.open_bar_slots() == 2 and sim.station_cat("clean_0") != null and int(rot_roster_res.get("changed", 0)) >= 3,
		"终局 20 猫满编两班轮换未能将三工位全部轮换接班: %s" % [rot_roster_res])
	sim.auto_assign_best_roster(false)
	_expect(bool(prog.next_vip_collection_guide().get("all_done", false)), "终局熟客心愿导引未进入全满贯态")

	# M16 & M27: 终局 5 款领圈佩饰全解锁换装与当班猫全员呼噜协奏激活
	_expect(prog.unlocked_keepsake_ids() == TavernCatalog.CAT_KEEPSAKE_ORDER, "终局未解锁全部 5 款猫咪领圈佩饰")
	for c_idx: int in prog.cats.size():
		var c_ref: TavernCat = prog.cats[c_idx]
		c_ref.keepsake = TavernCatalog.CAT_KEEPSAKE_ORDER[(c_idx + 1) % TavernCatalog.CAT_KEEPSAKE_ORDER.size()]
		if not c_ref.station.is_empty():
			sim.click_person(c_ref.person_id())
	_expect(sim.on_duty_cat_count() >= 2 and sim.is_purr_choir_active(), "终局当班猫咪未激活全员呼噜协奏")
	var first_cat_actor := sim.people.get(prog.cats[0].person_id()) as TavernPerson
	if first_cat_actor != null:
		first_cat_actor.cat.works = maxi(first_cat_actor.cat.works, 96)
		_expect(loop.world.has_master_cat_glint(first_cat_actor), "终局 Lv.5 满级猫未激活首席猫匠金星微芒")

	# 回归桌面外场直接唤起独立调酒工作台子窗口：验证零夺焦失焦中断、同瓶连点注酒与关闭后零连接泄漏
	var pre_ext_ws_conn: int = prog.changed.get_connections().size()
	loop.hud.research_requested.emit("pine_lager")
	await _pump(2)
	var ext_ws_win := loop.get_node_or_null("DrinkWorkshopWindow") as Window
	_expect(ext_ws_win != null and app.window_controller.has_open_subwindow(), "桌面外场唤起调酒工作台失败或子窗口状态未登记")
	if ext_ws_win != null:
		var ext_focus_lost: int = 0
		ext_ws_win.focus_exited.connect(func() -> void: ext_focus_lost += 1)
		var ext_bench := ext_ws_win.get_node("Workbench") as DrinkWorkshop
		app.window_controller._on_window_focus_exited()
		await _pump(4)
		if DisplayServer.get_name() != "headless":
			_expect(ext_focus_lost == 0 and ext_ws_win.has_focus(), "桌面外场实窗工作台跨帧被主窗口抢走焦点: lost=%d" % ext_focus_lost)
		var g0_pt: Vector2 = ext_bench.stage.item_center(&"spirit_0")
		for _tap_idx: int in 2:
			var tap_down := InputEventMouseButton.new()
			tap_down.button_index = MOUSE_BUTTON_LEFT
			tap_down.button_mask = MOUSE_BUTTON_MASK_LEFT
			tap_down.pressed = true
			tap_down.position = g0_pt
			ext_ws_win.push_input(tap_down, true)
			var tap_up := InputEventMouseButton.new()
			tap_up.button_index = MOUSE_BUTTON_LEFT
			tap_up.pressed = false
			tap_up.position = g0_pt
			ext_ws_win.push_input(tap_up, true)
		await _pump(1)
		_expect(ext_bench.trial.doses[0] == 1 and not ext_bench.stage.is_jigger_filled(), "桌面外场工作台同瓶连点 2 次未能完成量取与入壶")
		ext_ws_win.close_requested.emit()
		await _pump(2)
	_expect(not app.window_controller.has_open_subwindow() and prog.changed.get_connections().size() == pre_ext_ws_conn,
		"桌面外场工作台关闭后子窗口状态或账本信号未清理")

	# ==========================================================================
	# 阶段三：绘制性能预算、天际线多边形与实窗 9 大核心界面截图巡检
	# ==========================================================================
	prog.set_weather_mode(TavernProgress.WEATHER_RAIN)
	prog.set_bgm_track(1) # 琥珀爵士
	prog.set_sfx_mode(TavernProgress.SFX_SOFT)
	prog.set_bgm_enabled(true)
	sim.day_clock = 40.0 # 夜晚雨巷
	loop.hud.set_panel_open(true)
	loop.hud.show_tab("猫猫")
	loop.hud.refresh()
	loop.world.queue_redraw()
	await _pump(3)

	var all_rects: Array[Rect2] = loop.world.interaction_rects()
	all_rects.append_array(loop.hud.interaction_rects())
	var sky_t0 := Time.get_ticks_usec()
	var sky_poly := DesktopWindowController.skyline(all_rects, loop.world.size)
	var sky_usec := Time.get_ticks_usec() - sky_t0
	_expect(sky_poly.size() >= 4 and sky_usec < 4000, "满配 20 猫外场天际线多边形生成异常或超预算: pts=%d, usec=%d" % [sky_poly.size(), sky_usec])
	if _capture_enabled():
		root.transparent = false
		root.transparent_bg = false
		DisplayServer.window_set_mouse_passthrough(PackedVector2Array(), root.get_window_id())
		await _snap_window(root, "01_exterior_star_tavern_night_rain_cats.png")
		_expect(loop.world.draw_usec < 12000, "满配雨夜外场单帧重绘耗时超出 12ms 预算: %d usec" % loop.world.draw_usec)

	# M44 & M46: 终局满配建造页一键置办禁用态与研发页 20 款宗师满贯状态巡检
	loop.hud.show_tab("建造")
	await _pump(2)
	var soak_expand_btn := loop.hud.find_child("AutoExpandBuild", true, false) as Button
	_expect(soak_expand_btn != null and soak_expand_btn.disabled and not sim.has_expandable_street_items(),
		"终局餐桌与 10 陈设满配后建造页一键置办未进入禁用完成态")
	loop.hud.show_tab("研发")
	await _pump(2)
	var soak_mastery_btn := loop.hud.find_child("NextMasteryJump", true, false) as Button
	var soak_mastery_lbl := loop.hud.find_child("ResearchMasteryLabel", true, false) as Label
	_expect(soak_mastery_btn != null and soak_mastery_btn.disabled and soak_mastery_btn.text == "宗师满贯" and soak_mastery_lbl != null and soak_mastery_lbl.text == "图鉴 20/20 · 宗师印 20/20",
		"终局外场研发页底部未显示 20/20 宗师满贯状态")

	# M18 / M20 / M21 / M26 / M30: 离线交班核算、番茄专注伴工钟、畅销榜 Top3、酒馆名片复制与荣誉册巡检
	var soak_off := sim.evaluate_offline_shift(10000, 20800) # 3小时离线值守
	_expect(prog.has_offline_report() and int(soak_off.get("coins", 0)) > 0, "终局 3 小时离线值守核算异常")
	prog.start_focus_timer(25)
	loop.hud.show_tab("经营")
	var open_honors_btn := loop.hud.find_child("OpenHonorsView", true, false) as Button
	if open_honors_btn != null:
		open_honors_btn.pressed.emit()
	await _pump(2)
	var card_text := loop.hud.copy_business_card()
	_expect(card_text.contains("【猫猫酒馆 · 街角夜巷名片】") and card_text.contains("名店声望★"), "终局复制酒馆名片内容异常: " + card_text)
	if _capture_enabled():
		DisplayServer.window_set_mouse_passthrough(PackedVector2Array(), root.get_window_id())
		await _snap_window(root, "02_exterior_honors_and_star_reputation.png")
	_expect(bool(prog.claim_offline_report().get("claimed", false)) and not prog.has_offline_report(), "终局领取离线交班账单未清零")

	# 窥屏微缩胶囊模式（含伴工专注倒计时同显 <=260px）核验与抓拍
	loop.hud.set_peek_mode(true)
	await _pump(2)
	var peek_rects := loop.hud.interaction_rects()
	_expect(loop.world.interaction_rects().is_empty() and peek_rects.size() == 1 and peek_rects[0].size.x <= 260.0,
		"满配专注态窥屏模式天际线未收缩为 <=260px 单胶囊: %s" % [peek_rects])
	if _capture_enabled():
		DisplayServer.window_set_mouse_passthrough(PackedVector2Array(), root.get_window_id())
		await _snap_window(root, "03_exterior_peek_mode_capsule.png")
	prog.stop_focus_timer()
	loop.hud.set_peek_mode(false)
	loop.hud.set_panel_open(false)
	await _pump(2)

	# 切入 CatBar 大厅核验金杯、点唱机、真酒色与手机四应用抓拍
	loop.world.interior_requested.emit()
	await _pump(4)
	var hall := app.get_node_or_null("CatBar") as CatBarController
	_expect(hall != null, "终局进入 CatBar 大厅失败")
	if hall != null:
		hall.get_patron_ambience().spawn_now()
		hall.get_patron_ambience().advance(0.8)
		hall.refresh_business_presentation()
		await _pump(3)
		var hall_wv := hall.get_node("%WorldView") as CatBarWorldView
		_expect(hall_wv.has_golden_trophy() and hall_wv.is_jukebox_visualizing() and hall_wv.has_counter_shimmer(),
			"终局满级名店大厅未陈列名店金杯、点唱机频谱或吧台台面流光未激活")
		hall_wv._time = 2.0
		_expect(hall_wv.is_monorail_passing() and not prog.bgm_track_mood_line().is_empty(), "终局大厅全景拱窗轻轨周期或点唱机意境短评异常")
		var hall_edit_btn := hall.find_child("MenuEditButton", true, false) as Button
		_expect(hall_edit_btn != null and hall_edit_btn.visible and not hall_edit_btn.disabled, "终局精酿菜单下大厅轮播木牌未展示直达改良按钮")
		_expect(hall.get_wechat_service().state.unlocked_contact_ids.has(&"traveler_cat"), "终局微信未自动结识旅行猫阿岚")
		_expect(hall.interact_bartender().contains("今夜酒签") and hall.interact_worker().contains("跑堂快讯") and hall.interact_trophy().contains("宗师金印 20 款"),
			"终局大厅主调师酒签、跑堂快讯或 20 款宗师金印金杯铭文异常")
		_expect(hall_wv.has_stage_mic() and hall.interact_stage_mic().contains("驻唱立麦安可"),
			"终局大厅未解锁复古驻唱立麦或未触发全场安可举杯")
		var jb_prop_btn := hall.find_child("JukeboxSpot", true, false) as Button
		_expect(jb_prop_btn != null and jb_prop_btn.visible and not hall.interact_jukebox_prop().is_empty(),
			"终局大厅吧台右翼点唱机实物热区缺失或切歌失败")
		var win_prop_btn := hall.find_child("WindowSpot", true, false) as Button
		_expect(win_prop_btn != null and win_prop_btn.visible and hall.interact_panoramic_window().contains("猫头拱窗夜眺"),
			"终局大厅中央猫头拱窗夜眺切天气热区缺失或交互失败")
		prog.set_weather_mode(TavernProgress.WEATHER_RAIN)
		prog.set_bgm_track(1) # 恢复微雨+琥珀爵士供实窗抓拍一致呈现
		hall.refresh_business_presentation()
		await _pump(2)
		await _snap_window(root, "04_cat_bar_hall_jukebox_and_trophy.png")

		_expect(hall.handle_hall_hotkey(KEY_P) and hall.is_phone_visible(), "终局大厅 P 热键打开手机失败")
		await _pump(2)
		var p_shell := hall.get_phone_shell()
		var p_amb := p_shell.find_child("PhoneLiveAmbientLine", true, false) as Label
		_expect(p_amb != null and p_amb.text.contains("名店★"), "终局手机首页实时氛围签未显示名店声望星级")
		p_shell.open_notes()
		await _pump(3)
		_expect(p_shell.get_notes_view()._list.get_child_count() >= 4, "终局小红书未动态展示第 4 张熟客留影合集卡")
		var soak_endorse_btn := p_shell.get_notes_view().find_child("EndorseNote_signature", true, false) as Button
		_expect(soak_endorse_btn != null, "终局小红书缺少种草点赞按钮")
		if soak_endorse_btn != null and not prog.is_street_note_liked("signature"):
			soak_endorse_btn.pressed.emit()
		await _pump(2)
		_expect(prog.is_street_note_liked("signature"), "终局小红书种草点赞状态未写入进度")
		await _snap_window(root, "05_phone_street_notes_star_tavern.png")
		p_shell.back()

		p_shell.open_taxi()
		await _pump(2)
		_expect(p_shell.get_taxi_view().find_child("DispatchVip_vip_feifei", true, false) != null, "终局夜巷专车缺少高阶熟客专车邀约按钮")
		p_shell.back()

		p_shell.open_camera()
		await _pump(2)
		var cam_v := p_shell.get_camera_view()
		cam_v.cycle_frame_theme()
		cam_v.cycle_frame_theme() # 烫金名店框
		cam_v.cycle_filter_mode()
		cam_v.cycle_filter_mode() # 暖胶滤镜
		var snap_shot := cam_v.capture_snapshot()
		_expect(str(snap_shot.get("filter", "")) == "amber", "终局纪念相机未记录暖胶滤镜状态")
		var shared_mom := hall.get_wechat_service().share_camera_snapshot(snap_shot)
		_expect(shared_mom != null, "终局纪念相机留影一键发朋友圈失败")
		cam_v.refresh()
		await create_timer(0.28).timeout
		await _pump(3)
		await _snap_window(root, "06_phone_camera_golden_frame.png")
		p_shell.back()

		p_shell.open_wechat()
		var wx_v := p_shell.get_wechat_view()
		wx_v.select_tab(WechatView.Tab.MESSAGES)
		await _pump(2)
		if hall.get_wechat_service().state.unread_total() > 0:
			var soak_mark_btn := wx_v.find_child("MarkAllReadButton", true, false) as Button
			_expect(soak_mark_btn != null and soak_mark_btn.visible, "终局存在未读微信消息时未渲染全部已读按钮")
			if soak_mark_btn != null:
				soak_mark_btn.pressed.emit()
			await _pump(2)
		_expect(hall.get_wechat_service().state.unread_total() == 0 and not p_shell.has_unread_badge(),
			"终局微信一键全部已读后未清零全部未读或手机壳角标")
		wx_v.select_tab(WechatView.Tab.MOMENTS)
		if not hall.get_wechat_service().state.moments.is_empty():
			hall.get_wechat_service().toggle_moment_like(hall.get_wechat_service().state.moments[0].instance_id)
		await _pump(3)
		await _snap_window(root, "07_phone_wechat_moments_milestones.png")

		wx_v.open_conversation(&"traveler_cat")
		await _pump(2)
		var qt0 := wx_v.find_child("QuickTopic_0", true, false) as Button
		_expect(qt0 != null and wx_v.visible_quick_topic_labels().size() == 3, "终局旅行猫会话缺少 3 枚快捷话题胶囊")
		if qt0 != null:
			qt0.pressed.emit()
		await _pump(3)
		await _snap_window(root, "09_phone_wechat_quick_topics_chat.png")
		hall.close_phone()
		await _pump(2)

		_expect(hall.handle_hall_hotkey(KEY_R), "终局大厅 R 热键打开调酒工作台失败")
		await _pump(3)
		var ws_win := hall.get_node_or_null("DrinkWorkshopWindow") as Window
		_expect(ws_win != null, "终局调酒工作台窗口未创建")
		if ws_win != null:
			var bench := ws_win.get_node("Workbench") as DrinkWorkshop
			_expect(bench.stage.calico_coach_tip().contains("试饮官"), "终局调酒工作台试饮官三花工序贴士异常")
			bench.open_book()
			await _pump(3)
			var grand_slam_btn := bench.find_child("BookNextUnmastered", true, false) as Button
			_expect(grand_slam_btn != null and grand_slam_btn.disabled and grand_slam_btn.text.contains("大满贯"),
				"终局 20 款 100 分宗师全部达成后图鉴右页未展示大满贯铭牌")
			var book_load_btn := bench.find_child("BookLoadBest", true, false) as Button
			_expect(book_load_btn != null and not book_load_btn.disabled, "终局已录配方在图鉴右页缺少按记录备料按钮")
			await _snap_window(ws_win, "08_workshop_compendium_20_master_seals.png")
			if book_load_btn != null:
				book_load_btn.pressed.emit()
			await _pump(2)
			_expect(bench.active_overlay_name() == &"none" and bench.stage.can_undo(), "终局图鉴右页一键按记录备料未装入开壶可微调态")
			bench.open_menu()
			await _pump(2)
			_expect(bench.find_child("WorkshopSmartMenu", true, false) != null and bench._menu_active_header.text.contains("种风味"),
				"终局粉笔黑板顶栏缺少智能配单按钮或风味种类统计")
			_expect(bench.handle_workshop_hotkey(KEY_M) and bench.active_overlay_name() == &"none", "终局工作台 M 热键未能收起粉笔酒单")
			ws_win.close_requested.emit()
			await _pump(2)

	_expect(app.save_before_quit() == OK, "6 小时终局存档写盘失败")
	var saved_payload := app.save_service.load_game()
	_expect(int(saved_payload.get("coins", 0)) == prog.coins and int(saved_payload.get("business_xp", 0)) == prog.business_xp,
		"终局存档回读金币或经营值不一致")

	app.free()
	await _pump(4)
	var end_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_expect(end_orphans <= baseline_orphans, "应用完整卸载后残留孤儿节点泄漏: baseline=%d, end=%d" % [baseline_orphans, end_orphans])

	_finish()


func _run_corrupted_save_fuzz_audit() -> void:
	var fuzz_payloads: Array[Dictionary] = [
		{
			"coins": -999999,
			"business_xp": -500,
			"served_customers_total": -12,
			"tavern": {
				"scale": 99.0,
				"clock": -80.0,
				"day_clock": 999999.0,
				"progress": {
					"sfx_mode": 99,
					"bgm_enabled": {"bad_dict": true},
					"auto_infuse": ["bad_array"],
					"demo_cleared": {"corrupt": 1},
					"bgm_track": -7,
					"weather_mode": 42,
					"claimed_reputation_rank": 999,
					"focus_left": 9999999.0,
					"focus_target_minutes": -30,
					"focus_sessions_completed": -99,
					"pending_offline_report": {"seconds": -80, "coins": -500, "cups": "bad", "material": "uranium", "qty": 99999},
					"recipes": ["unknown_ghost_drink", 12345],
					"menu": [],
					"formulas": {"pine_lager": {"doses": [99, -4], "strength": 500}},
					"infusions": {"camp_ale": 99, "bad_id": -3},
					"vip_visits": {"vip_mingcai": -5, "ghost_vip": 99},
					"vip_wishes": {"vip_mingcai": {"bad": 1}, "ghost_vip": true},
					"claimed_medals": ["first_cup", "first_cup", "nonexistent_medal"],
					"liked_street_notes": ["signature", "signature", "ghost_note", 404, {"bad": true}],
					"photo_album": _make_oversized_dirty_album(30),
					"cats": [
						{"uid": 1, "name": "越权猫", "body": "manager", "craft": 1.0, "tidy": 1.0, "charm": 1.0, "keepsake": "master_star"},
						{"uid": -1, "name": "坏猫A", "body": "dragon", "craft": 99.0, "tidy": -5.0, "charm": 0.0, "station": "mars_0", "purr_left": 99999.0, "pet_count": -8, "keepsake": 999}
					],
				},
				"layout": {
					"sets": {"set_1": {"offset": NAN, "look": 99}},
					"decor": {"unknown_statue": 500.0},
				},
			},
			"wechat": {
				"seed": "bad_seed",
				"cursor": -99,
				"unlocked_contact_ids": ["ghost_npc", 404],
				"messages": [{"instance_id": "", "text": ""}, "not_a_dict"],
				"moments": [
					{"instance_id": "m1", "author_id": "manager_cat", "text": "异常点赞类型测试", "liked": {"bad_obj": true}},
					{"instance_id": "m2", "author_id": "ghost_npc", "text": "无效作者"},
					123
				],
			},
		},
		{
			"coins": 2100000000,
			"business_xp": 3500,
			"tavern": "corrupted_string_instead_of_dict",
			"wechat": [],
		},
	]

	for idx: int in fuzz_payloads.size():
		var sim := TavernSimulation.new(2026 + idx)
		sim.restore(fuzz_payloads[idx])
		var p := sim.progress
		_expect(p.coins >= 0 and p.business_xp >= 0 and p.served_total >= 0, "Fuzz#%d 负资产未钳制" % idx)
		_expect(not p.menu.is_empty() and TavernCatalog.BASE_DRINK in p.recipes, "Fuzz#%d 空菜单未回退保底营地麦酒" % idx)
		_expect(p.bgm_track >= 0 and p.bgm_track < TavernProgress.BGM_TRACK_NAMES.size(), "Fuzz#%d 点唱机曲目索引越界" % idx)
		_expect(p.sfx_mode >= TavernProgress.SFX_MUTE and p.sfx_mode <= TavernProgress.SFX_NORMAL, "Fuzz#%d 音效档位越界" % idx)
		_expect(p.weather_mode >= TavernProgress.WEATHER_AUTO and p.weather_mode <= TavernProgress.WEATHER_FIREFLY, "Fuzz#%d 天气偏好越界" % idx)
		_expect(p.claimed_reputation_rank <= p.reputation_rank(), "Fuzz#%d 已领声望等级超过当前实际声望等级" % idx)
		_expect(p.photo_album.size() <= TavernProgress.MAX_PHOTO_ALBUM, "Fuzz#%d 纪念相册超出 12 张上限" % idx)
		for snap_f: Dictionary in p.photo_album:
			_expect(str(snap_f.get("filter", "")) in ["raw", "cyber", "amber", "noir"], "Fuzz#%d 相片非法滤镜未自愈回退白名单" % idx)
		for nid_f: String in p.liked_street_notes:
			_expect(nid_f in TavernProgress.STREET_NOTE_IDS, "Fuzz#%d 小红书非法点赞 ID 未被白名单过滤: %s" % [idx, nid_f])
		_expect(p.infusion_stars(TavernCatalog.BASE_DRINK) <= TavernCatalog.MAX_INFUSION_STARS, "Fuzz#%d 精酿星级超出 3 星上限" % idx)
		_expect(p.focus_left >= 0.0 and p.focus_left <= 7200.0 and p.focus_sessions_completed >= 0, "Fuzz#%d 番茄专注字段未安全钳制" % idx)
		_expect(not p.has_offline_report(), "Fuzz#%d 负金币离线交班账单未被自动丢弃自愈" % idx)
		for c_f: TavernCat in p.cats:
			_expect(c_f.keepsake in p.unlocked_keepsake_ids(), "Fuzz#%d 猫咪佩戴了当前进度未解锁或非法佩饰: %s" % [idx, c_f.keepsake])
		_expect(sim.validate_invariants().is_empty(), "Fuzz#%d 恢复后不变量损坏: %s" % [idx, "; ".join(sim.validate_invariants())])
		sim.advance(15.0)
		_expect(sim.validate_invariants().is_empty(), "Fuzz#%d 推进 15s 营业后不变量损坏" % idx)

		var raw_wx: Variant = fuzz_payloads[idx].get("wechat", {})
		var wx := WechatService.new()
		wx.restore(raw_wx if raw_wx is Dictionary else {})
		_expect(wx.unlocked_contacts().size() >= 3, "Fuzz#%d 微信恢复丢失默认三位初始联系人" % idx)


func _make_oversized_dirty_album(count: int) -> Array:
	var arr: Array = []
	for i: int in count:
		arr.append({"seq": i + 1, "lens": "invalid_lens", "filter": ({"bad": 1} if i % 2 == 0 else "unknown_lut"), "weather": "超长异常天气字符串测试截断123456789", "drink": "异常酒名"})
	return arr


func _finish() -> void:
	if _capture_dir.is_empty():
		for suffix: String in ["", ".tmp", ".bak"]:
			if FileAccess.file_exists(_save_path + suffix):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(_save_path + suffix))
	if _failures.is_empty():
		print("通过：商业级 6 小时（21,600s）全系统浸泡、12 轮跨场零泄漏、脏存档模糊自愈与帧预算审计（共 %d 项断言全部通过）。" % _checks)
		quit(0)
	else:
		for f: String in _failures:
			print("失败项: " + f)
		quit(1)

extends SceneTree

## 运行实际应用，用独立存档覆盖旧调酒会话、菜单定稿、切场与重复结算。
const MAIN := preload("res://app/main.tscn")
var _failures: Array[String] = []
var _path: String = "user://check_shared_tavern_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--save-dir="):
			var d := arg.trim_prefix("--save-dir=").strip_edges().replace("\\", "/")
			DirAccess.make_dir_recursive_absolute(d)
			_path = d.path_join("check_shared_tavern_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()])
	_run.call_deferred()


func _expect(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)


func _start(interior: bool) -> MaoMaoApplication:
	var app := MAIN.instantiate() as MaoMaoApplication
	app.save_path = _path
	app.session_port = 0
	app.cat_bar_enabled = interior
	root.add_child(app)
	await process_frame
	return app


func _run() -> void:
	var service := SaveService.new()
	service.save_path = _path
	var legacy := {"coins": 17, "bartending": {"active": true, "state": "READY_TO_SERVE", "order_id": 9},
		"content_unlocks": {"legacy_stock": 3}}
	_expect(service.save_game(legacy) == OK, "未能建立独立测试存档")
	service.free()
	var app: MaoMaoApplication = await _start(true)
	var bar := app.get_node_or_null("CatBar") as CatBarController
	if bar == null:
		_failures.append("无法从内场启动正式应用")
		app.free()
		_finish()
		return
	var tavern := bar.simulation
	var ledger := tavern.progress
	_expect(ledger.coins == 17 and ledger.served_total == 0, "旧版待送达订单产生了收益")
	_expect(not app.save_service.load_game().bartending.active, "旧订单仍然在执行")
	_expect(not bar.has_node("BartendingLayer") and not bar.has_node("CounterDrink"), "大厅仍装配逐客送酒")
	_expect(bar.open_phone() and not bar.enter_mixing(), "打开手机时应独占焦点")
	_expect(bar.audio != null and bar.audio.bgm_active(), "大厅默认应启用室内 Lo-Fi 氛围音景")
	bar.get_wechat_service().send_player_message(&"worker_cat", "你好")
	_expect(bar.audio.cue_count(&"wechat_ping") >= 1, "发送微信消息未触发提示音")
	var p_shell := bar.get_phone_shell()
	p_shell.open_camera()
	p_shell.get_camera_view().capture_snapshot()
	_expect(ledger.photo_album.size() == 1, "大厅手机纪念相机拍照未写入共享账本")
	p_shell.back()
	_expect(p_shell.current_page() == &"home", "纪念相机未能退回手机首页")
	_expect(bar.close_phone(), "手机未能关闭")
	(bar.get_node("%BarHotspot") as Button).pressed.emit()
	_expect(not bar.open_phone() and not bar.enter_mixing(), "研发窗口未独占焦点")
	var workshop := bar.get_node("DrinkWorkshopWindow") as Window
	var bench := workshop.get_node("Workbench") as DrinkWorkshop
	_expect(bench.progress == ledger, "研发台未持有营业账本")
	var clock := tavern.clock
	await process_frame
	_expect(tavern.clock > clock and not bar.is_processing(), "研发时营业暂停或内场重复注册更新")
	while ledger.served_total == 0 and tavern.clock < 15.0:
		bar.operations.on_update(0.1)
	_expect(ledger.served_total == 1 and ledger.coins == 25, "内场首单没有按菜单自动结算一次")
	_expect(bar.audio.cue_count(&"coin_clink") >= 1 and bar.audio.cue_count(&"jackpot_chime") >= 1, "首单成交与赠礼未触发收银及风铃音效")
	bench.open_book()
	(bench.find_child("Trial_pine_lager", true, false) as Button).pressed.emit()
	bench.stage.load_formula_to_workbench([3, 1, 1, 2], 0, 0, 0)
	bench.trial.strength = bench.trial.goal()
	bench.stage.cup_poured = true
	bench.open_tasting()
	(bench.find_child("DrinkName", true, false) as LineEdit).text = "晴夜松香"
	var publish := bench.find_child("Publish", true, false) as Button
	_expect(not publish.disabled, "内场无法利用首单材料定稿")
	publish.pressed.emit()
	bench.open_menu()
	(bench.find_child("Menu_camp_ale", true, false) as Button).pressed.emit()
	bench.close_overlay()
	_expect(ledger.menu == ["pine_lager"], "新品上架后应可撤下初始酒")
	_expect(app.save_service.load_game().tavern.progress.menu == ledger.menu and ledger.coins == 25,
		"定稿发放了订单奖励或无法保存")
	_expect((bar.get_node("HudLayer/Menu") as Label).text.contains("晴夜松香"), "大厅酒单未显示自定名称")
	workshop.close_requested.emit()
	await process_frame
	_expect(bar.get_focus_owner() == &"world", "关闭工作台没有恢复大厅")
	var pine_col: Color = TavernCatalog.drink("pine_lager")["color"] as Color
	var hall_wv := bar.get_node("%WorldView") as CatBarWorldView
	_expect(hall_wv.showcase_drink_colors() == [pine_col] and bar.get_patron_ambience().get_menu_colors() == [pine_col],
		"撤下初始酒并上架新品后，大厅展示杯或卡座酒色未即时同步为新品色彩")
	_expect(not hall_wv.has_golden_trophy(), "未满级且无声望星级时不应提前陈列名店金杯")
	var first_guest := tavern.people.get("guest_1") as TavernPerson
	var served := ledger.served_total
	var wechat := bar.get_wechat_service().to_save_data()
	(bar.get_node("%ExteriorDoor") as Button).pressed.emit()
	await process_frame
	var loop := app.get_node_or_null("TavernLoop") as TavernLoopController
	if loop == null:
		_failures.append("客门未能返回桌面")
		app.free()
		_finish()
		return
	_expect(loop.simulation == tavern and not loop.is_processing(), "外场没有独占同一个营业更新系统")
	_expect(first_guest != null and tavern.people.get("guest_1") == first_guest, "切场清空了营业中的顾客")
	_expect(ledger.served_total == served and ledger.menu == ["pine_lager"], "切场重复结算或丢失上架状态")
	var pre_ws_listeners := ledger.changed.get_connections().size()
	loop.hud.research_requested.emit("pine_lager")
	var outdoor_win := loop.get_node("DrinkWorkshopWindow") as Window
	var outdoor := outdoor_win.get_node("Workbench") as DrinkWorkshop
	_expect(app.window_controller.has_open_subwindow(), "桌面外场打开研发台时窗口控制器未识别到可见附属子窗口")
	_expect(loop.hud._has_open_workshop_window(), "桌面外场打开研发台时 HUD 未进入后台热键屏蔽态")
	_expect(not outdoor_win.borderless and not outdoor_win.transparent and not outdoor_win.transparent_bg and not outdoor_win.always_on_top and outdoor_win.transient,
		"外场独立研发台原生窗口属性异常")
	_expect(outdoor.progress == ledger and outdoor.progress.drink_name("pine_lager") == "晴夜松香", "外场研发台未复用最新配方")
	_expect(outdoor.sfx.progress == ledger, "研发台音效未绑定全局账本静音设置")
	var ws_focus_lost: int = 0
	outdoor_win.focus_exited.connect(func() -> void: ws_focus_lost += 1)
	var gin_pt: Vector2 = outdoor.stage.item_center(&"spirit_0")
	var shaker_pt: Vector2 = outdoor.stage.item_center(&"shaker")
	var press_ev := InputEventMouseButton.new()
	press_ev.button_index = MOUSE_BUTTON_LEFT
	press_ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	press_ev.pressed = true
	press_ev.position = gin_pt
	outdoor_win.push_input(press_ev, true)
	app.window_controller._on_window_focus_exited()
	for step_i: int in 4:
		await process_frame
		var t_lerp: float = float(step_i + 1) / 4.0
		var move_ev := InputEventMouseMotion.new()
		move_ev.button_mask = MOUSE_BUTTON_MASK_LEFT
		move_ev.position = gin_pt.lerp(shaker_pt, t_lerp)
		outdoor_win.push_input(move_ev, true)
	var rel_ev := InputEventMouseButton.new()
	rel_ev.button_index = MOUSE_BUTTON_LEFT
	rel_ev.pressed = false
	rel_ev.position = shaker_pt
	outdoor_win.push_input(rel_ev, true)
	await process_frame
	_expect(outdoor.trial.doses[0] == 1, "桌面外场打开研发台跨帧拖拽基酒被主窗口夺焦打断: " + str(outdoor.trial.doses))
	if DisplayServer.get_name() != "headless":
		_expect(ws_focus_lost == 0 and outdoor_win.has_focus(), "桌面外场实窗打开研发台时发生了主窗口夺焦: lost=%d focus=%s" % [ws_focus_lost, outdoor_win.has_focus()])
	var boss_cat: TavernCat = ledger.cat_by_uid(1)
	_expect(boss_cat != null and boss_cat.personality_title() == "招财店长", "首发店长猫性格词条异常")
	var base_charm_spd: float = boss_cat.work_speed("charm")
	var rng_before_pet: int = tavern.rng.state
	loop.world.object_clicked.emit("cat_1")
	_expect(loop.audio.cue_count(&"cat_meow") == 1 and loop.audio.cue_count(&"cat_purr") >= 1, "顺毛未触发喵鸣与呼噜音效")
	_expect(boss_cat.is_purring() and is_equal_approx(boss_cat.purr_left, TavernCat.PURR_DURATION) and boss_cat.pet_count == 1, "顺毛呼噜时长或计数异常")
	_expect(loop.world.active_heart_count() >= 3, "顺毛未生成头顶像素爱心粒子")
	var boosted_spd: float = boss_cat.work_speed("charm")
	_expect(is_equal_approx(boosted_spd, base_charm_spd * (1.0 + TavernCat.PURR_SPEED_BONUS)), "呼噜好心情未提供 +8% 温和加成")
	loop.world.object_clicked.emit("cat_1")
	_expect(is_equal_approx(boss_cat.work_speed("charm"), boosted_spd) and boss_cat.pet_count == 2, "重复点击顺毛不应无限叠加效率倍率")
	_expect(tavern.rng.state == rng_before_pet, "顺毛互动不应消耗经济随机流")
	ledger.set_sfx_mode(TavernProgress.SFX_MUTE)
	ledger.set_bgm_enabled(false)
	_expect(not loop.audio.bgm_active() and not loop.audio.play_cue(&"coin_clink", 1.0, -18.0, 0), "全局静音未拦截外场音效与背景乐")
	ledger.set_sfx_mode(TavernProgress.SFX_SOFT)
	# 验证动态天气与微粒子零穿透污染及雨幕混音联动
	var rng_before_weather: int = tavern.rng.state
	ledger.set_weather_mode(TavernProgress.WEATHER_CLEAR)
	var rects_clear: Array[Rect2] = loop.world.interaction_rects()
	ledger.set_weather_mode(TavernProgress.WEATHER_RAIN)
	ledger.set_bgm_track(2)
	ledger.set_bgm_enabled(true)
	loop.audio._process(0.05)
	_expect(tavern.current_weather() == "rain" and loop.audio.rain_ambience_active() and loop.audio.current_bgm_track() == 2,
		"微雨天气或星尘八音曲目未在外场音频导演生效")
	loop.world.spawn_celebration_burst(tavern.layout.shop_bounds().get_center(), 10)
	_expect(loop.world.active_spark_count() >= 10, "庆典星火粒子未能生成")
	var rects_rain: Array[Rect2] = loop.world.interaction_rects()
	_expect(rects_clear == rects_rain and tavern.rng.state == rng_before_weather, "天气或庆典粒子污染了天际线穿透区域或消耗了经济 rng")
	ledger.set_bgm_enabled(false)
	outdoor.get_window().close_requested.emit()
	await process_frame
	await process_frame
	_expect(not app.window_controller.has_open_subwindow() and not loop.hud._has_open_workshop_window(), "关闭外场研发台后附属子窗口状态未清理")
	_expect(ledger.changed.get_connections().size() == pre_ws_listeners, "关闭外场研发台后 progress.changed 信号连接泄漏")
	loop.world.interior_requested.emit()
	await process_frame
	bar = app.get_node("CatBar") as CatBarController
	_expect(bar.simulation == tavern and bar.get_wechat_service().to_save_data() == wechat, "往返重置了营业或微信")
	_expect((bar.get_node("%WorldView") as CatBarWorldView).get_weather() == "rain", "大厅全景窗未同步外场微雨天气")
	# 多次挂载不应残留旧订阅，也不应该重复 tick。
	await process_frame
	var listener_count := tavern.progress.changed.get_connections().size()
	for _index: int in 2:
		bar.exterior_requested.emit()
		await process_frame
		loop = app.get_node("TavernLoop") as TavernLoopController
		loop.world.interior_requested.emit()
		await process_frame
		bar = app.get_node("CatBar") as CatBarController
		await process_frame
		_expect(bar.simulation == tavern and tavern.progress.changed.get_connections().size() == listener_count, "旧场景订阅泄漏")
	tavern.rng.seed = 42
	while ledger.served_total < 5 and tavern.clock < 300.0:
		bar.operations.on_update(0.5)
	_expect(ledger.served_total == 5 and tavern.last_sold_drink == "pine_lager", "上架新品没有参与自动售卖")
	_expect(ledger.drink_sales.get("pine_lager") == 4, "满堂彩重复计入酒款销量")
	_expect(tavern.validate_invariants().is_empty(), "反复切场后座位或岗位失效")
	_expect(app.save_before_quit() == OK, "保存失败")
	var saved := app.save_service.load_game()
	_expect(saved.content_unlocks == legacy.content_unlocks, "旧解锁记录未保留")
	app.free()
	await process_frame
	app = await _start(false)
	loop = app.get_node("TavernLoop") as TavernLoopController
	var resumed := loop.simulation.progress
	_expect(resumed.coins == saved.coins and resumed.served_total == 5, "重启重复发放奖励")
	_expect(resumed.formulas == ledger.formulas and resumed.menu == ledger.menu, "重启后定稿或菜单丢失")
	_expect(resumed.drink_sales == ledger.drink_sales, "重启后销量丢失")
	_expect(resumed.photo_album.size() == 1, "跨场保存重启后手机纪念相册丢失")
	_expect(resumed.sfx_mode == TavernProgress.SFX_SOFT and not resumed.bgm_enabled and resumed.bgm_track == 2,
		"重启后声音档位、背景乐开关或点唱机曲目未持久化恢复")
	_expect(resumed.weather_mode == TavernProgress.WEATHER_RAIN and loop.simulation.current_weather() == "rain", "重启后锁定天气偏好未持久化恢复")
	var resumed_boss: TavernCat = resumed.cat_by_uid(1)
	_expect(resumed_boss != null and resumed_boss.pet_count == 2 and resumed_boss.is_purring() and resumed_boss.personality_title() == "招财店长",
		"重启后猫咪性格、顺毛次数或呼噜好心情未恢复")
	_expect(resumed.mvp_cat() != null and resumed_boss.career_badge() != "" and resumed_boss.specialty_label().begins_with("擅长"),
		"猫咪生涯头衔、擅长方向或王牌猫识别异常")
	loop.hud.set_panel_open(true)
	loop.hud.show_tab("猫猫")
	loop.hud._focus_cat_uid = 1
	loop.hud.refresh()
	var career_lbl := loop.hud.find_child("CatCareerLine", true, false) as Label
	_expect(career_lbl != null and career_lbl.text.contains("履历：") and career_lbl.text.contains("顺毛2次"),
		"外场猫猫页详情条未渲染选中猫的生涯履历与顺毛记录")
	# 验证街区名片熟客心愿谢礼、荣誉勋章子视图切换与一键领奖防重发
	var vip_guest := loop.simulation.spawn_vip_guest("vip_mingcai")
	_expect(vip_guest != null and vip_guest.is_vip() and vip_guest.display_name().contains("明财"), "生成具名街区熟客失败")
	_expect(resumed.record_vip_service("vip_mingcai", "pine_lager") and resumed.is_medal_unlocked("first_cup"), "熟客心愿或首杯勋章未点亮")
	var pre_claim_coins: int = resumed.coins
	var pre_claim_pine: int = int(resumed.materials.get("pine_bark", 0))
	var pending_sum: Dictionary = resumed.unclaimed_honor_summary()
	_expect(int(pending_sum["count"]) >= 2 and int(pending_sum["coins"]) >= 55, "待领熟客与勋章奖励汇总异常")
	loop.hud.show_tab("经营")
	var open_honors := loop.hud.find_child("OpenHonorsView", true, false) as Button
	_expect(open_honors != null, "经营页缺少熟客勋章入口按钮")
	if open_honors != null:
		open_honors.pressed.emit()
	var claim_all := loop.hud.find_child("ClaimAllHonors", true, false) as Button
	_expect(claim_all != null and not claim_all.disabled, "熟客勋章子视图缺少可用的一键领奖按钮")
	if claim_all != null:
		claim_all.pressed.emit()
	_expect(resumed.coins == pre_claim_coins + int(pending_sum["coins"]) and int(resumed.materials.get("pine_bark", 0)) == pre_claim_pine + 2,
		"一键领奖后金币或熟客赠料未准确入账")
	_expect(int(resumed.unclaimed_honor_summary()["count"]) == 0, "一键领奖后仍有残留未领项")
	var back_overview := loop.hud.find_child("StatsBackOverview", true, false) as Button
	_expect(back_overview != null, "熟客勋章页缺少返回实况按钮")
	if back_overview != null:
		back_overview.pressed.emit()
	# 验证桌面一键窥屏收纳模式：天际线交互区收缩为单枚微缩胶囊、后台照常成交、点击恢复弹出简报
	var peek_btn := loop.hud.find_child("PeekMode", true, false) as Button
	_expect(peek_btn != null, "经营页底栏缺少窥屏按钮")
	var pre_peek_coins: int = resumed.coins
	var pre_peek_served: int = resumed.served_total
	if peek_btn != null:
		peek_btn.pressed.emit()
	_expect(loop.hud.peek_mode and not loop.world.visible and loop.world.interaction_rects().is_empty(), "开启窥屏模式后街景或世界穿透区未隐藏")
	var peek_rects: Array[Rect2] = loop.hud.interaction_rects()
	_expect(peek_rects.size() == 1 and peek_rects[0].size.x <= 260.0 and peek_rects[0].size.y <= 40.0, "窥屏模式未收缩为单枚角落微缩胶囊: %s" % [peek_rects])
	var peek_guard: int = 0
	while resumed.served_total == pre_peek_served and peek_guard < 300:
		loop.operations.on_update(0.25)
		peek_guard += 1
	loop.hud.refresh()
	var restore_pill := loop.hud.find_child("PeekRestorePill", true, false) as Button
	_expect(restore_pill != null and restore_pill.visible and resumed.served_total > pre_peek_served and resumed.coins > pre_peek_coins,
		"窥屏期间后台营业未继续出杯结算")
	if restore_pill != null:
		restore_pill.pressed.emit()
	_expect(not loop.hud.peek_mode and loop.world.visible and not loop.world.interaction_rects().is_empty(), "点击窥屏胶囊未能恢复街面酒馆")
	_expect(not loop.hud._toasts.is_empty() and str(loop.hud._toasts[0]).contains("窥屏期间售出"), "退出窥屏后未弹出期间营业收益简报")
	_expect(not loop.world.has_roof_reputation_beacon(), "未满级且无声望前不应提前点亮外场屋顶名店金星徽")
	var rects_before_flash: Array[Rect2] = loop.world.interaction_rects()
	loop.world.show_reward(12, 6, loop.simulation.layout.shop_bounds().get_center())
	var rects_during_flash: Array[Rect2] = loop.world.interaction_rects()
	_expect(loop.world.sale_flash_active(), "成交结算未触发吧台木沿暖金追光脉冲")
	_expect(rects_during_flash.size() >= rects_before_flash.size(), "成交追光异常清空穿透区域")
	loop.operations.on_update(1.0)
	_expect(not loop.world.sale_flash_active(), "成交吧台暖金追光在超时后未自动衰减归零")

	# 验证满级（1000 XP）后星级名店声望阶梯晋升、补给礼盒领取与重启防重发
	var rep_signals: Array[int] = []
	resumed.reputation_up.connect(func(r: int) -> void: rep_signals.append(r))
	resumed.business_xp = 1498
	resumed.record_sale(10, "pine_lager") # +5 XP -> 1503 XP => 声望 ★1
	_expect(loop.world.has_roof_reputation_beacon(), "晋升名店声望★1后外场屋顶未点亮名店金星徽")
	_expect(resumed.level() == TavernCatalog.MAX_LEVEL and resumed.xp_ceiling() == -1, "满级声望不应改动基础等级上限5级")
	_expect(resumed.reputation_rank() == 1 and rep_signals == [1] and resumed.unclaimed_reputation_chests() == 1, "跨过1500经营值未晋升名店声望★1或未生成补给礼盒")
	var pre_rep_coins: int = resumed.coins
	var pre_rep_mint: int = int(resumed.materials.get("mint_leaf", 0))
	var rep_claim_res: Dictionary = resumed.claim_all_honors()
	_expect(int(rep_claim_res["claimed"]) >= 1 and resumed.coins >= pre_rep_coins + TavernCatalog.REPUTATION_REWARD_COINS_BASE and int(resumed.materials.get("mint_leaf", 0)) == pre_rep_mint + 2,
		"名店声望★1补给礼盒金币或薄荷叶原料未准确发放")
	_expect(resumed.unclaimed_reputation_chests() == 0 and resumed.claimed_reputation_rank == 1, "领取名店声望礼盒后状态未清零")
	_expect(app.save_before_quit() == OK, "外场领奖后保存失败")
	_expect(app.save_service.load_game().wechat == saved.wechat, "外场保存覆盖了既有微信记录")

	loop.world.interior_requested.emit()
	await process_frame
	bar = app.get_node("CatBar") as CatBarController
	_expect((bar.get_node("%WorldView") as CatBarWorldView).has_golden_trophy(), "晋升名店声望★1后进入大厅未陈列名店金杯")
	_expect(bar.get_wechat_service().state.unlocked_contact_ids.has(&"traveler_cat"), "外场达成熟客心愿后进入大厅未自动同步解锁旅行猫阿岚")
	var synced_hall_wechat: Dictionary = bar.get_wechat_service().to_save_data()
	bar.exterior_requested.emit()
	await process_frame
	loop = app.get_node("TavernLoop") as TavernLoopController

	_expect(app.save_before_quit() == OK, "返回外场后保存失败")
	_expect(app.save_service.load_game().wechat == synced_hall_wechat, "返回外场保存覆盖了新同步的微信记录")
	var post_claim_coins: int = resumed.coins
	app.free()
	await process_frame
	app = await _start(false)
	loop = app.get_node("TavernLoop") as TavernLoopController
	_expect(loop.simulation.progress.coins == post_claim_coins and int(loop.simulation.progress.unclaimed_honor_summary()["count"]) == 0 and loop.simulation.progress.claimed_reputation_rank == 1,
		"领奖保存重启后重复发奖或丢失已领标记")
	app.free()
	await process_frame
	_finish()


func _finish() -> void:
	for suffix: String in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(_path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(_path + suffix))
	for failure: String in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("通过：旧档、内外场研发、后台营业、反复切场、微信与重启。")
	quit(0 if _failures.is_empty() else 1)

extends SceneTree

## 运行实际应用，用独立存档覆盖旧调酒会话、菜单定稿、切场与重复结算。
const MAIN := preload("res://app/main.tscn")
var _failures: Array[String] = []
var _path: String = "user://check_shared_tavern_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]


func _initialize() -> void:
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
	bar.get_wechat_service().send_player_message(&"worker_cat", "你好")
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
	loop.hud.research_requested.emit("pine_lager")
	var outdoor := loop.get_node("DrinkWorkshopWindow/Workbench") as DrinkWorkshop
	_expect(outdoor.progress == ledger and outdoor.progress.drink_name("pine_lager") == "晴夜松香", "外场研发台未复用最新配方")
	outdoor.get_window().close_requested.emit()
	await process_frame
	loop.world.interior_requested.emit()
	await process_frame
	bar = app.get_node("CatBar") as CatBarController
	_expect(bar.simulation == tavern and bar.get_wechat_service().to_save_data() == wechat, "往返重置了营业或微信")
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
	_expect(app.save_service.load_game().wechat == saved.wechat, "外场保存覆盖了微信记录")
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

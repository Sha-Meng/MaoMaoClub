extends SceneTree
## 使用原生渲染验证桌面酒摊。可在命令末尾追加 -- <PNG 路径> 保存实景。

var viewport: SubViewport
var world: TavernWorldView
var simulation := TavernSimulation.new()
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("桌面酒摊实景测试需要图形渲染。")
		quit(1)
		return
	viewport = SubViewport.new()
	viewport.size = Vector2i(TavernLayout.SIZE)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	world = TavernWorldView.new()
	world.simulation = simulation
	world.interior_requested.connect(func() -> void: pass)
	viewport.add_child(world)
	world.set_process(false)
	var hud := HudView.new()
	viewport.add_child(hud)
	hud.configure(simulation, world)
	hud.set_process(false)

	var idle: Image = await _frame()
	var shop := Rect2i(world.object_bounds("shop"))
	var surface := world.counter_surface_position()
	var door := world.object_bounds(TavernWorldView.INTERIOR_DOOR)
	var bartender := simulation.people["bartender"] as TavernPerson
	_check(idle.get_pixel(0, 0).a == 0.0, "酒摊外保持透明")
	_check(hud.interaction_bounds().end.y <= shop.position.y, "经营条位于篷顶上方")
	_check(idle.get_pixelv(Vector2i(surface) + Vector2i(0, 10)).a > 0.9, "调酒员面前有实心木吧台")
	_check_targets()
	_check(world.hit_test(door.get_center()) == TavernWorldView.INTERIOR_DOOR, "门扇与门牌通往同一内场")
	world.hovered_id = TavernWorldView.INTERIOR_DOOR
	var inviting: Image = await _frame()
	_check(_changed_pixels(idle, inviting, Rect2i(Vector2i(door.position), Vector2i(door.size.x, 20))).has_area(),
		"指向客门时，门框上方的门牌有可见反馈")
	world.hovered_id = ""

	bartender.set_action("mix_drink")
	var mixing: Image = await _frame()
	var changed := _changed_pixels(idle, mixing, shop)
	_check(changed.has_area() and changed.end.y <= ceili(surface.y) + 2,
		"调酒动作在台面上方可见，吧台遮住下身 (变化 %s, 台面 %s)" % [changed, surface])
	var order := TavernOrder.new()
	order.change_phase("ready")
	simulation.orders[order.id] = order
	var serving: Image = await _frame()
	var output := OS.get_cmdline_user_args()
	if not output.is_empty():
		var result := serving.save_png(output[0])
		_check(result == OK, "保存实景 PNG（%s）" % error_string(result))

	var offset := Vector2(-70.0, 0.0)
	_check(simulation.begin_drag("shop"), "店铺允许横移")
	simulation.drag_to(simulation.layout.shop_position() + offset)
	simulation.end_drag()
	hud.refresh()
	_check(world.counter_surface_position() == surface + offset, "台面随店铺横移")
	_check(world.object_bounds(TavernWorldView.INTERIOR_DOOR).position == door.position + offset, "客门随建筑横移")
	_check(bartender.position == simulation.layout.shop_position(), "调酒员随店铺横移")
	_check_targets()
	var after_cup: Image = await _frame()
	# 只比较营业窗口正中，避开仍站在地面的其他员工和家具。
	var opening := Rect2i(roundi(surface.x) - 36, shop.position.y, 72, shop.size.y)
	_check(not _changed_pixels(serving, after_cup, opening, Vector2i(offset)).has_area(),
		"棚顶、酒柜、调酒员、出杯与柜面随整摊同步横移")
	simulation.orders.erase(order.id)
	var before_cup: Image = await _frame()
	var cup := _changed_pixels(before_cup, after_cup, Rect2i(world.object_bounds("shop")))
	var moved_surface := world.counter_surface_position()
	_check(cup.has_area() and absf(cup.get_center().x - simulation.layout.pickup_position().x) <= 2.0
		and absf(cup.end.y - moved_surface.y) <= 3.0, "出杯后杯底落在移动后的台面上")
	viewport.free()
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("通过：外场客门、酒柜与吧台分层、横移及服务员取杯位置。")
	quit(0 if failures.is_empty() else 1)


func _check_targets() -> void:
	var door := world.object_bounds(TavernWorldView.INTERIOR_DOOR)
	var sign := door.position + Vector2(door.size.x * 0.5, 8)
	_check(world.hit_test(sign) == TavernWorldView.INTERIOR_DOOR, "门牌命中内场客门")
	world.edit_mode = true
	_check(world.hit_test(sign) == "shop", "摆放时门牌随整座建筑选择")
	world.edit_mode = false
	var body := world.object_bounds("bartender")
	var face := Vector2(world.counter_surface_position().x, body.get_center().y)
	_check(world.hit_test(face) == "bartender", "可点击调酒员的上身 (%s)" % face)
	_check(world.hit_test(world.counter_surface_position() + Vector2(0, 10)) == "shop",
		"点击调酒员前方的木面板选中吧台")


func _frame() -> Image:
	world.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	return viewport.get_texture().get_image()


func _changed_pixels(before: Image, after: Image, area: Rect2i, offset: Vector2i = Vector2i.ZERO) -> Rect2i:
	var changed := Rect2i()
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			# 过滤纹理插值与半透明笔触造成的微小通道差值。
			var delta := before.get_pixel(x, y) - after.get_pixel(x + offset.x, y + offset.y)
			if maxf(maxf(absf(delta.r), absf(delta.g)), maxf(absf(delta.b), absf(delta.a))) > 3.5 / 255.0:
				var pixel := Rect2i(x, y, 1, 1)
				changed = changed.merge(pixel) if changed.has_area() else pixel
	return changed


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

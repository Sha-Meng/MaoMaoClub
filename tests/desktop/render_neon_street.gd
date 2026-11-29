extends SceneTree

## 用正式世界绘制器生成固定构图，便于核对像素、接地、日夜与动作。
const FOLDER := "res://production/qa/neon_street/"
const IDS := ["manager", "bartender", "server", "customer_squirrel", "customer_dog",
	"customer_capybara", "customer_fox", "customer_rabbit", "customer_raccoon"]

class CastSheet extends TavernWorldView:
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1080, 431), Color("273b43"))
		for index: int in IDS.size():
			var id: String = IDS[index]
			var column := 60.0 + 120.0 * index
			draw_string(font, Vector2(column - 55, 27), CastCatalog.profile(id)["name"],
				HORIZONTAL_ALIGNMENT_CENTER, 110.0, 17, Color("f6e3be"))
			for row: int in 3:
				var actor := TavernPerson.new()
				actor.profile_id = id
				actor.position = Vector2(column, 139 + 137 * row)
				actor.state = "idle"
				actor.action = "idle_stand"
				if row == 1:
					actor.action = ["story", "mix_drink", "carry_tray"][index] if index < 3 else "chat"
					actor.carrying = index == 2
					if index >= 3:
						actor.state = "drinking"
				if row == 2:
					actor.action = ["wipe_table", "pour_drink", "place_drink"][index] if index < 3 else "drink"
					actor.action_time = 0.8
					if index >= 3:
						actor.state = "drinking"
				draw_rect(Rect2(column - 39, actor.position.y, 78, 1), Color("60706d"))
				_draw_person(actor)


func _initialize() -> void:
	_render.call_deferred()


func _render() -> void:
	root.position = Vector2i(-10000, -10000)
	root.unfocusable = true
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var view := SubViewport.new()
	view.transparent_bg = true
	view.size = Vector2i(1280, 280)
	view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var model := TavernSimulation.new(803, TavernLayout.DEFAULT_LEVEL, 1280)
	model.auto_spawn = false
	var world := TavernWorldView.new()
	world.simulation = model
	view.add_child(world)
	world.set_process(false)
	var xs := {"gear_clock": 45.0, "barrel": 165.0, "fern": 215.0, "chalkboard": 720.0,
		"lantern": 780.0, "string_lights": 1068.0, "gramophone": 1220.0}
	for id: String in xs:
		model.layout.decor[id] = {"x": xs[id]}
	for cat_id: String in model.cat_ids():
		var cat: TavernPerson = model.people[cat_id]
		cat.facing = 1.0
		match cat.profile_id:
			"bartender":
				model.assign_cat(cat.cat.uid, "bar_0")
				cat.at_station = true
				cat.position.x = model.layout.station_x("bar_0")
				cat.action = "mix_drink"
			"manager":
				cat.position.x = 100.0
				cat.action = "idle"
			"server":
				cat.position.x = 669.0
				cat.carrying = true
				cat.action = "carry_tray"
	var table := model.place_table_set()
	for index: int in 2:
		var seat := "%s:%d" % [table, index]
		var guest := model.spawn_passerby(["customer_fox", "customer_rabbit"][index])
		guest.seat_id = seat
		guest.position = model.layout.seat_position(seat)
		guest.state = "drinking"
		guest.action = "drink" if index == 0 else "sketch"
		guest.action_time = 0.8
		guest.facing = 1.0 if index == 0 else -1.0
		model.layout.seat(seat)["occupant"] = guest.id
	var walker := model.spawn_passerby("customer_dog")
	walker.position = Vector2(1145, TavernLayout.GROUND)
	walker.action = "walk"
	walker.walking = true
	walker.walk_phase = 0.2
	walker.walk_cycles = 2.0
	walker.gait_lift = 1.0
	walker.facing = -1.0
	var pair := Image.create_empty(1280, 390, false, Image.FORMAT_RGBA8)
	for phase: int in 2:
		world._night = float(phase)
		world.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var frame := view.get_texture().get_image()
		frame.convert(Image.FORMAT_RGBA8)
		frame.save_png(FOLDER + ("day.png" if phase == 0 else "night.png"))
		var matte := Image.create_empty(1280, 195, false, Image.FORMAT_RGBA8)
		matte.fill(Color("aebac1") if phase == 0 else Color("303642"))
		matte.blend_rect(frame, Rect2i(0, 85, 1280, 195), Vector2i.ZERO)
		pair.blit_rect(matte, Rect2i(0, 0, 1280, 195), Vector2i(0, phase * 195))
	pair.save_png(FOLDER + "day-night.png")
	world.free()
	view.size = Vector2i(1080, 431)
	var gallery := CastSheet.new()
	gallery.simulation = model
	view.add_child(gallery)
	gallery.set_process(false)
	await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(FOLDER + "cast.png")
	quit()

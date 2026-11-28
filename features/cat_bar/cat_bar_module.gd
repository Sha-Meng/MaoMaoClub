extends MaoGameSceneModule


func mount_scene(host: Node, saved: Dictionary, ctx: GDGameFramework.GameModeContext) -> String:
	var bar := scene as CatBarController
	var business := ctx.services.resolve(MaoGameServices.CAT_BAR_BUSINESS) as CatBarBusiness
	if bar == null or business == null:
		return "CatBar 状态需要酒吧场景和营业服务。"
	bar.business = business
	bar.exterior_requested.connect(change_room.bind(&"desktop"), CONNECT_DEFERRED)
	window_controller.apply_cat_bar_window(saved)
	host.add_child(bar)
	if not bar.is_service_layout_ready():
		return "CatBar 关卡配置无效。"
	bar.setup(save_service, window_controller, saved)
	var patrons := bar.get_patron_ambience()
	patrons.set_process(false)
	systems.add(patrons.activity)
	var station := bar.get_bartending_station()
	station.framework_driven = true
	systems.add(station.timeline)
	systems.add(station.drag_guide)
	bind_checkpoint(bar.save_now)
	return ""

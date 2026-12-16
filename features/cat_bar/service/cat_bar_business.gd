class_name CatBarBusiness
extends RefCounted

## 大厅使用同一份经营账本；氛围演员和手机仅消费营业事件。
var simulation: TavernSimulation
var wechat := WechatService.new()
var _last_night_state: bool = true


func restore(tavern: TavernSimulation, saved: Dictionary) -> void:
	simulation = tavern
	_last_night_state = simulation.is_night() if simulation != null else true
	wechat.restore(saved.get("wechat", {}), SaveService.DEPRECATED_CONTENT_IDS)
	sync_milestones()


func record_sale() -> void:
	# 只在开张和满堂彩时触发动态，避免挂机刷屏。沿用既有模板标签。
	var served := simulation.progress.served_total
	if served == 1 or simulation.sale_stamp() == 0:
		wechat.consume_event(StringName("tavern_sale_%d" % served), &"order_delivered")
	sync_milestones()


func record_time_progress() -> void:
	if simulation == null:
		return
	var now_night := simulation.is_night()
	var entered_new_night := (not _last_night_state) and now_night
	_last_night_state = now_night
	var full_days := int(floor(simulation.clock / TavernSimulation.CYCLE))
	if full_days > 0:
		var start_day := maxi(1, full_days - 2)
		for day_index: int in range(start_day, full_days + 1):
			wechat.consume_event(StringName("tavern_day_%d" % day_index), &"new_day")
	elif entered_new_night:
		wechat.consume_event(&"tavern_day_1", &"new_day")
	sync_milestones()


func sync_milestones() -> void:
	if simulation == null or simulation.progress == null:
		return
	var prog := simulation.progress
	if prog.prosperity >= 25 or prog.total_vip_visits() >= 1 or prog.served_total >= 20:
		wechat.consume_event(&"meet_traveler_1", &"meet_patron", &"traveler_cat")
	var max_stars := prog.max_infusion_star_reached()
	if max_stars >= 1:
		wechat.consume_event(&"tavern_infuse_star_1", &"drink_mastered")
	if max_stars >= 3:
		wechat.consume_event(&"tavern_infuse_star_3", &"drink_mastered")
	var vip_wishes_done := prog.fulfilled_vip_wish_count()
	if vip_wishes_done >= 1:
		wechat.consume_event(&"tavern_vip_wish_1", &"vip_wish_met")
	if vip_wishes_done >= 3:
		wechat.consume_event(&"tavern_vip_wish_3", &"vip_wish_met")
	var rep_rank := prog.reputation_rank()
	if rep_rank >= 1:
		wechat.consume_event(&"tavern_star_rep_1", &"star_reputation")


func snapshot() -> Dictionary:
	var result := simulation.to_snapshot()
	result["wechat"] = wechat.to_save_data()
	# 旧版待送达会话到此作废。旧的独立解锁分区由存档服务原样保留。
	result["bartending"] = {"active": false}
	return result

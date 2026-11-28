class_name CatBarBusiness
extends RefCounted

var economy: EconomyState
var progression := CatBarProgressionState.new()
var wechat := WechatService.new()
var _settlement := CatBarSettlementService.new()
var _order: CatBarServiceOrder


func bind_economy(value: EconomyState, progress: CatBarProgressionState = null) -> void:
	economy = value
	if progress != null:
		progression = progress
	_settlement.setup(economy, progression)


func restore(saved: Dictionary) -> void:
	economy.restore(saved)
	progression.restore(saved.get("content_unlocks", {}), [&"moonlit_meow", &"starlight_fizz"], SaveService.DEPRECATED_CONTENT_IDS)
	wechat.restore(saved.get("wechat", {}), SaveService.DEPRECATED_CONTENT_IDS)


func select_order(session: BartendingSessionState) -> void:
	_order = CatBarServiceOrder.new(session.order_id, session.session_id, session.booth_id, session.recipe_id)


func settle(session: BartendingSessionState, key: StringName, drink: DrinkResult) -> Dictionary:
	var rewards := _settlement.settle_delivery(_order, session, key, drink)
	if rewards.get("success", false):
		wechat.consume_event(StringName("delivery_%s" % key), &"order_delivered")
	return rewards


func snapshot(session: BartendingSessionState) -> Dictionary:
	var result := economy.to_save_data()
	result["content_unlocks"] = progression.to_save_data()
	result["wechat"] = wechat.to_save_data()
	result["bartending"] = session.to_save_data()
	return result

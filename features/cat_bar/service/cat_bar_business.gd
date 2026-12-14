class_name CatBarBusiness
extends RefCounted

## 大厅使用同一份经营账本；氛围演员和手机仅消费营业事件。
var simulation: TavernSimulation
var wechat := WechatService.new()


func restore(tavern: TavernSimulation, saved: Dictionary) -> void:
	simulation = tavern
	wechat.restore(saved.get("wechat", {}), SaveService.DEPRECATED_CONTENT_IDS)


func record_sale() -> void:
	# 只在开张和满堂彩时触发动态，避免挂机刷屏。沿用既有模板标签。
	var served := simulation.progress.served_total
	if served == 1 or simulation.sale_stamp() == 0:
		wechat.consume_event(StringName("tavern_sale_%d" % served), &"order_delivered")


func snapshot() -> Dictionary:
	var result := simulation.to_snapshot()
	result["wechat"] = wechat.to_save_data()
	# 旧版待送达会话到此作废。旧的独立解锁分区由存档服务原样保留。
	result["bartending"] = {"active": false}
	return result

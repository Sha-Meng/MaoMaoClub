extends RefCounted
class_name CatBarStatusPresenter

## CatBar 大厅与手机首页共用的纯只读营业状态推导器（v3）：
## 1. 显式锚定「外场 / 门外 / 露台」主语，让玩家直接区分门外实际结算店铺与大厅内场不结算的固定陈设/氛围角色；
## 2. 精确区分保洁猫在岗与无保洁猫、露台满座/待收杯、露台桌椅已收、门外无调酒猫，兼容多位数金币与销量增长；
## 3. 同步推导吧台持杯店员显隐（无人调酒或歇业时持杯店员退场休整，无保洁猫时端盘服务猫退场）。


static func build_snapshot(simulation: TavernSimulation) -> Dictionary:
	if simulation == null or simulation.progress == null or simulation.layout == null:
		return {
			"is_open": false,
			"state_id": &"uninitialized",
			"status_badge": "未就绪",
			"status_color": TavernTheme.MUTED,
			"cross_check_text": "等待载入外场数据",
			"phase_is_night": true,
			"phase_text": "夜晚 --:--",
			"bartender_visible": false,
			"bartender_on_duty": false,
			"worker_visible": false,
			"worker_on_duty": false,
			"stamp_lit": 0,
			"stamp_max": TavernSimulation.STAMPS_PER_BONUS,
			"stamp_title": "满堂彩 0/5",
			"stamp_rule": "第5杯双倍金币赠材料",
			"phone_headline": "外场店铺概览",
			"phone_memo": "营业数据未就绪",
		}

	var progress: TavernProgress = simulation.progress
	var layout: TavernLayout = simulation.layout
	var open_bars: int = simulation.open_bar_slots()
	var has_cleaner: bool = simulation.station_cat("clean_0") != null
	var tables: int = layout.sets.size()
	var seat_ids: Array[String] = layout.seat_ids()
	var total_seats: int = seat_ids.size()
	var free_seats: int = 0
	var dirty_seats: int = 0
	var used_seats: int = 0
	for seat_id: String in seat_ids:
		var seat: Dictionary = layout.seat(seat_id)
		var occ_id: String = str(seat.get("occupant", ""))
		if simulation.people.get(occ_id) != null:
			used_seats += 1
		elif bool(seat.get("dirty", false)):
			dirty_seats += 1
		else:
			free_seats += 1

	var is_open: bool = open_bars > 0 and tables > 0
	var state_id: StringName = &"open"
	var status_badge: String = "外场营业中"
	var status_color: Color = TavernTheme.SAGE
	var cross_check_text: String = ""

	if open_bars == 0 and tables == 0:
		state_id = &"no_bartender_no_table"
		status_badge = "外场歇业 · 缺猫与桌"
		status_color = TavernTheme.CORAL
		cross_check_text = "点左门回外场排班摆桌"
	elif open_bars == 0:
		state_id = &"no_bartender"
		status_badge = "外场歇业 · 门外无调酒猫"
		status_color = TavernTheme.CORAL
		cross_check_text = "点左门回外场安排调酒"
	elif tables == 0:
		state_id = &"no_table"
		status_badge = "外场歇业 · 露台桌椅已收"
		status_color = TavernTheme.CORAL
		cross_check_text = "点左门回外场摆出桌椅"
	elif free_seats == 0 and dirty_seats > 0:
		state_id = &"dirty_blocked"
		status_badge = "外场营业中"
		status_color = TavernTheme.GOLD
		cross_check_text = ("门外露台%d席待收杯(无保洁)" % dirty_seats) if not has_cleaner else ("门外露台%d席收杯中(保洁在岗)" % dirty_seats)
	elif free_seats == 0 and total_seats > 0:
		state_id = &"full_seats"
		status_badge = "外场营业中"
		status_color = TavernTheme.GOLD
		cross_check_text = "门外露台满座(%d/%d席就座)" % [used_seats, total_seats]
	else:
		var staff_phrase: String = "门外双调酒与保洁" if (open_bars >= 2 and has_cleaner) else (
			"门外调酒与保洁" if has_cleaner else (
				"门外双调酒(无保洁猫)" if open_bars >= 2 else "门外调酒(无保洁猫)"
			)
		)
		cross_check_text = "%s · 露台空座 %d/%d" % [staff_phrase, free_seats, total_seats]

	var night: bool = simulation.is_night()
	var left_sec: int = maxi(0, ceili(simulation.phase_left()))
	var mm: int = left_sec / 60
	var ss: int = left_sec % 60
	var phase_word: String = "夜晚" if night else "白昼"
	var phase_text: String = "%s %02d:%02d" % [phase_word, mm, ss]

	var lit: int = simulation.lit_lamps()
	var stamp_title: String = "满堂彩 %d/%d" % [lit, TavernSimulation.STAMPS_PER_BONUS]

	# 歇业无交易时持杯调酒猫与端盘打工猫退回后厨，消除“无人调酒却站着举杯猫”的矛盾；无保洁猫时端盘猫退场
	var bartender_visible: bool = is_open and open_bars > 0
	var worker_visible: bool = is_open and (has_cleaner or open_bars >= 2)

	var menu_count: int = progress.menu.size()
	var phone_headline: String = "Lv.%d 外场店铺 · %s" % [progress.level(), phase_text]
	var phone_memo: String = ""
	if not is_open:
		phone_memo = "%s · 备单 %d 款（未开卖）" % [status_badge, menu_count]
	elif free_seats == 0:
		phone_memo = "外场营业中（露台无空座）· 供应 %d 款 · 已售 %d 杯" % [menu_count, progress.served_total]
	else:
		var cleaner_note: String = "保洁在岗" if has_cleaner else "无保洁猫"
		phone_memo = "外场营业中（%s）· 露台空座 %d/%d · 已售 %d 杯" % [cleaner_note, free_seats, total_seats, progress.served_total]

	return {
		"is_open": is_open,
		"state_id": state_id,
		"status_badge": status_badge,
		"status_color": status_color,
		"cross_check_text": cross_check_text,
		"phase_is_night": night,
		"phase_text": phase_text,
		"bartender_visible": bartender_visible,
		"bartender_on_duty": bartender_visible,
		"worker_visible": worker_visible,
		"worker_on_duty": worker_visible,
		"stamp_lit": lit,
		"stamp_max": TavernSimulation.STAMPS_PER_BONUS,
		"stamp_title": stamp_title,
		"stamp_rule": "第5杯双倍金币赠材料",
		"phone_headline": phone_headline,
		"phone_memo": phone_memo,
	}

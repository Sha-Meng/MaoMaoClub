extends RefCounted
class_name ExteriorHudPresenter

## 外场 HUD 与世界层共用的纯只读状态推导器（v6）。
## 只读取 TavernSimulation / TavernProgress / TavernLayout / TavernCatalog / DrinkTrial 既有公开数据，绝不修改任何经营数值或模拟状态。
## 输出面向玩家的直白自然中文（含实时昼夜掉率封顶差值、空座接单时各级多物种进店意愿区间、杯饰用时与基准/在岗实调秒数、任意在售酒离店概率掉料）及外场对白/通知去重与优先级分类。

const STATION_SHORT: Dictionary = {
	"bar_0": "1号调酒窗",
	"bar_1": "2号调酒窗",
	"clean_0": "保洁位",
	"": "待机",
}


static func species_title(species_id: String) -> String:
	return str(TavernCatalog.SPECIES.get(species_id, {"title": species_id})["title"])


static func station_short(station_id: String) -> String:
	return str(STATION_SHORT.get(station_id, station_id))


## 估算字符串在 12px 等宽中文像素字下的视觉全角列数（中文/全角=1.0，半角数字字母符号=0.52）。
static func visual_cols(text: String) -> float:
	var cols: float = 0.0
	for i: int in text.length():
		var code: int = text.unicode_at(i)
		cols += 0.52 if code < 128 else 1.0
	return cols


## 语义均衡断行：在超长句需要换行时，优先在括号外的句读（；/ · / ，）拆行；若尾行不足 min_tail_cols 列，自动把断点前移一处，消除 1~3 字孤行与括号内断句。
static func balance_clauses(text: String, max_cols: float = 33.5, min_tail_cols: float = 6.0) -> String:
	if text.contains("\n") or visual_cols(text) <= max_cols:
		return text
	var outer_breaks: Array[int] = []
	var all_breaks: Array[int] = []
	var paren_depth: int = 0
	for i: int in text.length():
		var ch: String = text[i]
		if ch in ["(", "（"]:
			paren_depth += 1
		elif ch in [")", "）"]:
			paren_depth = maxi(0, paren_depth - 1)
		elif ch in ["；", "，", "。"]:
			all_breaks.append(i + 1)
			if paren_depth == 0:
				outer_breaks.append(i + 1)
		elif ch == "·" and i + 1 < text.length():
			all_breaks.append(i)
			if paren_depth == 0:
				outer_breaks.append(i)
	var break_positions: Array[int] = outer_breaks if not outer_breaks.is_empty() else all_breaks
	if break_positions.is_empty():
		return text
	var chosen: int = -1
	var prev_candidate: int = -1
	for pos: int in break_positions:
		var head := text.left(pos).strip_edges()
		if visual_cols(head) <= max_cols:
			prev_candidate = chosen
			chosen = pos
		else:
			break
	if chosen <= 0:
		chosen = break_positions[0]
	var tail := text.substr(chosen).strip_edges().trim_prefix("·").strip_edges()
	if visual_cols(tail) < min_tail_cols and prev_candidate > 0:
		chosen = prev_candidate
		tail = text.substr(chosen).strip_edges().trim_prefix("·").strip_edges()
	var final_head := text.left(chosen).strip_edges()
	if tail.is_empty():
		return final_head
	return final_head + "\n" + tail


## 根据 TavernCatalog.SPECIES 权重表反查某物种首次到访的繁荣度门槛（0 / 25 / 95 / 210）。
static func species_min_prosperity(species_id: String) -> int:
	if not TavernCatalog.SPECIES.has(species_id):
		return 0
	var weights: Array = TavernCatalog.SPECIES[species_id]["weights"]
	if int(weights[0]) > 0:
		return 0
	for idx: int in TavernCatalog.PROSPERITY_STEPS.size():
		if idx + 1 < weights.size() and int(weights[idx + 1]) > 0:
			return TavernCatalog.PROSPERITY_STEPS[idx]
	return TavernCatalog.PROSPERITY_STEPS.back()


## 某物种从偶访(<=3%)升为常驻客群(>=5%)的繁荣度门槛；无二次跃升则返回首次到访门槛。
static func species_mainstream_prosperity(species_id: String) -> int:
	if not TavernCatalog.SPECIES.has(species_id):
		return 0
	var weights: Array = TavernCatalog.SPECIES[species_id]["weights"]
	if int(weights[0]) >= 5:
		return 0
	for idx: int in TavernCatalog.PROSPERITY_STEPS.size():
		if idx + 1 < weights.size() and int(weights[idx + 1]) >= 5:
			return TavernCatalog.PROSPERITY_STEPS[idx]
	return species_min_prosperity(species_id)


## 统计当前场上的实时座位与在店顾客人数。
static func live_seat_counts(simulation: TavernSimulation) -> Dictionary:
	var layout: TavernLayout = simulation.layout
	var seat_ids: Array[String] = layout.seat_ids()
	var total: int = seat_ids.size()
	var free_clean: int = 0
	var dirty: int = 0
	var used: int = 0
	var waiting: int = 0
	for seat_id: String in seat_ids:
		var seat: Dictionary = layout.seat(seat_id)
		var occ_id: String = str(seat["occupant"])
		var person: TavernPerson = simulation.people.get(occ_id) as TavernPerson
		if person != null:
			used += 1
			if person.state in ["queueing", "to_counter", "ordering", "waiting"]:
				waiting += 1
		elif bool(seat["dirty"]):
			dirty += 1
		else:
			free_clean += 1
	return {
		"tables": layout.sets.size(),
		"total": total,
		"free": free_clean,
		"dirty": dirty,
		"used": used,
		"waiting": waiting,
	}


## 计算进店统计的统一口径，保证经过店前人数始终不小于进店人数（消除 1/0 或 >100% 矛盾）。
static func normalized_traffic_counts(simulation: TavernSimulation) -> Dictionary:
	var summary: Dictionary = simulation.progress.summary()
	var raw_seen: int = roundi(float(summary["seen"]))
	var entered: int = roundi(float(summary["entered"]))
	var effective_seen: int = maxi(raw_seen, entered)
	var rate: float = float(entered) / float(effective_seen) if effective_seen > 0 else 0.0
	var seats: Dictionary = live_seat_counts(simulation)
	return {
		"seen": effective_seen,
		"entered": entered,
		"rate": clampf(rate, 0.0, 1.0),
		"formed": effective_seen >= 5,
		"in_house": int(seats["used"]),
	}


## 经营页三项进度条的准确比例与说明文案：严格区分当前在场实际值（座位、在岗调酒）与近2分滚动统计（样本不足时显式标明待统计且不画误导满条/残影红条）。
static func business_planks(simulation: TavernSimulation) -> Dictionary:
	var progress: TavernProgress = simulation.progress
	var summary: Dictionary = progress.summary()
	var traffic: Dictionary = normalized_traffic_counts(simulation)
	var seats: Dictionary = live_seat_counts(simulation)
	var seen: int = int(traffic["seen"])
	var entered: int = int(traffic["entered"])
	var in_house: int = int(traffic["in_house"])
	var traffic_formed: bool = bool(traffic["formed"])

	var traffic_ratio: float = float(traffic["rate"]) if traffic_formed else 0.0
	var traffic_text: String = ""
	if seen == 0:
		traffic_text = ("暂无新路人 · 在店 %d 人（待统计）" % in_house) if in_house > 0 else "近2分暂无路人（进店率待统计）"
	elif not traffic_formed:
		traffic_text = "已进店 %d / 经过 %d 人（满5人统计比例）" % [entered, seen]
	else:
		traffic_text = "进店率 %d%%（进店 %d / 经过 %d 人）" % [roundi(traffic_ratio * 100.0), entered, seen]

	var open_bars: int = simulation.open_bar_slots()
	var max_bars: int = 2 if progress.level() >= 2 else 1
	var active_orders: int = (0 if simulation.slot_guests[0].is_empty() else 1) + (0 if simulation.slot_guests[1].is_empty() else 1)
	var bar_samples: float = float(summary["bar_slots"])
	var bar_formed: bool = open_bars > 0 and bar_samples >= 5.0
	var bar_ratio: float = 0.0
	var bar_text: String = ""
	if open_bars == 0:
		bar_ratio = 0.0
		bar_text = "0 / %d 窗在岗（无人值守）" % max_bars
	elif not bar_formed:
		bar_ratio = float(active_orders) / float(open_bars)
		bar_text = ("在岗 %d/%d 窗 · 正调 %d 杯（均值待统计）" % [open_bars, max_bars, active_orders]) if active_orders > 0 else ("在岗 %d/%d 窗 · 当前空闲（忙碌度待统计）" % [open_bars, max_bars])
	else:
		bar_ratio = clampf(float(summary["bar_load"]), 0.0, 1.0)
		bar_text = "在岗 %d/%d 窗 · 近2分忙碌 %d%%" % [open_bars, max_bars, roundi(bar_ratio * 100.0)]

	var tables: int = int(seats["tables"])
	var total_s: int = int(seats["total"])
	var used_s: int = int(seats["used"])
	var dirty_s: int = int(seats["dirty"])
	var free_s: int = int(seats["free"])
	var occupied_s: int = used_s + dirty_s
	var seat_ratio: float = (float(occupied_s) / float(total_s)) if (tables > 0 and total_s > 0) else 0.0
	var seat_text: String = ""
	if tables == 0 or total_s == 0:
		seat_text = "未摆餐桌（当前 0 座）"
	elif dirty_s > 0:
		seat_text = "当前占用 %d/%d 座（含空杯 %d 座）" % [occupied_s, total_s, dirty_s]
	else:
		seat_text = "当前就座 %d/%d 座（空闲 %d 座）" % [used_s, total_s, free_s]

	return {
		"traffic": {"ratio": traffic_ratio, "text": traffic_text, "formed": traffic_formed},
		"efficiency": {"ratio": bar_ratio, "text": bar_text, "formed": bar_formed},
		"seat": {"ratio": clampf(seat_ratio, 0.0, 1.0), "text": seat_text, "formed": tables > 0},
	}


## 当调酒窗已有猫在岗时，忽略停业期间残留的 lost_closed 历史桶，基于当前可发生流失重算瓶颈。
static func _active_bottleneck(summary: Dictionary, open_bars: int) -> String:
	var raw_b: String = str(summary["bottleneck"])
	if open_bars > 0 and raw_b == "closed":
		var open_seen: float = maxf(float(summary["seen"]) - float(summary["lost_closed"]), float(summary["entered"]))
		if open_seen < 5.0:
			return "none"
		var seat: float = float(summary["lost_seat"])
		var slow: float = float(summary["lost_queue"]) + float(summary["gave_up"])
		var interest: float = float(summary["lost_interest"])
		if seat >= slow and seat >= interest and seat > 0.0:
			var used: float = float(summary["seats_used"])
			if used > 0.0 and float(summary["seats_waiting"]) / used >= TavernProgress.WAITING_SHARE:
				return "efficiency"
			return "seat"
		if slow >= interest and slow > 0.0:
			return "efficiency"
		return "traffic" if (interest > 0.0 and interest / open_seen >= 0.55) else "none"
	return raw_b


## 计算当前存档累计服务杯数下的真实夜晚/白天单客离店掉率、实际百分点增量与白天单杯调酒省时比例。
static func daytime_drop_metrics(progress: TavernProgress) -> Dictionary:
	var night_raw: float = progress.drop_chance(false)
	var day_raw: float = progress.drop_chance(true)
	var night_pct: int = roundi(night_raw * 100.0)
	var day_pct: int = roundi(day_raw * 100.0)
	var delta_pts: int = maxi(0, day_pct - night_pct)
	var day_capped: bool = day_raw >= TavernCatalog.DAY_DROP_CAP - 0.001
	var time_save_pct: int = roundi((1.0 - 1.0 / TavernCatalog.DAY_CRAFT_BONUS) * 100.0)
	return {
		"night_pct": night_pct,
		"day_pct": day_pct,
		"delta_pts": delta_pts,
		"day_capped": day_capped,
		"time_save_pct": time_save_pct,
		"traffic_pct": roundi(TavernSimulation.DAY_TRAFFIC * 100.0),
	}


## 白天底栏摘要（动态读取当前 served_total 对应的真实白天/夜晚单客掉率与单杯省时百分比，绝不写死未封顶差值）。
static func daytime_rule_summary(progress: TavernProgress = null) -> String:
	var p: TavernProgress = progress if progress != null else TavernProgress.new()
	var m: Dictionary = daytime_drop_metrics(p)
	return "客流%d%%·单客掉率%d%%/夜%d%%·调酒省时%d%%" % [
		int(m["traffic_pct"]), int(m["day_pct"]), int(m["night_pct"]), int(m["time_save_pct"])
	]


## 经营页实况诊断（单一明确主入口，语义紧凑均衡，无两三字孤行，复开首单成交后即刻结束过渡提示）。
## state: no_bartender | no_table | dirty_seat | reopen_waiting | lack_table | slow_bar | fresh_open | low_traffic | healthy
static func diagnose_business(simulation: TavernSimulation, awaiting_post_reopen_sale: bool = false) -> Dictionary:
	var progress: TavernProgress = simulation.progress
	var summary: Dictionary = progress.summary()
	var seats: Dictionary = live_seat_counts(simulation)
	var traffic: Dictionary = normalized_traffic_counts(simulation)
	var open_bars: int = simulation.open_bar_slots()
	var max_bars: int = 2 if progress.level() >= 2 else 1
	var tables: int = int(seats["tables"])
	var total_seats: int = int(seats["total"])
	var free_seats: int = int(seats["free"])
	var dirty_seats: int = int(seats["dirty"])
	var used_seats: int = int(seats["used"])
	var waiting_seats: int = int(seats["waiting"])
	var has_cleaner: bool = simulation.station_cat("clean_0") != null
	var active_orders: int = (0 if simulation.slot_guests[0].is_empty() else 1) + (0 if simulation.slot_guests[1].is_empty() else 1)
	var seen: int = int(traffic["seen"])
	var entered: int = int(traffic["entered"])
	var lost_closed: int = roundi(float(summary["lost_closed"]))
	var lost_seat: int = roundi(float(summary["lost_seat"]))
	var lost_slow: int = roundi(float(summary["lost_queue"]) + float(summary["gave_up"]))
	var sales_cnt: int = roundi(float(summary["sales"]))
	var bottleneck: String = _active_bottleneck(summary, open_bars)
	var dirty_share: float = float(summary["dirty_share"])
	var waiting_ratio: float = float(waiting_seats) / float(maxi(1, used_seats + dirty_seats))

	# 1. 无调酒猫在岗
	if open_bars == 0:
		var both_empty: bool = tables == 0
		var title := "暂停接单 · 调酒窗无人且未摆餐桌" if both_empty else (
			"暂停接单 · 两个调酒窗均无猫猫值守" if max_bars >= 2 else "暂停接单 · 调酒窗没有猫猫值守"
		)
		var lost_note := "近2分走过 %d 位路人" % lost_closed if lost_closed > 0 else "路人经过无法点单"
		var next_note := "先去猫猫页派调酒猫，再去建造页摆桌" if both_empty else "去猫猫页派一只猫上调酒窗即可迎客"
		return {
			"state": "no_bartender",
			"severity": "stop",
			"header_alert": "暂停接单",
			"title": title,
			"detail": balance_clauses("%s；%s。" % [lost_note, next_note]),
			"action_tab": "猫猫",
			"action_label": "去安排调酒猫",
			"highlight_plank": "efficiency",
		}

	# 2. 外场未摆餐桌
	if tables == 0:
		var storage_sets: int = simulation.stored_table_sets()
		var how := "摆出库存的 %d 套桌椅" % storage_sets if storage_sets > 0 else "购买并摆出餐桌"
		var lost_note := "近2分因无座走掉 %d 人" % lost_seat if lost_seat > 0 else "客人没有座位无法进店"
		return {
			"state": "no_table",
			"severity": "stop",
			"header_alert": "未摆餐桌",
			"title": "暂停接单 · 外场没有摆放餐桌",
			"detail": balance_clauses("%s；去建造页%s即可迎客。" % [lost_note, how]),
			"action_tab": "建造",
			"action_label": "去摆放餐桌",
			"highlight_plank": "seat",
		}

	# 3. 脏杯占座受阻
	var dirty_blocking: bool = dirty_seats > 0 and (
		(not has_cleaner and (free_seats == 0 or dirty_seats >= 2))
		or (free_seats == 0 and waiting_ratio < TavernProgress.WAITING_SHARE)
		or (bottleneck == "seat" and dirty_share >= 0.2)
	)
	if dirty_blocking:
		var cleaner_reason := "保洁位无猫，空杯需等 16 秒自收" if not has_cleaner else "空杯占住 %d 座（净空 %d/%d 座）" % [dirty_seats, free_seats, total_seats]
		var target_tab := "猫猫" if (not has_cleaner or dirty_share >= 0.2) else "建造"
		return {
			"state": "dirty_seat",
			"severity": "warn",
			"header_alert": "空杯待收",
			"title": "座位受阻 · %d 个座位留有空杯" % dirty_seats,
			"detail": balance_clauses("%s；%s。" % [cleaner_reason, ("建议派猫驻守保洁位" if target_tab == "猫猫" else "可添置餐桌或换高保洁猫")]),
			"action_tab": target_tab,
			"action_label": "去安排保洁猫" if target_tab == "猫猫" else "去添置餐桌",
			"highlight_plank": "seat",
		}

	# 4. 刚从停业派猫复工、首单尚未成交前的短暂承接
	if awaiting_post_reopen_sale:
		var order_note := "客人已在吧台点单等候出杯" if (active_orders > 0 or not simulation.queue.is_empty()) else "等候下一位路人走近吧台"
		return {
			"state": "reopen_waiting",
			"severity": "info",
			"header_alert": "",
			"title": "调酒猫已到岗 · %s" % order_note,
			"detail": "调酒窗 %d/%d 在岗 · 空闲净座 %d/%d，首单成交后更新近期账目。" % [open_bars, max_bars, free_seats, total_seats],
			"action_tab": "",
			"action_label": "",
			"highlight_plank": "",
		}

	# 5. 净座满员缺桌
	var seat_shortage: bool = (bottleneck == "seat" and dirty_share < 0.2) or (
		free_seats == 0 and dirty_seats == 0 and lost_seat > 0 and waiting_ratio < TavernProgress.WAITING_SHARE
	)
	if seat_shortage:
		var can_expand: bool = simulation.stored_table_sets() > 0 or progress.table_sets_owned < progress.max_table_sets()
		var next_step := "可前往建造页摆出库存餐桌或添置新餐桌" if can_expand else (
			"升级酒馆可开放新桌，也可先在酒单提高单价" if progress.level() < TavernCatalog.MAX_LEVEL else "已摆满 4 套桌椅，可在酒单换上高价偏好酒"
		)
		return {
			"state": "lack_table",
			"severity": "warn",
			"header_alert": "",
			"title": "座位紧缺 · %d 套桌椅满座走掉 %d 人" % [tables, maxi(1, lost_seat)],
			"detail": next_step + "。",
			"action_tab": "建造" if can_expand else "酒单",
			"action_label": "去扩充餐桌" if can_expand else "去调整酒单",
			"highlight_plank": "seat",
		}

	# 6. 出杯效率偏慢
	if bottleneck == "efficiency" or (open_bars < max_bars and simulation.queue.size() >= 2):
		var cherry_save_pct: int = roundi((1.0 - TavernCatalog.GARNISH_TIME_FACTOR[2]) * 100.0)
		var bar_reason := "2号调酒窗尚未派猫（仅开 %d/%d 窗）" % [open_bars, max_bars] if open_bars < max_bars else "排队或久等走掉 %d 人" % maxi(1, lost_slow)
		var bar_next := "去猫猫页补齐 2号调酒窗" if open_bars < max_bars else "可换高调酒猫，或改配樱桃签省时 %d%%" % cherry_save_pct
		return {
			"state": "slow_bar",
			"severity": "warn",
			"header_alert": "",
			"title": "出杯偏慢 · 吧台排队积压",
			"detail": balance_clauses("%s；%s。" % [bar_reason, bar_next]),
			"action_tab": "猫猫",
			"action_label": "去调整排班",
			"highlight_plank": "efficiency",
		}

	# 7. 白天清闲时段（按当前累计已服务数计算真实昼夜单客掉率与封顶后百分点差值，不把单客概率说成总量）
	var entry_pct: int = roundi(float(traffic["rate"]) * 100.0)
	if not simulation.is_night() and (bottleneck == "traffic" or seen < 5 or entry_pct < 45):
		var dm: Dictionary = daytime_drop_metrics(progress)
		var cap_tag := "封顶" if bool(dm["day_capped"]) else ""
		return {
			"state": "low_traffic",
			"severity": "info",
			"header_alert": "",
			"title": "白天清闲时段 · 客流约为夜晚四成",
			"detail": balance_clauses("当前单客离店掉率 %d%%%s（夜晚 %d%%，高 %d 个百分点），单杯调酒省时 %d%%；可点「跳到夜晚」恢复客流。" % [
				int(dm["day_pct"]), cap_tag, int(dm["night_pct"]), int(dm["delta_pts"]), int(dm["time_save_pct"])
			]),
			"action_tab": "",
			"action_label": "",
			"highlight_plank": "",
		}

	# 8. 刚开店、刚读档或夜晚近2分样本尚少
	if seen < 5 and sales_cnt == 0:
		if progress.served_total == 0:
			return {
				"state": "fresh_open",
				"severity": "good",
				"header_alert": "",
				"title": "新店已开张 · 猫咪正自动迎客",
				"detail": "调酒窗 %d/%d 在岗 · 空闲净座 %d/%d，首单成交后记录近期账目。" % [open_bars, max_bars, free_seats, total_seats],
				"action_tab": "",
				"action_label": "",
				"highlight_plank": "",
			}
		if used_seats > 0:
			return {
				"state": "fresh_open",
				"severity": "good",
				"header_alert": "",
				"title": "营业正常 · 店内正在接待 %d 位客人" % used_seats,
				"detail": "调酒窗 %d/%d 在岗 · 空闲净座 %d/%d，满 5 位路人后统计进店率。" % [open_bars, max_bars, free_seats, total_seats],
				"action_tab": "",
				"action_label": "",
				"highlight_plank": "",
			}
		return {
			"state": "fresh_open",
			"severity": "good",
			"header_alert": "",
			"title": "营业正常 · 等候路人经过店前",
			"detail": "调酒窗 %d/%d 在岗 · 空闲净座 %d/%d，满 5 位路人后统计进店率。" % [open_bars, max_bars, free_seats, total_seats],
			"action_tab": "",
			"action_label": "",
			"highlight_plank": "",
		}

	# 9. 夜晚进店率偏低
	if bottleneck == "traffic":
		return {
			"state": "low_traffic",
			"severity": "warn",
			"header_alert": "",
			"title": "进店客人偏少 · 近2分 %d 人经过、%d 人进店" % [seen, entered],
			"detail": "可在酒单上架高吸引酒款，或在建造页布置陈设提高繁荣度。",
			"action_tab": "酒单",
			"action_label": "去调整酒单",
			"highlight_plank": "traffic",
		}

	# 10. 正常顺畅营业
	return {
		"state": "healthy",
		"severity": "good",
		"header_alert": "",
		"title": "营业顺畅 · 近 2 分钟已售 %d 杯" % sales_cnt,
		"detail": "调酒窗 %d/%d 在岗 · 空闲净座 %d/%d · 进店率 %d%%。" % [open_bars, max_bars, free_seats, total_seats, entry_pct],
		"action_tab": "",
		"action_label": "",
		"highlight_plank": "",
	}


## 为空缺工位挑选推荐候选猫，支持排除已被前一空槽推荐的猫。
static func pick_candidate_for_station(simulation: TavernSimulation, station_id: String, excluded_uid: int = -1) -> TavernCat:
	if not simulation.station_unlocked(station_id):
		return null
	var skill: String = str(TavernCatalog.STATIONS[station_id]["skill"])
	var best_idle: TavernCat = null
	var best_idle_score: float = -1.0
	for cat: TavernCat in simulation.progress.cats:
		if cat.uid != excluded_uid and cat.station.is_empty():
			var spd: float = cat.work_speed(skill)
			if spd > best_idle_score:
				best_idle_score = spd
				best_idle = cat
	if best_idle != null:
		return best_idle
	if excluded_uid > 0:
		var fallback := pick_candidate_for_station(simulation, station_id, -1)
		if fallback != null and fallback.station.is_empty():
			return fallback
	var best_other: TavernCat = null
	var best_other_score: float = -1.0
	for cat: TavernCat in simulation.progress.cats:
		if cat.uid == excluded_uid or cat.station == station_id:
			continue
		if station_id == "clean_0" and cat.station.begins_with("bar") and simulation.open_bar_slots() <= 1:
			continue
		var spd: float = cat.work_speed(skill)
		if spd > best_other_score:
			best_other_score = spd
			best_other = cat
	return best_other


## 针对当前选中的猫咪生成两行清爽说明：第一行直接解释调酒/保洁/魅力对应的岗位作用，第二行说明换岗后果（均不超单行上限，零孤字）。
static func selected_cat_detail(simulation: TavernSimulation, cat: TavernCat) -> Dictionary:
	var craft_spd: float = cat.work_speed("craft")
	var tidy_spd: float = cat.work_speed("tidy")
	var charm_spd: float = cat.work_speed("charm")
	var trait_full: String = cat.personality_title()
	var trait_short: String = cat.personality_short()
	var role_line := "「%s」%d级·%s · 调酒%.2f(出杯) 保洁%.2f(收杯) 魅力%.2f(揽客)" % [
		cat.name, cat.level(), trait_full, craft_spd, tidy_spd, charm_spd
	]
	if visual_cols(role_line) > 33.5:
		role_line = "「%s」%d级·%s · 调酒%.2f(出杯) 保洁%.2f(收杯) 魅力%.2f(揽客)" % [
			cat.name, cat.level(), trait_short, craft_spd, tidy_spd, charm_spd
		]
	if visual_cols(role_line) > 34.0:
		role_line = "「%s」%d级 · 调酒%.2f(出杯) 保洁%.2f(收杯) 魅力%.2f(揽客)" % [
			cat.name, cat.level(), craft_spd, tidy_spd, charm_spd
		]

	var open_bars: int = simulation.open_bar_slots()
	var bar2_open: bool = simulation.station_unlocked("bar_1")
	var effect_line := ""
	var is_warn := false
	if cat.station.begins_with("bar"):
		var slot_label := station_short(cat.station)
		if open_bars <= 1:
			is_warn = true
			effect_line = "当前唯一在岗调酒猫，调去保洁位或转为待机将暂停接单。"
		else:
			effect_line = "正在%s出杯，调离后仍剩另 1 个调酒窗继续迎客。" % slot_label
	elif cat.station == "clean_0":
		if open_bars == 0:
			effect_line = "正在保洁位收杯；改派调酒窗可恢复迎客，空杯改16秒自收。"
		else:
			effect_line = "正在保洁位收杯；若调离，餐桌空杯需等 16 秒才会自动收走。"
	else:
		var morale_pct: int = roundi(simulation.club_morale_bonus() * 100.0)
		var morale_note := ("，全队出杯收杯鼓舞+%d%%" % morale_pct) if morale_pct > 0 else ("，每售%d杯自动历练成长" % TavernCatalog.IDLE_SALES_PER_CAT_WORK)
		if open_bars == 0:
			effect_line = "当前在外场待机揽客%s；派上调酒窗即可恢复迎客（出杯×%.2f）。" % [morale_note, craft_spd]
		elif bar2_open and simulation.station_cat("bar_1") == null:
			effect_line = "当前在外场待机揽客%s；点「2号」可开启双调酒窗同时出杯。" % morale_note
		elif simulation.station_cat("bar_0") != null:
			var b0: TavernPerson = simulation.station_cat("bar_0")
			effect_line = "当前待机揽客%s；点「1号」将替下%s（出杯 %.2f→%.2f）。" % [
				morale_note, b0.cat.name, b0.cat.work_speed("craft"), craft_spd
			]
		else:
			effect_line = "当前在外场待机揽客%s，可随时派往调酒窗或保洁位。" % morale_note
	var next_works: int = cat.works_for_next_level()
	var work_prog := ("当班%d/%d次" % [cat.works, next_works]) if next_works > 0 else ("当班%d次(满级)" % cat.works)
	var purr_note := ("·呼噜+8%%(%ds)" % maxi(1, roundi(cat.purr_left))) if cat.is_purring() else ""
	var career_line := "履历：%s·%s · %s · 顺毛%d次%s" % [
		cat.career_badge(), cat.specialty_label(), work_prog, cat.pet_count, purr_note
	]
	if visual_cols(career_line) > 27.0:
		var compact_purr := "·呼噜" if cat.is_purring() else ""
		career_line = "履历：%s·%s · %s · 顺毛%d次%s" % [
			cat.career_badge(), cat.specialty_label(), work_prog, cat.pet_count, compact_purr
		]
	if visual_cols(career_line) > 27.5:
		career_line = "履历：%s · %s · 顺毛%d次" % [cat.career_badge(), work_prog, cat.pet_count]
	return {
		"line1": balance_clauses(role_line),
		"line2": balance_clauses(effect_line),
		"career_line": career_line,
		"warn": is_warn,
	}


## 排班变更后的单条简明结果反馈（短暂提示 2.4 秒，不堆叠队列）。
static func format_shift_outcome(
	simulation: TavernSimulation,
	cat: TavernCat,
	prev_station: String,
	target_station: String,
	was_closed: bool,
	displaced_name: String,
	displaced_speed: float
) -> String:
	var now_open: int = simulation.open_bar_slots()
	if target_station.is_empty():
		if now_open == 0 and prev_station.begins_with("bar"):
			return "已撤下%s，调酒窗无人，暂停接单" % cat.name
		if prev_station == "clean_0":
			return "%s转为待机揽客，空杯将按 16 秒自动收走" % cat.name
		return "%s已转为待机揽客" % cat.name

	var skill: String = str(TavernCatalog.STATIONS[target_station]["skill"])
	var spd: float = cat.work_speed(skill)
	var target_name: String = station_short(target_station)
	var clean_tail := "（保洁空出，空杯16秒自收）" if (prev_station == "clean_0" and target_station.begins_with("bar")) else ""
	if prev_station.begins_with("bar") and target_station == "clean_0" and now_open == 0:
		return "%s改去保洁位，调酒窗已空，暂停接单" % cat.name
	if was_closed and now_open > 0:
		return "已派%s去%s（×%.2f），恢复接单%s" % [cat.name, target_name, spd, clean_tail]
	if not displaced_name.is_empty():
		return "%s替下%s值守%s（×%.2f → ×%.2f）%s" % [cat.name, displaced_name, target_name, displaced_speed, spd, clean_tail]
	return "已派%s值守%s（×%.2f）%s" % [cat.name, target_name, spd, clean_tail]


## 研发页顶部：当高阶原料因繁荣度不足无法产出时的单行自然中文提醒。
static func research_prosperity_notice(simulation: TavernSimulation) -> Dictionary:
	var progress: TavernProgress = simulation.progress
	var pros: int = progress.prosperity
	var lv: int = progress.level()
	var step0: int = TavernCatalog.PROSPERITY_STEPS[0]
	var step1: int = TavernCatalog.PROSPERITY_STEPS[1]
	var need_step0: bool = false
	var need_plum: bool = false
	for drink_id: String in TavernCatalog.DRINK_ORDER:
		if drink_id in progress.recipes or drink_id in DrinkTrial.HOUSE:
			continue
		var drink: Dictionary = TavernCatalog.drink(drink_id)
		if lv < int(drink["level"]):
			continue
		var missing: Dictionary = progress.missing_for(drink_id)
		for mat_id: String in missing:
			if mat_id in ["mint_leaf", "coffee_bean", "smoked_plum"]:
				need_step0 = true
			if mat_id == "smoked_plum":
				need_plum = true
	if pros < step0 and (need_step0 or lv >= 3):
		var gap: int = step0 - pros
		return {
			"show": true,
			"text": "当前繁荣 %d，还差 %d 繁荣引来兔子与浣熊(离店可掉新料)" % [pros, gap],
			"jump_tab": "建造",
			"jump_label": "去布置",
		}
	if pros < step1 and need_plum and int(progress.materials.get("smoked_plum", 0)) == 0:
		var gap1: int = step1 - pros
		var fox_now: int = int(TavernCatalog.SPECIES["customer_fox"]["weights"][progress.prosperity_level()])
		var fox_main: int = int(TavernCatalog.SPECIES["customer_fox"]["weights"][2])
		return {
			"show": true,
			"text": "狐狸当前偶访(%d%%)，还差 %d 繁荣升常客(%d%%，离店可掉烟熏梅)" % [fox_now, gap1, fox_main],
			"jump_tab": "建造",
			"jump_label": "去布置",
		}
	return {"show": false, "text": "", "jump_tab": "", "jump_label": ""}


## 研发页当前选中配方的自然中文详情（明确对应顾客喝任意在售酒离店时按当前概率掉落，不暗示卖指定酒才必掉）。
static func selected_recipe_detail(simulation: TavernSimulation, drink_id: String) -> Dictionary:
	var progress: TavernProgress = simulation.progress
	var drink: Dictionary = TavernCatalog.drink(drink_id)
	var req_lv: int = int(drink["level"])
	var lv_locked: bool = progress.level() < req_lv
	var missing: Dictionary = progress.missing_for(drink_id)
	var appeals: Array = drink["appeal"]
	var fav_sp: String = str(drink["favorite"])
	var fav_pts: int = roundi(TavernCatalog.FAVORITE_APPEAL_BONUS * 100.0)
	var fav_part := "%s偏爱(+%d点吸引)" % [species_title(fav_sp), fav_pts] if not fav_sp.is_empty() else "无特定物种偏爱"
	var line1 := "「%s」%s · 本酒吸引：员工客%d%% / 组长客%d%% / 总监客%d%%" % [
		str(drink["name"]),
		fav_part,
		roundi(float(appeals[0]) * 100.0),
		roundi(float(appeals[1]) * 100.0),
		roundi(float(appeals[2]) * 100.0),
	]

	if not lv_locked and missing.is_empty():
		return {
			"ready": true,
			"line1": balance_clauses(line1),
			"line2": "所需原料已齐备，试调达到 60 分即可定稿上架。",
			"jump_tab": "",
			"jump_label": "",
		}
	if missing.is_empty() and lv_locked:
		return {
			"ready": false,
			"line1": balance_clauses(line1),
			"line2": "原料已齐备；升到 %d 级可定稿上架，现在可先试调练手。" % req_lv,
			"jump_tab": "",
			"jump_label": "",
		}

	var lack_clauses := PackedStringArray()
	var need_decor: bool = false
	var charm: float = simulation.charm_bonus()
	var p_lv: int = progress.prosperity_level()
	var cur_drop_pct: int = roundi(progress.drop_chance(not simulation.is_night()) * 100.0)
	for mat_id: String in drink["cost"]:
		if not missing.has(mat_id):
			continue
		var short_cnt: int = int(missing[mat_id])
		var mat_name: String = TavernCatalog.material_name(mat_id)
		var sp_id: String = str(TavernCatalog.MATERIALS[mat_id]["from"])
		var sp_name: String = species_title(sp_id)
		var min_p: int = species_min_prosperity(sp_id)
		var main_p: int = species_mainstream_prosperity(sp_id)
		var w_now: int = int(TavernCatalog.SPECIES[sp_id]["weights"][clampi(p_lv, 0, 3)])
		if w_now == 0:
			need_decor = true
			lack_clauses.append("%s×%d(%s，满%d繁荣来，差%d)" % [
				mat_name, short_cnt, sp_name, min_p, min_p - progress.prosperity
			])
		elif progress.prosperity < main_p:
			need_decor = true
			lack_clauses.append("%s×%d(%s偶访，满%d繁荣常驻，差%d)" % [
				mat_name, short_cnt, sp_name, main_p, main_p - progress.prosperity
			])
		else:
			var tier: int = TavernCatalog.species_tier(sp_id)
			var chance_pct: int = roundi(progress.entry_chance(tier, sp_id, charm) * 100.0)
			lack_clauses.append("%s×%d(%s，空座意愿%d%%)" % [mat_name, short_cnt, sp_name, chance_pct])

	var prefix := "%d级定稿 · " % req_lv if lv_locked else ""
	var drop_rule_tail := "对应客人喝任意酒离店有%d%%概率掉。" % cur_drop_pct
	var joined_lack := prefix + "还缺 " + "、".join(lack_clauses)
	return {
		"ready": false,
		"line1": balance_clauses(line1),
		"line2": balance_clauses(joined_lack) + "\n" + drop_rule_tail,
		"jump_tab": "建造" if need_decor else "酒单",
		"jump_label": "去布置" if need_decor else "看酒单",
	}


## 计算某款酒的 1.0× 基准调制用时与计入当前在岗调酒猫速度及昼夜加成后的实际出杯秒数。
static func format_mix_timing(simulation: TavernSimulation, drink_id: String) -> String:
	var progress: TavernProgress = simulation.progress
	var base_sec: float = progress.mix_seconds(drink_id)
	var day_mult: float = 1.0 if simulation.is_night() else TavernCatalog.DAY_CRAFT_BONUS
	var morale_mult: float = 1.0 + simulation.club_morale_bonus()
	var actuals: Array[float] = []
	for slot: int in 2:
		var holder: TavernPerson = simulation.station_cat("bar_%d" % slot)
		if holder != null:
			var spd: float = maxf(0.1, holder.cat.work_speed("craft") * day_mult * morale_mult)
			actuals.append(base_sec / spd)
	if actuals.is_empty():
		return "基准%.1f秒(当前无调酒猫)" % base_sec
	actuals.sort()
	var min_s: float = actuals[0]
	var max_s: float = actuals[actuals.size() - 1]
	var prefix := "实调" if simulation.is_night() else "白天实调"
	if absf(max_s - min_s) < 0.15:
		return "基准%.1f秒→%s%.1f秒" % [base_sec, prefix, min_s]
	return "基准%.1f秒→%s%.1f~%.1f秒" % [base_sec, prefix, min_s, max_s]


## 计算某品级下全部物种在「有干净空座且吧台可接单」时的理论进店意愿区间 [最低%, 最高%]。
static func tier_willingness_range(progress: TavernProgress, tier_idx: int, charm: float) -> Vector2i:
	var low: int = 100
	var high: int = 0
	var found: bool = false
	for sp_id: String in TavernCatalog.SPECIES_ORDER:
		if TavernCatalog.species_tier(sp_id) == tier_idx:
			var pct: int = roundi(progress.entry_chance(tier_idx, sp_id, charm) * 100.0)
			low = mini(low, pct)
			high = maxi(high, pct)
			found = true
	return Vector2i(low, high) if found else Vector2i.ZERO


static func _hypothetical_entry_pct(progress: TavernProgress, drink_id: String, tier_idx: int, sp_id: String, charm: float) -> int:
	var drink: Dictionary = TavernCatalog.drink(drink_id)
	var cand_appeal: float = progress.attraction(drink_id, tier_idx)
	var fav: String = str(drink["favorite"])
	if not fav.is_empty() and fav == sp_id:
		cand_appeal += TavernCatalog.FAVORITE_APPEAL_BONUS
	var best_menu: float = maxf(progress.menu_appeal(tier_idx, sp_id), cand_appeal)
	var relevance: float = clampf(best_menu / TavernCatalog.AMBIENT_APPEAL_PIVOT, TavernCatalog.AMBIENT_APPEAL_FLOOR, 1.0)
	return roundi(clampf(best_menu + (progress.prosperity_bonus() + charm) * relevance, 0.05, 0.95) * 100.0)


## 酒单页当前选中酒款的自然中文详情：
## 1. 杯饰严格表述为单杯用时延长/缩短与吸引百分点；同步列出基准秒数与当前在岗/昼夜实调秒数。
## 2. 物种偏爱仅陈述吸引与付价加成（未上架时可直接预览上架对该客意愿的提升），不暗示卖指定酒才掉材料。
## 3. 理论意愿定名为「空座接单时进店意愿」，如实展示同级多物种的最低~最高区间及未到访/偶访条件。
static func selected_menu_drink_detail(simulation: TavernSimulation, drink_id: String) -> Dictionary:
	var progress: TavernProgress = simulation.progress
	var drink: Dictionary = TavernCatalog.drink(drink_id)
	var score: int = progress.rating(drink_id)
	var stars: int = progress.infusion_stars(drink_id)
	var star_clause: String = (" · 精酿%d星" % stars) if stars > 0 else ""
	var style: int = clampi(progress.garnish(drink_id), 0, DrinkTrial.GARNISHES.size() - 1)
	var sold: int = int(progress.drink_sales.get(drink_id, 0))
	var timing_txt: String = format_mix_timing(simulation, drink_id)
	var line1 := ""
	if score >= DrinkTrial.MIN_QUALITY:
		var g_name: String = DrinkTrial.GARNISHES[style]
		var ap_pts: int = roundi(TavernCatalog.GARNISH_APPEAL_BONUS[style] * 100.0)
		var tm_pct: int = roundi((TavernCatalog.GARNISH_TIME_FACTOR[style] - 1.0) * 100.0)
		var g_fx := "标准用时"
		if ap_pts != 0 or tm_pct != 0:
			var ap_clause := ("吸引+%d个百分点" % ap_pts) if ap_pts > 0 else (("吸引-%d个百分点" % absi(ap_pts)) if ap_pts < 0 else "吸引不变")
			var tm_clause := ("用时+%d%%" % tm_pct) if tm_pct > 0 else (("用时-%d%%" % absi(tm_pct)) if tm_pct < 0 else "标准用时")
			g_fx = ("%s，%s" % [tm_clause, ap_clause]) if tm_pct < 0 else ("%s，%s" % [ap_clause, tm_clause])
		line1 = "「%s」%d分%s · 配%s(%s) · %s · 售%d杯" % [progress.drink_name(drink_id), score, star_clause, g_name, g_fx, timing_txt, sold]
	else:
		line1 = "「%s」基础配方%s · %s · 已售%d杯" % [progress.drink_name(drink_id), star_clause, timing_txt, sold]

	var charm: float = simulation.charm_bonus()
	var on_menu: bool = drink_id in progress.menu
	var fav_sp: String = str(drink["favorite"])
	var fav_text := "无特定物种偏爱"
	if not fav_sp.is_empty():
		var fav_ap_pts: int = roundi(TavernCatalog.FAVORITE_APPEAL_BONUS * 100.0)
		var boost_pct: int = roundi((TavernCatalog.FAVORITE_PRICE_BONUS - 1.0) * 100.0)
		if not on_menu:
			var f_tier: int = TavernCatalog.species_tier(fav_sp)
			var cur_p: int = roundi(progress.entry_chance(f_tier, fav_sp, charm) * 100.0)
			var next_p: int = _hypothetical_entry_pct(progress, drink_id, f_tier, fav_sp, charm)
			if next_p > cur_p:
				fav_text = "%s偏爱(付价+%d%%，上架该客意愿%d%%→%d%%)" % [species_title(fav_sp), boost_pct, cur_p, next_p]
			else:
				fav_text = "%s偏爱(对该客吸引+%d点·付价+%d%%)" % [species_title(fav_sp), fav_ap_pts, boost_pct]
		else:
			fav_text = "%s偏爱(对该客吸引+%d点·付价+%d%%)" % [species_title(fav_sp), fav_ap_pts, boost_pct]
	elif not on_menu:
		var best_gain: int = 0
		var best_tier_idx: int = -1
		var best_cur: int = 0
		var best_nxt: int = 0
		for t_i: int in 3:
			for sp_check: String in TavernCatalog.SPECIES_ORDER:
				if TavernCatalog.species_tier(sp_check) == t_i:
					var c_p: int = roundi(progress.entry_chance(t_i, sp_check, charm) * 100.0)
					var n_p: int = _hypothetical_entry_pct(progress, drink_id, t_i, sp_check, charm)
					if n_p - c_p > best_gain:
						best_gain = n_p - c_p
						best_tier_idx = t_i
						best_cur = c_p
						best_nxt = n_p
		if best_gain > 0 and best_tier_idx >= 0:
			var t_names: Array[String] = ["员工客", "组长客", "总监客"]
			fav_text = "无特定偏爱(上架%s意愿%d%%→%d%%)" % [t_names[best_tier_idx], best_cur, best_nxt]

	var a0: int = roundi(progress.attraction(drink_id, 0) * 100.0)
	var a1: int = roundi(progress.attraction(drink_id, 1) * 100.0)
	var a2: int = roundi(progress.attraction(drink_id, 2) * 100.0)
	var line2 := "%s · 本酒吸引：员工客%d%% 组长客%d%% 总监客%d%%" % [fav_text, a0, a1, a2]

	var pros: int = progress.prosperity
	var s0: int = TavernCatalog.PROSPERITY_STEPS[0]
	var s1: int = TavernCatalog.PROSPERITY_STEPS[1]
	var guest_nouns: Array[String] = ["员工客", "组长客", "总监客"]
	var tier_rates := PackedStringArray()
	for tier_idx: int in 3:
		var rng_pct: Vector2i = tier_willingness_range(progress, tier_idx, charm)
		var pct_txt: String = ("%d%%" % rng_pct.x) if rng_pct.x == rng_pct.y else ("%d%%~%d%%" % [rng_pct.x, rng_pct.y])
		var g_noun: String = guest_nouns[tier_idx]
		if tier_idx == 1 and pros < s0:
			tier_rates.append("%s%s(满%d繁荣来)" % [g_noun, pct_txt, s0])
		elif tier_idx == 2 and pros < s0:
			tier_rates.append("%s%s(满%d偶访)" % [g_noun, pct_txt, s0])
		elif tier_idx == 2 and pros < s1:
			tier_rates.append("%s%s(偶访,满%d繁荣常驻)" % [g_noun, pct_txt, s1])
		else:
			tier_rates.append("%s%s" % [g_noun, pct_txt])
	var line3 := "空座接单时进店意愿：" + " · ".join(tier_rates)

	return {
		"line1": balance_clauses(line1),
		"line2": balance_clauses(line2),
		"line3": balance_clauses(line3),
	}


## 生成酒单页选中酒款的精酿按钮紧凑文本与可用状态。
static func infusion_button_spec(progress: TavernProgress, drink_id: String, ultra_compact: bool = false) -> Dictionary:
	var stars: int = progress.infusion_stars(drink_id)
	if stars >= TavernCatalog.MAX_INFUSION_STARS:
		return {"text": "满3星" if ultra_compact else "精酿满3星", "ready": false, "maxed": true}
	var cost: Dictionary = progress.next_infusion_cost(drink_id)
	var missing: Dictionary = progress.missing_for_infusion(drink_id)
	if missing.is_empty() and not cost.is_empty():
		var parts := PackedStringArray()
		for mat: String in cost:
			parts.append("%s%d" % [TavernCatalog.material_name(mat), int(cost[mat])])
		var cost_short := "·".join(parts)
		if ultra_compact or visual_cols("精酿%d星(%s)" % [stars + 1, cost_short]) > 13.0:
			return {"text": "精酿%d星" % (stars + 1), "ready": true, "maxed": false}
		return {"text": "精酿%d星(%s)" % [stars + 1, cost_short], "ready": true, "maxed": false}
	for mat: String in missing:
		var m_name: String = TavernCatalog.material_name(mat)
		var short_n: int = int(missing[mat])
		return {
			"text": ("缺料%d" % short_n) if ultra_compact else ("精酿缺%s×%d" % [m_name, short_n]),
			"ready": false,
			"maxed": false,
		}
	return {"text": "精酿", "ready": false, "maxed": false}


## 建造页街景繁荣进度与下一门槛自然中文说明（对齐最新物种权重表，明确可掉而非必掉，均衡断行零孤字）。
static func prosperity_milestone_report(progress: TavernProgress) -> Dictionary:
	var pros: int = progress.prosperity
	var bonus_pct: int = roundi(progress.prosperity_bonus() * 100.0)
	var s0: int = TavernCatalog.PROSPERITY_STEPS[0]
	var s1: int = TavernCatalog.PROSPERITY_STEPS[1]
	var s2: int = TavernCatalog.PROSPERITY_STEPS[2]
	if pros < s0:
		var fox_w1: int = int(TavernCatalog.SPECIES["customer_fox"]["weights"][1])
		var line_a := "满 %d 繁荣：引来画手兔子(可掉薄荷叶)、连帽浣熊(可掉咖啡豆)" % s0
		var line_b := ("并偶访围巾狐狸(%d%%，可掉烟熏梅)，全桌小费+6%%·解锁猫草座" % fox_w1) if fox_w1 > 0 else "全桌离店小费自动升至 +6%，并解锁荧光猫草座"
		return {
			"next": s0,
			"gap": s0 - pros,
			"ratio": float(pros) / float(maxi(1, s0)),
			"progress_text": "街景繁荣 %d/%d（还差 %d 繁荣）· 进店+%d%%" % [pros, s0, s0 - pros, bonus_pct],
			"result_text": line_a + "\n" + line_b,
		}
	if pros < s1:
		var fox_w2: int = int(TavernCatalog.SPECIES["customer_fox"]["weights"][2])
		return {
			"next": s1,
			"gap": s1 - pros,
			"ratio": float(pros - s0) / float(maxi(1, s1 - s0)),
			"progress_text": "街景繁荣 %d/%d（还差 %d 繁荣）· 进店+%d%%" % [pros, s1, s1 - pros, bonus_pct],
			"result_text": "满%d繁荣：围巾狐狸升常客(%d%%，可掉烟熏梅)，全桌小费+12%%·解锁铆钉座" % [s1, fox_w2],
		}
	if pros < s2:
		var fox_w3: int = int(TavernCatalog.SPECIES["customer_fox"]["weights"][3])
		return {
			"next": s2,
			"gap": s2 - pros,
			"ratio": float(pros - s1) / float(maxi(1, s2 - s1)),
			"progress_text": "街景繁荣 %d/%d（还差 %d 繁荣）· 进店+%d%%" % [pros, s2, s2 - pros, bonus_pct],
			"result_text": "满 %d 繁荣：围巾狐狸比重升至 %d%%，全桌小费+18%%·解锁天鹅绒座" % [s2, fox_w3],
		}
	return {
		"next": -1,
		"gap": 0,
		"ratio": 1.0,
		"progress_text": "街景繁荣 %d（已达最高档）· 进店+%d%%" % [pros, bonus_pct],
		"result_text": "六类客群全部常驻到访，全桌自动享+18%小费，四款外观可自由换装",
	}


## 建造页选中陈设的操作前后繁荣度与客群门槛变化自然中文说明（语义均衡断行，无孤字）。
static func selected_decor_detail(progress: TavernProgress, layout: TavernLayout, decor_id: String) -> String:
	if not TavernCatalog.DECOR.has(decor_id):
		return ""
	var entry: Dictionary = TavernCatalog.DECOR[decor_id]
	var title: String = str(entry["name"])
	var gain: int = int(entry["prosperity"])
	var cost: int = int(entry["cost"])
	var req_lv: int = int(entry["level"])
	var placed: bool = layout.decor.has(decor_id)
	var owned: bool = decor_id in progress.decor_owned
	var cur: int = progress.prosperity
	var before_lv: int = TavernCatalog.prosperity_level(cur)
	var s0: int = TavernCatalog.PROSPERITY_STEPS[0]
	var s1: int = TavernCatalog.PROSPERITY_STEPS[1]
	var s2: int = TavernCatalog.PROSPERITY_STEPS[2]

	if placed:
		var after_remove: int = maxi(0, cur - gain)
		var after_lv: int = TavernCatalog.prosperity_level(after_remove)
		if after_lv < before_lv:
			var lost_tier := "%d 繁荣门槛（兔子、浣熊与狐狸暂停到访）" % s0 if before_lv == 1 else (
				"%d 繁荣门槛（围巾狐狸退回偶访）" % s1 if before_lv == 2 else "%d 繁荣最高客群档" % s2
			)
			return balance_clauses("「%s」已摆在街面：收起减少 %d 繁荣（降至 %d），将低于 %s。" % [title, gain, after_remove, lost_tier])
		return balance_clauses("「%s」已摆在街面（+%d 繁荣），可在场内拖动，或收起放入库存。" % [title, gain])

	if not owned and progress.level() < req_lv:
		return balance_clauses("「%s」（%d 金，提供 +%d 繁荣）：酒馆升到 %d 级后开放购买。" % [title, cost, gain, req_lv])

	var after_add: int = cur + gain
	var new_lv: int = TavernCatalog.prosperity_level(after_add)
	var cross_note := ""
	if new_lv > before_lv:
		cross_note = "，跨过 %d 繁荣门槛引来兔子与浣熊" % s0 if new_lv == 1 else (
			"，跨过 %d 繁荣门槛让围巾狐狸升为常客" % s1 if new_lv == 2 else "，达到 %d 繁荣最高客群档" % s2
		)
	else:
		var next_step: int = s0 if after_add < s0 else (s1 if after_add < s1 else (s2 if after_add < s2 else -1))
		if next_step > 0:
			cross_note = "，距 %d 繁荣门槛还差 %d 繁荣" % [next_step, next_step - after_add]

	if owned:
		return balance_clauses("「%s」已在库存：摆出后繁荣由 %d 升至 %d（+%d）%s。" % [title, cur, after_add, gain, cross_note])
	if progress.coins < cost:
		return balance_clauses("「%s」售价 %d 金（还差 %d 金）：购摆后繁荣升至 %d%s。" % [
			title, cost, cost - progress.coins, after_add, cross_note
		])
	return balance_clauses("「%s」购买后自动摆出：繁荣由 %d 升至 %d（+%d）%s。" % [title, cur, after_add, gain, cross_note])


## 判断某条短提示是否与当前硬停业状态下屋顶常驻补救横幅重复表达同一停业原因（用于消除跨昼夜双条停业横幅同屏叠挂）。
static func is_synonymous_closed_notice(message: String, simulation: TavernSimulation) -> bool:
	if simulation == null or message.is_empty():
		return false
	if simulation.open_bar_slots() > 0 and not simulation.layout.sets.is_empty():
		return false
	for token: String in ["暂不迎客", "派猫当班才迎客", "摆桌派猫后迎客", "店铺仍收着摊", "暂停接单"]:
		if message.contains(token):
			return true
	return false


## 外场对白气泡只读优先级与同因去重分类：
## priority: 4=玩家点击/猫升级即时反馈 > 3=吧台点单与久等放弃 > 2=运营拒客原因反馈 > 1=路过/就座/离店/待机日常闲聊
## reason_key 非空时，同一原因同屏至多保留 1 条气泡，避免停业或满座时多角色同因刷屏。
static func classify_person_speech(simulation: TavernSimulation, person: TavernPerson) -> Dictionary:
	if person == null or person.speech.is_empty():
		return {"priority": 0, "reason_key": ""}
	var line: String = person.speech
	if person.action == "react_click" or person.landing > 0.0 or line.contains("熟练"):
		return {"priority": 4, "reason_key": ""}
	if line in TavernCatalog.GIVE_UP_LINES:
		return {"priority": 3, "reason_key": "give_up_slow"}
	if line in TavernCatalog.GIVE_UP_NO_CAT_LINES:
		return {"priority": 3, "reason_key": "closed_bar"}
	if not person.is_cat() and person.state in ["ordering", "waiting", "to_counter"]:
		return {"priority": 3, "reason_key": ""}
	for turn_key: String in TavernCatalog.TURNAWAY_LINES:
		var pool: Array = TavernCatalog.TURNAWAY_LINES[turn_key]
		if line in pool:
			if turn_key == "no_bartender":
				return {"priority": 2, "reason_key": "closed_bar"}
			if turn_key == "no_table":
				return {"priority": 2, "reason_key": "closed_table"}
			if turn_key == "not_interested":
				return {"priority": 1, "reason_key": "not_interested"}
			return {"priority": 2, "reason_key": turn_key}
	if person.is_cat() and (line.contains("店里正歇着") or line.contains("偷个懒")):
		var closed_key := "closed_bar" if (simulation != null and simulation.open_bar_slots() == 0) else "closed_table"
		return {"priority": 1, "reason_key": closed_key}
	return {"priority": 1, "reason_key": ""}

extends RefCounted
class_name DrinkTrial

## 每个酒型的基准为基酒、基酒份数、柠檬、糖浆、冰、手法。试调只用整数份，不读取物理世界。
## 经营定价、杯饰耗时与吸引力修正统一从 TavernCatalog / TavernProgress 实时规则读取，不写死副本。
const SPIRITS: Array[String] = ["月光金酒", "暮色甜酒", "落日威士忌", "破晓伏特加", "黎明朗姆"]
const METHODS: Array[String] = ["搅拌", "摇和"]
const GARNISHES: Array[String] = ["橙片", "薄荷束", "樱桃签"]
const APPEAL_BONUS: Array[float] = TavernCatalog.GARNISH_APPEAL_BONUS
const TIME_FACTOR: Array[float] = TavernCatalog.GARNISH_TIME_FACTOR
const PRICE_FACTOR: Array[float] = TavernCatalog.GARNISH_PRICE_FACTOR
const HOUSE: Array[String] = ["moonlit_meow", "orchard_mist", "violet_dusk", "berry_snow", "sunset_amber",
	"golden_tide", "dawn_rain", "starlight_fizz", "island_post", "coral_sail"]
const TARGETS: Dictionary = {
	"moonlit_meow": [0, 3, 1, 1, 2, 0], "orchard_mist": [0, 3, 3, 2, 2, 1],
	"violet_dusk": [1, 2, 2, 0, 2, 0], "berry_snow": [1, 2, 3, 1, 3, 1],
	"sunset_amber": [2, 4, 0, 1, 1, 0], "golden_tide": [2, 3, 3, 2, 2, 1],
	"dawn_rain": [3, 3, 1, 2, 3, 0], "starlight_fizz": [3, 3, 4, 3, 2, 1],
	"island_post": [4, 4, 1, 2, 1, 0], "coral_sail": [4, 3, 3, 2, 3, 1],
	"pine_lager": [0, 3, 1, 1, 2, 0], "goji_tonic": [1, 2, 3, 0, 2, 1],
	"pepper_mule": [3, 3, 2, 1, 3, 1], "overtime_fizz": [4, 3, 3, 3, 2, 1],
	"forest_sour": [0, 4, 4, 2, 2, 1], "campfire_old": [2, 4, 1, 1, 1, 0],
	"mint_breeze": [4, 2, 2, 2, 3, 1], "midnight_brew": [3, 3, 0, 3, 1, 0],
	"plum_whisky": [2, 4, 2, 1, 2, 0], "brass_steam": [2, 3, 2, 3, 1, 1],
}
const MIN_QUALITY := 60
const MAX_DOSES: Array[int] = [4, 4, 4, 3]
const PORTIONS: Array[int] = [15, 5, 5, 1]
const INGREDIENTS: Array[String] = ["基酒", "柠檬汁", "糖浆", "冰块"]
const TINTS: Array[Color] = [Color("6deedc"), Color("ce83fa"), Color("ff9441"), Color("6bbfff"), Color("ffdb73")]

var project: String = ""
var pinned_house: String = ""
var spirit: int = 0
var doses: Array[int] = [3, 1, 1, 2]
var method: int = 0
var garnish: int = 0
var strength: int = -1
var last_mix_by_click: bool = false


func actual_house_id() -> String:
	return HOUSE[clampi(spirit, 0, 4) * 2 + clampi(method, 0, 1)]


func has_explicit_target() -> bool:
	return not project.is_empty() or not pinned_house.is_empty()


func explicit_target_id() -> String:
	return project if not project.is_empty() else pinned_house


func drink_id() -> String:
	if not project.is_empty():
		return project
	if not pinned_house.is_empty():
		return pinned_house
	return actual_house_id()


func target() -> Array:
	return TARGETS[drink_id()]


func choose(id: String, saved: Dictionary = {}) -> void:
	project = id if id in TARGETS and id not in HOUSE else ""
	pinned_house = id if id in HOUSE else ""
	var base: Array = TARGETS.get(id, TARGETS[HOUSE[0]])
	spirit = int(base[0])
	method = int(base[5])
	doses = [3, 1, 1, 2]
	garnish = int(saved.get("garnish", 0))
	if not saved.is_empty() and saved.get("doses") is Array:
		doses.assign(saved["doses"])
	strength = -1
	last_mix_by_click = false


## 解除显式钉选，回到按当前壶内基酒与工序自动识别店创酒的自由试调。
func release_to_free_house() -> void:
	project = ""
	pinned_house = ""


## 实体工作台开杯或清洗水槽重调时回到空壶。
func clear_cup() -> void:
	doses = [0, 0, 0, 0]
	strength = -1
	last_mix_by_click = false


func is_empty_cup() -> bool:
	return doses[0] == 0 and doses[1] == 0 and doses[2] == 0 and doses[3] == 0


func volume() -> int:
	return doses[0] * PORTIONS[0] + doses[1] * PORTIONS[1] + doses[2] * PORTIONS[2]


func tint() -> Color:
	if doses[0] == 0 and doses[1] == 0 and doses[2] == 0:
		return Color("98d8e8")
	var base_hue := TINTS[spirit] if doses[0] > 0 else Color("fff2a6")
	var color := base_hue.lerp(Color("f9f680"), doses[1] * 0.10).lerp(Color("ff8573"), doses[2] * 0.09)
	if not project.is_empty() and doses[0] > 0 and spirit == int(TARGETS[project][0]):
		color = color.lerp(TavernCatalog.drink(project)["color"], 0.56)
	return color


func goal() -> int:
	# 冰量与基酒量改变适宜稀释区间，手部搅动或晃动推进冰镇融合度。
	return (44 if method == 0 else 64) + doses[0] * 4 - doses[3] * 5


func quality() -> int:
	if strength < 0 or strength > 100 or doses[0] == 0:
		return 0
	var ideal := target()
	if spirit != int(ideal[0]) or method != int(ideal[5]):
		return 0
	var penalty := 0
	for i: int in 4:
		penalty += absi(doses[i] - int(ideal[i + 1])) * (10 if i == 0 else 8)
	var balance := (doses[1] - doses[2]) - (int(ideal[2]) - int(ideal[3]))
	penalty += absi(balance) * 4
	penalty += mini(45, maxi(0, absi(goal() - strength) - 7))
	return maxi(0, 100 - penalty)


## 输出结构化、可直接执行的调酒微调建议，供品鉴笺与台面纠偏展示。
func diagnostics() -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	var ideal := target()
	if doses[0] == 0:
		items.append({
			"kind": "missing_base",
			"slot": 0,
			"delta": 1,
			"text": "还缺基酒打底（要用 %s）" % SPIRITS[int(ideal[0])],
			"action": "拖后排基酒入壶 +%d ml" % PORTIONS[0],
		})
		return items
	if spirit != int(ideal[0]):
		items.append({
			"kind": "wrong_spirit",
			"slot": 0,
			"delta": 0,
			"expected_spirit": int(ideal[0]),
			"text": "基酒选错了：应换用「%s」（现为%s）" % [SPIRITS[int(ideal[0])], SPIRITS[spirit]],
			"action": "换正基酒重调",
		})
	if method != int(ideal[5]):
		var need_m := int(ideal[5])
		items.append({
			"kind": "wrong_method",
			"slot": -1,
			"delta": 0,
			"expected_method": need_m,
			"text": "手法不对：应改用「%s」" % METHODS[need_m],
			"action": "开口用吧勺搅匀" if need_m == 0 else "扣上摇杯盖摇匀",
		})
	if not items.is_empty():
		return items
	if strength < 0:
		items.append({
			"kind": "unmixed",
			"slot": -1,
			"delta": 1,
			"text": "还没%s混合" % METHODS[method],
			"action": "搅到金星亮起再停" if method == 0 else "摇到金星亮起再停",
		})
		return items
	for i: int in 4:
		var diff := int(ideal[i + 1]) - doses[i]
		if diff != 0:
			var unit := "块" if i == 3 else "ml"
			var amt := absi(diff) * PORTIONS[i]
			items.append({
				"kind": "dose",
				"slot": i,
				"delta": diff,
				"text": "%s%s %d %s（%s %d 份）" % [
					INGREDIENTS[i],
					"再加" if diff > 0 else "少放",
					amt,
					unit,
					"补加" if diff > 0 else "减去",
					absi(diff),
				],
				"action": "%s %+d%s" % [INGREDIENTS[i], diff * PORTIONS[i], unit],
			})
	if absi(goal() - strength) > 7:
		var under := strength < goal()
		var verb := "搅" if method == 0 else "摇"
		var m_word := METHODS[clampi(method, 0, 1)]
		var stop_phrase := "看到金星亮起立即再点停手" if last_mix_by_click else "看到金星亮起就松手"
		var chill_text := (
			("混合停手偏早（未到金星区）· 再多%s一会儿" % verb)
			if under
			else ("混合太久化水了（超过金星区）· %s时%s" % [m_word, stop_phrase])
		)
		items.append({
			"kind": "chill",
			"slot": 4,
			"delta": 1 if under else -1,
			"under": under,
			"text": chill_text,
			"action": "多混合到金星区间" if under else ("见金星再点停手" if last_mix_by_click else "见金星立即松手"),
		})
	return items


func feedback() -> String:
	var ideal := target()
	if doses[0] == 0:
		return "先把基酒瓶拖到调酒壶上方倾倒打底。"
	if spirit != int(ideal[0]):
		return "基酒选错了：这款酒要用「%s」打底（现在是%s）。" % [SPIRITS[int(ideal[0])], SPIRITS[spirit]]
	if method != int(ideal[5]):
		return "手法不对：这款酒应当用「%s」（%s）。" % [
			METHODS[int(ideal[5])],
			"开口用长柄吧勺搅匀" if int(ideal[5]) == 0 else "扣上摇杯盖往复摇匀"
		]
	if strength < 0:
		return "用长柄吧勺入壶搅拌，或扣上摇杯盖摇到金星亮起后倒入品鉴杯。"
	var hints := PackedStringArray()
	for i: int in 4:
		var diff := int(ideal[i + 1]) - doses[i]
		if diff != 0:
			hints.append("%s%s %d %s" % [INGREDIENTS[i], "再加" if diff > 0 else "少放", absi(diff) * PORTIONS[i], "块" if i == 3 else "ml"])
	if absi(goal() - strength) > 7:
		hints.append("再多混合片刻到最佳时机" if strength < goal() else "早一点在金星亮起时停手，避免化水")
	return "层次清亮，酸甜与冰镇程度都恰到好处！" if hints.is_empty() else "调整建议：" + " · ".join(hints.slice(0, 3))


func contents_summary(sealed: bool, mixed: bool) -> String:
	if is_empty_cup():
		return "当前为空壶 · 拖入基酒（%d ml/份）、柠檬或糖浆（%d ml/份）与老冰（1~%d 块）" % [PORTIONS[0], PORTIONS[1], MAX_DOSES[3]]
	var parts := PackedStringArray()
	if doses[0] > 0:
		parts.append("%s %d ml" % [SPIRITS[spirit], doses[0] * PORTIONS[0]])
	if doses[1] > 0:
		parts.append("柠檬 %d ml" % (doses[1] * PORTIONS[1]))
	if doses[2] > 0:
		parts.append("糖浆 %d ml" % (doses[2] * PORTIONS[2]))
	if doses[3] > 0:
		parts.append("老冰 %d 块" % doses[3])
	var state_tag := "待搅拌或扣盖摇和"
	if mixed:
		if absi(goal() - strength) <= 7:
			state_tag = "已%s（正处最佳时机）" % METHODS[method]
		elif strength < goal() - 7:
			state_tag = "已%s（混合偏短）" % METHODS[method]
		else:
			state_tag = "已%s（混合偏久）" % METHODS[method]
	elif sealed:
		state_tag = "已扣盖待摇和"
	return " · ".join(parts) + "（%s）" % state_tag


func sample() -> Dictionary:
	return {"doses": doses.duplicate(), "strength": strength, "quality": quality(), "garnish": garnish}


static func duration(id: String, style: int) -> float:
	var idx := clampi(style, 0, TavernCatalog.GARNISH_TIME_FACTOR.size() - 1)
	return float(TavernCatalog.drink(id)["mix"]) * TavernCatalog.GARNISH_TIME_FACTOR[idx]


static func quality_appeal_bonus(score: int) -> float:
	if score < MIN_QUALITY:
		return 0.0
	return clampf(float(score - MIN_QUALITY) / 40.0, 0.0, 1.0) * TavernCatalog.QUALITY_MAX_APPEAL_BONUS


static func price(id: String, rating: int, style: int = 0) -> int:
	var base := int(TavernCatalog.drink(id)["price"])
	var idx := clampi(style, 0, TavernCatalog.GARNISH_PRICE_FACTOR.size() - 1)
	var scored := base
	if rating >= MIN_QUALITY:
		scored = base + roundi(float(base) * clampf(float(rating - MIN_QUALITY) / 40.0, 0.0, 1.0) * TavernCatalog.QUALITY_MAX_PRICE_BONUS)
	var factor := TavernCatalog.GARNISH_PRICE_FACTOR[idx]
	if factor > 1.0001 and rating >= MIN_QUALITY:
		return maxi(scored + 1, roundi(float(scored) * factor))
	return maxi(1, scored)


## 从 TavernCatalog 当前杯饰数值动态生成短说明，严格区分加减百分点与乘算相对变化。
static func describe_garnish_short(style: int) -> String:
	var idx := clampi(style, 0, GARNISHES.size() - 1)
	var appeal_pp := roundi(TavernCatalog.GARNISH_APPEAL_BONUS[idx] * 100.0)
	var time_pct := roundi((TavernCatalog.GARNISH_TIME_FACTOR[idx] - 1.0) * 100.0)
	var price_pct := roundi((TavernCatalog.GARNISH_PRICE_FACTOR[idx] - 1.0) * 100.0)
	var tags := PackedStringArray()
	if price_pct != 0:
		tags.append("标价%+d%%" % price_pct)
	if appeal_pp != 0:
		tags.append("吸引%+d个百分点" % appeal_pp)
	if time_pct != 0:
		tags.append("耗时%+d%%" % time_pct)
	return "均衡标准" if tags.is_empty() else "·".join(tags)


static func describe_garnish_detail(style: int) -> String:
	var idx := clampi(style, 0, GARNISHES.size() - 1)
	var appeal_pp := roundi(TavernCatalog.GARNISH_APPEAL_BONUS[idx] * 100.0)
	var time_pct := roundi((TavernCatalog.GARNISH_TIME_FACTOR[idx] - 1.0) * 100.0)
	var price_pct := roundi((TavernCatalog.GARNISH_PRICE_FACTOR[idx] - 1.0) * 100.0)
	var parts := PackedStringArray()
	if price_pct != 0:
		parts.append("基础标价 %+d%%" % price_pct)
	if appeal_pp != 0:
		parts.append("客群吸引力 %+d个百分点" % appeal_pp)
	if time_pct != 0:
		parts.append("出杯耗时 %+d%%" % time_pct)
	if parts.is_empty():
		return "%s：保持默认标价、客群吸引力与出杯耗时" % GARNISHES[idx]
	return "%s：%s" % [GARNISHES[idx], " · ".join(parts)]


## 从权威 TARGETS 配比直接推导「烈度·酸度·甜润·冰爽」四维风味等级与中文风味标签。
static func flavor_profile(id: String) -> Dictionary:
	var ideal: Array = TARGETS.get(id, TARGETS[HOUSE[0]])
	var sp_lv: int = clampi(int(ideal[1]), 0, 4)
	var sour_lv: int = clampi(int(ideal[2]), 0, 4)
	var sweet_lv: int = clampi(int(ideal[3]), 0, 4)
	var chill_lv: int = clampi(int(ideal[4]), 0, 3)
	var tag := "清雅均衡"
	if sp_lv >= 4 and sour_lv <= 1:
		tag = "醇烈厚韵"
	elif sour_lv >= 3 and sweet_lv >= 3:
		tag = "浓果酸甜"
	elif sour_lv >= 3:
		tag = "鲜酸果爽"
	elif sweet_lv >= 3:
		tag = "甘润绵柔"
	elif chill_lv >= 3:
		tag = "冰冽沁爽"
	return {
		"spirit": sp_lv,
		"sour": sour_lv,
		"sweet": sweet_lv,
		"chill": chill_lv,
		"spirit_max": MAX_DOSES[0],
		"sour_max": MAX_DOSES[1],
		"sweet_max": MAX_DOSES[2],
		"chill_max": MAX_DOSES[3],
		"tag": tag,
	}


## 按真实调制顺序输出结合台面份数格（15ml/份、5ml/份、1块/份）的四步目标线索。
static func describe_target_steps(id: String) -> Array[Dictionary]:
	var ideal: Array = TARGETS.get(id, TARGETS[HOUSE[0]])
	var sp_idx := int(ideal[0])
	var base_n := int(ideal[1])
	var lem_n := int(ideal[2])
	var syr_n := int(ideal[3])
	var ice_n := int(ideal[4])
	var m_idx := int(ideal[5])
	var base_words: Array[String] = ["不加", "浅底1份", "轻柔2份", "标准3份", "浓醇4份"]
	var ice_words: Array[String] = ["无冰 0块", "少冰 1块", "常冰 2块", "多冰 3块"]
	var opt_goal := (44 if m_idx == 0 else 64) + base_n * 4 - ice_n * 5
	return [
		{
			"step": "1.基酒打底",
			"main": SPIRITS[sp_idx],
			"dose": "%s (%dml)" % [base_words[clampi(base_n, 0, 4)], base_n * PORTIONS[0]],
			"hint": "15ml/份·第1排",
		},
		{
			"step": "2.柠檬与糖浆",
			"main": "柠%d份 · 糖%d份" % [lem_n, syr_n],
			"dose": "柠%dml · 糖%dml" % [lem_n * PORTIONS[1], syr_n * PORTIONS[2]],
			"hint": "5ml/份·第2~3排",
		},
		{
			"step": "3.投入老冰",
			"main": ice_words[clampi(ice_n, 0, 3)],
			"dose": "混合前点/拖冰入壶" if ice_n > 0 else "本款不加冰块",
			"hint": "1块/份·第4排",
		},
		{
			"step": "4.混合与停手",
			"main": "开口吧勺搅拌" if m_idx == 0 else "扣盖往复摇和",
			"dose": "升至壶右金星区",
			"hint": "见金星松手或点停",
		},
	]


## 判定酒款实际主力目标客群档位（0=员工级，1=组长级，2=总监级）。
static func primary_customer_tier(id: String) -> int:
	var drink := TavernCatalog.drink(id)
	var fav := str(drink.get("favorite", ""))
	if not fav.is_empty() and TavernCatalog.SPECIES.has(fav):
		return clampi(int(TavernCatalog.SPECIES[fav]["tier"]), 0, 2)
	var appeals: Array = drink.get("appeal", [0.4, 0.1, 0.05])
	var best_t := 0
	var best_v := -1.0
	for t: int in mini(3, appeals.size()):
		if float(appeals[t]) > best_v:
			best_v = float(appeals[t])
			best_t = t
	return best_t


## 通过真实 TavernProgress 账本实例试算该杯定稿后的真实标价、目标客群实付价、出杯秒数与三档客群吸引率。
static func preview_with_ledger(id: String, score: int, style: int, tier: int = 0, stars: int = 0) -> Dictionary:
	var probe := TavernProgress.new()
	var idx := clampi(style, 0, GARNISHES.size() - 1)
	var clamped_stars := clampi(stars, 0, TavernCatalog.MAX_INFUSION_STARS)
	if not probe.recipes.has(id):
		probe.recipes.append(id)
	if clamped_stars > 0:
		probe.infusions[id] = clamped_stars
	if score >= MIN_QUALITY:
		probe.formulas[id] = {
			"doses": TARGETS.get(id, [0, 3, 1, 1, 2, 0]).slice(1, 5),
			"strength": 60,
			"quality": score,
			"garnish": idx,
			"title": "",
		}
	var drink := TavernCatalog.drink(id)
	var fav := str(drink.get("favorite", ""))
	var fav_title := str(TavernCatalog.SPECIES[fav]["title"]) if (not fav.is_empty() and TavernCatalog.SPECIES.has(fav)) else ""
	var p_tier := primary_customer_tier(id)
	var list_p := probe.list_price(id) if (score >= MIN_QUALITY or clamped_stars > 0) else int(drink["price"])
	var mix_s := probe.mix_seconds(id) if score >= MIN_QUALITY else duration(id, idx)
	var tier_attrs: Array[float] = []
	var star_bonus := float(clamped_stars) * TavernCatalog.INFUSION_APPEAL_BONUS_PER_STAR
	for t: int in 3:
		var a := probe.attraction(id, t) if score >= MIN_QUALITY else clampf(float(drink["appeal"][t]) + TavernCatalog.GARNISH_APPEAL_BONUS[idx] + star_bonus, 0.01, 0.95)
		tier_attrs.append(a)
	var query_t := clampi(tier, 0, 2) if tier >= 0 else p_tier
	var target_sale := probe.sale_price(id, p_tier, fav)
	var fav_appeal_pp := roundi(TavernCatalog.FAVORITE_APPEAL_BONUS * 100.0) if not fav.is_empty() else 0
	var fav_price_pct := roundi((TavernCatalog.FAVORITE_PRICE_BONUS - 1.0) * 100.0) if not fav.is_empty() else 0
	var fav_attr := clampf(tier_attrs[p_tier] + (TavernCatalog.FAVORITE_APPEAL_BONUS if not fav.is_empty() else 0.0), 0.01, 0.95)
	return {
		"price": list_p,
		"base_price": int(drink["price"]),
		"target_sale_price": target_sale,
		"mix_seconds": mix_s,
		"attraction": tier_attrs[query_t],
		"primary_tier": p_tier,
		"primary_tier_name": TavernCatalog.TIER_NAMES[p_tier],
		"primary_attraction": tier_attrs[p_tier],
		"favorite_attraction": fav_attr,
		"tier_attractions": tier_attrs,
		"favorite_id": fav,
		"favorite_title": fav_title,
		"favorite_appeal_pp": fav_appeal_pp,
		"favorite_price_pct": fav_price_pct,
	}


## 存档只接收与该酒型匹配且能重算的试验结果。
static func verified(id: String, raw: Variant) -> Dictionary:
	if not TARGETS.has(id) or not raw is Dictionary:
		return {}
	var values: Variant = raw.get("doses")
	if not values is Array or values.size() != 4:
		return {}
	var trial := DrinkTrial.new()
	trial.choose(id)
	for i: int in 4:
		var n := TavernData.integer(values[i], -1, -1, MAX_DOSES[i] + 1)
		if n < 0 or n > MAX_DOSES[i]:
			return {}
		trial.doses[i] = n
	trial.strength = TavernData.integer(raw.get("strength"), -1, -1, 101)
	trial.garnish = TavernData.integer(raw.get("garnish"), 0, 0, GARNISHES.size() - 1)
	if trial.quality() < MIN_QUALITY:
		return {}
	var result := trial.sample()
	result["title"] = clean_title(str(raw.get("title", "")))
	return result


static func clean_title(value: String) -> String:
	return value.replace("\n", "").replace("\r", "").replace("\t", "").strip_edges().left(8)

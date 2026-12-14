extends RefCounted
class_name DrinkTrial

## 每个酒型的基准为基酒、基酒份数、柠檬、糖浆、冰、手法。试调只用整数份，不读取物理世界。
const SPIRITS: Array[String] = ["月光金酒", "暮色甜酒", "落日威士忌", "破晓伏特加", "黎明朗姆"]
const METHODS: Array[String] = ["搅拌", "摇和"]
const GARNISHES: Array[String] = ["橙片", "薄荷束", "樱桃签"]
const APPEAL_BONUS: Array[float] = [0.0, 0.08, -0.05]
const TIME_FACTOR: Array[float] = [1.0, 1.25, 0.85]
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
var spirit: int = 0
var doses: Array[int] = [3, 1, 1, 2]
var method: int = 0
var garnish: int = 0
var strength: int = -1


func drink_id() -> String:
	return project if not project.is_empty() else HOUSE[spirit * 2 + method]


func target() -> Array:
	return TARGETS[drink_id()]


func choose(id: String, saved: Dictionary = {}) -> void:
	project = id if id in TARGETS and id not in HOUSE else ""
	var base: Array = TARGETS.get(id, TARGETS[HOUSE[0]])
	spirit = int(base[0])
	method = int(base[5])
	doses = [3, 1, 1, 2]
	garnish = int(saved.get("garnish", 0))
	if not saved.is_empty() and saved.get("doses") is Array:
		doses.assign(saved["doses"])
	strength = -1


## 实体工作台开杯或清洗水槽重调时回到空壶。
func clear_cup() -> void:
	doses = [0, 0, 0, 0]
	strength = -1


func is_empty_cup() -> bool:
	return doses[0] == 0 and doses[1] == 0 and doses[2] == 0 and doses[3] == 0


func volume() -> int:
	return doses[0] * 15 + doses[1] * 5 + doses[2] * 5


func tint() -> Color:
	if doses[0] == 0 and doses[1] == 0 and doses[2] == 0:
		return Color("98d8e8")
	var base_hue := TINTS[spirit] if doses[0] > 0 else Color("fff2a6")
	var color := base_hue.lerp(Color("f9f680"), doses[1] * 0.10).lerp(Color("ff8573"), doses[2] * 0.09)
	if not project.is_empty() and doses[0] > 0:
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


func feedback() -> String:
	var ideal := target()
	if doses[0] == 0:
		return "先把基酒瓶拖到调酒壶上方倾倒打底。"
	if spirit != int(ideal[0]):
		return "这款酒的香气需要「%s」打底。" % SPIRITS[int(ideal[0])]
	if method != int(ideal[5]):
		return "换成「%s」工序（%s），口感会更贴合这款酒。" % [
			METHODS[int(ideal[5])],
			"拖长柄吧勺入壶搅动" if int(ideal[5]) == 0 else "盖上摇杯盖后晃动摇杯"
		]
	if strength < 0:
		return "用长柄吧勺入壶搅拌，或扣上摇杯盖晃动混合后倒入品鉴杯。"
	var hints := PackedStringArray()
	for i: int in 4:
		var diff := int(ideal[i + 1]) - doses[i]
		if diff != 0:
			hints.append("%s%s%d%s" % [INGREDIENTS[i], "加 " if diff > 0 else "减 ", absi(diff) * PORTIONS[i], " 块" if i == 3 else " ml"])
	if absi(goal() - strength) > 7:
		hints.append("多混合片刻让冰镇到位" if strength < goal() else "早一点停手，避免冰块化水过淡")
	return "层次清亮，酸甜与冰镇稀释都恰到好处！" if hints.is_empty() else "微调建议：" + " · ".join(hints.slice(0, 2))


func contents_summary(sealed: bool, mixed: bool) -> String:
	if is_empty_cup():
		return "当前为空壶 · 可拖入基酒、柠檬汁、糖浆与冰块"
	var parts := PackedStringArray()
	if doses[0] > 0:
		parts.append("%s %d ml" % [SPIRITS[spirit], doses[0] * 15])
	if doses[1] > 0:
		parts.append("柠檬汁 %d ml" % (doses[1] * 5))
	if doses[2] > 0:
		parts.append("糖浆 %d ml" % (doses[2] * 5))
	if doses[3] > 0:
		parts.append("老冰 %d 块" % doses[3])
	var state_tag := "已%s融合" % METHODS[method] if mixed else ("已封盖待摇和" if sealed else "待搅拌或封盖摇和")
	return " · ".join(parts) + "（%s）" % state_tag


func sample() -> Dictionary:
	return {"doses": doses.duplicate(), "strength": strength, "quality": quality(), "garnish": garnish}


static func duration(id: String, style: int) -> float:
	return float(TavernCatalog.drink(id)["mix"]) * TIME_FACTOR[style]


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


static func price(id: String, rating: int) -> int:
	var base := int(TavernCatalog.drink(id)["price"])
	return base + roundi(base * clampf((rating - MIN_QUALITY) / 200.0, 0.0, 0.2))

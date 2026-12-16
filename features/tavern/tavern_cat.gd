extends RefCounted
class_name TavernCat

## 名册中的一只猫：外观、稀有度、三项能力与熟练度。

const PURR_DURATION: float = 180.0
const PURR_SPEED_BONUS: float = 0.08

var uid: int = 0
var name: String = ""
var body: String = "manager"
var tint: int = 0
var rarity: int = 0
var craft: float = 1.0
var tidy: float = 1.0
var charm: float = 1.0
var works: int = 0
var station: String = ""
var personality: String = ""
var purr_left: float = 0.0
var pet_count: int = 0
var keepsake: String = "none"


func person_id() -> String:
	return "cat_%d" % uid


func level() -> int:
	return mini(TavernCatalog.CAT_MAX_LEVEL, 1 + int(floor(sqrt(float(works) / 6.0))))


## 下一级所需的累计工作次数；满级返回 -1。
func works_for_next_level() -> int:
	var current: int = level()
	if current >= TavernCatalog.CAT_MAX_LEVEL:
		return -1
	return 6 * current * current


func ability(kind: String) -> float:
	match kind:
		"craft": return craft
		"tidy": return tidy
		"charm": return charm
	return 1.0


## 含熟练度与顺毛呼噜好心情加成的工作速度倍率。
func work_speed(kind: String) -> float:
	return ability(kind) * (1.0 + TavernCatalog.CAT_LEVEL_BONUS * float(level() - 1)) * purr_multiplier()


func is_purring() -> bool:
	return purr_left > 0.0


func purr_multiplier() -> float:
	return (1.0 + PURR_SPEED_BONUS) if purr_left > 0.0 else 1.0


func pet() -> void:
	purr_left = PURR_DURATION
	pet_count = mini(pet_count + 1, 999999)


func ensure_personality() -> String:
	if TavernCatalog.CAT_PERSONALITIES.has(personality):
		return personality
	if name == "元宝":
		personality = "lucky_boss"
	elif name == "阿墨":
		personality = "cool_shaker"
	elif name == "小满":
		personality = "peppy_runner"
	else:
		var pool: Array[String] = []
		if craft >= tidy and craft >= charm:
			pool = ["night_geek", "gourmet_nose"]
		elif tidy >= craft and tidy >= charm:
			pool = ["neat_butler", "beam_hunter"]
		else:
			pool = ["social_star", "purr_clingy"]
		var h: int = absi(name.hash() + uid * 17)
		personality = pool[h % pool.size()]
	return personality


func personality_title() -> String:
	var pid := ensure_personality()
	return str(TavernCatalog.CAT_PERSONALITIES.get(pid, {"title": "街坊猫"})["title"])


func personality_short() -> String:
	var pid := ensure_personality()
	return str(TavernCatalog.CAT_PERSONALITIES.get(pid, {"short": "乖巧"})["short"])


func specialty_label() -> String:
	if craft >= tidy and craft >= charm:
		return "擅长调酒"
	if tidy >= craft and tidy >= charm:
		return "擅长保洁"
	return "擅长揽客"


func career_badge() -> String:
	var lv: int = level()
	if lv >= 5:
		return "首席猫匠"
	if lv == 4:
		return "老练骨干"
	if lv == 3:
		return "熟手伙伴"
	if lv == 2:
		return "勤快新秀"
	return "见习小猫"


func keepsake_title() -> String:
	var kid := keepsake if TavernCatalog.CAT_KEEPSAKES.has(keepsake) else "none"
	return str(TavernCatalog.CAT_KEEPSAKES[kid]["title"])


func keepsake_short() -> String:
	var kid := keepsake if TavernCatalog.CAT_KEEPSAKES.has(keepsake) else "none"
	return str(TavernCatalog.CAT_KEEPSAKES[kid]["short"])


func tint_color() -> Color:
	return TavernCatalog.CAT_TINTS[clampi(tint, 0, TavernCatalog.CAT_TINTS.size() - 1)]


func to_data() -> Dictionary:
	var valid_k := keepsake if TavernCatalog.CAT_KEEPSAKES.has(keepsake) else "none"
	return {"uid": uid, "name": name, "body": body, "tint": tint, "rarity": rarity,
		"craft": craft, "tidy": tidy, "charm": charm, "works": works, "station": station,
		"personality": ensure_personality(), "purr_left": snappedf(purr_left, 0.1), "pet_count": pet_count,
		"keepsake": valid_k}


static func from_data(data: Dictionary) -> TavernCat:
	var cat := TavernCat.new()
	cat.uid = TavernData.integer(data.get("uid", 0), 0, 0, 2000000000)
	cat.name = str(data.get("name", "")).substr(0, 12)
	cat.body = str(data.get("body", "manager"))
	if cat.body not in TavernCatalog.CAT_BODIES:
		cat.body = "manager"
	cat.tint = TavernData.integer(data.get("tint", 0), 0, 0, TavernCatalog.CAT_TINTS.size() - 1)
	cat.rarity = TavernData.integer(data.get("rarity", 0), 0, 0, TavernCatalog.RARITY_NAMES.size() - 1)
	cat.craft = TavernData.number(data.get("craft", 1.0), 1.0, 0.5, 3.0)
	cat.tidy = TavernData.number(data.get("tidy", 1.0), 1.0, 0.5, 3.0)
	cat.charm = TavernData.number(data.get("charm", 1.0), 1.0, 0.5, 3.0)
	cat.works = TavernData.integer(data.get("works", 0), 0, 0, 2000000000)
	cat.station = str(data.get("station", ""))
	if not TavernCatalog.STATIONS.has(cat.station):
		cat.station = ""
	var saved_p := str(data.get("personality", ""))
	if TavernCatalog.CAT_PERSONALITIES.has(saved_p):
		cat.personality = saved_p
	cat.ensure_personality()
	cat.purr_left = TavernData.number(data.get("purr_left", 0.0), 0.0, 0.0, PURR_DURATION)
	cat.pet_count = TavernData.integer(data.get("pet_count", 0), 0, 0, 999999)
	var saved_k := str(data.get("keepsake", "none"))
	cat.keepsake = saved_k if TavernCatalog.CAT_KEEPSAKES.has(saved_k) else "none"
	return cat


static func roll(random: RandomNumberGenerator, taken_names: Array[String]) -> TavernCat:
	var cat := TavernCat.new()
	var total: int = 0
	for weight: int in TavernCatalog.RARITY_WEIGHTS:
		total += weight
	var pick: int = random.randi_range(1, total)
	for index: int in range(TavernCatalog.RARITY_WEIGHTS.size()):
		pick -= TavernCatalog.RARITY_WEIGHTS[index]
		if pick <= 0:
			cat.rarity = index
			break
	cat.body = TavernCatalog.CAT_BODIES[random.randi_range(0, TavernCatalog.CAT_BODIES.size() - 1)]
	cat.tint = random.randi_range(1, TavernCatalog.CAT_TINTS.size() - 1)
	var candidates: Array[String] = []
	for candidate: String in TavernCatalog.CAT_NAMES:
		if candidate not in taken_names:
			candidates.append(candidate)
	cat.name = candidates[random.randi_range(0, candidates.size() - 1)] if not candidates.is_empty() else "小猫%d" % random.randi_range(10, 99)
	# 一项专长拿走预算的 42%–50%，其余两项分掉剩余部分，每项不低于 0.7。
	var budget: float = TavernCatalog.RARITY_BUDGET[cat.rarity]
	var specialty: int = random.randi_range(0, 2)
	var main: float = budget * random.randf_range(0.42, 0.5)
	var rest: float = budget - main
	var split: float = clampf(rest * random.randf_range(0.42, 0.58), 0.7, rest - 0.7)
	var values: Array[float] = [split, rest - split]
	values.insert(specialty, main)
	cat.craft = snappedf(values[0], 0.05)
	cat.tidy = snappedf(values[1], 0.05)
	cat.charm = snappedf(values[2], 0.05)
	cat.ensure_personality()
	return cat

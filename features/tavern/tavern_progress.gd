extends RefCounted
class_name TavernProgress

## 桌面酒馆的经营进度：资产、材料、研发、菜单、家具库存、猫名册、引导和滚动统计。
## 只包含规则，不依赖场景或布局。繁荣度由模拟按已摆放的装饰写入。

signal changed
signal level_up(level: int)
signal reputation_up(rank: int)
signal drink_infused(drink_id: String, stars: int)

const SFX_MUTE: int = 0
const SFX_SOFT: int = 1
const SFX_NORMAL: int = 2
const SFX_MODE_NAMES: Array[String] = ["静音", "轻柔", "标准"]
const BGM_TRACK_NAMES: Array[String] = ["雨夜电钢", "琥珀爵士", "星尘八音"]
const WEATHER_AUTO: int = 0
const WEATHER_CLEAR: int = 1
const WEATHER_RAIN: int = 2
const WEATHER_FIREFLY: int = 3
const WEATHER_MODE_NAMES: Array[String] = ["自动", "晴朗", "微雨", "萤火"]
const MAX_PHOTO_ALBUM: int = 12
const STREET_NOTE_IDS: Array[String] = ["signature", "ambience", "cats", "vip_album"]
const STATS_WINDOW: int = 120
const WAITING_SHARE: float = 0.38
const STAT_KEYS: Array[String] = ["seen", "entered", "lost_interest", "lost_seat", "lost_queue", "lost_closed",
	"gave_up", "sales", "coins", "bar_busy", "bar_slots", "seats_used", "seats_total", "seats_waiting", "seats_dirty"]

var coins: int = 0
var business_xp: int = 0
var served_total: int = 0
var materials: Dictionary = {}
var recipes: Array[String] = [TavernCatalog.BASE_DRINK]
var menu: Array[String] = [TavernCatalog.BASE_DRINK]
var formulas: Dictionary = {}
var infusions: Dictionary = {}
var auto_infuse: bool = false
var sfx_mode: int = SFX_NORMAL
var bgm_enabled: bool = true
var bgm_track: int = 0
var weather_mode: int = WEATHER_AUTO
var vip_visits: Dictionary = {}
var vip_wishes: Dictionary = {}
var claimed_vip_gifts: Array[String] = []
var claimed_medals: Array[String] = []
var claimed_reputation_rank: int = 0
var photo_album: Array[Dictionary] = []
var liked_street_notes: Array[String] = []
var drink_sales: Dictionary = {}
var decor_owned: Array[String] = []
var table_sets_owned: int = 2
var cats: Array[TavernCat] = []
var gacha_pulls: int = 0
var next_cat_uid: int = 1
var tutorial_step: int = 0
var prosperity: int = 0
var demo_cleared: bool = false
var pending_offline_report: Dictionary = {}
var focus_left: float = 0.0
var focus_target_minutes: int = 0
var focus_sessions_completed: int = 0
var _buckets: Array[Dictionary] = []
var _bucket_clock: float = 0.0
var _pre_mute_sfx_mode: int = SFX_NORMAL


func _init() -> void:
	for id: String in TavernCatalog.MATERIAL_ORDER:
		materials[id] = 0
	_buckets.append(_empty_bucket())


func add_starter_cats() -> void:
	if not cats.is_empty():
		return
	for entry: Dictionary in TavernCatalog.STARTER_CATS:
		var cat := TavernCat.from_data(entry)
		cat.uid = next_cat_uid
		next_cat_uid += 1
		cats.append(cat)


# --- 等级与繁荣度 -------------------------------------------------------------

func level() -> int:
	return TavernCatalog.level_for_xp(business_xp)


func xp_floor() -> int:
	return TavernCatalog.LEVEL_XP[level() - 1]


## 下一级门槛；满级返回 -1。
func xp_ceiling() -> int:
	return TavernCatalog.LEVEL_XP[level()] if level() < TavernCatalog.MAX_LEVEL else -1


## 满级（1000 经营值）后每累计 +500 经营值晋升 1 星名店声望（未满 1500 返回 0）。
func reputation_rank() -> int:
	if business_xp < TavernCatalog.REPUTATION_XP_BASE:
		return 0
	return (business_xp - TavernCatalog.REPUTATION_XP_BASE) / TavernCatalog.REPUTATION_XP_STEP


func reputation_xp_in_tier() -> int:
	if business_xp < TavernCatalog.REPUTATION_XP_BASE:
		return 0
	return (business_xp - TavernCatalog.REPUTATION_XP_BASE) % TavernCatalog.REPUTATION_XP_STEP


func reputation_progress_ratio() -> float:
	if business_xp < TavernCatalog.REPUTATION_XP_BASE:
		return 0.0
	return clampf(float(reputation_xp_in_tier()) / float(TavernCatalog.REPUTATION_XP_STEP), 0.0, 1.0)


func unclaimed_reputation_chests() -> int:
	return maxi(0, reputation_rank() - claimed_reputation_rank)


func prosperity_level() -> int:
	return TavernCatalog.prosperity_level(prosperity)


func prosperity_bonus() -> float:
	return minf(TavernCatalog.PROSPERITY_APPEAL_CAP, float(prosperity) * TavernCatalog.PROSPERITY_APPEAL)


func tutorial_active() -> bool:
	return tutorial_step < TavernCatalog.TUTORIAL.size()


# --- 销售 ---------------------------------------------------------------------

## 某品级、某物种的路人对当前菜单的基础进店吸引值（逐款计算单品吸引与该酒物种偏好之和再取最高，不含繁荣度和魅力）。
func menu_appeal(tier: int, species: String) -> float:
	var best: float = 0.0
	for id: String in menu:
		var drink: Dictionary = TavernCatalog.drink(id)
		var value: float = attraction(id, tier)
		var favorite: String = str(drink["favorite"])
		if not favorite.is_empty() and favorite == species:
			value += TavernCatalog.FAVORITE_APPEAL_BONUS
		best = maxf(best, value)
	return best


func entry_chance(tier: int, species: String, charm_bonus: float = 0.0) -> float:
	var base_menu: float = menu_appeal(tier, species)
	var relevance: float = clampf(base_menu / TavernCatalog.AMBIENT_APPEAL_PIVOT, TavernCatalog.AMBIENT_APPEAL_FLOOR, 1.0)
	return clampf(base_menu + (prosperity_bonus() + charm_bonus) * relevance, 0.05, 0.95)


## 顾客按“吸引值平方，专属偏好翻倍”的权重在菜单中选酒。
func pick_drink(tier: int, species: String, random: RandomNumberGenerator) -> String:
	var weights: Array[float] = []
	var total: float = 0.0
	for id: String in menu:
		var weight: float = drink_weight(id, tier, species)
		weights.append(weight)
		total += weight
	if total <= 0.0:
		return menu[0] if not menu.is_empty() else TavernCatalog.BASE_DRINK
	var pick: float = random.randf() * total
	for index: int in range(menu.size()):
		pick -= weights[index]
		if pick <= 0.0:
			return menu[index]
	return menu[menu.size() - 1]


func drink_weight(id: String, tier: int, species: String) -> float:
	var drink: Dictionary = TavernCatalog.drink(id)
	var appeal: float = attraction(id, tier)
	var weight: float = appeal * appeal
	var favorite: String = str(drink["favorite"])
	if not favorite.is_empty() and favorite == species:
		weight *= TavernCatalog.FAVORITE_PICK_WEIGHT
	return weight


func sale_price(drink_id: String, tier: int, species: String) -> int:
	var drink: Dictionary = TavernCatalog.drink(drink_id)
	var price: float = float(list_price(drink_id)) * TavernCatalog.TIER_SPEND[clampi(tier, 0, 2)]
	var favorite: String = str(drink["favorite"])
	if not favorite.is_empty() and favorite == species:
		price *= TavernCatalog.FAVORITE_PRICE_BONUS
	return maxi(1, roundi(price))


## 当前菜单下某品级顾客的期望客单价。
func expected_ticket(tier: int) -> float:
	var total: float = 0.0
	var weight_sum: float = 0.0
	for id: String in menu:
		var weight: float = drink_weight(id, tier, "")
		total += weight * float(sale_price(id, tier, ""))
		weight_sum += weight
	return total / weight_sum if weight_sum > 0.0 else 0.0


static func xp_for_price(price: int) -> int:
	return maxi(1, ceili(float(price) * 0.5))


## 结算一杯酒，返回本次获得的经营值。
func record_sale(price: int, drink_id: String = TavernCatalog.BASE_DRINK) -> int:
	var before: int = level()
	var rep_before: int = reputation_rank()
	var xp: int = xp_for_price(price)
	coins = mini(coins + price, 2000000000)
	business_xp = mini(business_xp + xp, 2000000000)
	served_total += 1
	drink_sales[drink_id] = int(drink_sales.get(drink_id, 0)) + 1
	note("sales")
	note("coins", float(price))
	_after_xp(before, rep_before)
	return xp


func add_coins(amount: int) -> void:
	coins = clampi(coins + amount, 0, 2000000000)
	if amount > 0:
		note("coins", float(amount))
	changed.emit()


func _after_xp(before: int, rep_before: int = -1) -> void:
	var now: int = level()
	if now > before:
		for reached: int in range(before + 1, now + 1):
			level_up.emit(reached)
		if now >= TavernCatalog.MAX_LEVEL:
			demo_cleared = true
	var rep_now: int = reputation_rank()
	if rep_before >= 0 and rep_now > rep_before:
		for r_reached: int in range(rep_before + 1, rep_now + 1):
			reputation_up.emit(r_reached)
	changed.emit()


func drop_chance(daytime: bool = false) -> float:
	var base: float = minf(TavernCatalog.DROP_CAP, TavernCatalog.DROP_BASE + TavernCatalog.DROP_GROWTH * float(served_total))
	if daytime:
		return minf(TavernCatalog.DAY_DROP_CAP, base + TavernCatalog.DAY_DROP_BONUS)
	return base


func add_material(id: String, amount: int = 1) -> void:
	if not TavernCatalog.MATERIALS.has(id):
		return
	materials[id] = clampi(int(materials.get(id, 0)) + amount, 0, 9999)
	changed.emit()


# --- 研发与菜单 ---------------------------------------------------------------

func is_unlocked(drink_id: String) -> bool:
	return drink_id in recipes


func missing_for(drink_id: String) -> Dictionary:
	var missing: Dictionary = {}
	var cost: Dictionary = TavernCatalog.drink(drink_id)["cost"]
	for material: String in cost:
		var short: int = int(cost[material]) - int(materials.get(material, 0))
		if short > 0:
			missing[material] = short
	return missing


func can_research(drink_id: String) -> bool:
	if not TavernCatalog.DRINKS.has(drink_id) or is_unlocked(drink_id):
		return false
	if level() < int(TavernCatalog.DRINKS[drink_id]["level"]):
		return false
	return missing_for(drink_id).is_empty()


func drink_name(id: String) -> String:
	var title: String = str(formulas.get(id, {}).get("title", ""))
	return title if not title.is_empty() else str(TavernCatalog.drink(id)["name"])


func rating(id: String) -> int:
	return int(formulas.get(id, {}).get("quality", 0))


static func quality_appeal_bonus(score: int) -> float:
	if score < DrinkTrial.MIN_QUALITY:
		return 0.0
	return clampf(float(score - DrinkTrial.MIN_QUALITY) / 40.0, 0.0, 1.0) * TavernCatalog.QUALITY_MAX_APPEAL_BONUS


static func price_for_rating(id: String, score: int, style: int = 0, stars: int = 0) -> int:
	var base := int(TavernCatalog.drink(id)["price"])
	var idx := clampi(style, 0, TavernCatalog.GARNISH_PRICE_FACTOR.size() - 1)
	var scored := base
	if score >= DrinkTrial.MIN_QUALITY:
		scored = base + roundi(float(base) * clampf(float(score - DrinkTrial.MIN_QUALITY) / 40.0, 0.0, 1.0) * TavernCatalog.QUALITY_MAX_PRICE_BONUS)
	var factor := TavernCatalog.GARNISH_PRICE_FACTOR[idx]
	if factor > 1.0001 and score >= DrinkTrial.MIN_QUALITY:
		scored = maxi(scored + 1, roundi(float(scored) * factor))
	var clamped_stars := clampi(stars, 0, TavernCatalog.MAX_INFUSION_STARS)
	if clamped_stars > 0:
		scored = maxi(scored + clamped_stars, roundi(float(scored) * (1.0 + float(clamped_stars) * TavernCatalog.INFUSION_PRICE_BONUS_PER_STAR)))
	return maxi(1, scored)


static func duration_for_garnish(id: String, style: int) -> float:
	var idx := clampi(style, 0, TavernCatalog.GARNISH_TIME_FACTOR.size() - 1)
	return float(TavernCatalog.drink(id)["mix"]) * TavernCatalog.GARNISH_TIME_FACTOR[idx]


func infusion_stars(id: String) -> int:
	return clampi(int(infusions.get(id, 0)), 0, TavernCatalog.MAX_INFUSION_STARS)


func next_infusion_cost(id: String) -> Dictionary:
	if not is_unlocked(id):
		return {}
	var stars := infusion_stars(id)
	if stars >= TavernCatalog.MAX_INFUSION_STARS:
		return {}
	return TavernCatalog.infusion_cost(id, stars + 1)


func missing_for_infusion(id: String) -> Dictionary:
	var cost: Dictionary = next_infusion_cost(id)
	var missing: Dictionary = {}
	for material: String in cost:
		var short: int = int(cost[material]) - int(materials.get(material, 0))
		if short > 0:
			missing[material] = short
	return missing


func can_infuse(id: String) -> bool:
	var cost: Dictionary = next_infusion_cost(id)
	return not cost.is_empty() and missing_for_infusion(id).is_empty()


func infuse_drink(id: String) -> bool:
	if not can_infuse(id):
		return false
	var cost: Dictionary = next_infusion_cost(id)
	for material: String in cost:
		materials[material] = maxi(0, int(materials.get(material, 0)) - int(cost[material]))
	infusions[id] = infusion_stars(id) + 1
	drink_infused.emit(id, int(infusions[id]))
	changed.emit()
	return true


func set_sfx_mode(mode: int) -> void:
	var clamped := clampi(mode, SFX_MUTE, SFX_NORMAL)
	if clamped > SFX_MUTE:
		_pre_mute_sfx_mode = clamped
	if sfx_mode == clamped:
		return
	sfx_mode = clamped
	changed.emit()


func toggle_quick_mute() -> bool:
	if sfx_mode > SFX_MUTE:
		_pre_mute_sfx_mode = sfx_mode
		set_sfx_mode(SFX_MUTE)
		return true
	set_sfx_mode(clampi(_pre_mute_sfx_mode, SFX_SOFT, SFX_NORMAL))
	return false


func set_bgm_enabled(enabled: bool) -> void:
	if bgm_enabled == enabled:
		return
	bgm_enabled = enabled
	changed.emit()


func set_bgm_track(track_idx: int) -> void:
	var clamped := posmod(track_idx, BGM_TRACK_NAMES.size())
	if bgm_track == clamped:
		return
	bgm_track = clamped
	changed.emit()


func cycle_bgm_track() -> void:
	set_bgm_track((bgm_track + 1) % BGM_TRACK_NAMES.size())


func bgm_track_name() -> String:
	return BGM_TRACK_NAMES[clampi(bgm_track, 0, BGM_TRACK_NAMES.size() - 1)]


func bgm_track_mood_line() -> String:
	const MOODS: Array[String] = [
		"♪ 雨夜电钢 · 暖湿电钢和弦伴着街角霓虹微雨",
		"♪ 琥珀爵士 · 慵懒低音贝斯摇曳深夜卡座烛光",
		"♪ 星尘八音 · 清透水晶音盒映亮猫头拱窗星火",
	]
	return MOODS[clampi(bgm_track, 0, MOODS.size() - 1)]


func set_weather_mode(mode: int) -> void:
	var clamped := clampi(mode, WEATHER_AUTO, WEATHER_FIREFLY)
	if weather_mode == clamped:
		return
	weather_mode = clamped
	changed.emit()


func total_pet_count() -> int:
	var sum: int = 0
	for cat: TavernCat in cats:
		sum += cat.pet_count
	return sum


func mvp_cat() -> TavernCat:
	if cats.is_empty():
		return null
	var best: TavernCat = cats[0]
	var best_score: int = -1
	for cat: TavernCat in cats:
		var score: int = cat.works * 2 + cat.pet_count * 3 + (8 if not cat.station.is_empty() else 0)
		if score > best_score:
			best_score = score
			best = cat
	return best


func max_infusion_star_reached() -> int:
	var best: int = 0
	for id: String in infusions:
		best = maxi(best, int(infusions[id]))
	return best


func mastered_recipe_count() -> int:
	var count: int = 0
	for id: String in recipes:
		if rating(id) >= 100:
			count += 1
	return count


func trending_drink_id() -> String:
	var eligible: Array[String] = []
	var cur_lv: int = level()
	for id: String in TavernCatalog.DRINK_ORDER:
		if id == TavernCatalog.BASE_DRINK:
			continue
		if int(TavernCatalog.drink(id).get("level", 1)) <= cur_lv:
			eligible.append(id)
	if eligible.is_empty():
		return "pine_lager"
	var shift_hash: int = posmod((served_total / 5) + cur_lv * 3 + weather_mode * 7, eligible.size())
	return eligible[shift_hash]


func next_unmastered_drink_id(after_id: String = "") -> String:
	var craftable: Array[String] = []
	for id: String in TavernCatalog.DRINK_ORDER:
		if id != TavernCatalog.BASE_DRINK:
			craftable.append(id)
	if craftable.is_empty():
		return ""
	var start_idx: int = 0
	var cur_pos: int = craftable.find(after_id)
	if cur_pos >= 0:
		start_idx = (cur_pos + 1) % craftable.size()
	# 第一轮优先寻找立即可试调/改良（免料、已解锁或已够等级与材料）且尚未满 100 分的配方
	for step: int in range(craftable.size()):
		var cand: String = craftable[(start_idx + step) % craftable.size()]
		if is_unlocked(cand) and rating(cand) >= 100:
			continue
		if is_unlocked(cand) or can_research(cand) or (cand in DrinkTrial.HOUSE):
			return cand
	# 第二轮回退至任意尚未达成 100 分宗师金印的配方（可提前免费练习）
	for step2: int in range(craftable.size()):
		var cand2: String = craftable[(start_idx + step2) % craftable.size()]
		if not (is_unlocked(cand2) and rating(cand2) >= 100):
			return cand2
	return ""


func top_selling_drinks(limit: int = 3) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for did: String in TavernCatalog.DRINK_ORDER:
		var cups: int = int(drink_sales.get(did, 0))
		if cups <= 0:
			continue
		entries.append({
			"id": did,
			"name": drink_name(did),
			"cups": cups,
			"price": list_price(did),
			"stars": infusion_stars(did),
			"mastered": rating(did) >= 100,
		})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ca: int = int(a["cups"])
		var cb: int = int(b["cups"])
		if ca != cb:
			return ca > cb
		return int(a["price"]) > int(b["price"])
	)
	if entries.size() > maxi(1, limit):
		return entries.slice(0, maxi(1, limit))
	return entries


func total_vip_visits() -> int:
	var sum: int = 0
	for vid: String in vip_visits:
		sum += int(vip_visits[vid])
	return sum


func fulfilled_vip_wish_count() -> int:
	var count: int = 0
	for vid: String in TavernCatalog.VIP_ORDER:
		if bool(vip_wishes.get(vid, false)):
			count += 1
	return count


func next_vip_collection_guide() -> Dictionary:
	for vid: String in TavernCatalog.VIP_ORDER:
		if bool(vip_wishes.get(vid, false)):
			continue
		var ve: Dictionary = TavernCatalog.VIP_REGULARS[vid]
		var v_name: String = str(ve["name"])
		var sp_id: String = str(ve["species"])
		var sp_weights: Array = TavernCatalog.SPECIES.get(sp_id, {}).get("weights", [1])
		var wishes: Array = ve.get("wishes", [])
		var w0: String = str(wishes[0]) if not wishes.is_empty() else ""
		var w0_name: String = drink_name(w0) if not w0.is_empty() else "精酿酒"
		if int(sp_weights[0]) == 0 and prosperity < TavernCatalog.PROSPERITY_STEPS[0]:
			return {
				"all_done": false,
				"vip_id": vid,
				"text": "线索：满25繁荣引来熟客%s" % v_name,
				"jump_tab": "建造",
				"jump_label": "去布置",
			}
		if not w0.is_empty() and not is_unlocked(w0):
			return {
				"all_done": false,
				"vip_id": vid,
				"text": "线索：研发「%s」圆%s心愿" % [w0_name, v_name],
				"jump_tab": "研发",
				"jump_label": "去研发",
			}
		if not w0.is_empty() and w0 not in menu:
			return {
				"all_done": false,
				"vip_id": vid,
				"text": "线索：上架「%s」迎%s" % [w0_name, v_name],
				"jump_tab": "酒单",
				"jump_label": "去上架",
			}
		return {
			"all_done": false,
			"vip_id": vid,
			"text": "线索：「%s」在售，候%s探店" % [w0_name, v_name],
			"jump_tab": "",
			"jump_label": "",
		}
	return {
		"all_done": true,
		"vip_id": "",
		"text": "★ 六大街区熟客心愿已全满贯达成！",
		"jump_tab": "",
		"jump_label": "",
	}


func record_vip_service(vip_id: String, drink_id: String) -> bool:
	if not TavernCatalog.VIP_REGULARS.has(vip_id):
		return false
	vip_visits[vip_id] = clampi(int(vip_visits.get(vip_id, 0)) + 1, 1, 999999)
	var entry: Dictionary = TavernCatalog.VIP_REGULARS[vip_id]
	var wishes: Array = entry.get("wishes", [])
	var matched: bool = (drink_id in wishes) or (infusion_stars(drink_id) >= 1)
	var newly_fulfilled: bool = false
	if matched and not bool(vip_wishes.get(vip_id, false)):
		vip_wishes[vip_id] = true
		newly_fulfilled = true
	changed.emit()
	return newly_fulfilled


func medal_progress(medal_id: String) -> Vector2i:
	match medal_id:
		"first_cup":
			return Vector2i(mini(1, served_total), 1)
		"sales_25":
			return Vector2i(mini(25, served_total), 25)
		"sales_100":
			return Vector2i(mini(100, served_total), 100)
		"recipes_5":
			return Vector2i(mini(5, recipes.size()), 5)
		"recipes_all":
			var cap_r := TavernCatalog.DRINK_ORDER.size()
			return Vector2i(mini(cap_r, recipes.size()), cap_r)
		"infuse_1":
			return Vector2i(mini(1, max_infusion_star_reached()), 1)
		"infuse_3":
			return Vector2i(mini(3, max_infusion_star_reached()), 3)
		"prosperity_25":
			return Vector2i(mini(25, prosperity), 25)
		"prosperity_210":
			return Vector2i(mini(210, prosperity), 210)
		"cats_5":
			return Vector2i(mini(5, cats.size()), 5)
		"cats_10":
			return Vector2i(mini(10, cats.size()), 10)
		"bond_care":
			return Vector2i(mini(5, total_pet_count() + total_vip_visits()), 5)
	return Vector2i(0, 1)


func is_medal_unlocked(medal_id: String) -> bool:
	var p := medal_progress(medal_id)
	return p.x >= p.y


func unlocked_medal_count() -> int:
	var count: int = 0
	for m: Dictionary in TavernCatalog.HONOR_MEDALS:
		if is_medal_unlocked(str(m["id"])):
			count += 1
	return count


func has_offline_report() -> bool:
	return not pending_offline_report.is_empty() and int(pending_offline_report.get("coins", 0)) > 0


func is_focus_active() -> bool:
	return focus_left > 0.01


func start_focus_timer(minutes: int) -> void:
	var valid_m: int = clampi(minutes, 1, 120)
	focus_target_minutes = valid_m
	focus_left = float(valid_m) * 60.0
	changed.emit()


func stop_focus_timer() -> void:
	if focus_left <= 0.0 and focus_target_minutes == 0:
		return
	focus_left = 0.0
	focus_target_minutes = 0
	changed.emit()


func cycle_focus_timer() -> int:
	if not is_focus_active():
		start_focus_timer(25)
		return 25
	if focus_target_minutes == 25:
		start_focus_timer(45)
		return 45
	if focus_target_minutes == 45:
		start_focus_timer(5)
		return 5
	stop_focus_timer()
	return 0


func focus_clock_text() -> String:
	if focus_left <= 0.01:
		return ""
	var total_s: int = maxi(1, ceili(focus_left))
	return "%02d:%02d" % [total_s / 60, total_s % 60]


func tick_focus_timer(delta: float) -> Dictionary:
	if focus_left <= 0.0 or delta <= 0.0:
		return {}
	focus_left = maxf(0.0, focus_left - delta)
	if focus_left > 0.0:
		return {}
	var finished_min: int = maxi(1, focus_target_minutes)
	focus_target_minutes = 0
	var reward_c: int = 45 if finished_min >= 40 else (25 if finished_min >= 20 else 8)
	focus_sessions_completed = clampi(focus_sessions_completed + 1, 1, 999999)
	coins = clampi(coins + reward_c, 0, 2000000000)
	for cat_it: TavernCat in cats:
		cat_it.purr_left = TavernCat.PURR_DURATION
	changed.emit()
	return {"minutes": finished_min, "coins": reward_c, "sessions": focus_sessions_completed}


static func format_offline_duration(seconds: int) -> String:
	var mins: int = maxi(1, seconds / 60)
	if mins >= 60:
		var hrs: int = mins / 60
		var rem_m: int = mins % 60
		return ("%d小时%d分" % [hrs, rem_m]) if rem_m > 0 else ("%d小时" % hrs)
	return "%d分钟" % mins


func claim_offline_report() -> Dictionary:
	if not has_offline_report():
		return {"claimed": false, "coins": 0, "xp": 0, "cups": 0, "materials": 0}
	var before_lv: int = level()
	var before_rep: int = reputation_rank()
	var rep_copy: Dictionary = pending_offline_report.duplicate()
	pending_offline_report = {}
	var c_gain: int = clampi(int(rep_copy.get("coins", 0)), 0, 10000000)
	var x_gain: int = clampi(int(rep_copy.get("xp", 0)), 0, 10000000)
	var cup_gain: int = clampi(int(rep_copy.get("cups", 0)), 0, 100000)
	var mat_id: String = str(rep_copy.get("material", "pine_bark"))
	var mat_qty: int = clampi(int(rep_copy.get("qty", 0)), 0, 999)
	coins = clampi(coins + c_gain, 0, 2000000000)
	business_xp = clampi(business_xp + x_gain, 0, 2000000000)
	served_total = clampi(served_total + cup_gain, 0, 2000000000)
	var lead_drink: String = menu[0] if not menu.is_empty() else TavernCatalog.BASE_DRINK
	if cup_gain > 0:
		drink_sales[lead_drink] = int(drink_sales.get(lead_drink, 0)) + cup_gain
	if mat_qty > 0 and TavernCatalog.MATERIALS.has(mat_id):
		materials[mat_id] = clampi(int(materials.get(mat_id, 0)) + mat_qty, 0, 9999)
	_after_xp(before_lv, before_rep)
	return {"claimed": true, "coins": c_gain, "xp": x_gain, "cups": cup_gain, "materials": mat_qty, "material_id": mat_id}


func unclaimed_honor_summary() -> Dictionary:
	var claimable_count: int = 0
	var claimable_coins: int = 0
	var claimable_mats: int = 0
	var unlocked_total: int = 0
	if has_offline_report():
		claimable_count += 1
		claimable_coins += int(pending_offline_report.get("coins", 0))
		claimable_mats += int(pending_offline_report.get("qty", 0))
	for vid: String in TavernCatalog.VIP_ORDER:
		if bool(vip_wishes.get(vid, false)):
			unlocked_total += 1
			if vid not in claimed_vip_gifts:
				var ve: Dictionary = TavernCatalog.VIP_REGULARS[vid]
				claimable_count += 1
				claimable_coins += int(ve["reward_coins"])
				claimable_mats += int(ve["reward_qty"])
	for m: Dictionary in TavernCatalog.HONOR_MEDALS:
		var mid := str(m["id"])
		if is_medal_unlocked(mid):
			unlocked_total += 1
			if mid not in claimed_medals:
				claimable_count += 1
				claimable_coins += int(m["reward"])
	var rep_now: int = reputation_rank()
	var pending_chests: int = unclaimed_reputation_chests()
	if pending_chests > 0:
		for r_idx: int in range(claimed_reputation_rank + 1, rep_now + 1):
			var chest: Dictionary = TavernCatalog.reputation_chest_reward(r_idx)
			claimable_count += 1
			claimable_coins += int(chest["coins"])
			claimable_mats += int(chest["qty"])
	return {
		"count": claimable_count,
		"coins": claimable_coins,
		"materials": claimable_mats,
		"unlocked_total": unlocked_total,
		"total_entries": TavernCatalog.VIP_ORDER.size() + TavernCatalog.HONOR_MEDALS.size(),
		"reputation_rank": rep_now,
		"reputation_chests": pending_chests,
	}


func claim_all_honors() -> Dictionary:
	var claimed_cnt: int = 0
	var gained_coins: int = 0
	var gained_mats: int = 0
	var offline_coins_settled: int = 0
	if has_offline_report():
		var off_res: Dictionary = claim_offline_report()
		if bool(off_res.get("claimed", false)):
			offline_coins_settled = int(off_res["coins"])
			claimed_cnt += 1
			gained_coins += offline_coins_settled
			gained_mats += int(off_res["materials"])
	for vid: String in TavernCatalog.VIP_ORDER:
		if bool(vip_wishes.get(vid, false)) and vid not in claimed_vip_gifts:
			var ve: Dictionary = TavernCatalog.VIP_REGULARS[vid]
			claimed_vip_gifts.append(vid)
			var rc := int(ve["reward_coins"])
			var rmat := str(ve["reward_material"])
			var rqty := int(ve["reward_qty"])
			gained_coins += rc
			gained_mats += rqty
			claimed_cnt += 1
			if TavernCatalog.MATERIALS.has(rmat):
				materials[rmat] = clampi(int(materials.get(rmat, 0)) + rqty, 0, 9999)
	for m: Dictionary in TavernCatalog.HONOR_MEDALS:
		var mid := str(m["id"])
		if is_medal_unlocked(mid) and mid not in claimed_medals:
			claimed_medals.append(mid)
			gained_coins += int(m["reward"])
			claimed_cnt += 1
	var rep_now: int = reputation_rank()
	if rep_now > claimed_reputation_rank:
		for r_idx: int in range(claimed_reputation_rank + 1, rep_now + 1):
			var chest: Dictionary = TavernCatalog.reputation_chest_reward(r_idx)
			var c_coins := int(chest["coins"])
			var c_mat := str(chest["material"])
			var c_qty := int(chest["qty"])
			gained_coins += c_coins
			gained_mats += c_qty
			claimed_cnt += 1
			if TavernCatalog.MATERIALS.has(c_mat):
				materials[c_mat] = clampi(int(materials.get(c_mat, 0)) + c_qty, 0, 9999)
		claimed_reputation_rank = rep_now
	if claimed_cnt > 0:
		var extra_coins: int = maxi(0, gained_coins - offline_coins_settled)
		if extra_coins > 0:
			coins = clampi(coins + extra_coins, 0, 2000000000)
		changed.emit()
	return {"claimed": claimed_cnt, "coins": gained_coins, "materials": gained_mats}


func record_photo_snapshot(lens_id: String, weather_label: String, featured_drink: String, is_open: bool, filter_id: String = "raw") -> Dictionary:
	var valid_lens := lens_id if lens_id in ["hall", "street", "counter"] else "hall"
	var valid_filter := filter_id if filter_id in ["raw", "cyber", "amber", "noir"] else "raw"
	var next_seq: int = (int(photo_album[0].get("seq", 0)) + 1) if not photo_album.is_empty() else 1
	var snap := {
		"seq": next_seq,
		"lens": valid_lens,
		"filter": valid_filter,
		"level": level(),
		"served": served_total,
		"prosperity": prosperity,
		"weather": weather_label.substr(0, 12),
		"drink": featured_drink.substr(0, 16),
		"open": is_open,
	}
	photo_album.push_front(snap)
	while photo_album.size() > MAX_PHOTO_ALBUM:
		photo_album.pop_back()
	changed.emit()
	return snap


func is_street_note_liked(note_id: String) -> bool:
	return note_id in liked_street_notes


func toggle_street_note_like(note_id: String) -> bool:
	if note_id not in STREET_NOTE_IDS:
		return false
	if note_id in liked_street_notes:
		liked_street_notes.erase(note_id)
		changed.emit()
		return false
	liked_street_notes.append(note_id)
	changed.emit()
	return true


func cycle_audio_preset() -> void:
	if sfx_mode == SFX_NORMAL and bgm_enabled:
		sfx_mode = SFX_SOFT
		bgm_enabled = true
	elif sfx_mode == SFX_SOFT and bgm_enabled:
		sfx_mode = SFX_SOFT
		bgm_enabled = false
	elif sfx_mode > SFX_MUTE:
		sfx_mode = SFX_MUTE
	else:
		sfx_mode = SFX_NORMAL
		bgm_enabled = true
	changed.emit()


func is_audio_muted() -> bool:
	return sfx_mode <= SFX_MUTE


func sfx_db_offset() -> float:
	if sfx_mode <= SFX_MUTE:
		return -80.0
	return -7.0 if sfx_mode == SFX_SOFT else 0.0


func audio_preset_label() -> String:
	if sfx_mode <= SFX_MUTE:
		return "静音"
	if sfx_mode == SFX_SOFT:
		return "轻柔·乐" if bgm_enabled else "仅轻柔音"
	return "标准·乐" if bgm_enabled else "仅标准音"


func set_auto_infuse(enabled: bool) -> void:
	if auto_infuse == enabled:
		return
	auto_infuse = enabled
	changed.emit()


## 统计当前所有尚未解锁配方所需的每种原料总和，供自动精酿安全预留。
func reserved_materials_for_locked_recipes() -> Dictionary:
	var reserve: Dictionary = {}
	for mat: String in TavernCatalog.MATERIAL_ORDER:
		reserve[mat] = 0
	for id: String in TavernCatalog.DRINK_ORDER:
		if is_unlocked(id):
			continue
		var cost: Dictionary = TavernCatalog.DRINKS[id]["cost"]
		for mat: String in cost:
			reserve[mat] = int(reserve.get(mat, 0)) + int(cost[mat])
	return reserve


## 仅在富余原料完全超出所有未解锁配方总预留时，为当前菜单中的酒款自动精酿升星。
func try_auto_infuse_menu() -> String:
	if not auto_infuse:
		return ""
	var reserve: Dictionary = reserved_materials_for_locked_recipes()
	var best_id: String = ""
	var best_stars: int = TavernCatalog.MAX_INFUSION_STARS + 1
	var best_price: int = -1
	for id: String in menu:
		var stars: int = infusion_stars(id)
		if stars >= TavernCatalog.MAX_INFUSION_STARS:
			continue
		var cost: Dictionary = next_infusion_cost(id)
		if cost.is_empty():
			continue
		var affordable_with_reserve: bool = true
		for mat: String in cost:
			if int(materials.get(mat, 0)) - int(cost[mat]) < int(reserve.get(mat, 0)):
				affordable_with_reserve = false
				break
		if not affordable_with_reserve:
			continue
		var base_p: int = int(TavernCatalog.drink(id)["price"])
		if stars < best_stars or (stars == best_stars and base_p > best_price):
			best_id = id
			best_stars = stars
			best_price = base_p
	if not best_id.is_empty() and infuse_drink(best_id):
		return best_id
	return ""


func list_price(id: String) -> int:
	return price_for_rating(id, rating(id), garnish(id), infusion_stars(id))


func garnish(id: String) -> int:
	return int(formulas.get(id, {}).get("garnish", 0))


func attraction(id: String, tier: int) -> float:
	var base := float(TavernCatalog.drink(id)["appeal"][tier])
	var idx := clampi(garnish(id), 0, TavernCatalog.GARNISH_APPEAL_BONUS.size() - 1)
	var star_bonus := float(infusion_stars(id)) * TavernCatalog.INFUSION_APPEAL_BONUS_PER_STAR
	return clampf(base + quality_appeal_bonus(rating(id)) + TavernCatalog.GARNISH_APPEAL_BONUS[idx] + star_bonus, 0.01, 0.95)


func mix_seconds(id: String) -> float:
	return duration_for_garnish(id, garnish(id))


func improves(trial: DrinkTrial) -> bool:
	var id := trial.drink_id()
	var score := trial.quality()
	return score >= DrinkTrial.MIN_QUALITY and (score > rating(id) or (score == rating(id) and trial.garnish != garnish(id)))


## 试饮通过后一次提交。空位不足仍可收录，已有酒只保存更好的版本。
func publish(trial: DrinkTrial, title: String, list_now: bool) -> bool:
	if trial == null or not improves(trial):
		return false
	var id := trial.drink_id()
	var formula := DrinkTrial.verified(id, trial.sample())
	if formula.is_empty() or int(formula["garnish"]) != trial.garnish:
		return false
	if not is_unlocked(id):
		if not can_research(id):
			return false
		var cost: Dictionary = TavernCatalog.drink(id)["cost"]
		for material: String in cost:
			materials[material] = int(materials[material]) - int(cost[material])
		recipes.append(id)
	formula["title"] = DrinkTrial.clean_title(title)
	formulas[id] = formula
	if list_now and id not in menu and menu.size() < TavernCatalog.MENU_LIMIT:
		menu.append(id)
	changed.emit()
	return true


func set_on_menu(drink_id: String, on: bool) -> bool:
	if on:
		if not is_unlocked(drink_id) or drink_id in menu or menu.size() >= TavernCatalog.MENU_LIMIT:
			return false
		menu.append(drink_id)
	else:
		if drink_id not in menu or menu.size() <= 1:
			return false
		menu.erase(drink_id)
	changed.emit()
	return true


func _smart_species_score(id: String, sp_id: String, trend_id: String) -> float:
	var sp_tier: int = clampi(int(TavernCatalog.SPECIES.get(sp_id, {}).get("tier", 0)), 0, 2)
	var fav: String = str(TavernCatalog.drink(id).get("favorite", ""))
	var sp_appeal: float = attraction(id, sp_tier) + (TavernCatalog.FAVORITE_APPEAL_BONUS if fav == sp_id else 0.0)
	var price_val: float = float(sale_price(id, sp_tier, sp_id))
	var trend_bonus: float = 2.5 if id == trend_id else 0.0
	var master_bonus: float = 1.0 if rating(id) >= 100 else 0.0
	return price_val * (0.65 + sp_appeal) + trend_bonus + master_bonus - mix_seconds(id) * 0.08


func _smart_menu_rank(id: String, trend_id: String) -> float:
	var base_p: float = float(list_price(id))
	var trend_b: float = 1.5 if id == trend_id else 0.0
	var master_b: float = 0.6 if rating(id) >= 100 else 0.0
	var ale_pen: float = -5.0 if id == TavernCatalog.BASE_DRINK else 0.0
	return base_p + trend_b + master_b + float(infusion_stars(id)) * 0.25 + ale_pen


func smart_optimize_menu() -> Dictionary:
	var unlocked: Array[String] = []
	for id: String in TavernCatalog.DRINK_ORDER:
		if is_unlocked(id):
			unlocked.append(id)
	if unlocked.is_empty():
		unlocked.append(TavernCatalog.BASE_DRINK)

	var trend_id: String = trending_drink_id()
	var selected: Array[String] = []

	# 1. 为六大顾客物种各自优选综合收益与进店吸引最优的代表酒款（自动剔除同物种低价稀释酒款）
	for sp_id: String in TavernCatalog.SPECIES_ORDER:
		if selected.size() >= TavernCatalog.MENU_LIMIT:
			break
		var best_sp_id: String = ""
		var best_sp_score: float = -1.0e9
		for cand: String in unlocked:
			if cand == TavernCatalog.BASE_DRINK:
				continue
			if str(TavernCatalog.drink(cand).get("favorite", "")) != sp_id:
				continue
			var sc: float = _smart_species_score(cand, sp_id, trend_id)
			if sc > best_sp_score:
				best_sp_score = sc
				best_sp_id = cand
		if not best_sp_id.is_empty() and best_sp_id not in selected:
			selected.append(best_sp_id)

	# 2. 补充能拉高任意品级峰值基础吸引或具备全店压轴高单价的旗舰特调（如黄铜蒸汽特调）
	for tier_i: int in [2, 1, 0]:
		if selected.size() >= TavernCatalog.MENU_LIMIT:
			break
		var cur_best_appeal: float = 0.0
		var cur_max_price: int = 0
		for sid: String in selected:
			cur_best_appeal = maxf(cur_best_appeal, attraction(sid, tier_i))
			cur_max_price = maxi(cur_max_price, list_price(sid))
		var best_gen: String = ""
		var best_gen_val: float = -1.0e9
		for cand2: String in unlocked:
			if cand2 == TavernCatalog.BASE_DRINK or cand2 in selected:
				continue
			var cand_app: float = attraction(cand2, tier_i)
			var cand_p: int = list_price(cand2)
			if (cand_app > cur_best_appeal + 0.015 and cand_p >= maxi(12, int(float(cur_max_price) * 0.7))) or cand_p > cur_max_price:
				var g_val: float = float(cand_p) * (0.6 + cand_app)
				if g_val > best_gen_val:
					best_gen_val = g_val
					best_gen = cand2
		if not best_gen.is_empty() and best_gen not in selected:
			selected.append(best_gen)

	# 3. 若当班街坊热搜酒款已解锁且尚有空位（且非基础营地麦酒），纳入酒单承接街坊热搜
	if trend_id != TavernCatalog.BASE_DRINK and is_unlocked(trend_id) and trend_id not in selected and selected.size() < TavernCatalog.MENU_LIMIT:
		selected.append(trend_id)

	# 4. 保底至少 1 款在售（仅当尚未解锁任何调配新品时保留营地麦酒）
	if selected.is_empty():
		selected.append(unlocked[0])

	selected.sort_custom(func(a: String, b: String) -> bool:
		var ra: float = _smart_menu_rank(a, trend_id)
		var rb: float = _smart_menu_rank(b, trend_id)
		if not is_equal_approx(ra, rb):
			return ra > rb
		return TavernCatalog.DRINK_ORDER.find(a) < TavernCatalog.DRINK_ORDER.find(b)
	)
	if selected.size() > TavernCatalog.MENU_LIMIT:
		selected = selected.slice(0, TavernCatalog.MENU_LIMIT)

	var did_change: bool = (menu != selected)
	if did_change:
		menu = selected
		changed.emit()

	var covered: Dictionary = {}
	for mid: String in menu:
		var fav2 := str(TavernCatalog.drink(mid).get("favorite", ""))
		if not fav2.is_empty():
			covered[fav2] = true
	return {
		"changed": did_change,
		"count": menu.size(),
		"species_covered": covered.size(),
		"avg_tier0": expected_ticket(0),
		"avg_tier1": expected_ticket(1),
		"avg_tier2": expected_ticket(2),
	}


# --- 家具与抽猫 ---------------------------------------------------------------

func can_buy_decor(id: String) -> bool:
	if not TavernCatalog.DECOR.has(id) or id in decor_owned:
		return false
	var entry: Dictionary = TavernCatalog.DECOR[id]
	return level() >= int(entry["level"]) and coins >= int(entry["cost"])


func buy_decor(id: String) -> bool:
	if not can_buy_decor(id):
		return false
	coins -= int(TavernCatalog.DECOR[id]["cost"])
	decor_owned.append(id)
	changed.emit()
	return true


func max_table_sets() -> int:
	return TavernCatalog.max_table_sets(level())


func next_table_set_cost() -> int:
	return TavernCatalog.TABLE_SET_COST[mini(table_sets_owned, TavernCatalog.TABLE_SET_COST.size() - 1)]


func can_buy_table_set() -> bool:
	return table_sets_owned < max_table_sets() and coins >= next_table_set_cost()


func buy_table_set() -> bool:
	if not can_buy_table_set():
		return false
	coins -= next_table_set_cost()
	table_sets_owned += 1
	changed.emit()
	return true


func max_table_look() -> int:
	return mini(prosperity_level(), TavernCatalog.TABLE_LOOKS.size() - 1)


func gacha_cost() -> int:
	return TavernCatalog.gacha_cost(gacha_pulls)


func can_recruit() -> bool:
	return cats.size() < TavernCatalog.MAX_CATS and coins >= gacha_cost()


func recruit(random: RandomNumberGenerator) -> TavernCat:
	if not can_recruit():
		return null
	coins -= gacha_cost()
	gacha_pulls += 1
	var taken: Array[String] = []
	for existing: TavernCat in cats:
		taken.append(existing.name)
	var cat: TavernCat = TavernCat.roll(random, taken)
	cat.uid = next_cat_uid
	next_cat_uid += 1
	cats.append(cat)
	changed.emit()
	return cat


func cat_by_uid(uid: int) -> TavernCat:
	for cat: TavernCat in cats:
		if cat.uid == uid:
			return cat
	return null


func is_keepsake_unlocked(keepsake_id: String) -> bool:
	match keepsake_id:
		"none", "brass_bell":
			return true
		"neon_bow":
			return level() >= 3 or unlocked_medal_count() >= 3
		"emerald_clover":
			return fulfilled_vip_wish_count() >= 2 or unlocked_medal_count() >= 6
		"master_star":
			return demo_cleared or level() >= 5 or reputation_rank() >= 1 or mastered_recipe_count() >= 5
	return false


func unlocked_keepsake_ids() -> Array[String]:
	var out: Array[String] = []
	for kid: String in TavernCatalog.CAT_KEEPSAKE_ORDER:
		if is_keepsake_unlocked(kid):
			out.append(kid)
	return out


func cycle_cat_keepsake(uid: int) -> String:
	var cat := cat_by_uid(uid)
	if cat == null:
		return "none"
	var unlocked := unlocked_keepsake_ids()
	if unlocked.is_empty():
		cat.keepsake = "none"
		return "none"
	var cur_idx := unlocked.find(cat.keepsake)
	var next_id := unlocked[(cur_idx + 1) % unlocked.size()]
	cat.keepsake = next_id
	changed.emit()
	return next_id


# --- 滚动统计 -----------------------------------------------------------------

func _empty_bucket() -> Dictionary:
	var bucket: Dictionary = {}
	for key: String in STAT_KEYS:
		bucket[key] = 0.0
	return bucket


func note(key: String, amount: float = 1.0) -> void:
	var bucket: Dictionary = _buckets[_buckets.size() - 1]
	bucket[key] = float(bucket.get(key, 0.0)) + amount


## 每秒滚动一个统计桶，只保留最近 STATS_WINDOW 秒。
func tick_stats(delta: float) -> void:
	_bucket_clock += delta
	while _bucket_clock >= 1.0:
		_bucket_clock -= 1.0
		_buckets.append(_empty_bucket())
		if _buckets.size() > STATS_WINDOW:
			_buckets.pop_front()


func stats_seconds() -> int:
	return _buckets.size()


func summary() -> Dictionary:
	var total: Dictionary = _empty_bucket()
	for bucket: Dictionary in _buckets:
		for key: String in STAT_KEYS:
			total[key] = float(total[key]) + float(bucket[key])
	var seconds: float = maxf(1.0, float(_buckets.size()))
	var seen: float = float(total["seen"])
	var sales: float = float(total["sales"])
	var result: Dictionary = total.duplicate()
	result["seconds"] = seconds
	result["entry_rate"] = float(total["entered"]) / seen if seen > 0.0 else 0.0
	result["ticket"] = float(total["coins"]) / sales if sales > 0.0 else 0.0
	result["coins_per_minute"] = float(total["coins"]) * 60.0 / seconds
	result["guests_per_minute"] = sales * 60.0 / seconds
	result["bar_load"] = float(total["bar_busy"]) / float(total["bar_slots"]) if float(total["bar_slots"]) > 0.0 else 0.0
	result["seat_load"] = float(total["seats_used"]) / float(total["seats_total"]) if float(total["seats_total"]) > 0.0 else 0.0
	var used: float = float(total["seats_used"])
	result["waiting_share"] = float(total["seats_waiting"]) / used if used > 0.0 else 0.0
	result["dirty_share"] = float(total["seats_dirty"]) / used if used > 0.0 else 0.0
	result["bottleneck"] = _bottleneck(total)
	return result


## 木桶短板：closed 未开张、seat 座位、efficiency 调酒效率、traffic 客流吸引、none 数据不足。
func _bottleneck(total: Dictionary) -> String:
	var seen: float = float(total["seen"])
	if seen < 5.0:
		return "none"
	var closed: float = float(total["lost_closed"])
	var seat: float = float(total["lost_seat"])
	var slow: float = float(total["lost_queue"]) + float(total["gave_up"])
	var interest: float = float(total["lost_interest"])
	if closed >= maxf(seat, maxf(slow, interest)) and closed > 0.0:
		return "closed"
	if seat >= slow and seat >= interest and seat > 0.0:
		# 座位不够用，但占着座位的人大多在等酒：真正慢的是吧台。
		var used: float = float(total["seats_used"])
		if used > 0.0 and float(total["seats_waiting"]) / used >= WAITING_SHARE:
			return "efficiency"
		return "seat"
	if slow >= interest and slow > 0.0:
		return "efficiency"
	return "traffic" if interest > 0.0 else "none"


# --- 存档 ---------------------------------------------------------------------

func to_data() -> Dictionary:
	var roster: Array[Dictionary] = []
	for cat: TavernCat in cats:
		roster.append(cat.to_data())
	return {"materials": materials.duplicate(), "recipes": recipes.duplicate(), "menu": menu.duplicate(),
		"formulas": formulas.duplicate(true),
		"infusions": infusions.duplicate(),
		"auto_infuse": auto_infuse,
		"sfx_mode": sfx_mode,
		"bgm_enabled": bgm_enabled,
		"bgm_track": bgm_track,
		"weather_mode": weather_mode,
		"vip_visits": vip_visits.duplicate(),
		"vip_wishes": vip_wishes.duplicate(),
		"claimed_vip_gifts": claimed_vip_gifts.duplicate(),
		"claimed_medals": claimed_medals.duplicate(),
		"claimed_reputation_rank": claimed_reputation_rank,
		"pending_offline_report": pending_offline_report.duplicate(),
		"focus_left": snappedf(focus_left, 0.1),
		"focus_target_minutes": focus_target_minutes,
		"focus_sessions_completed": focus_sessions_completed,
		"photo_album": photo_album.duplicate(true),
		"liked_street_notes": liked_street_notes.duplicate(),
		"drink_sales": drink_sales.duplicate(),
		"decor_owned": decor_owned.duplicate(), "table_sets_owned": table_sets_owned, "cats": roster,
		"gacha_pulls": gacha_pulls, "next_cat_uid": next_cat_uid, "tutorial_step": tutorial_step,
		"demo_cleared": demo_cleared}


## 顶层资产单独传入，因为金币、经营值和累计服务数与 CatBar 共享。
func restore(economy: Dictionary, data: Dictionary) -> void:
	coins = TavernData.integer(economy.get("coins", 0), 0, 0, 2000000000)
	business_xp = TavernData.integer(economy.get("business_xp", 0), 0, 0, 2000000000)
	served_total = TavernData.integer(economy.get("served_customers_total", 0), 0, 0, 2000000000)
	for id: String in TavernCatalog.MATERIAL_ORDER:
		materials[id] = 0
	var saved_materials: Variant = data.get("materials")
	if saved_materials is Dictionary:
		for id: String in TavernCatalog.MATERIAL_ORDER:
			materials[id] = TavernData.integer(saved_materials.get(id, 0), 0, 0, 9999)
	recipes = _valid_ids(data.get("recipes"), TavernCatalog.DRINKS, TavernCatalog.DRINK_ORDER.size())
	if TavernCatalog.BASE_DRINK not in recipes:
		recipes.insert(0, TavernCatalog.BASE_DRINK)
	formulas.clear()
	infusions.clear()
	auto_infuse = TavernData.boolean(data.get("auto_infuse", false), false)
	sfx_mode = TavernData.integer(data.get("sfx_mode", SFX_NORMAL), SFX_NORMAL, SFX_MUTE, SFX_NORMAL)
	bgm_enabled = TavernData.boolean(data.get("bgm_enabled", true), true)
	bgm_track = TavernData.integer(data.get("bgm_track", 0), 0, 0, BGM_TRACK_NAMES.size() - 1)
	weather_mode = TavernData.integer(data.get("weather_mode", WEATHER_AUTO), WEATHER_AUTO, WEATHER_AUTO, WEATHER_FIREFLY)
	vip_visits.clear()
	vip_wishes.clear()
	claimed_vip_gifts.clear()
	claimed_medals.clear()
	var saved_vv: Variant = data.get("vip_visits")
	if saved_vv is Dictionary:
		for vid: String in TavernCatalog.VIP_ORDER:
			var cnt := TavernData.integer(saved_vv.get(vid, 0), 0, 0, 999999)
			if cnt > 0:
				vip_visits[vid] = cnt
	var saved_vw: Variant = data.get("vip_wishes")
	if saved_vw is Dictionary:
		for vid: String in TavernCatalog.VIP_ORDER:
			if TavernData.boolean(saved_vw.get(vid, false), false):
				vip_wishes[vid] = true
	var saved_cvg: Variant = data.get("claimed_vip_gifts")
	if saved_cvg is Array or saved_cvg is PackedStringArray:
		for v_item: Variant in saved_cvg:
			var vs := str(v_item)
			if TavernCatalog.VIP_REGULARS.has(vs) and vs not in claimed_vip_gifts:
				claimed_vip_gifts.append(vs)
	var medal_table: Dictionary = {}
	for m: Dictionary in TavernCatalog.HONOR_MEDALS:
		medal_table[str(m["id"])] = true
	claimed_medals = _valid_ids(data.get("claimed_medals"), medal_table, TavernCatalog.HONOR_MEDALS.size())
	claimed_reputation_rank = TavernData.integer(data.get("claimed_reputation_rank", 0), 0, 0, maxi(0, reputation_rank()))
	focus_left = TavernData.number(data.get("focus_left", 0.0), 0.0, 0.0, 7200.0)
	focus_target_minutes = TavernData.integer(data.get("focus_target_minutes", 0), 0, 0, 120)
	if focus_left <= 0.01:
		focus_left = 0.0
		focus_target_minutes = 0
	elif focus_target_minutes <= 0:
		focus_target_minutes = clampi(ceili(focus_left / 60.0), 1, 120)
	focus_sessions_completed = TavernData.integer(data.get("focus_sessions_completed", 0), 0, 0, 999999)
	pending_offline_report.clear()
	var saved_off: Variant = data.get("pending_offline_report")
	if saved_off is Dictionary:
		var od := saved_off as Dictionary
		var oc := TavernData.integer(od.get("coins", 0), 0, 0, 10000000)
		if oc > 0:
			var om := str(od.get("material", "pine_bark"))
			if not TavernCatalog.MATERIALS.has(om):
				om = "pine_bark"
			pending_offline_report = {
				"seconds": TavernData.integer(od.get("seconds", 180), 180, 180, 86400),
				"cups": TavernData.integer(od.get("cups", 1), 1, 1, 100000),
				"coins": oc,
				"xp": TavernData.integer(od.get("xp", 1), 1, 1, 10000000),
				"material": om,
				"qty": TavernData.integer(od.get("qty", 0), 0, 0, 999),
			}
	photo_album.clear()
	var note_table: Dictionary = {}
	for nid: String in STREET_NOTE_IDS:
		note_table[nid] = true
	liked_street_notes = _valid_ids(data.get("liked_street_notes"), note_table, STREET_NOTE_IDS.size())
	var saved_photos: Variant = data.get("photo_album")
	if saved_photos is Array:
		for raw_p: Variant in saved_photos:
			if not (raw_p is Dictionary) or photo_album.size() >= MAX_PHOTO_ALBUM:
				continue
			var pd := raw_p as Dictionary
			var lens_s := str(pd.get("lens", "hall"))
			if lens_s not in ["hall", "street", "counter"]:
				lens_s = "hall"
			var filter_s := str(pd.get("filter", "raw"))
			if filter_s not in ["raw", "cyber", "amber", "noir"]:
				filter_s = "raw"
			photo_album.append({
				"seq": TavernData.integer(pd.get("seq", 1), 1, 1, 999999),
				"lens": lens_s,
				"filter": filter_s,
				"level": TavernData.integer(pd.get("level", 1), 1, 1, TavernCatalog.MAX_LEVEL),
				"served": TavernData.integer(pd.get("served", 0), 0, 0, 2000000000),
				"prosperity": TavernData.integer(pd.get("prosperity", 0), 0, 0, 9999),
				"weather": str(pd.get("weather", "晴夜霓虹")).substr(0, 12),
				"drink": str(pd.get("drink", "营地麦酒")).substr(0, 16),
				"open": TavernData.boolean(pd.get("open", true), true),
			})
	drink_sales.clear()
	var saved_infusions: Variant = data.get("infusions")
	if saved_infusions is Dictionary:
		for id: String in recipes:
			var stars := TavernData.integer(saved_infusions.get(id, 0), 0, 0, TavernCatalog.MAX_INFUSION_STARS)
			if stars > 0:
				infusions[id] = stars
	var saved_sales: Variant = data.get("drink_sales")
	if saved_sales is Dictionary:
		for id: String in recipes:
			var count := TavernData.integer(saved_sales.get(id), 0, 0, served_total)
			if count > 0:
				drink_sales[id] = count
	var saved_formulas: Variant = data.get("formulas")
	if saved_formulas is Dictionary:
		for id: String in recipes:
			var formula := DrinkTrial.verified(id, saved_formulas.get(id))
			if not formula.is_empty():
				formulas[id] = formula
	menu.clear()
	for id: String in _valid_ids(data.get("menu"), TavernCatalog.DRINKS, TavernCatalog.MENU_LIMIT):
		if id in recipes:
			menu.append(id)
	if menu.is_empty():
		menu.append(TavernCatalog.BASE_DRINK)
	decor_owned = _valid_ids(data.get("decor_owned"), TavernCatalog.DECOR, TavernCatalog.DECOR_ORDER.size())
	table_sets_owned = TavernData.integer(data.get("table_sets_owned", 2), 2, 2, max_table_sets())
	gacha_pulls = TavernData.integer(data.get("gacha_pulls", 0), 0, 0, 100000)
	tutorial_step = TavernData.integer(data.get("tutorial_step", 0), 0, 0, TavernCatalog.TUTORIAL.size())
	demo_cleared = TavernData.boolean(data.get("demo_cleared", false), false) or level() >= TavernCatalog.MAX_LEVEL
	cats.clear()
	next_cat_uid = 1
	var seen_uids: Dictionary = {}
	var seen_stations: Dictionary = {}
	var saved_cats: Variant = data.get("cats")
	if saved_cats is Array:
		for value: Variant in saved_cats:
			if not value is Dictionary or cats.size() >= TavernCatalog.MAX_CATS:
				continue
			var cat: TavernCat = TavernCat.from_data(value as Dictionary)
			if cat.uid <= 0 or seen_uids.has(cat.uid):
				continue
			if not cat.station.is_empty():
				if seen_stations.has(cat.station):
					cat.station = ""
				else:
					seen_stations[cat.station] = true
			seen_uids[cat.uid] = true
			cats.append(cat)
			next_cat_uid = maxi(next_cat_uid, cat.uid + 1)
	next_cat_uid = maxi(next_cat_uid, TavernData.integer(data.get("next_cat_uid", 1), 1, 1, 2000000000))
	add_starter_cats()
	var allowed_keepsakes := unlocked_keepsake_ids()
	for c_it: TavernCat in cats:
		if c_it.keepsake not in allowed_keepsakes:
			c_it.keepsake = "none"
	changed.emit()


func _valid_ids(value: Variant, table: Dictionary, limit: int) -> Array[String]:
	var result: Array[String] = []
	if value is Array or value is PackedStringArray:
		for entry: Variant in value:
			var id: String = str(entry)
			if table.has(id) and id not in result and result.size() < limit:
				result.append(id)
	return result

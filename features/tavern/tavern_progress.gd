extends RefCounted
class_name TavernProgress

## 桌面酒馆的经营进度：资产、材料、研发、菜单、家具库存、猫名册、引导和滚动统计。
## 只包含规则，不依赖场景或布局。繁荣度由模拟按已摆放的装饰写入。

signal changed
signal level_up(level: int)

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
var drink_sales: Dictionary = {}
var decor_owned: Array[String] = []
var table_sets_owned: int = 2
var cats: Array[TavernCat] = []
var gacha_pulls: int = 0
var next_cat_uid: int = 1
var tutorial_step: int = 0
var prosperity: int = 0
var demo_cleared: bool = false
var _buckets: Array[Dictionary] = []
var _bucket_clock: float = 0.0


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
	var xp: int = xp_for_price(price)
	coins = mini(coins + price, 2000000000)
	business_xp = mini(business_xp + xp, 2000000000)
	served_total += 1
	drink_sales[drink_id] = int(drink_sales.get(drink_id, 0)) + 1
	note("sales")
	note("coins", float(price))
	_after_xp(before)
	return xp


func add_coins(amount: int) -> void:
	coins = clampi(coins + amount, 0, 2000000000)
	if amount > 0:
		note("coins", float(amount))
	changed.emit()


func _after_xp(before: int) -> void:
	var now: int = level()
	if now > before:
		for reached: int in range(before + 1, now + 1):
			level_up.emit(reached)
		if now >= TavernCatalog.MAX_LEVEL:
			demo_cleared = true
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


static func price_for_rating(id: String, score: int, style: int = 0) -> int:
	var base := int(TavernCatalog.drink(id)["price"])
	var idx := clampi(style, 0, TavernCatalog.GARNISH_PRICE_FACTOR.size() - 1)
	var scored := base
	if score >= DrinkTrial.MIN_QUALITY:
		scored = base + roundi(float(base) * clampf(float(score - DrinkTrial.MIN_QUALITY) / 40.0, 0.0, 1.0) * TavernCatalog.QUALITY_MAX_PRICE_BONUS)
	var factor := TavernCatalog.GARNISH_PRICE_FACTOR[idx]
	if factor > 1.0001 and score >= DrinkTrial.MIN_QUALITY:
		return maxi(scored + 1, roundi(float(scored) * factor))
	return maxi(1, scored)


static func duration_for_garnish(id: String, style: int) -> float:
	var idx := clampi(style, 0, TavernCatalog.GARNISH_TIME_FACTOR.size() - 1)
	return float(TavernCatalog.drink(id)["mix"]) * TavernCatalog.GARNISH_TIME_FACTOR[idx]


func list_price(id: String) -> int:
	return price_for_rating(id, rating(id), garnish(id))


func garnish(id: String) -> int:
	return int(formulas.get(id, {}).get("garnish", 0))


func attraction(id: String, tier: int) -> float:
	var base := float(TavernCatalog.drink(id)["appeal"][tier])
	var idx := clampi(garnish(id), 0, TavernCatalog.GARNISH_APPEAL_BONUS.size() - 1)
	return clampf(base + quality_appeal_bonus(rating(id)) + TavernCatalog.GARNISH_APPEAL_BONUS[idx], 0.01, 0.95)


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
	drink_sales.clear()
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
	demo_cleared = bool(data.get("demo_cleared", false)) or level() >= TavernCatalog.MAX_LEVEL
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
	changed.emit()


func _valid_ids(value: Variant, table: Dictionary, limit: int) -> Array[String]:
	var result: Array[String] = []
	if value is Array:
		for entry: Variant in value:
			var id: String = str(entry)
			if table.has(id) and id not in result and result.size() < limit:
				result.append(id)
	return result

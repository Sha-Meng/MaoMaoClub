extends RefCounted
class_name TavernCatalog

## 营地小酒馆 demo 的静态内容表。数值说明见 design/camp-tavern-demo.md。

const TIER_NAMES: Array[String] = ["员工级", "组长级", "总监级"]
const TIER_SHORT: Array[String] = ["员", "组", "总"]
## 每高一级，消费能力比上一级多 50%。
const TIER_SPEND: Array[float] = [1.0, 1.5, 2.25]
const FAVORITE_PRICE_BONUS: float = 1.2
const FAVORITE_APPEAL_BONUS: float = 0.12
const FAVORITE_PICK_WEIGHT: float = 2.0

## 顾客物种：品级、掉落材料，以及各繁荣度等级下的出现权重。
const SPECIES: Dictionary = {
	"customer_squirrel": {"tier": 0, "material": "pine_bark", "title": "汗衫松鼠", "weights": [34, 29, 24, 20]},
	"customer_dog": {"tier": 0, "material": "goji", "title": "领带狗", "weights": [33, 29, 24, 20]},
	"customer_capybara": {"tier": 0, "material": "black_pepper", "title": "格衫水豚", "weights": [33, 28, 24, 20]},
	"customer_rabbit": {"tier": 1, "material": "mint_leaf", "title": "画手兔子", "weights": [0, 7, 11, 13]},
	"customer_raccoon": {"tier": 1, "material": "coffee_bean", "title": "连帽浣熊", "weights": [0, 7, 11, 13]},
	"customer_fox": {"tier": 2, "material": "smoked_plum", "title": "围巾狐狸", "weights": [0, 0, 6, 14]},
}
const SPECIES_ORDER: Array[String] = ["customer_squirrel", "customer_dog", "customer_capybara", "customer_rabbit", "customer_raccoon", "customer_fox"]

const MATERIALS: Dictionary = {
	"pine_bark": {"name": "松木皮", "color": Color("9a6a3f"), "from": "customer_squirrel"},
	"goji": {"name": "枸杞", "color": Color("d6452d"), "from": "customer_dog"},
	"black_pepper": {"name": "黑胡椒", "color": Color("4a4039"), "from": "customer_capybara"},
	"mint_leaf": {"name": "薄荷叶", "color": Color("5aa468"), "from": "customer_rabbit"},
	"coffee_bean": {"name": "咖啡豆", "color": Color("6f4628"), "from": "customer_raccoon"},
	"smoked_plum": {"name": "烟熏梅", "color": Color("6a3a70"), "from": "customer_fox"},
}
const MATERIAL_ORDER: Array[String] = ["pine_bark", "goji", "black_pepper", "mint_leaf", "coffee_bean", "smoked_plum"]

const BASE_DRINK: String = "camp_ale"
const MENU_LIMIT: int = 10
## price 标价；appeal 对三个品级的吸引值；favorite 专属偏好物种；mix 基础制作秒数；
## cost 研发材料；level 开放研发的酒馆等级。
const DRINKS: Dictionary = {
	# 每种基酒都有搅拌和摇和两种店创酒，零库存也能开启研发。
	"moonlit_meow": {"name": "月夜猫语", "price": 9, "appeal": [0.43, 0.14, 0.05], "favorite": "customer_squirrel", "mix": 6.5,
		"cost": {}, "level": 1, "color": Color("6ccadc"), "note": "搅拌，清透顺滑，出杯快。"},
	"orchard_mist": {"name": "青柚雾", "price": 10, "appeal": [0.40, 0.20, 0.06], "favorite": "customer_dog", "mix": 8.0,
		"cost": {}, "level": 1, "color": Color("a9e981"), "note": "摇和，口感轻快，泡沫细密。"},
	"violet_dusk": {"name": "暮色花信", "price": 9, "appeal": [0.43, 0.14, 0.05], "favorite": "customer_dog", "mix": 6.5,
		"cost": {}, "level": 1, "color": Color("ae83e6"), "note": "搅拌，清透顺滑，出杯快。"},
	"berry_snow": {"name": "莓果初雪", "price": 10, "appeal": [0.40, 0.20, 0.06], "favorite": "customer_capybara", "mix": 8.0,
		"cost": {}, "level": 1, "color": Color("fa8499"), "note": "摇和，口感轻快，泡沫细密。"},
	"sunset_amber": {"name": "晚霞琥珀", "price": 9, "appeal": [0.43, 0.14, 0.05], "favorite": "customer_capybara", "mix": 6.5,
		"cost": {}, "level": 1, "color": Color("f78349"), "note": "搅拌，清透顺滑，出杯快。"},
	"golden_tide": {"name": "金色潮汐", "price": 10, "appeal": [0.40, 0.20, 0.06], "favorite": "customer_squirrel", "mix": 8.0,
		"cost": {}, "level": 1, "color": Color("eed751"), "note": "摇和，口感轻快，泡沫细密。"},
	"dawn_rain": {"name": "破晓微雨", "price": 9, "appeal": [0.43, 0.14, 0.05], "favorite": "customer_dog", "mix": 6.5,
		"cost": {}, "level": 1, "color": Color("8ed5f4"), "note": "搅拌，清透顺滑，出杯快。"},
	"starlight_fizz": {"name": "星光菲兹", "price": 10, "appeal": [0.40, 0.20, 0.06], "favorite": "customer_squirrel", "mix": 8.0,
		"cost": {}, "level": 1, "color": Color("6ef1d1"), "note": "摇和，口感轻快，泡沫细密。"},
	"island_post": {"name": "海岛来信", "price": 9, "appeal": [0.43, 0.14, 0.05], "favorite": "customer_squirrel", "mix": 6.5,
		"cost": {}, "level": 1, "color": Color("ebba68"), "note": "搅拌，清透顺滑，出杯快。"},
	"coral_sail": {"name": "珊瑚帆", "price": 10, "appeal": [0.40, 0.20, 0.06], "favorite": "customer_capybara", "mix": 8.0,
		"cost": {}, "level": 1, "color": Color("ff9682"), "note": "摇和，口感轻快，泡沫细密。"},
	"camp_ale": {"name": "营地麦酒", "price": 8, "appeal": [0.40, 0.12, 0.04], "favorite": "", "mix": 7.0,
		"cost": {}, "level": 1, "color": Color("e0a43a"), "note": "开张就有的基础款，谁都能喝两口。"},
	"pine_lager": {"name": "松香拉格", "price": 12, "appeal": [0.48, 0.16, 0.05], "favorite": "customer_squirrel", "mix": 7.5,
		"cost": {"pine_bark": 2}, "level": 1, "color": Color("c9b458"), "note": "一股松林味，松鼠闻着就走不动。"},
	"goji_tonic": {"name": "枸杞养生啤", "price": 13, "appeal": [0.50, 0.18, 0.06], "favorite": "customer_dog", "mix": 7.5,
		"cost": {"goji": 2}, "level": 1, "color": Color("e2683c"), "note": "保温杯里泡枸杞，下班改泡啤酒。"},
	"pepper_mule": {"name": "黑椒姜汁骡", "price": 14, "appeal": [0.47, 0.20, 0.07], "favorite": "customer_capybara", "mix": 8.0,
		"cost": {"black_pepper": 2}, "level": 1, "color": Color("d8c08a"), "note": "辣一下，人就醒了，但不着急。"},
	"overtime_fizz": {"name": "加班续命水", "price": 19, "appeal": [0.58, 0.26, 0.08], "favorite": "customer_dog", "mix": 10.0,
		"cost": {"goji": 3, "black_pepper": 3}, "level": 2, "color": Color("f08a3c"), "note": "员工级的硬通货，喝完还能再改一版。"},
	"forest_sour": {"name": "松林酸酒", "price": 20, "appeal": [0.55, 0.30, 0.10], "favorite": "customer_squirrel", "mix": 10.0,
		"cost": {"pine_bark": 3, "goji": 3}, "level": 2, "color": Color("b9c860"), "note": "酸得很清醒，适合吐槽完再来一杯。"},
	"campfire_old": {"name": "篝火老炮", "price": 22, "appeal": [0.50, 0.36, 0.14], "favorite": "customer_capybara", "mix": 10.5,
		"cost": {"pine_bark": 4, "black_pepper": 3}, "level": 2, "color": Color("b5622e"), "note": "烟熏木香配一点辛辣，组长们开始留意这家店。"},
	"mint_breeze": {"name": "薄荷晚风", "price": 30, "appeal": [0.34, 0.60, 0.24], "favorite": "customer_rabbit", "mix": 13.0,
		"cost": {"mint_leaf": 3, "pine_bark": 4}, "level": 3, "color": Color("8fd0a8"), "note": "改稿第八版之后，需要一阵凉风。"},
	"midnight_brew": {"name": "深夜冷萃", "price": 32, "appeal": [0.30, 0.62, 0.28], "favorite": "customer_raccoon", "mix": 13.0,
		"cost": {"coffee_bean": 3, "goji": 4}, "level": 3, "color": Color("5b3a26"), "note": "凌晨三点的告警，配凌晨三点的酒。"},
	"plum_whisky": {"name": "烟熏梅子威士忌", "price": 46, "appeal": [0.14, 0.40, 0.72], "favorite": "customer_fox", "mix": 16.0,
		"cost": {"smoked_plum": 3, "coffee_bean": 3, "black_pepper": 4}, "level": 4, "color": Color("8a3f52"), "note": "总监只在这一杯面前把颗粒度放粗。"},
	"brass_steam": {"name": "黄铜蒸汽特调", "price": 58, "appeal": [0.20, 0.48, 0.82], "favorite": "", "mix": 18.0,
		"cost": {"smoked_plum": 4, "mint_leaf": 4, "pine_bark": 6}, "level": 5, "color": Color("d9a441"), "note": "铜壶里咕噜作响的招牌，营地的压轴。"},
}
const DRINK_ORDER: Array[String] = ["camp_ale", "pine_lager", "goji_tonic", "pepper_mule", "overtime_fizz", "forest_sour",
	"campfire_old", "mint_breeze", "midnight_brew", "plum_whisky", "brass_steam",
	"moonlit_meow", "orchard_mist", "violet_dusk", "berry_snow", "sunset_amber",
	"golden_tide", "dawn_rain", "starlight_fizz", "island_post", "coral_sail"]

## 十种装饰，由简到繁。half 为占地半宽（逻辑像素）。
const DECOR: Dictionary = {
	"camp_flags": {"name": "霓虹猫耳旗", "cost": 30, "prosperity": 6, "level": 1, "half": 34.0},
	"barrel": {"name": "赛博精酿桶", "cost": 50, "prosperity": 9, "level": 1, "half": 20.0},
	"lantern": {"name": "猫耳霓虹灯", "cost": 80, "prosperity": 13, "level": 1, "half": 14.0},
	"fern": {"name": "荧光猫草盆", "cost": 120, "prosperity": 18, "level": 2, "half": 20.0},
	"chalkboard": {"name": "全息特调牌", "cost": 170, "prosperity": 24, "level": 2, "half": 22.0},
	"brazier": {"name": "等离子猫炉", "cost": 230, "prosperity": 30, "level": 3, "half": 24.0},
	"string_lights": {"name": "猫爪霓虹廊", "cost": 300, "prosperity": 38, "level": 3, "half": 46.0},
	"gramophone": {"name": "赛博猫音响", "cost": 380, "prosperity": 46, "level": 4, "half": 24.0},
	"steam_boiler": {"name": "猫头蒸馏塔", "cost": 480, "prosperity": 56, "level": 4, "half": 30.0},
	"gear_clock": {"name": "招财猫钟塔", "cost": 600, "prosperity": 70, "level": 5, "half": 28.0},
}
const DECOR_ORDER: Array[String] = ["camp_flags", "barrel", "lantern", "fern", "chalkboard", "brazier", "string_lights",
	"gramophone", "steam_boiler", "gear_clock"]

## 繁荣度门槛与进店加成。
const PROSPERITY_STEPS: Array[int] = [25, 95, 210]
const PROSPERITY_APPEAL: float = 0.0008
const PROSPERITY_APPEAL_CAP: float = 0.25

## 桌椅：各等级可拥有的套数、第 N 套的价格、随繁荣度等级解锁的外观与小费比例。
const TABLE_SETS_BY_LEVEL: Array[int] = [2, 2, 3, 3, 4]
const TABLE_SET_COST: Array[int] = [0, 0, 250, 600]
const TABLE_LOOKS: Array[Dictionary] = [
	{"name": "霓虹吧台椅", "tip": 0.0},
	{"name": "荧光猫草座", "tip": 0.06},
	{"name": "脉冲铆钉座", "tip": 0.12},
	{"name": "猫皇天鹅绒", "tip": 0.18},
]

## 达到各等级所需的累计经营值。
const LEVEL_XP: Array[int] = [0, 50, 190, 480, 1000]
const MAX_LEVEL: int = 5

## 掉落概率随累计服务数增长。
const DROP_BASE: float = 0.35
const DROP_GROWTH: float = 0.004
const DROP_CAP: float = 0.85

## 猫猫。
const MAX_CATS: int = 20
const CAT_BODIES: Array[String] = ["manager", "bartender", "server"]
const CAT_BODY_NAMES: Dictionary = {"manager": "奶油猫", "bartender": "深灰猫", "server": "橘白猫"}
const CAT_TINTS: Array[Color] = [Color(1.0, 1.0, 1.0), Color(0.84, 0.87, 0.95), Color(0.97, 0.87, 0.78),
	Color(0.80, 0.76, 0.74), Color(1.0, 0.89, 0.90), Color(0.87, 0.94, 0.85)]
const CAT_TINT_NAMES: Array[String] = ["原色", "蓝灰", "奶茶", "烟灰", "樱粉", "抹茶"]
const RARITY_NAMES: Array[String] = ["普通", "稀有", "史诗"]
const RARITY_COLORS: Array[Color] = [Color("d9c8a4"), Color("7fb6e6"), Color("e7a8f0")]
const RARITY_WEIGHTS: Array[int] = [66, 27, 7]
const RARITY_BUDGET: Array[float] = [3.2, 3.8, 4.5]
const GACHA_BASE_COST: int = 60
const GACHA_COST_STEP: int = 50
const CAT_NAMES: Array[String] = ["团子", "芝麻", "可乐", "年糕", "布丁", "馒头", "花卷", "豆包", "麻薯", "栗子",
	"奶盖", "椰子", "乌龙", "雪糕", "汤圆", "饺子", "米粒", "咖喱", "橘子", "胡椒", "铜锣", "发条", "螺丝", "煤球"]
const STARTER_CATS: Array[Dictionary] = [
	{"name": "元宝", "body": "manager", "tint": 0, "rarity": 0, "craft": 0.9, "tidy": 0.8, "charm": 1.5},
	{"name": "阿墨", "body": "bartender", "tint": 0, "rarity": 0, "craft": 1.25, "tidy": 1.0, "charm": 0.8},
	{"name": "小满", "body": "server", "tint": 0, "rarity": 0, "craft": 1.0, "tidy": 1.35, "charm": 1.1},
]
## 熟练度：完成的工作次数决定猫的等级，每级 +6% 工作速度。
const CAT_LEVEL_BONUS: float = 0.06
const CAT_MAX_LEVEL: int = 5
const CHARM_APPEAL: float = 0.02
const CHARM_APPEAL_CAP: float = 0.10

## level 为工位开放所需的酒馆等级。
const STATIONS: Dictionary = {
	"bar_0": {"name": "调酒位 A", "skill": "craft", "level": 1},
	"bar_1": {"name": "调酒位 B", "skill": "craft", "level": 2},
	"clean_0": {"name": "保洁位", "skill": "tidy", "level": 1},
}
const SKILL_NAMES: Dictionary = {"craft": "调酒", "tidy": "保洁", "charm": "魅力"}
const STATION_ORDER: Array[String] = ["bar_0", "bar_1", "clean_0"]

const TUTORIAL: Array[String] = [
	"猫咪正在营业，首杯售出送松木皮 ×2",
	"试调松香拉格，定稿后上架到今日菜单",
	"在「酒单」里上架新酒，交给猫咪自动售卖",
	"在「建造」里买件装饰，提高繁荣度吸引更多客人",
	"卖出第 5 杯，点亮满堂彩，收双倍金币和原料",
]

## 台词取材于写字楼日常。chat 为同桌闲聊，leave 为离店，pass 为路过自语。
const LINES: Dictionary = {
	"customer_squirrel": {
		"chat": ["今天电梯又坏了，爬了十二层。", "楼下新开的面馆排到马路上。", "我跟你说，老王又被拉去团建了。",
			"这周跑了四十单，腿都细了。", "房东说下个月涨两百。", "昨晚那场球你看了没？", "夏天就该喝冰的！", "然后呢？然后呢？"],
		"leave": ["走了，明天还得早起。", "下回带我哥们儿来。"],
		"pass": ["今天可真热。", "还有三单。"]},
	"customer_dog": {
		"chat": ["周报还没写。", "老板说这个需求很简单。", "今天终于准点下班。", "会开了三小时，结论是再开一次。",
			"这个月绩效又是 B。", "打车要排四十位。", "我就坐一会儿，回去还得改 PPT。", "这里真让人放松。"],
		"leave": ["该回去改稿了。", "谢谢，明天见。"],
		"pass": ["末班地铁还赶得上。", "收到，马上处理。"]},
	"customer_capybara": {
		"chat": ["线上没事，就是好事。", "慢慢来，比较快。", "需求又改了，没事。", "今晚不想思考。",
			"泡面还是外卖，是个问题。", "这椅子不错。", "嗯，我在听。", "明天的事，明天再说。"],
		"leave": ["慢慢走回去。", "挺好的，下次再来。"],
		"pass": ["不急。", "风挺舒服。"]},
	"customer_rabbit": {
		"chat": ["甲方说要五彩斑斓的黑。", "第八版了，还是用回第一版。", "组里新人挺有灵气的。", "我在画这家店的招牌。",
			"字体再大一点？不可能的。", "你想看看我的速写吗？", "配色比开会重要。"],
		"leave": ["灵感来了，先回去画。", "下次给你们画张海报。"],
		"pass": ["这盏灯的颜色真好。", "今天不改稿。"]},
	"customer_raccoon": {
		"chat": ["凌晨三点的告警，我来接。", "排期排到明年了。", "这杯算加班餐。", "组里又走了一个。",
			"我只看一眼手机。", "好吧，已经半小时了。", "回滚比上线快。"],
		"leave": ["值班去了。", "告警响了，先走。"],
		"pass": ["再看一眼监控。", "今晚应该没事吧。"]},
	"customer_fox": {
		"chat": ["季度目标再对齐一下。", "预算批了，心情不错。", "这家店的格调，有点意思。", "下周飞三个城市。",
			"颗粒度可以再细一点。", "好酒要慢慢喝。", "猜猜我发现了什么？"],
		"leave": ["司机到了。", "这家店，我会再来。"],
		"pass": ["会后同步。", "嗯，有点意思。"]},
}
const ORDER_LINES: Array[String] = ["来一杯%s。", "老板，%s。", "一杯%s，谢谢。", "%s，少冰。"]
const GIVE_UP_LINES: Array[String] = ["算了，下次吧。", "等太久了。", "今天先不喝了。"]
const CAT_LINES: Dictionary = {
	"manager": ["坐得还舒服吗？", "欢迎常来呀。", "喵，今晚生意不错。", "嗯，我在听。"],
	"bartender": ["这杯，刚刚好。", "马上就好。", "杯子要摆正。", "别催，好酒要等。"],
	"server": ["请慢用！", "需要什么叫我就好。", "桌子我来收！", "喵呜，交给我。"],
}
const CAT_NAP_LINE: String = "Zzz…"


static func species_tier(species: String) -> int:
	return int(SPECIES.get(species, {"tier": 0})["tier"])


static func species_material(species: String) -> String:
	return str(SPECIES.get(species, {"material": ""})["material"])


static func drink(id: String) -> Dictionary:
	return DRINKS.get(id, DRINKS[BASE_DRINK])


static func drink_name(id: String) -> String:
	return str(drink(id)["name"])


static func material_name(id: String) -> String:
	return str(MATERIALS.get(id, {"name": id})["name"])


static func level_for_xp(xp: int) -> int:
	var level: int = 1
	for index: int in range(1, LEVEL_XP.size()):
		if xp >= LEVEL_XP[index]:
			level = index + 1
	return level


static func prosperity_level(prosperity: int) -> int:
	var level: int = 0
	for step: int in PROSPERITY_STEPS:
		if prosperity >= step:
			level += 1
	return level


static func max_table_sets(level: int) -> int:
	return TABLE_SETS_BY_LEVEL[clampi(level, 1, MAX_LEVEL) - 1]


static func gacha_cost(pulls: int) -> int:
	return GACHA_BASE_COST + GACHA_COST_STEP * maxi(0, pulls)


## 列出某一等级新开放的内容，用于升级提示。
static func unlocks_at(level: int) -> PackedStringArray:
	var result := PackedStringArray()
	for id: String in DRINK_ORDER:
		if int(DRINKS[id]["level"]) == level and id != BASE_DRINK:
			result.append("配方「%s」" % str(DRINKS[id]["name"]))
	for id: String in DECOR_ORDER:
		if int(DECOR[id]["level"]) == level:
			result.append("装饰「%s」" % str(DECOR[id]["name"]))
	if level >= 2 and max_table_sets(level) > max_table_sets(level - 1):
		result.append("第 %d 套桌椅" % max_table_sets(level))
	for id: String in STATION_ORDER:
		if int(STATIONS[id]["level"]) == level and level > 1:
			result.append(str(STATIONS[id]["name"]))
	return result

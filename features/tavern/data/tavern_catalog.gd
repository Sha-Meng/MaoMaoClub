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
	"customer_dog": {"tier": 0, "material": "goji", "title": "领带狗", "weights": [33, 28, 24, 20]},
	"customer_capybara": {"tier": 0, "material": "black_pepper", "title": "格衫水豚", "weights": [33, 28, 24, 19]},
	"customer_rabbit": {"tier": 1, "material": "mint_leaf", "title": "画手兔子", "weights": [0, 7, 11, 13]},
	"customer_raccoon": {"tier": 1, "material": "coffee_bean", "title": "连帽浣熊", "weights": [0, 7, 11, 14]},
	"customer_fox": {"tier": 2, "material": "smoked_plum", "title": "围巾狐狸", "weights": [0, 1, 6, 14]},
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
const GARNISH_APPEAL_BONUS: Array[float] = [0.0, 0.06, -0.07]
const GARNISH_TIME_FACTOR: Array[float] = [1.0, 1.28, 0.80]
const GARNISH_PRICE_FACTOR: Array[float] = [1.0, 1.0, 1.0]
const QUALITY_MAX_PRICE_BONUS: float = 0.21
const QUALITY_MAX_APPEAL_BONUS: float = 0.016
const AMBIENT_APPEAL_PIVOT: float = 0.34
const AMBIENT_APPEAL_FLOOR: float = 0.15
## price 标价；appeal 对三个品级的吸引值；favorite 专属偏好物种；mix 基础制作秒数；
## cost 研发材料；level 开放研发的酒馆等级。
const DRINKS: Dictionary = {
	# 每种基酒都有搅拌和摇和两种店创酒，零库存也能开启研发，覆盖不同出杯节奏与六类客群过渡。
	"moonlit_meow": {"name": "月夜猫语", "price": 9, "appeal": [0.43, 0.15, 0.05], "favorite": "customer_squirrel", "mix": 5.8,
		"cost": {}, "level": 1, "color": Color("6ccadc"), "note": "搅拌，清透顺滑，快出走量。"},
	"orchard_mist": {"name": "青柚雾", "price": 10, "appeal": [0.41, 0.21, 0.07], "favorite": "customer_dog", "mix": 7.4,
		"cost": {}, "level": 1, "color": Color("a9e981"), "note": "摇和，柑橘轻快，泡沫细密。"},
	"violet_dusk": {"name": "暮色花信", "price": 10, "appeal": [0.41, 0.24, 0.08], "favorite": "customer_dog", "mix": 6.4,
		"cost": {}, "level": 1, "color": Color("ae83e6"), "note": "搅拌，花蜜柔和，兼顾新老客。"},
	"berry_snow": {"name": "莓果初雪", "price": 11, "appeal": [0.37, 0.29, 0.10], "favorite": "customer_rabbit", "mix": 7.8,
		"cost": {}, "level": 1, "color": Color("fa8499"), "note": "摇和，色彩绮丽，画手兔子偏爱。"},
	"sunset_amber": {"name": "晚霞琥珀", "price": 11, "appeal": [0.39, 0.25, 0.12], "favorite": "customer_capybara", "mix": 7.0,
		"cost": {}, "level": 1, "color": Color("f78349"), "note": "搅拌，木桶醇厚，慢饮稳妥。"},
	"golden_tide": {"name": "金色潮汐", "price": 12, "appeal": [0.34, 0.27, 0.18], "favorite": "customer_fox", "mix": 8.4,
		"cost": {}, "level": 1, "color": Color("eed751"), "note": "摇和，麦芽余韵，能吸引探店总监。"},
	"dawn_rain": {"name": "破晓微雨", "price": 9, "appeal": [0.42, 0.18, 0.06], "favorite": "customer_capybara", "mix": 5.6,
		"cost": {}, "level": 1, "color": Color("8ed5f4"), "note": "搅拌，凛冽利落，全店最快出杯。"},
	"starlight_fizz": {"name": "星光菲兹", "price": 11, "appeal": [0.36, 0.30, 0.10], "favorite": "customer_raccoon", "mix": 7.8,
		"cost": {}, "level": 1, "color": Color("6ef1d1"), "note": "摇和，气泡醒神，夜班浣熊偏爱。"},
	"island_post": {"name": "海岛来信", "price": 10, "appeal": [0.42, 0.20, 0.07], "favorite": "customer_squirrel", "mix": 6.5,
		"cost": {}, "level": 1, "color": Color("ebba68"), "note": "搅拌，甘蔗果香，亲切好入口。"},
	"coral_sail": {"name": "珊瑚帆", "price": 11, "appeal": [0.39, 0.25, 0.10], "favorite": "customer_capybara", "mix": 8.0,
		"cost": {}, "level": 1, "color": Color("ff9682"), "note": "摇和，海风暖甜，适合晚间小坐。"},
	"camp_ale": {"name": "营地麦酒", "price": 8, "appeal": [0.40, 0.12, 0.04], "favorite": "", "mix": 7.0,
		"cost": {}, "level": 1, "color": Color("e0a43a"), "note": "开张就有的基础款，谁都能喝两口。"},
	"pine_lager": {"name": "松香拉格", "price": 12, "appeal": [0.46, 0.16, 0.05], "favorite": "customer_squirrel", "mix": 7.5,
		"cost": {"pine_bark": 2}, "level": 1, "color": Color("c9b458"), "note": "一股松林味，松鼠闻着就走不动。"},
	"goji_tonic": {"name": "枸杞养生啤", "price": 13, "appeal": [0.48, 0.18, 0.06], "favorite": "customer_dog", "mix": 7.5,
		"cost": {"goji": 2}, "level": 1, "color": Color("e2683c"), "note": "保温杯里泡枸杞，下班改泡啤酒。"},
	"pepper_mule": {"name": "黑椒姜汁骡", "price": 14, "appeal": [0.45, 0.20, 0.07], "favorite": "customer_capybara", "mix": 8.0,
		"cost": {"black_pepper": 2}, "level": 1, "color": Color("d8c08a"), "note": "辣一下，人就醒了，但不着急。"},
	"overtime_fizz": {"name": "加班续命水", "price": 19, "appeal": [0.55, 0.25, 0.08], "favorite": "customer_dog", "mix": 10.0,
		"cost": {"goji": 3, "black_pepper": 3}, "level": 2, "color": Color("f08a3c"), "note": "员工级的硬通货，喝完还能再改一版。"},
	"forest_sour": {"name": "松林酸酒", "price": 20, "appeal": [0.52, 0.29, 0.10], "favorite": "customer_squirrel", "mix": 10.0,
		"cost": {"pine_bark": 3, "goji": 3}, "level": 2, "color": Color("b9c860"), "note": "酸得很清醒，适合吐槽完再来一杯。"},
	"campfire_old": {"name": "篝火老炮", "price": 22, "appeal": [0.48, 0.35, 0.14], "favorite": "customer_capybara", "mix": 10.5,
		"cost": {"pine_bark": 4, "black_pepper": 3}, "level": 2, "color": Color("b5622e"), "note": "烟熏木香配一点辛辣，组长们开始留意这家店。"},
	"mint_breeze": {"name": "薄荷晚风", "price": 30, "appeal": [0.33, 0.57, 0.26], "favorite": "customer_rabbit", "mix": 13.0,
		"cost": {"mint_leaf": 3, "pine_bark": 4}, "level": 3, "color": Color("8fd0a8"), "note": "改稿第八版之后，需要一阵凉风。"},
	"midnight_brew": {"name": "深夜冷萃", "price": 32, "appeal": [0.29, 0.59, 0.30], "favorite": "customer_raccoon", "mix": 13.0,
		"cost": {"coffee_bean": 3, "goji": 4}, "level": 3, "color": Color("5b3a26"), "note": "凌晨三点的告警，配凌晨三点的酒。"},
	"plum_whisky": {"name": "烟熏梅子威士忌", "price": 46, "appeal": [0.06, 0.22, 0.72], "favorite": "customer_fox", "mix": 16.0,
		"cost": {"smoked_plum": 2, "coffee_bean": 2, "black_pepper": 3}, "level": 4, "color": Color("8a3f52"), "note": "烟熏乌梅配木桶陈香，挑剔的老饕闻着就解下围巾落座了。"},
	"brass_steam": {"name": "黄铜蒸汽特调", "price": 58, "appeal": [0.08, 0.30, 0.82], "favorite": "", "mix": 18.0,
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

## 达到各等级所需的累计经营值（严格维持原门槛，保证既有存档零降级）。
const LEVEL_XP: Array[int] = [0, 50, 190, 480, 1000]
const MAX_LEVEL: int = 5

## 掉落概率随累计服务数增长，白天清闲时段额外提高掉率与备料效率。
const DROP_BASE: float = 0.35
const DROP_GROWTH: float = 0.004
const DROP_CAP: float = 0.85
const DAY_DROP_BONUS: float = 0.22
const DAY_DROP_CAP: float = 0.95
const DAY_CRAFT_BONUS: float = 1.18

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
const CHARM_OVERFLOW_TIP_RATE: float = 0.6
const CHARM_OVERFLOW_TIP_CAP: float = 0.06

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

## 台词取材于街角猫咪酒馆与周边街区日常，区分通用、夜晚与白昼语境，控制单句长度适配外场像素气泡。
const LINES: Dictionary = {
	"customer_squirrel": {
		"chat": [
			"老楼没电梯，刚跑上六层。", "松木麦酒一开盖就闻着了。", "转角面馆的卤蛋今天特入味。",
			"看小灰猫摇壶，耳朵直抖。", "鞋带松半道，坐下先喘口气。", "这高脚凳坐着刚好晃尾巴。",
		],
		"chat_night": ["晚风一吹，汗衫总算干透了。", "霓虹照在酒泡上亮晶晶的。", "跑完最后一单，喝口冰的。"],
		"chat_day": ["趁午后件少，溜来抿两口。", "树荫底下比柏油路凉快多了。", "白天人少，猫猫调酒真利索。"],
		"leave": ["舒坦！下回带街坊一起来。", "嘴里还留着松木麦香呢。", "喝美了，溜达两步消消食。", "小猫师傅手艺真稳，走啦。"],
		"leave_night": ["夜深了，回阁楼睡个好觉。", "趁路灯亮堂，慢悠悠晃回去。"],
		"leave_day": ["歇够劲了，接着去跑下午趟。", "天色还早，顺道逛趟菜市场。"],
		"pass": ["包裹放驿站，一身轻快。", "酒窗飘出来一股松木香。", "顺路去巷口买袋炒栗子。", "门口那只小猫又在扑影子。", "拐角修车铺的收音机真响。"],
		"pass_night": ["晚风凉丝丝的，走着真爽。", "招牌猫耳灯亮得老远就见着。", "送完夜件，回家煮碗热面。"],
		"pass_day": ["午后日头旺，走檐下阴凉。", "下午还得去西街送两趟件。", "趁天亮把楼道纸箱收一收。"],
	},
	"customer_dog": {
		"chat": [
			"公文包放脚边，肩膀轻一半。", "领带松半扣，这口气才顺。", "枸杞配麦芽，居然还挺搭。",
			"小猫擦杯子比我叠衬衫还齐。", "巷口煎饼摊今天加了脆薄脆。", "坐这儿听冰块响，脑子清静。",
		],
		"chat_night": ["写字楼灯熄一半，该歇了。", "喝完这杯正好赶上末班车。", "夜里吹会儿风，比闷屋里强。"],
		"chat_day": ["趁外勤空档，绕来歇十分钟。", "白天街上清静，不用抢座儿。", "下午没急事，慢点喝不赶趟。"],
		"leave": ["拎好公文包，别又落店里。", "浑身暖洋洋的，多谢款待。", "下回再来尝尝新上架的酒。", "跟小猫挥挥手，先走一步。"],
		"leave_night": ["赶末班地铁去，改天夜晚见。", "夜风正好，走两站路再坐车。"],
		"leave_day": ["歇透一口气，回楼里收个尾。", "白天这一杯，刚好解乏。"],
		"pass": ["皮鞋走了一天，回家换拖鞋。", "路过酒窗，果香味真勾人。", "便利店饭团不知还剩不剩。", "领带夹有点歪，对着玻璃正正。", "看那只橘白猫收杯子真麻利。"],
		"pass_night": ["这个点地铁应该有空座了。", "街角霓虹一亮，就有下班味。", "买袋热包子带回去当夜宵。"],
		"pass_day": ["去隔壁街送份材料就回来。", "午后风和暖，散步醒醒神。", "趁白天不排队，去取趟干洗。"],
	},
	"customer_capybara": {
		"chat": [
			"辛香暖到胃里，人就松快了。", "不赶时间，看冰块慢慢化。", "刚才那只猫追着光斑转圈呢。",
			"格衫袖口蹭了点麦芽甜香。", "嗯，你慢慢讲，我正听着。", "木桶烟熏味配点辛辣真踏实。",
		],
		"chat_night": ["夜色一沉，整条街都慢下来。", "听着远处电车声，挺助眠的。", "霓虹映在杯壁上，晃得好看。"],
		"chat_day": ["白日暖烘烘的，眼皮直打架。", "趁白天清闲，独享一张桌子。", "端着杯子发会儿呆，真难得。"],
		"leave": ["喝舒服了，慢悠悠晃回家。", "不急不慌，下回再来小坐。", "替我谢谢吧台里的小猫。", "脚步都轻快了三分，走喽。"],
		"leave_night": ["夜风凉快，顺着河沿走回去。", "回去泡个热水脚，晚安啦。"],
		"leave_day": ["回阳台上接着晒太阳去喽。", "下午清闲，顺路买把鲜青菜。"],
		"pass": ["一步一步走，总能走到家。", "微风拂过胡须，不慌不忙。", "前头花坛的野草又长高了。", "闻见姜汁和黑胡椒的香气了。", "小猫打哈欠，我也跟着困。"],
		"pass_night": ["夜里车少，散步最清静了。", "路灯把影子拉得老长老长。", "买块烤红薯捂手慢慢走回去。"],
		"pass_day": ["趁日头暖和，出来活动筋骨。", "白天街上宽敞，慢慢踱步。", "去街尾书报亭翻翻新杂志。"],
	},
	"customer_rabbit": {
		"chat": [
			"趁冰雾没散，速写两笔酒杯。", "薄荷叶衬着琥珀光，真上镜。", "指尖沾了炭笔灰，擦擦再端杯。",
			"吧台猫耳朵的剪影太好画了。", "莓果粉配青柠绿，配色绝了。", "杯垫背面刚好拿来记个草图。",
		],
		"chat_night": ["夜里霓虹一打，反光层次真棒。", "画完最后一格分镜，奖励一杯。", "晚风带着薄荷凉意，脑子亮了。"],
		"chat_day": ["白天的自然光最适合看酒色。", "刚从画材店出来，歇脚润润嗓。", "午后清静，正好把线稿理顺。"],
		"leave": ["构图有谱了，回去动笔喽！", "下回把小猫画像送给店里。", "薄荷回甘真清爽，下次见。", "收好画夹，免得被风吹乱。"],
		"leave_night": ["趁夜深安静，回去涂两页色。", "晚风吹着耳朵挺舒服，走啦。"],
		"leave_day": ["趁下午光线好，回去铺底色。", "带一身薄荷清香去采风喽。"],
		"pass": ["这家小酒馆的配色真耐看。", "速写本快画满了，得买新的。", "猫爪门灯的造型挺有巧思。", "闻见一阵清凉的鲜薄荷味。", "包里颜料管没漏，放心了。"],
		"pass_night": ["夜街的青粉霓虹像水彩晕染。", "回去调个夜空蓝，趁现在记得。", "橱窗暖光映在路面上真好看。"],
		"pass_day": ["趁天亮去街角文具店补画纸。", "白天看屋顶机械猫耳真精致。", "阳光斜照在雨篷上，值得入画。"],
	},
	"customer_raccoon": {
		"chat": [
			"冷萃酒香混着烘焙豆味，地道。", "兜帽一拉，这桌就是自在小窝。", "气泡在舌尖炸开，困意全散了。",
			"小灰猫眼神专注，像极了老师傅。", "口袋里还揣着半包手冲熟豆呢。", "手机静音扣桌上，专心品这杯。",
		],
		"chat_night": ["夜越深，冷萃的回甘越明显。", "刚从通宵自习室溜出来透口气。", "拐角关东煮配冰特调，绝配。"],
		"chat_day": ["白天出门还有点不习惯阳光呢。", "刚去豆坊挑完新烘的深烘豆。", "趁白昼人少，安安静静喝一杯。"],
		"leave": ["咖啡酒香够劲，精神回来啦。", "揣好双手继续溜达，下次见。", "这杯调得合胃口，还会再来。", "跟门口揽客的小猫点个头，撤。"],
		"leave_night": ["夜色正好，绕去河堤吹吹夜风。", "喝舒坦了，回去睡个安稳觉。"],
		"leave_day": ["醒过神来了，回去接着忙活。", "趁下午阴凉，快步晃回住处。"],
		"pass": ["双手揣卫衣兜里，走着省心。", "这阵酒香里好像带点咖啡甜。", "耳机里这首慢歌刚好播到尾奏。", "看那只奶油猫踱步真有派头。", "顺道去便利店买瓶苏打水。"],
		"pass_night": ["夜行动物的主场这才刚开始。", "深夜街面空旷，脚步声都清脆。", "霓虹灯管嗡嗡响，听着很安心。"],
		"pass_day": ["拉低帽檐遮遮日头，有点晃眼。", "白天出来取个快递，顺路散步。", "午后风暖，得找杯冰饮醒醒神。"],
	},
	"customer_fox": {
		"chat": [
			"围巾搭椅背上，慢慢闻这烟熏香。", "乌梅酸甜收住了烈酒锋芒，妙。", "比起喧闹会所，这街角更有滋味。",
			"看小猫控量酒器，分寸拿捏极准。", "杯壁挂着琥珀酒泪，成色真漂亮。", "难得寻见这么懂火候的街边小店。",
		],
		"chat_night": ["夜风微凉，喝口烟熏烈酒正暖身。", "霓虹落在威士忌冰球上，像琥珀。", "忙完应酬，这杯才算喝给自己。"],
		"chat_day": ["趁白昼清静来探店，果然没来错。", "午后小酌半杯，更能品出木桶香。", "白天人少，正好细看小猫调酒。"],
		"leave": ["余韵悠长，这家小店我记下了。", "系好围巾，改日再来品新酒。", "礼数周全、酒味醇正，下次见。", "替我夸夸调酒的小猫，手艺好。"],
		"leave_night": ["车停在街口了，今夜喝得尽兴。", "夜风醒酒刚刚好，各位慢坐。"],
		"leave_day": ["午后微醺恰到好处，先告辞了。", "趁天光尚早，回工作室处理杂务。"],
		"pass": ["窗内酒架的陈列，颇有几分讲究。", "风里飘来淡淡乌梅与麦芽香。", "围巾系紧些，顺着街沿散散步。", "吧台那只深灰猫颇有大将之风。", "街角藏着这么家猫酒馆，真别致。"],
		"pass_night": ["夜色配暖琥珀吧台光，格调不俗。", "晚间推掉饭局，独自走走最自在。", "雨篷霓虹不刺眼，看着很舒心。"],
		"pass_day": ["趁午间空隙走走，看看街坊新店。", "白天路过闻见酒香，记下这家了。", "去前街茶庄取盒新茶，顺路经过。"],
	},
}
## 点单台词只点选菜单定稿酒款，绝不含“少冰/去冰/少糖”等不存在的单杯定制要求；模板长度兼容 8 字自定酒名。
const ORDER_LINES: Array[String] = [
	"来杯%s。",
	"小猫师傅，%s。",
	"一杯%s，劳驾。",
	"就点%s吧。",
	"麻烦来杯%s。",
	"尝尝%s。",
]
const ORDER_LINES_NIGHT: Array[String] = ["今晚喝%s。"]
const ORDER_LINES_DAY: Array[String] = ["午后喝杯%s。"]
const GIVE_UP_LINES: Array[String] = [
	"等太久啦，下回再来喝。",
	"排队太慢了，先赶路啦。",
	"站得腿酸，改天再来吧。",
	"再等要误事了，下次来。",
]
const GIVE_UP_NO_CAT_LINES: Array[String] = [
	"调酒猫不在吧台，先撤啦。",
	"没人接着调酒，改天再来。",
	"吧台猫猫溜号啦，下次吧。",
]
const TURNAWAY_LINES: Dictionary = {
	"no_bartender": [
		"吧台没猫当班呀。",
		"小猫调酒师不在，改天来。",
		"服务窗空着呢，下回吧。",
		"今儿没猫摇壶，先走啦。",
		"窗口挂着歇业牌，下次来。",
	],
	"no_table": [
		"露台没摆桌椅呀，下次来。",
		"今儿收着摊呢，改天再喝。",
		"连张空桌都没摆，先走啦。",
		"门口没支桌子，下回再来。",
	],
	"dirty_seat": [
		"桌上空杯还没收，下回吧。",
		"空位还没收拾出来，先走了。",
		"桌沿全是空杯子，改天来。",
		"还没腾出干净座儿，下次吧。",
	],
	"full_seat": [
		"满座啦，下回早点来。",
		"位子都坐满了，改天再喝。",
		"座儿真抢手，下次再来吧。",
		"一桌空位都没啦，先回去了。",
		"露台坐得满满当当，下回吧。",
	],
	"full_queue": [
		"窗口排满啦，下次再来。",
		"前面排四位了，改天来喝。",
		"队排得真长，先不凑热闹了。",
		"点酒排长队呢，下回趁早。",
	],
	"not_interested": [
		"看看酒牌，今天先不喝了。",
		"还没见着想喝的那口。",
		"闻着挺香，改天再来尝。",
		"瞅一眼酒单，下次再试。",
	],
}
const WAITING_CLICK_LINES: Array[String] = [
	"闻着酒香就馋了。",
	"看看小猫怎么摇壶。",
	"排一会儿也值当。",
	"等这杯调好去露台坐。",
]
const CAT_LINES: Dictionary = {
	"manager": ["闻到酒香就进来坐喵。", "露台吹吹风，挺自在。", "喵呜，路过歇歇脚呀。", "巡视一圈自家的酒摊喵。"],
	"bartender": ["爪子痒了，想摇雪克壶喵。", "没排班的时候先揣着手。", "吧台那排酒瓶擦亮没？", "歇会儿耳朵，听听街声。"],
	"server": ["不用收杯子，追会儿飞蛾喵。", "尾巴甩一甩，街风真凉快。", "需要帮忙随时拎我上岗喵。", "在路边溜达巡逻一圈！"],
}
const CAT_DUTY_LINES: Dictionary = {
	"bar": ["摇壶要晃够拍子喵。", "杯沿擦亮了，等客来。", "冰块咔啦响，好听喵。", "这只高脚杯刚摆正。", "吧台交给我盯紧喵！"],
	"clean": ["空杯子包在我身上喵！", "桌面擦得锃亮！", "谁喝完了我去收杯喵。", "围裙系紧，随时出动！"],
}
const CAT_NAP_LINE: String = "Zzz…"


static func guest_lines(species: String, category: String, night: bool) -> Array[String]:
	var out: Array[String] = []
	var entry: Dictionary = LINES.get(species, {})
	for s: Variant in entry.get(category, []):
		out.append(str(s))
	var phase_key: String = "%s_%s" % [category, "night" if night else "day"]
	for s: Variant in entry.get(phase_key, []):
		out.append(str(s))
	return out


static func order_templates(night: bool) -> Array[String]:
	var out: Array[String] = []
	out.append_array(ORDER_LINES)
	out.append_array(ORDER_LINES_NIGHT if night else ORDER_LINES_DAY)
	return out


static func cat_lines(body: String, station: String, shop_open: bool, night: bool) -> Array[String]:
	var out: Array[String] = []
	if station.begins_with("bar"):
		for s: Variant in CAT_DUTY_LINES["bar"]:
			out.append(str(s))
		return out
	if station.begins_with("clean"):
		for s: Variant in CAT_DUTY_LINES["clean"]:
			out.append(str(s))
		return out
	for s: Variant in CAT_LINES.get(body, ["喵。"]):
		out.append(str(s))
	if not shop_open:
		out.append("店里正歇着，我也偷个懒喵。")
	elif night:
		out.append("霓虹亮了，街上真热闹喵。")
	else:
		out.append("白日街面清静，晒晒胡须喵。")
	return out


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

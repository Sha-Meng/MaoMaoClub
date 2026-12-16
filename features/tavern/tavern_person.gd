extends RefCounted
class_name TavernPerson

## 场上的一个角色：猫（kind = "cat"）或顾客（kind = "guest"）。
## profile_id 决定立绘与步态；猫的 profile_id 是它的体型。

var id: String = ""
var kind: String = "guest"
var profile_id: String = ""
var cat: TavernCat
var tint: Color = Color.WHITE
var position: Vector2 = Vector2.ZERO
var target: Vector2 = Vector2.ZERO
var home: Vector2 = Vector2.ZERO
var state: String = "idle"
var state_time: float = 0.0
var visit_time: float = 0.0
var animation_time: float = 0.0
var walk_phase: float = 0.0
var walk_cycles: float = 0.0
var walking: bool = false
var gait_lift: float = 0.0
var pace: float = 1.0
var action: String = "idle"
var action_time: float = 0.0
var facing: float = 1.0
var seat_id: String = ""
var dragging: bool = false
## 被拎起的高度（逻辑像素，向上为正），只影响绘制。
var lift: float = 0.0
var landing: float = 0.0
var cooldown: float = 0.0
var next_gesture: float = 5.0
var gesture_left: float = 0.0
var gesture_action: String = ""
var chat_partner: String = ""
var speech: String = ""
var speech_left: float = 0.0
var carrying: bool = false
var relaxed: bool = false
var drink_time: float = 0.0
# 顾客
var tier: int = 0
var vip_id: String = ""
var decided: bool = false
var drink_id: String = ""
var price: int = 0
var mix_progress: float = 0.0
var mix_seconds: float = 0.0
var patience: float = 0.0
var slot: int = -1
var holding_drink: bool = false
var next_chat: float = 0.0
# 猫
## 已站在自己的工位上（调酒位的猫画在柜台后面）。
var at_station: bool = false
var work_seat: String = ""
var react_point: Vector2 = Vector2.ZERO
var boop_left: float = 0.0
var boop_facing: float = 0.0


func is_cat() -> bool:
	return kind == "cat"


func is_vip() -> bool:
	return not vip_id.is_empty() and TavernCatalog.VIP_REGULARS.has(vip_id)


func set_action(value: String) -> void:
	if action != value:
		action = value
		action_time = 0.0


func walk_to(destination: Vector2, delta: float, speed_factor: float = 1.0) -> bool:
	target = Vector2(destination.x, TavernLayout.GROUND)
	position.y = TavernLayout.GROUND
	var difference: float = target.x - position.x
	var distance: float = minf(absf(difference), maxf(0.0, walk_speed() * pace * speed_factor * delta))
	walking = distance > 0.0001
	if walking:
		gait_lift = minf(1.0, gait_lift + delta / 0.15)
		facing = signf(difference)
		position.x += facing * distance
		walk_phase = fposmod(walk_phase + distance / stride_length(), 1.0)
		walk_cycles += distance / stride_length()
	set_action(("carry_tray" if carrying else "walk") if walking else ("hold_tray" if carrying else "idle_stand"))
	return absf(target.x - position.x) < 0.5


func stride_length() -> float:
	return TavernGroundedGait.stride_for(profile_id)


func walk_speed() -> float:
	return TavernGroundedGait.speed_for(profile_id)


func settle_gait(delta: float) -> void:
	if not walking or dragging:
		gait_lift = maxf(0.0, gait_lift - delta / 0.15)


func say(text: String, duration: float = 2.6) -> void:
	speech = text
	speech_left = duration


func display_name() -> String:
	if cat != null:
		return cat.name
	if is_vip():
		var ve: Dictionary = TavernCatalog.VIP_REGULARS[vip_id]
		return "%s·%s" % [str(ve["name"]), str(ve["role"])]
	return str(TavernCatalog.SPECIES.get(profile_id, {"title": str(CastCatalog.profile(profile_id)["name"])})["title"])


static func safe_vector(value: Variant, fallback: Vector2) -> Vector2:
	if value is Vector2:
		var result: Vector2 = value as Vector2
		if is_finite(result.x) and is_finite(result.y):
			return result
	return fallback

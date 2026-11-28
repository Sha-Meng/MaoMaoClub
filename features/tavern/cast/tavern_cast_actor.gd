@tool
extends PortraitActorArchetype
class_name TavernCastActor

## 存档与动画使用旧字符串键。演员库中的编号在改名和重排后仍然有效。
const GUEST_KEYS: Dictionary[int, String] = {
	1000: "customer_squirrel",
	1001: "customer_dog",
	1002: "customer_capybara",
	1003: "customer_fox",
	1004: "customer_rabbit",
	1005: "customer_raccoon",
}
const STAFF_KEYS: Dictionary[int, String] = {1006: "manager", 1007: "bartender", 1008: "server"}

var profile_id: String:
	get:
		return GUEST_KEYS.get(stable_id, STAFF_KEYS.get(stable_id, ""))

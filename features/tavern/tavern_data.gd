extends RefCounted
class_name TavernData


static func number(value: Variant, fallback: float = 0.0, minimum: float = 0.0, maximum: float = 100000000.0) -> float:
	if value is int or value is float:
		var result: float = float(value)
		if is_finite(result):
			return clampf(result, minimum, maximum)
	return fallback


static func integer(value: Variant, fallback: int = 0, minimum: int = 0, maximum: int = 9223372036854775807) -> int:
	if value is int:
		return clampi(int(value), minimum, maximum)
	if value is float and is_finite(float(value)):
		return clampi(int(value), minimum, maximum)
	return fallback


static func boolean(value: Variant, fallback: bool = false) -> bool:
	if value is bool:
		return bool(value)
	if value is int:
		return int(value) != 0
	if value is float and is_finite(float(value)):
		return not is_zero_approx(float(value))
	if value is String or value is StringName:
		var s := str(value).strip_edges().to_lower()
		if s in ["true", "1", "yes", "on"]:
			return true
		if s in ["false", "0", "no", "off", ""]:
			return false
	return fallback

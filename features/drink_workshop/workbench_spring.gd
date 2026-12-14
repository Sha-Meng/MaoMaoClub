extends RefCounted
class_name WorkbenchSpring

## 二阶欠阻尼弹簧组：子步积分保证任意帧率稳定，提供任天堂式过冲、回弹与体积守恒挤压拉伸。
const MAX_STEP: float = 1.0 / 120.0


class Scalar extends RefCounted:
	var value: float = 0.0
	var target: float = 0.0
	var velocity: float = 0.0
	var angular_freq: float = 26.0
	var damping_ratio: float = 0.48

	func _init(initial: float = 0.0, freq: float = 26.0, zeta: float = 0.48) -> void:
		value = initial
		target = initial
		angular_freq = freq
		damping_ratio = zeta

	func snap(v: float) -> void:
		value = v
		target = v
		velocity = 0.0

	func impulse(dv: float) -> void:
		velocity += dv

	func step(delta: float) -> float:
		var remaining: float = clampf(delta, 0.0, 0.25)
		while remaining > 0.00001:
			var dt: float = minf(remaining, MAX_STEP)
			remaining -= dt
			var force: float = (target - value) * (angular_freq * angular_freq)
			var drag: float = 2.0 * damping_ratio * angular_freq * velocity
			velocity += (force - drag) * dt
			value += velocity * dt
		if absf(target - value) < 0.0004 and absf(velocity) < 0.002:
			value = target
			velocity = 0.0
		return value


class Vec2 extends RefCounted:
	var value: Vector2 = Vector2.ZERO
	var target: Vector2 = Vector2.ZERO
	var velocity: Vector2 = Vector2.ZERO
	var angular_freq: float = 26.0
	var damping_ratio: float = 0.48

	func _init(initial: Vector2 = Vector2.ZERO, freq: float = 26.0, zeta: float = 0.48) -> void:
		value = initial
		target = initial
		angular_freq = freq
		damping_ratio = zeta

	func snap(v: Vector2) -> void:
		value = v
		target = v
		velocity = Vector2.ZERO

	func impulse(dv: Vector2) -> void:
		velocity += dv

	## 体积近似守恒的弹性挤压脉冲（正值横向压扁，负值纵向拉长）。
	func squash(strength: float) -> void:
		velocity += Vector2(strength, -strength * 0.92)

	func step(delta: float) -> Vector2:
		var remaining: float = clampf(delta, 0.0, 0.25)
		while remaining > 0.00001:
			var dt: float = minf(remaining, MAX_STEP)
			remaining -= dt
			var force: Vector2 = (target - value) * (angular_freq * angular_freq)
			var drag: Vector2 = 2.0 * damping_ratio * angular_freq * velocity
			velocity += (force - drag) * dt
			value += velocity * dt
		if target.distance_squared_to(value) < 0.0002 and velocity.length_squared() < 0.001:
			value = target
			velocity = Vector2.ZERO
		return value

class_name AnimalIngredientAnimation
extends Node2D

signal hint_changed(hint: String)

const ANIMAL_DROPPINGS_TEXTURE: Texture2D = preload("res://assets/cat_bar/ingredients/animal_droppings_generated.png")

var _animal: DiegeticDragItem
var _target: DiegeticDragItem
var _motion: Tween
var _perch: Vector2


func start(animal: DiegeticDragItem, target: DiegeticDragItem, display_name: String) -> void:
	_animal = animal
	_target = target
	_animal.z_index = 46
	_animal.set_visual_visible(true)
	_perch = target.position + Vector2(target.size.x * 0.5 - animal.size.x * 0.5, -animal.size.y * 0.72)
	hint_changed.emit("%s正在贡献神秘原料……" % display_name)


func play_cue(action: StringName, seconds: float) -> void:
	if not is_instance_valid(_animal) or not is_instance_valid(_target):
		return
	match action:
		&"perch":
			_move(_perch, 0.0, Vector2.ONE, seconds)
		&"crouch":
			_move(_perch + Vector2(0, 7), 0.0, Vector2(1.08, 0.86), seconds)
		&"drop":
			_spawn_droppings_fall(_animal, _target, seconds)
		&"bury":
			hint_changed.emit("猫猫正在认真埋好不存在的猫砂……")
		&"swipe_left", &"swipe_right":
			var direction := -1.0 if action == &"swipe_left" else 1.0
			_move(_perch + Vector2(9.0 * direction, 7.0), 0.11 * direction, Vector2(1.08, 0.86), seconds)
			_spawn_litter_dust(_target, direction)
		&"home":
			_move(_animal.home_position, 0.0, Vector2.ONE, seconds)


func _move(destination: Vector2, angle: float, target_scale: Vector2, seconds: float) -> void:
	if _motion != null:
		_motion.kill()
	_motion = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_motion.tween_property(_animal, "position", destination, seconds)
	_motion.tween_property(_animal, "rotation", angle, seconds)
	_motion.tween_property(_animal, "scale", target_scale, seconds)


func stop() -> void:
	if _motion != null:
		_motion.kill()
		_motion = null
	_animal = null
	_target = null
	for effect: Node in get_children():
		effect.queue_free()


func _spawn_droppings_fall(animal_item: DiegeticDragItem, target: DiegeticDragItem, seconds: float) -> void:
	var icon := Sprite2D.new()
	var cropped_droppings := AtlasTexture.new()
	cropped_droppings.atlas = ANIMAL_DROPPINGS_TEXTURE
	cropped_droppings.region = Rect2(300.0, 320.0, 440.0, 440.0)
	icon.texture = cropped_droppings
	icon.position = animal_item.position + Vector2(animal_item.size.x * 0.5, animal_item.size.y * 0.9)
	icon.scale = Vector2(0.1, 0.1)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.modulate = Color(1.25, 1.15, 0.95, 1.0)
	icon.z_index = 60
	add_child(icon)
	var target_position := target.position + Vector2(target.size.x * 0.5, target.size.y * 0.42)
	var tween := icon.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(icon, "position", target_position, seconds)
	tween.parallel().tween_property(icon, "scale", Vector2(0.065, 0.065), seconds)
	tween.parallel().tween_property(icon, "rotation", 0.22, seconds)
	tween.tween_callback(_spawn_cup_impact.bind(target))
	tween.tween_property(icon, "modulate:a", 0.0, 0.12)
	tween.tween_callback(icon.queue_free)


func _spawn_cup_impact(target: DiegeticDragItem) -> void:
	for index: int in range(8):
		var mote := ColorRect.new()
		mote.color = Color("ffe1a1") if index % 2 == 0 else Color("d99b56")
		mote.size = Vector2(5.0, 5.0)
		mote.position = target.position + Vector2(target.size.x * 0.5, target.size.y * 0.3)
		mote.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mote.z_index = 61
		add_child(mote)
		var angle := -2.7 + float(index) * 0.32
		var destination := mote.position + Vector2(cos(angle), sin(angle)) * (12.0 + float(index % 2) * 5.0)
		var tween := mote.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(mote, "position", destination, 0.2)
		tween.parallel().tween_property(mote, "modulate:a", 0.0, 0.2)
		tween.tween_callback(mote.queue_free)


func _spawn_litter_dust(target: DiegeticDragItem, direction: float) -> void:
	for streak_index: int in range(2):
		var streak := ColorRect.new()
		streak.color = Color("ffe0a0")
		streak.size = Vector2(18.0 - float(streak_index) * 4.0, 3.0)
		streak.position = target.position + Vector2(
			target.size.x * 0.5 - streak.size.x * 0.5,
			target.size.y * 0.04 + float(streak_index) * 8.0
		)
		streak.rotation = direction * (0.2 + float(streak_index) * 0.12)
		streak.mouse_filter = Control.MOUSE_FILTER_IGNORE
		streak.z_index = 62
		add_child(streak)
		var streak_tween := streak.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		streak_tween.tween_property(streak, "position:x", streak.position.x + direction * 18.0, 0.24)
		streak_tween.parallel().tween_property(streak, "modulate:a", 0.0, 0.24)
		streak_tween.tween_callback(streak.queue_free)
	for index: int in range(7):
		var grain := ColorRect.new()
		grain.color = Color("f0d092") if index % 2 == 0 else Color("aa7747")
		grain.size = Vector2(7.0 + float(index % 3), 7.0 + float(index % 3))
		grain.position = target.position + Vector2(target.size.x * 0.5, target.size.y * 0.16)
		grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grain.z_index = 61
		add_child(grain)
		var destination := grain.position + Vector2(direction * (14.0 + float(index) * 5.0), -10.0 - float(index % 3) * 8.0)
		var tween := grain.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(grain, "position", destination, 0.28)
		tween.parallel().tween_property(grain, "modulate:a", 0.0, 0.28)
		tween.tween_callback(grain.queue_free)

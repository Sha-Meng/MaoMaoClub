class_name CatBarStaffActor
extends Node2D

@export var character_texture: Texture2D
@export var character_size: Vector2 = Vector2(76, 76)

var display_name: String
var _home_position: Vector2


func _ready() -> void:
	_home_position = position
	if has_meta(&"gdesigner_actor_archetype"):
		var prototype := get_meta(&"gdesigner_actor_archetype") as PortraitActorArchetype
		if prototype == null:
			return
		character_texture = prototype.character_texture
		display_name = prototype.display_name
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func draw_portrait(body_color: Color, accent_color: Color) -> void:
	if character_texture != null:
		draw_texture_rect(character_texture, Rect2(-character_size * Vector2(0.5, 0.82), character_size), false)
		return
	draw_circle(Vector2.ZERO, 17.0, body_color)
	draw_colored_polygon(PackedVector2Array([Vector2(-13, -8), Vector2(-9, -27), Vector2(0, -14)]), body_color)
	draw_colored_polygon(PackedVector2Array([Vector2(13, -8), Vector2(9, -27), Vector2(0, -14)]), body_color)
	draw_circle(Vector2(-6, -3), 2.0, Color("20191c"))
	draw_circle(Vector2(6, -3), 2.0, Color("20191c"))
	draw_line(Vector2(-8, 11), Vector2(8, 11), accent_color, 5.0)

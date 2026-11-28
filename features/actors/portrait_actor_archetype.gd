@tool
extends GDActorArchetypeRes
class_name PortraitActorArchetype

@export var character_texture: Texture2D


func editor_resolve_preview_prefab() -> PackedScene:
	if not preview_prefab_address.is_empty() or character_texture == null:
		return super()
	var sprite: Sprite2D = Sprite2D.new()
	sprite.name = "Portrait"
	sprite.texture = character_texture
	var scene: PackedScene = PackedScene.new()
	scene.pack(sprite)
	sprite.free()
	return scene

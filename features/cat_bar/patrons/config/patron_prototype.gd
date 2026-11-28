@tool
extends PortraitActorArchetype
class_name PatronPrototype

@export var patron_id: StringName = &""
@export var body_color: Color = Color("a98ac2")
@export var animation_variants: PackedStringArray = ["sit", "sip", "chat"]

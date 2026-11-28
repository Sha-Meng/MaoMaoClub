@tool
class_name TavernPlacementArchetype
extends GDLevelArchetypeRes

## shop 酒摊；table_set 桌椅的默认落位；cleaning 保洁区；cat_spot 初始猫的出生点。
@export_enum("shop", "table_set", "cleaning", "cat_spot") var role: String = "table_set"

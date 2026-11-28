extends Resource
class_name PatronSeatDefinition

@export var seat_id: StringName = &""
@export var placement_id: int = 0
## 旧自定义配置使用独立像素坐标，新卡座通过 placement_id 读取关卡。
@export_storage var position_pixels: Vector2 = Vector2.ZERO
@export var enabled: bool = true


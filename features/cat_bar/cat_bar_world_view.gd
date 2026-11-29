extends Node2D
class_name CatBarWorldView

var _booths: Dictionary[StringName, Vector2] = {}


func set_booth_positions(booths: Dictionary[StringName, Vector2]) -> void:
	_booths = booths
	queue_redraw()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()


func _draw() -> void:
	# 交互和角色继续位于生成背景之上的稳定逻辑层。
	draw_circle(Vector2(480.0, 414.0), 18.0, Color(1.0, 0.63, 0.24, 0.055))
	for center: Vector2 in _booths.values():
		draw_circle(center, 18.0, Color(1.0, 0.63, 0.24, 0.055))

class_name CatBarStaffActor
extends Node2D

@export var character_texture: Texture2D
@export var character_size: Vector2 = Vector2(76, 76)
## 眼睑和杯沿坐标以店员原点为基准，换图时可在场景中单独调整。
@export var eye_centers: PackedVector2Array
@export var lid_colors: PackedColorArray
@export var rim_glint: Vector2
@export var idle_phase: float = 0.0

var display_name: String
var _home_position: Vector2
var _blink: bool = false
var _shine: int = 0
var _bob: int = 0
var _on_duty: bool = true
var _duty_badge: String = ""


func _ready() -> void:
	_home_position = position
	if has_meta(&"gdesigner_actor_archetype"):
		var prototype := get_meta(&"gdesigner_actor_archetype") as PortraitActorArchetype
		if prototype == null:
			return
		character_texture = prototype.character_texture
		display_name = prototype.display_name
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_process(character_texture != null)


func set_on_duty(active: bool, badge_text: String = "") -> void:
	if _on_duty == active and _duty_badge == badge_text:
		return
	_on_duty = active
	_duty_badge = badge_text
	if not _on_duty:
		_shine = 0
		_bob = 0
	queue_redraw()


func is_on_duty() -> bool:
	return _on_duty


func get_duty_badge() -> String:
	return _duty_badge


func _process(delta: float) -> void:
	idle_phase = fposmod(idle_phase + delta * (1.0 if _on_duty else 0.45), 7.3)
	var blink := absf(idle_phase - 1.5) < 0.08 or absf(idle_phase - 5.8) < 0.07
	if not _on_duty:
		blink = blink or absf(idle_phase - 3.6) < 0.22
	var shine := maxi(0, 3 - floori(absf(idle_phase - 3.1) * 14.0)) if _on_duty else 0
	var bob := (-2 if int(floor(idle_phase * 2.2)) % 2 == 1 else 0) if _on_duty else 0
	if blink != _blink or shine != _shine or bob != _bob:
		_blink = blink
		_shine = shine
		_bob = bob
		queue_redraw()


func draw_portrait(body_color: Color, accent_color: Color) -> void:
	var portrait_tint := Color.WHITE if _on_duty else Color(0.74, 0.78, 0.90, 0.96)
	if character_texture != null:
		draw_set_transform(Vector2(2, roundf(character_size.y * 0.10)), 0.0, Vector2(1, 0.16))
		draw_circle(Vector2.ZERO, character_size.x * 0.27, Color("140d2688"))
		draw_set_transform(Vector2.ZERO)
		var offset := (-character_size * Vector2(0.5, 0.82)).round() + Vector2(0, _bob)
		draw_texture_rect(character_texture, Rect2(offset, character_size), false, portrait_tint)
		if _blink and eye_centers.size() == 2 and lid_colors.size() == 2:
			for i: int in eye_centers.size():
				var eye := eye_centers[i] + Vector2(0, _bob)
				draw_rect(Rect2(eye - Vector2(4, 3), Vector2(8, 6)), lid_colors[i] * portrait_tint)
				draw_rect(Rect2(eye - Vector2(3, 0), Vector2(6, 2)), Color("120e24"))
		if _shine > 0 and _on_duty:
			var extent := 2 * _shine + 1
			var glint := rim_glint + Vector2(0, _bob)
			draw_rect(Rect2(glint - Vector2(_shine, 0), Vector2(extent, 2)), TavernTheme.CYAN)
			draw_rect(Rect2(glint - Vector2(0, _shine), Vector2(2, extent)), Color.WHITE)
		if not _on_duty and not _duty_badge.is_empty():
			_draw_rest_badge(_duty_badge)
		return
	draw_circle(Vector2.ZERO, 17.0, body_color * portrait_tint)
	draw_colored_polygon(PackedVector2Array([Vector2(-13, -8), Vector2(-9, -27), Vector2(0, -14)]), body_color * portrait_tint)
	draw_colored_polygon(PackedVector2Array([Vector2(13, -8), Vector2(9, -27), Vector2(0, -14)]), body_color * portrait_tint)
	draw_circle(Vector2(-6, -3), 2.0, Color("20191c"))
	draw_circle(Vector2(6, -3), 2.0, Color("20191c"))
	draw_line(Vector2(-8, 11), Vector2(8, 11), accent_color, 5.0)
	if not _on_duty and not _duty_badge.is_empty():
		_draw_rest_badge(_duty_badge)


func _draw_rest_badge(label_text: String) -> void:
	var font := TavernTheme.pixel_font()
	var text_size := font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	var box_w := roundf(text_size.x + 12.0)
	var box_h := 18.0
	var rect := Rect2(Vector2(-roundf(box_w * 0.5), -94.0), Vector2(box_w, box_h))
	draw_rect(rect.grow(1.0), TavernTheme.OUTLINE)
	draw_rect(rect, Color(0.09, 0.11, 0.21, 0.94))
	draw_rect(rect, TavernTheme.CORAL.lerp(TavernTheme.BRASS, 0.35), false, 1.0)
	var ascent := font.get_ascent(12)
	draw_string(font, rect.position + Vector2(6.0, roundf((box_h - 12.0) * 0.5 + ascent)), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, TavernTheme.GOLD)

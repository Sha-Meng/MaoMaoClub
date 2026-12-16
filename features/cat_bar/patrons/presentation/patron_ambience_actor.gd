extends Node2D
class_name PatronAmbienceActor

enum State { INACTIVE, ENTERING, SEATED, DRINKING, LEAVING }

var visitor_id: int = 0
var prototype_id: StringName = &""
var display_name: String = ""
var seat_id: StringName = &""
var state: State = State.INACTIVE
var elapsed_seconds: float = 0.0
var stay_seconds: float = 0.0
var body_color: Color = Color.WHITE
var drink_color: Color = Color("e0a43a")
var cheer_left: float = 0.0
var cheer_bonus: bool = false
var character_texture: Texture2D


func activate(id: int, prototype: PatronPrototype, leased_seat_id: StringName, seat_position: Vector2, duration: float) -> void:
	visitor_id = id
	prototype_id = prototype.patron_id
	display_name = prototype.display_name
	seat_id = leased_seat_id
	position = seat_position.round()
	stay_seconds = duration
	elapsed_seconds = 0.0
	cheer_left = 0.0
	cheer_bonus = false
	body_color = prototype.body_color
	character_texture = prototype.character_texture
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	state = State.ENTERING
	visible = true
	queue_redraw()


func advance(delta_seconds: float) -> bool:
	var dt := maxf(delta_seconds, 0.0)
	elapsed_seconds += dt
	if cheer_left > 0.0:
		cheer_left = maxf(0.0, cheer_left - dt)
	if elapsed_seconds >= stay_seconds + 0.2:
		return true
	if elapsed_seconds >= stay_seconds:
		state = State.LEAVING
	elif elapsed_seconds >= 0.5:
		state = State.DRINKING
	elif elapsed_seconds >= 0.2:
		state = State.SEATED
	queue_redraw()
	return false


func deactivate() -> void:
	visitor_id = 0
	prototype_id = &""
	display_name = ""
	seat_id = &""
	state = State.INACTIVE
	elapsed_seconds = 0.0
	stay_seconds = 0.0
	character_texture = null
	visible = false
	queue_redraw()


func set_drink_color(col: Color) -> void:
	if drink_color == col:
		return
	drink_color = col
	queue_redraw()


func trigger_cheer(gold_star: bool = false) -> void:
	if state in [State.SEATED, State.DRINKING]:
		cheer_left = 1.6
		cheer_bonus = gold_star
		queue_redraw()


func is_cheering() -> bool:
	return cheer_left > 0.01


func _draw() -> void:
	if state == State.INACTIVE:
		return
	if character_texture != null:
		var phase: float = elapsed_seconds + float(visitor_id % 7) * 0.4
		var bob: float = -2.0 if int(floor(phase * 2.0)) % 2 == 1 else 0.0
		if state == State.DRINKING and int(floor(phase * 1.2)) % 4 == 0:
			bob -= 2.0
		draw_texture_rect(character_texture, Rect2(-48.0, -78.0 + bob, 96.0, 96.0), false)
		if state in [State.SEATED, State.DRINKING]:
			var lift := -4.0 if cheer_left > 0.01 else 0.0
			var cup_x: float = 28.0 if position.x < 480.0 else -38.0
			var cup_y: float = -18.0 + lift + (bob * 0.5 if state == State.DRINKING else 0.0)
			var cp := Vector2(cup_x, cup_y).round()
			draw_rect(Rect2(cp, Vector2(10, 12)), Color("120e24"))
			draw_rect(Rect2(cp + Vector2(2, 2), Vector2(6, 2)), drink_color.lightened(0.42))
			draw_rect(Rect2(cp + Vector2(2, 4), Vector2(6, 6)), drink_color)
			var spark_t := fposmod(phase * 0.9, 1.0)
			draw_rect(Rect2(cp + Vector2(4, roundf(-2.0 - spark_t * 4.0)), Vector2(2, 2)), Color(drink_color.lightened(0.45), 0.72 * (1.0 - spark_t)))
			if cheer_left > 0.01:
				var c_ratio := clampf(cheer_left / 1.6, 0.0, 1.0)
				var mp := Vector2(0.0, roundf(-86.0 - (1.0 - c_ratio) * 10.0)).round()
				var m_col := Color(TavernTheme.GOLD if cheer_bonus else TavernTheme.CYAN, c_ratio)
				if cheer_bonus:
					draw_rect(Rect2(mp + Vector2(-1, -4), Vector2(2, 8)), m_col)
					draw_rect(Rect2(mp + Vector2(-4, -1), Vector2(8, 2)), m_col)
				else:
					draw_rect(Rect2(mp, Vector2(2, 6)), m_col)
					draw_rect(Rect2(mp + Vector2(-2, 4), Vector2(4, 2)), m_col)
					draw_rect(Rect2(mp + Vector2(2, 0), Vector2(2, 2)), m_col)
		return
	draw_circle(Vector2.ZERO, 11.0, body_color)
	draw_circle(Vector2(-4, -2), 1.5, Color("1e1820"))
	draw_circle(Vector2(4, -2), 1.5, Color("1e1820"))
	draw_line(Vector2(-7, 10), Vector2(7, 10), Color("46303a"), 4.0)

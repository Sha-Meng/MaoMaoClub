extends Node
class_name DesktopWindowController

signal window_placement_changed(position: Vector2i, size: Vector2i)
## 桌面条带的逻辑画布尺寸变化（分辨率、任务栏或显示比例改变）。
signal canvas_changed(canvas: Vector2)

const SKYLINE_GRID: float = 4.0

var config: DesktopWindowConfig = DesktopWindowConfig.new()
## 桌面酒馆的逻辑画布：高度固定，宽度随屏幕工作区和显示比例变化。
var canvas_size: Vector2 = Vector2(TavernLayout.DEFAULT_WIDTH, TavernLayout.HEIGHT)
var _last_position: Vector2i
var _placement_check_seconds: float = 0.0
var _display_scale: float = 1.0
var _interaction_rects: Array[Rect2] = []
var _cat_bar_mode: bool = false
var _desktop_config: DesktopWindowConfig
var _usable: Rect2i
var _was_minimized: bool = false


func _begin_profile(cat_bar: bool) -> void:
	var window := get_window()
	if window.size_changed.is_connected(_on_cat_bar_size_changed):
		window.size_changed.disconnect(_on_cat_bar_size_changed)
	if window.focus_exited.is_connected(_on_window_focus_exited):
		window.focus_exited.disconnect(_on_window_focus_exited)
	if window.focus_entered.is_connected(restore_desktop_layer):
		window.focus_entered.disconnect(restore_desktop_layer)
	_placement_check_seconds = 0.0
	_was_minimized = false
	if _desktop_config == null:
		_desktop_config = config
	config = DesktopWindowConfig.new() if cat_bar else _desktop_config
	_cat_bar_mode = cat_bar
	set_process(DisplayServer.get_name() != "headless")


func apply_cat_bar_window(save_data: Dictionary) -> void:
	_begin_profile(true)
	config.default_window_size = Vector2i(960, 540)
	config.use_borderless_window = false
	config.use_transparent_window = false
	var window: Window = get_window()
	window.content_scale_size = config.default_window_size
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	window.transparent_bg = false
	window.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	window.snap_2d_transforms_to_pixel = true
	window.snap_2d_vertices_to_pixel = true
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	window.mode = Window.MODE_WINDOWED
	window.always_on_top = false
	window.transparent = false
	window.borderless = false
	window.unresizable = false
	window.min_size = Vector2i(640, 360)
	window.size = save_data.get("cat_bar_window_size", config.default_window_size)
	window.position = resolve_window_position(save_data.get("cat_bar_window_position", Vector2i.ZERO), window.size)
	_last_position = window.position
	DisplayServer.window_set_mouse_passthrough(PackedVector2Array(), window.get_window_id())
	window.size_changed.connect(_on_cat_bar_size_changed)


func _on_cat_bar_size_changed() -> void:
	window_placement_changed.emit(get_window().position, get_window().size)


## 桌面酒馆是一条贴在任务栏上方、铺满工作区宽度的透明条带。
func apply_desktop_window(save_data: Dictionary) -> void:
	_begin_profile(false)
	var window: Window = get_window()
	window.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	window.snap_2d_transforms_to_pixel = true
	window.snap_2d_vertices_to_pixel = true
	window.transparent_bg = config.use_transparent_window
	var checkpoint: Variant = save_data.get("tavern", {})
	_display_scale = TavernData.number(checkpoint.get("scale", 1.0), 1.0, 0.8, 1.2) if checkpoint is Dictionary else 1.0
	if DisplayServer.get_name() == "headless":
		canvas_size = Vector2(TavernLayout.DEFAULT_WIDTH, TavernLayout.HEIGHT)
		window.content_scale_size = Vector2i(canvas_size)
		window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		set_process(false)
		canvas_changed.emit(canvas_size)
		return
	window.mode = Window.MODE_WINDOWED
	window.borderless = config.use_borderless_window
	window.transparent = config.use_transparent_window
	window.always_on_top = true
	window.unresizable = true
	window.min_size = Vector2i.ZERO
	_fit_desktop_strip()
	window.focus_exited.connect(_on_window_focus_exited)
	window.focus_entered.connect(restore_desktop_layer)
	_force_restore_desktop_layer()


## 逻辑像素到屏幕像素的倍率：1920×1080 屏幕（含任务栏）在 100% 比例下严格为 1.0，4K 严格为 2.0。
static func strip_factor(usable_size: Vector2i, preference: float) -> float:
	var base_scale: float = maxf(float(usable_size.x) / 1920.0, float(usable_size.y) / 1080.0)
	return clampf(base_scale * preference, 0.4, 4.0)


## 给定工作区和显示比例，返回条带的窗口矩形和逻辑画布尺寸。
static func strip_geometry(usable: Rect2i, preference: float) -> Dictionary:
	var factor: float = strip_factor(usable.size, preference)
	var height: int = roundi(TavernLayout.HEIGHT * factor)
	var width: float = clampf(roundf(float(usable.size.x) / factor), TavernLayout.MIN_WIDTH, TavernLayout.MAX_WIDTH)
	return {"rect": Rect2i(usable.position.x, usable.end.y - height, usable.size.x, height),
		"canvas": Vector2(width, TavernLayout.HEIGHT)}


func _fit_desktop_strip() -> void:
	var window: Window = get_window()
	_usable = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var geometry: Dictionary = strip_geometry(_usable, _display_scale)
	var rect: Rect2i = geometry["rect"]
	canvas_size = geometry["canvas"]
	window.size = rect.size
	window.position = rect.position
	window.content_scale_size = Vector2i(canvas_size)
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	# 窗口高度已按倍率取整。铺满实际客户区，避免分数缩放在底部留下空行。
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	# 记录系统实际给出的位置，避免与请求值不一致时反复重排。
	_last_position = window.position
	canvas_changed.emit(canvas_size)
	set_interaction_rects(_interaction_rects)
	window_placement_changed.emit(rect.position, rect.size)


func _process(delta: float) -> void:
	if get_window().mode == Window.MODE_MINIMIZED:
		_was_minimized = true
		return
	if _was_minimized:
		_was_minimized = false
		if not _cat_bar_mode:
			_force_restore_desktop_layer()
	_placement_check_seconds += delta
	if _placement_check_seconds < 0.5:
		return
	_placement_check_seconds = 0.0
	if not _cat_bar_mode:
		# 任务栏高度、分辨率或被系统挪动后重新贴底。
		var usable: Rect2i = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
		if usable != _usable or get_window().position != _last_position:
			_fit_desktop_strip()
		return
	var current_position: Vector2i = get_window().position
	if current_position != _last_position:
		_last_position = current_position
		window_placement_changed.emit(current_position, get_window().size)


func has_open_subwindow() -> bool:
	var root_win: Window = get_window()
	if root_win == null or get_tree() == null or get_tree().root == null:
		return false
	for node: Node in get_tree().root.find_children("*", "Window", true, false):
		var sub := node as Window
		if sub != null and sub != root_win and is_instance_valid(sub) and not sub.is_queued_for_deletion() and sub.visible:
			return true
	return false


func _force_restore_desktop_layer() -> void:
	var window: Window = get_window()
	if _cat_bar_mode or DisplayServer.get_name() == "headless" or window == null or window.mode == Window.MODE_MINIMIZED:
		return
	if has_open_subwindow():
		return
	window.always_on_top = true
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true, window.get_window_id())


func restore_desktop_layer() -> void:
	var window: Window = get_window()
	if _cat_bar_mode or DisplayServer.get_name() == "headless" or window == null or window.mode == Window.MODE_MINIMIZED:
		return
	if has_open_subwindow():
		return
	var wid: int = window.get_window_id()
	if not window.always_on_top:
		window.always_on_top = true
	# 仅在系统原生置顶标志实际丢失时才调用 window_set_flag，避免 Win32 SetWindowPos 无 SWP_NOACTIVATE 反向抢夺子窗口或外部应用焦点。
	if not DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, wid):
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true, wid)


func _on_window_focus_exited() -> void:
	restore_desktop_layer.call_deferred()


func minimize_window() -> void:
	if DisplayServer.get_name() != "headless":
		_last_position = get_window().position
		_was_minimized = true
		get_window().mode = Window.MODE_MINIMIZED
		window_placement_changed.emit(_last_position, get_window().size)


func capture_window_placement() -> Dictionary:
	var captured_size: Vector2i = config.default_window_size
	var captured_position: Vector2i = Vector2i.ZERO
	if DisplayServer.get_name() != "headless":
		captured_size = get_window().size
		var position_to_save: Vector2i = _last_position if get_window().mode == Window.MODE_MINIMIZED else get_window().position
		captured_position = resolve_window_position(position_to_save, captured_size) if _cat_bar_mode else position_to_save
	if _cat_bar_mode:
		return {"cat_bar_window_position": captured_position, "cat_bar_window_size": captured_size}
	return {
		"window_position": captured_position,
		"window_size": captured_size,
		"window_layout_version": 3
	}


func apply_display_scale(preference: float) -> void:
	_display_scale = clampf(preference, 0.8, 1.2)
	if DisplayServer.get_name() == "headless" or _cat_bar_mode:
		return
	_fit_desktop_strip()


## 可见且可交互的区域。Windows 上穿透多边形同时裁剪显示，所以必须覆盖所有要画出来的东西。
## 所有矩形向下延伸到地面线，合并成一条天际线。
func set_interaction_rects(rects: Array[Rect2]) -> void:
	_interaction_rects = rects
	if DisplayServer.get_name() == "headless" or _cat_bar_mode:
		return
	var factor: Vector2 = Vector2(get_window().size) / canvas_size
	var points: PackedVector2Array = skyline(rects, canvas_size)
	for index: int in range(points.size()):
		points[index] *= factor
	DisplayServer.window_set_mouse_passthrough(points, get_window().get_window_id())


static func skyline(rects: Array[Rect2], canvas: Vector2) -> PackedVector2Array:
	var columns: Array[Vector3] = []
	var edges: Array[float] = []
	for rect: Rect2 in rects:
		if not is_finite(rect.position.x) or not is_finite(rect.position.y) or not is_finite(rect.size.x) or not is_finite(rect.size.y):
			continue
		var left: float = clampf(floorf(rect.position.x / SKYLINE_GRID) * SKYLINE_GRID, 0.0, canvas.x)
		var right: float = clampf(ceilf(rect.end.x / SKYLINE_GRID) * SKYLINE_GRID, 0.0, canvas.x)
		var top: float = clampf(floorf(rect.position.y / SKYLINE_GRID) * SKYLINE_GRID, 0.0, canvas.y)
		if right - left < 1.0 or top >= canvas.y:
			continue
		columns.append(Vector3(left, right, top))
		edges.append(left)
		edges.append(right)
	if columns.is_empty():
		# 空多边形会让整个窗口接收鼠标，这里退化为左下角的一个像素。
		return PackedVector2Array([Vector2(0.0, canvas.y - 1.0), Vector2(1.0, canvas.y - 1.0), Vector2(1.0, canvas.y), Vector2(0.0, canvas.y)])
	edges.sort()
	var points := PackedVector2Array([Vector2(edges[0], canvas.y)])
	var current: float = canvas.y
	for index: int in range(edges.size() - 1):
		var from: float = edges[index]
		var to: float = edges[index + 1]
		if to - from < 0.5:
			continue
		var middle: float = (from + to) * 0.5
		var top: float = canvas.y
		for column: Vector3 in columns:
			if column.x <= middle and middle < column.y:
				top = minf(top, column.z)
		if top != current:
			_append_point(points, Vector2(from, current))
			_append_point(points, Vector2(from, top))
			current = top
	var last: float = edges[edges.size() - 1]
	_append_point(points, Vector2(last, current))
	_append_point(points, Vector2(last, canvas.y))
	return points


static func _append_point(points: PackedVector2Array, point: Vector2) -> void:
	if points.is_empty() or points[points.size() - 1] != point:
		points.append(point)


func is_saved_position_valid(pos: Vector2i, window_size: Vector2i) -> bool:
	var window_rect: Rect2i = Rect2i(pos, window_size)
	for screen_index: int in range(DisplayServer.get_screen_count()):
		if DisplayServer.screen_get_usable_rect(screen_index).encloses(window_rect):
			return true
	return false


func resolve_window_position(pos: Vector2i, window_size: Vector2i) -> Vector2i:
	for screen_index: int in range(DisplayServer.get_screen_count()):
		var usable_rect: Rect2i = DisplayServer.screen_get_usable_rect(screen_index)
		if usable_rect.intersects(Rect2i(pos, window_size)):
			var limit := (usable_rect.end - window_size).max(usable_rect.position)
			return pos.clamp(usable_rect.position, limit)
	return _make_default_position(window_size)


func _make_default_position(window_size: Vector2i) -> Vector2i:
	var usable_rect: Rect2i = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var x: int = usable_rect.end.x - window_size.x - config.edge_margin
	var y: int = usable_rect.end.y - window_size.y - config.edge_margin
	return Vector2i(maxi(usable_rect.position.x, x), maxi(usable_rect.position.y, y))

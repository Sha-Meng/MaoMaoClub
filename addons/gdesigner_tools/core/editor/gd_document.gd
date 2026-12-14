@tool
class_name GDDocument
extends RefCounted

## 一份正在编辑的资产：撤销栈、脏标记、保存。
##
## 页面只做两件事：改模型，然后调 commit("改了什么")。视图统一响应 changed 信号刷新。
##
## 快照是一张“对象 -> 字段值”的表，而不是深拷贝。撤销时把字段写回原对象，
## 所以对象身份不变：选中项不会失效，外部 .tres 的 resource_path 也不会丢。
## （例外：经 GDDataCodec 落盘的字段在写回时会重新解码出新对象，引用它们请用 ID。）
##
## 增量历史：文档只保留“当前状态”一张完整表，每条历史只记本次变化的对象（变化前 / 变化后的字段）。
## 采样时未变化的字段复用上一张表里的副本，不再重复深拷贝，所以提交的耗时与内存只和改动量相关。
## 资源可以实现 _gd_snapshot_shallow_fields() -> PackedStringArray，声明哪些字段只记录引用、不展开采样
## （例如引用其它文档拥有的资产）；实现 _gd_snapshot_skip_fields() 声明完全不进历史的身份字段
## （例如关卡与编辑场景的绑定），撤销不会改动它们。

signal changed
signal state_changed

const MAX_HISTORY := 128
const MERGE_WINDOW_MS := 700
const SHALLOW_FIELDS_METHOD := &"_gd_snapshot_shallow_fields"
const SKIP_FIELDS_METHOD := &"_gd_snapshot_skip_fields"
static var _tracked_resources: Array[WeakRef] = []
static var _saving_paths: Dictionary = {}
## 调试用：为 true 时每次提交都与完整采样比对，发现增量结果不一致立即报错。
static var verify_incremental: bool = false

var resource: Resource
## 共享资产有自己的文档，关卡撤销不能回滚其它关卡的库或全局目录。
var snapshot_exclusions: Array[Resource] = []
## 撤销 / 重做写回模型之后调用，用于同步模型之外的状态（例如场景节点）。
var on_restored: Callable = Callable()
## 可选的跨资产引用检查，在撤销快照写回之前执行。参数是目标状态的完整表（对象 -> 字段）。
var can_restore: Callable = Callable()

## _history[0] 是起点；之后每条为 {"label": String, "changes": {Resource: [变化前字段或 null, 变化后字段或 null]}}。
var _history: Array[Dictionary] = []
## 与 _cursor 对应的完整状态表。
var _current: Dictionary = {}
var _cursor: int = 0
var _saved_cursor: int = 0
var _last_commit_ms: int = 0

var dirty: bool:
	get:
		return _cursor != _saved_cursor

var can_undo: bool:
	get:
		return _cursor > 0

var can_redo: bool:
	get:
		return _cursor < _history.size() - 1

var undo_label: String:
	get:
		return str(_history[_cursor]["label"]) if can_undo else ""

var redo_label: String:
	get:
		return str(_history[_cursor + 1]["label"]) if can_redo else ""

## 历史中记录的对象条目总数（含当前状态表），用于性能测试和诊断。
var recorded_entry_count: int:
	get:
		var total := _current.size()
		for entry in _history:
			total += (entry.get("changes", {}) as Dictionary).size()
		return total


func _init(p_resource: Resource, exclusions: Array[Resource] = []) -> void:
	resource = p_resource
	snapshot_exclusions = exclusions
	_track_resource(resource)
	_current = capture(resource, snapshot_exclusions)
	_history.append({"label": "", "changes": {}})


## merge = true：短时间内同名提交合并成一步，拖动和滚轮不会刷爆撤销栈。
func commit(label: String, merge: bool = false) -> void:
	var now := Time.get_ticks_msec()
	var mergeable := (
		merge and can_undo and not can_redo
		and undo_label == label
		and now - _last_commit_ms <= MERGE_WINDOW_MS
	)
	_last_commit_ms = now
	var next := _capture_incremental(resource, snapshot_exclusions, _current)
	var changes := _diff(_current, next)
	_current = next
	if mergeable:
		_merge_changes(_history[_cursor]["changes"], changes)
		if _saved_cursor == _cursor:
			_saved_cursor = -1
	else:
		_history.resize(_cursor + 1)
		if _saved_cursor > _cursor:
			_saved_cursor = -1
		_history.append({"label": label, "changes": changes})
		_cursor += 1
		_trim()
	changed.emit()
	state_changed.emit()


func undo() -> bool:
	return can_undo and _move_to(_cursor - 1)


func redo() -> bool:
	return can_redo and _move_to(_cursor + 1)


func mark_unsaved() -> void:
	_saved_cursor = -1
	state_changed.emit()


func mark_saved() -> void:
	_saved_cursor = _cursor
	state_changed.emit()


## 同一路径只允许当前持有它的资源写回。覆盖其它文件必须由另存为显式授权。
## 已被其它资源加载的路径始终拒绝，避免 take_over_path 抢走其它文档的路径。
func can_save(path: String = "", allow_overwrite: bool = false) -> Error:
	var target := normalized_path(path if not path.is_empty() else resource.resource_path)
	if target.is_empty():
		return ERR_FILE_BAD_PATH
	var target_key := path_key(target)
	if _saving_paths.has(target_key):
		return ERR_BUSY
	for reference in _tracked_resources.duplicate():
		var other := reference.get_ref() as Resource
		if other == null:
			_tracked_resources.erase(reference)
		elif other != resource and not other.resource_path.is_empty() and path_key(other.resource_path) == target_key:
			return ERR_ALREADY_EXISTS
	if ResourceLoader.has_cached(target) and ResourceLoader.load(target) != resource:
		return ERR_ALREADY_EXISTS
	var same_path := not resource.resource_path.is_empty() and path_key(resource.resource_path) == path_key(target)
	if not same_path and FileAccess.file_exists(target) and not allow_overwrite:
		return ERR_ALREADY_EXISTS
	return OK


func owns_path(path: String) -> bool:
	var target := normalized_path(path)
	return not resource.resource_path.is_empty() and path_key(resource.resource_path) == path_key(target) \
		and can_save(target, true) == OK


func save(path: String = "", allow_overwrite: bool = false) -> Error:
	var target := normalized_path(path if not path.is_empty() else resource.resource_path)
	var check := can_save(target, allow_overwrite)
	if check != OK:
		if resource.resource_path.is_empty():
			mark_unsaved()
		return check
	var directory_error := DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	if directory_error != OK:
		return directory_error
	var target_key := path_key(target)
	_saving_paths[target_key] = true
	var err := ResourceSaver.save(resource, target)
	_saving_paths.erase(target_key)
	if err != OK:
		return err
	# 只有写入成功后才接管路径，保存失败时保留原文档身份。
	if resource.resource_path != target:
		resource.take_over_path(target)
	_track_resource(resource)
	if Engine.is_editor_hint():
		EditorInterface.get_resource_filesystem().update_file(target)
	mark_saved()
	return OK


static func normalized_path(path: String) -> String:
	if path.is_empty():
		return ""
	var absolute := ProjectSettings.globalize_path(path.replace("\\", "/")).simplify_path()
	if OS.has_feature("windows") and FileAccess.file_exists(absolute):
		absolute = _existing_path_case(absolute)
	var user_root := OS.get_user_data_dir().replace("\\", "/").simplify_path()
	if path_key(absolute).begins_with(path_key(user_root) + "/"):
		return "user://" + absolute.substr(user_root.length() + 1)
	var project_root := ProjectSettings.globalize_path("res://").replace("\\", "/").trim_suffix("/")
	if path_key(absolute).begins_with(path_key(project_root) + "/"):
		return "res://" + absolute.substr(project_root.length() + 1)
	return ProjectSettings.localize_path(absolute)


static func path_key(path: String) -> String:
	var absolute := ProjectSettings.globalize_path(path.replace("\\", "/")).simplify_path()
	return absolute.to_lower() if OS.has_feature("windows") else absolute


static func _track_resource(tracked: Resource) -> void:
	for reference in _tracked_resources.duplicate():
		var existing: Object = reference.get_ref()
		if existing == null:
			_tracked_resources.erase(reference)
		elif existing == tracked:
			return
	_tracked_resources.append(weakref(tracked))


## Windows 的资源缓存区分大小写，已有文件先恢复磁盘上的目录名和文件名。
static func _existing_path_case(absolute: String) -> String:
	var parts := absolute.split("/", false)
	var current := parts[0] + "/"
	var first := 1
	if absolute.begins_with("//"):
		current = "//" + parts[0] + "/" + parts[1] + "/"
		first = 2
	# 从已知根目录向下查找，避免沙箱里枚举无权访问的盘符和用户目录。
	for root_path in [ProjectSettings.globalize_path("res://"), OS.get_user_data_dir(), OS.get_environment("TEMP")]:
		var anchor := str(root_path).replace("\\", "/").trim_suffix("/")
		if not anchor.is_empty() and path_key(absolute).begins_with(path_key(anchor) + "/"):
			current = anchor
			parts = absolute.substr(anchor.length() + 1).split("/", false)
			first = 0
			break
	for index in range(first, parts.size()):
		var segment := parts[index]
		var directory := DirAccess.open(current)
		if directory != null:
			var names := directory.get_directories()
			names.append_array(directory.get_files())
			for name in names:
				if name.nocasecmp_to(segment) == 0:
					segment = name
					break
		current = current.path_join(segment)
	return current


func _move_to(index: int) -> bool:
	# 未提交的改动不属于任何历史条目：先丢弃它们，回到当前条目的状态，与旧的“整表写回”语义一致。
	var live := _capture_incremental(resource, snapshot_exclusions, _current)
	var drift := _diff(_current, live)
	var backwards := index < _cursor
	var entry: Dictionary = _history[_cursor] if backwards else _history[index]
	var changes: Dictionary = entry["changes"]
	if can_restore.is_valid() and not bool(can_restore.call(_state_view(changes, backwards))):
		return false
	for res: Resource in drift:
		var committed_fields: Variant = drift[res][0]
		if committed_fields != null:
			_write_fields(res, committed_fields)
	_apply(changes, backwards)
	_cursor = index
	if verify_incremental:
		_verify("撤销 / 重做")
	if on_restored.is_valid():
		on_restored.call()
	changed.emit()
	state_changed.emit()
	return true


## 最旧的一条变化并入起点：起点不存数据，丢掉它即可。
func _trim() -> void:
	while _history.size() > MAX_HISTORY:
		_history.remove_at(1)
		_cursor -= 1
		_saved_cursor = maxi(_saved_cursor - 1, -1)


## 目标状态的完整表（供 can_restore 检查跨资产引用）。
func _state_view(changes: Dictionary, use_before: bool) -> Dictionary:
	var view := _current.duplicate()
	for res: Resource in changes:
		var fields: Variant = changes[res][0 if use_before else 1]
		if fields == null:
			view.erase(res)
		else:
			view[res] = fields
	return view


func _apply(changes: Dictionary, use_before: bool) -> void:
	for res: Resource in changes:
		var fields: Variant = changes[res][0 if use_before else 1]
		if fields != null:
			_write_fields(res, fields)
	for res: Resource in changes:
		var fields: Variant = changes[res][0 if use_before else 1]
		if fields == null:
			_current.erase(res)
		else:
			_current[res] = fields


func _verify(context: String) -> void:
	var full := capture(resource, snapshot_exclusions)
	var incremental := _capture_incremental(resource, snapshot_exclusions, _current)
	if full != incremental or not _diff(_current, full).is_empty():
		push_error("GDDocument: %s后增量快照与完整采样不一致（%s）" % [context, doc_hint()])


func doc_hint() -> String:
	return resource.resource_path if resource != null and not resource.resource_path.is_empty() else str(resource)


static func _write_fields(res: Resource, fields: Dictionary) -> void:
	for field: StringName in fields:
		res.set(field, _isolated(fields[field]))


## 两张状态表的差异：{对象: [旧字段或 null, 新字段或 null]}。
static func _diff(before: Dictionary, after: Dictionary) -> Dictionary:
	var changes := {}
	for res: Resource in after:
		if not before.has(res):
			changes[res] = [null, after[res]]
		else:
			var old_fields: Dictionary = before[res]
			var new_fields: Dictionary = after[res]
			if not is_same(old_fields, new_fields) and old_fields != new_fields:
				changes[res] = [old_fields, new_fields]
	for res: Resource in before:
		if not after.has(res):
			changes[res] = [before[res], null]
	return changes


## 把 later 合并进 earlier（同名快速提交）：保留最早的“变化前”，取最新的“变化后”。
static func _merge_changes(earlier: Dictionary, later: Dictionary) -> void:
	for res: Resource in later:
		if earlier.has(res):
			earlier[res] = [earlier[res][0], later[res][1]]
		else:
			earlier[res] = later[res]


## 完整采样：对象 -> {字段: 值}。数组和字典是独立副本。
static func capture(root: Resource, exclusions: Array[Resource] = []) -> Dictionary:
	return _capture_incremental(root, exclusions, {})


static func restore(table: Dictionary) -> void:
	for res: Resource in table:
		_write_fields(res, table[res])


## 采样时与 previous 比对：字段值未变就复用 previous 里的副本，整个对象未变就复用整张字段表。
static func _capture_incremental(root: Resource, exclusions: Array[Resource], previous: Dictionary) -> Dictionary:
	var table := {}
	var layout_cache := {}
	_visit(root, table, exclusions, previous, layout_cache)
	return table


static func _visit(value: Variant, table: Dictionary, exclusions: Array[Resource], previous: Dictionary, layout_cache: Dictionary) -> void:
	if value is Array:
		for item: Variant in value:
			if item is Object or item is Array or item is Dictionary:
				_visit(item, table, exclusions, previous, layout_cache)
		return
	if value is Dictionary:
		for item: Variant in value.values():
			if item is Object or item is Array or item is Dictionary:
				_visit(item, table, exclusions, previous, layout_cache)
		return
	if not value is Resource:
		return
	var res := value as Resource
	var script: Script = res.get_script()
	if script == null or table.has(res) or exclusions.has(res):
		return
	var layout: Array = layout_cache.get(script, [])
	if layout.is_empty():
		layout = _field_layout(res)
		layout_cache[script] = layout
	var names: Array[StringName] = layout[0]
	var shallow: Dictionary = layout[1]
	var old: Dictionary = previous.get(res, {})
	# 先只比较不分配：未变化的对象直接复用上一张表里的字段表。
	var reuse: bool = old.size() == names.size() + 1 and old.get(&"resource_name") == res.resource_name
	var fields: Dictionary = old
	table[res] = old
	for field in names:
		var live: Variant = res.get(field)
		if reuse:
			var stored: Variant = old.get(field)
			if typeof(stored) != typeof(live) or stored != live:
				reuse = false
				fields = _rebuild_fields(res, names, old)
				table[res] = fields
		if not shallow.has(field) and (live is Object or live is Array or live is Dictionary):
			_visit(live, table, exclusions, previous, layout_cache)
	if not reuse and is_same(fields, old):
		table[res] = _rebuild_fields(res, names, old)


## 字段表的新副本：与 old 中相同的值复用旧副本，变化的值做独立拷贝。
static func _rebuild_fields(res: Resource, names: Array[StringName], old: Dictionary) -> Dictionary:
	var fields := {&"resource_name": res.resource_name}
	for field in names:
		var live: Variant = res.get(field)
		var stored: Variant = old.get(field)
		fields[field] = stored if old.has(field) and typeof(stored) == typeof(live) and stored == live else _isolated(live)
	return fields


## [存储字段名列表, 只记引用的字段集合]，每次采样按脚本缓存一次。
static func _field_layout(res: Resource) -> Array:
	var skip := {}
	if res.has_method(SKIP_FIELDS_METHOD):
		for field in res.call(SKIP_FIELDS_METHOD):
			skip[StringName(field)] = true
	var names: Array[StringName] = []
	for prop: Dictionary in res.get_property_list():
		if prop["usage"] & PROPERTY_USAGE_STORAGE and prop["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and not skip.has(StringName(prop["name"])):
			names.append(StringName(prop["name"]))
	var shallow := {}
	if res.has_method(SHALLOW_FIELDS_METHOD):
		for field in res.call(SHALLOW_FIELDS_METHOD):
			shallow[StringName(field)] = true
	return [names, shallow]


static func _isolated(value: Variant) -> Variant:
	return value.duplicate(true) if value is Array or value is Dictionary else value

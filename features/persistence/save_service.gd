extends Node
class_name SaveService

signal save_failed(message: String)

const SAVE_PATH: String = "user://maomao_club_save.cfg"
const SAVE_VERSION: int = 2
const DEPRECATED_CONTENT_IDS: Dictionary = {
	"moon_gin_v0": "moon_gin",
	"old_manager_cat": "manager_cat",
}

var save_path: String = SAVE_PATH:
	set(value):
		if save_path != value:
			_pending.clear()
			_tavern = null
		save_path = value
var recovered_from_backup: bool = false
var last_error: Error = OK
var _pending: Dictionary = {}
var _tavern: TavernSimulation


## 存档只持久化经营进度。进程内切场复用活跃模拟，保留排队、出品、座位和未拾取掉落。
## 模拟由当前场景的 TavernOperatingSystem 独占推进，存档服务本身不执行 tick。
func resume_tavern(saved: Dictionary, width: float, level: GDLevelSceneRes = TavernLayout.DEFAULT_LEVEL) -> TavernSimulation:
	if _tavern == null:
		_tavern = TavernSimulation.new(Time.get_ticks_usec(), level, width)
		_tavern.restore(saved)
		var tav_sec: Variant = saved.get("tavern")
		if tav_sec is Dictionary and not (tav_sec as Dictionary).is_empty():
			var last_unix: int = TavernData.integer(saved.get("last_saved_unix_time", 0), 0)
			if last_unix > 0:
				_tavern.evaluate_offline_shift(last_unix, int(Time.get_unix_time_from_system()))
	else:
		_tavern.set_pointer(Vector2.ZERO, false)
		if not is_equal_approx(_tavern.layout.width, width):
			_tavern.set_canvas_width(width)
	return _tavern


func load_game() -> Dictionary:
	recovered_from_backup = false
	var file: ConfigFile = ConfigFile.new()
	var error: Error = file.load(save_path)
	if error != OK or not _file_is_valid(file):
		error = file.load(save_path + ".bak")
		if error != OK or not _file_is_valid(file):
			return make_default_save()
		recovered_from_backup = true
	var result: Dictionary = make_default_save()
	for key: String in ["coins", "business_xp", "served_customers_total"]:
		result[key] = TavernData.integer(file.get_value("economy", key, 0), 0, 0, 2000000000)
	result["save_version"] = TavernData.integer(file.get_value("meta", "save_version", 1), 1, 1, SAVE_VERSION)
	result["last_saved_unix_time"] = TavernData.integer(file.get_value("meta", "last_saved_unix_time", 0), 0)
	var saved_position: Variant = file.get_value("window", "position", Vector2i.ZERO)
	var saved_size: Variant = file.get_value("window", "size", Vector2i(960, 280))
	result["window_position"] = saved_position if saved_position is Vector2i else Vector2i.ZERO
	result["window_size"] = saved_size if saved_size is Vector2i else Vector2i(960, 280)
	result["window_layout_version"] = TavernData.integer(file.get_value("window", "layout_version", 0), 0, 0, 2)
	var checkpoint: Variant = file.get_value("tavern", "checkpoint", {})
	result["tavern"] = checkpoint if checkpoint is Dictionary else {}
	result["bartending"] = file.get_value("cat_bar", "bartending", result["bartending"])
	result["content_unlocks"] = file.get_value("cat_bar", "content_unlocks", result["content_unlocks"])
	result["wechat"] = file.get_value("phone", "wechat", result["wechat"])
	result["cat_bar_window_position"] = file.get_value("cat_bar_window", "position", Vector2i.ZERO)
	result["cat_bar_window_size"] = file.get_value("cat_bar_window", "size", Vector2i(960, 540))
	# 主分支旧 v2 的窗口记录属于调酒；迁移到独立分区，避免挤压桌面画布。
	if not file.has_section("tavern") and file.has_section("cat_bar") and not file.has_section("cat_bar_window"):
		result["cat_bar_window_position"] = result["window_position"]
		result["cat_bar_window_size"] = result["window_size"]
		result["window_position"] = Vector2i.ZERO
		result["window_size"] = Vector2i(960, 280)
	var normalized: Dictionary = normalize_save_data(result)
	normalized["save_version"] = result["save_version"]
	return normalized


func load_session() -> Dictionary:
	var saved := load_game()
	saved.merge(_pending.duplicate(true), true)
	return saved


func save_game(save_data: Dictionary) -> Error:
	# 两种模式只提交自己的快照；未提交的分区必须从有效存档保留。
	_pending.merge(save_data.duplicate(true), true)
	var combined: Dictionary = load_session()
	var normalized: Dictionary = normalize_save_data(combined)
	var file: ConfigFile = ConfigFile.new()
	file.set_value("meta", "save_version", SAVE_VERSION)
	file.set_value("meta", "last_saved_unix_time", int(Time.get_unix_time_from_system()))
	for key: String in ["coins", "business_xp", "served_customers_total"]:
		file.set_value("economy", key, normalized[key])
	file.set_value("window", "position", normalized["window_position"])
	file.set_value("window", "size", normalized["window_size"])
	file.set_value("window", "layout_version", normalized["window_layout_version"])
	file.set_value("tavern", "checkpoint", normalized["tavern"])
	file.set_value("cat_bar", "bartending", normalized["bartending"])
	file.set_value("cat_bar", "content_unlocks", normalized["content_unlocks"])
	file.set_value("phone", "wechat", normalized["wechat"])
	file.set_value("cat_bar_window", "position", normalized["cat_bar_window_position"])
	file.set_value("cat_bar_window", "size", normalized["cat_bar_window_size"])
	var temporary_path: String = save_path + ".tmp"
	last_error = file.save(temporary_path)
	if last_error != OK:
		return _report_failure(last_error)
	var absolute_path: String = ProjectSettings.globalize_path(save_path)
	var backup_path: String = absolute_path + ".bak"
	var existing: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists(save_path):
		if existing.load(save_path) == OK and _file_is_valid(existing):
			if FileAccess.file_exists(backup_path):
				last_error = DirAccess.remove_absolute(backup_path)
				if last_error != OK:
					return _report_failure(last_error)
			last_error = DirAccess.rename_absolute(absolute_path, backup_path)
		else:
			last_error = DirAccess.remove_absolute(absolute_path)
		if last_error != OK:
			return _report_failure(last_error)
	last_error = DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary_path), absolute_path)
	if last_error != OK:
		if FileAccess.file_exists(backup_path) and not FileAccess.file_exists(absolute_path):
			DirAccess.copy_absolute(backup_path, absolute_path)
		return _report_failure(last_error)
	_pending.clear()
	return OK


func _report_failure(error: Error) -> Error:
	save_failed.emit("保存失败：" + error_string(error))
	return error


func _file_is_valid(file: ConfigFile) -> bool:
	for key: String in ["coins", "business_xp", "served_customers_total"]:
		if not file.has_section_key("economy", key):
			return false
		var value: Variant = file.get_value("economy", key)
		if not (value is int or value is float) or not is_finite(float(value)) or float(value) < 0.0:
			return false
	return true


func make_default_save() -> Dictionary:
	return {"save_version": SAVE_VERSION, "coins": 0, "business_xp": 0, "served_customers_total": 0,
		"window_position": Vector2i.ZERO, "window_size": Vector2i(960, 280), "window_layout_version": 0,
		"cat_bar_window_position": Vector2i.ZERO, "cat_bar_window_size": Vector2i(960, 540),
		"bartending": {"active": false}, "wechat": WechatService.new().to_save_data(),
		"content_unlocks": CatBarProgressionState.new().to_save_data(),
		"tavern": {}, "last_saved_unix_time": int(Time.get_unix_time_from_system())}


func normalize_save_data(raw: Dictionary) -> Dictionary:
	var result: Dictionary = make_default_save()
	for key: String in ["coins", "business_xp", "served_customers_total"]:
		result[key] = TavernData.integer(raw.get(key, 0), 0, 0, 2000000000)
	for key: String in ["window_position", "cat_bar_window_position"]:
		if raw.get(key) is Vector2i:
			result[key] = raw[key]
	for key: String in ["window_size", "cat_bar_window_size"]:
		var size_value: Variant = raw.get(key)
		var minimum: Vector2i = Vector2i(640, 360) if key == "cat_bar_window_size" else Vector2i(320, 100)
		if size_value is Vector2i:
			result[key] = size_value.max(minimum)
	result["window_layout_version"] = TavernData.integer(raw.get("window_layout_version", 0), 0, 0, 2)
	result["last_saved_unix_time"] = TavernData.integer(raw.get("last_saved_unix_time", 0), 0)
	for key: String in ["tavern", "bartending", "wechat", "content_unlocks"]:
		var section: Variant = raw.get(key)
		if section is Dictionary:
			result[key] = section.duplicate(true)
	return result

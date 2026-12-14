@tool
class_name GDDataCodec
extends RefCounted

## Reflective codec: graph of inner-class Resources <-> plain data (Dictionary / Array / primitives).
##
## Why: Godot cannot serialize a Resource whose script is an inner class (it writes an empty GDScript
## sub_resource and reloads a bare, script-less Resource). Owners keep such objects in plain vars and persist
## them through one stored getter/setter property, so save / load / Resource.duplicate need no extra step:
##   @export_storage var codec_data: Dictionary:
##       get: return codec().encode({...})
##       set(value): ... codec().decode(value) ...
## Registered object -> {"$type": "<inner class name>", field: value...}, fields equal to the class default omitted.
## Everything else (Texture2D, PackedScene, top-level script Resources, saved files) stays native.
##
## Unknown types (renamed / removed classes, data written by a newer version) are never dropped:
## - inside a registered object, they are kept on the object (meta UNKNOWN_META) and written back on encode;
## - at the top level, owners call take_unknown() after decode and with_unknown() before returning encoded data.
## Renamed classes can be mapped with aliases = {"OldName": "NewName"}.

const TYPE_KEY := "$type"
const UNKNOWN_META := &"gd_codec_unknown"

## Placeholder for an object whose "$type" is not registered: keeps the raw encoded data verbatim.
class UnknownData extends RefCounted:
	var type_name: String = ""
	var raw: Dictionary = {}

	func _init(p_type_name: String = "", p_raw: Dictionary = {}) -> void:
		type_name = p_type_name
		raw = p_raw

## on_unknown.call(type_name, data) replaces an object whose "$type" is not registered.
## Without it, decode returns an UnknownData placeholder (see above).
var on_unknown: Callable = Callable()
## Old type name -> current registered type name.
var aliases: Dictionary = {}

var _script_by_name: Dictionary = {} # StringName -> GDScript
var _name_by_script: Dictionary = {} # GDScript -> StringName
var _defaults: Dictionary = {} # GDScript -> {field: encoded default}

## hosts: scripts whose inner classes (script constants) are the data classes, e.g. [GDGuideAtoms, GDGuideData].
func _init(hosts: Array) -> void:
	for host in hosts:
		var constants: Dictionary = host.get_script_constant_map()
		for type_name in constants:
			var script = constants[type_name]
			if script is GDScript and ClassDB.is_parent_class(script.get_instance_base_type(), &"Resource"):
				_script_by_name[type_name] = script
				_name_by_script[script] = type_name

func is_registered(value: Variant) -> bool:
	return value is Resource and _name_by_script.has(value.get_script()) \
		and (value.resource_path.is_empty() or value.resource_path.contains("::"))

func encode(value: Variant) -> Variant:
	if value is UnknownData:
		return value.raw.duplicate(true)
	if value is Array:
		return value.map(encode)
	if value is Dictionary:
		return _map_values(value, encode)
	if not is_registered(value):
		return value
	var script: GDScript = value.get_script()
	var out := {TYPE_KEY: String(_name_by_script[script])}
	var defaults := _defaults_of(script)
	for field in defaults:
		var encoded: Variant = encode(value.get(field))
		if typeof(encoded) != typeof(defaults[field]) or encoded != defaults[field]:
			out[field] = encoded
	if value.has_meta(UNKNOWN_META):
		with_unknown(out, value.get_meta(UNKNOWN_META), defaults)
	return out

func decode(data: Variant) -> Variant:
	if data is Array:
		return data.map(decode)
	if not data is Dictionary:
		return data
	if not data.has(TYPE_KEY):
		return _map_values(data, decode)
	var type_name := StringName(str(data[TYPE_KEY]))
	if aliases.has(type_name):
		type_name = StringName(str(aliases[type_name]))
	if not _script_by_name.has(type_name):
		if on_unknown.is_valid():
			return on_unknown.call(String(type_name), data)
		push_warning("GDDataCodec: unknown type '%s' kept as raw data" % type_name)
		return UnknownData.new(String(type_name), data.duplicate(true))
	var script: GDScript = _script_by_name[type_name]
	var obj: Resource = script.new()
	var fields := _defaults_of(script)
	var unknown := {}
	for field in data:
		if not fields.has(field):
			continue # unknown field (renamed / removed): ignored
		var value: Variant = decode(data[field])
		var current: Variant = obj.get(field)
		if value is Array:
			var kept: Array = value.filter(func(item: Variant) -> bool: return item is UnknownData)
			if not kept.is_empty():
				unknown[field] = kept.map(func(item: UnknownData) -> Dictionary: return item.raw)
				value = value.filter(func(item: Variant) -> bool: return not item is UnknownData)
		elif value is UnknownData:
			unknown[field] = value.raw
			continue
		if (current is Array or current is Dictionary) and typeof(current) == typeof(value):
			current.assign(value) # keeps the element type of typed collections
		else:
			obj.set(field, value)
	if not unknown.is_empty():
		obj.set_meta(UNKNOWN_META, unknown)
	return obj


## Top-level helper: removes UnknownData from a decoded {key: value} dictionary and returns their raw data per key.
static func take_unknown(decoded: Dictionary) -> Dictionary:
	var unknown := {}
	for key in decoded:
		var value: Variant = decoded[key]
		if value is Array:
			var kept: Array = value.filter(func(item: Variant) -> bool: return item is UnknownData)
			if not kept.is_empty():
				unknown[key] = kept.map(func(item: UnknownData) -> Dictionary: return item.raw)
				decoded[key] = value.filter(func(item: Variant) -> bool: return not item is UnknownData)
		elif value is UnknownData:
			unknown[key] = value.raw
			decoded[key] = null
	return unknown


## Writes preserved unknown data back into an encoded dictionary. Arrays are appended; single values only fill empty slots.
static func with_unknown(encoded: Dictionary, unknown: Dictionary, defaults: Dictionary = {}) -> Dictionary:
	for key in unknown:
		var raw: Variant = unknown[key]
		if raw is Array:
			var base_value: Variant = encoded.get(key, defaults.get(key, []))
			var items: Array = base_value.duplicate() if base_value is Array else []
			items.append_array(raw.duplicate(true))
			encoded[key] = items
		elif encoded.get(key) == null:
			encoded[key] = raw.duplicate(true)
	return encoded

## Stored script fields of a class with their encoded default values (cached; one fresh instance per class).
func _defaults_of(script: GDScript) -> Dictionary:
	if not _defaults.has(script):
		var fresh: Object = script.new()
		var fields := {}
		for prop in fresh.get_property_list():
			if prop["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and prop["usage"] & PROPERTY_USAGE_STORAGE:
				fields[prop["name"]] = null
		_defaults[script] = fields # cached before encoding so self-referencing defaults terminate
		for field in fields:
			fields[field] = encode(fresh.get(field))
	return _defaults[script]

static func _map_values(dict: Dictionary, fn: Callable) -> Dictionary:
	var out := {}
	for key in dict:
		out[key] = fn.call(dict[key])
	return out

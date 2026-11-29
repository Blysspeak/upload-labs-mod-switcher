extends RefCounted
# UC3, R3.1, R3.2 (specs/mod-switcher.md): config_schema.properties as a list of fields the window draws, in the order of the
# schema keys. A pure function, covered by tests/test_schema_fields.gd without the game.
# One field: {key, kind, label, hint, min, max, step, is_int, options, default}
#   kind  bool     boolean                                  CheckButton
#         slider   integer or number with minimum and maximum  HSlider with the number on the right
#         spin     integer or number without both bounds    SpinBox
#         enum     string with enum                         OptionButton
#         text     any other string                         LineEdit
#         other    object, array, no type                   "not settable here", never changed
#   label title_ru for a "ru" locale, else title; the other one when the wanted one is missing; the key when both are.
#   hint  description_ru or description the same way, "" when neither is there.
#   step  1 for integer, multipleOf or 0.01 for number.


static func fields(schema: Dictionary, locale: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var props = schema.get("properties", {})
	if not (props is Dictionary):
		return out
	var ru := locale.begins_with("ru")
	for key: String in props:
		var prop = props[key]
		if not (prop is Dictionary):
			prop = {}
		var type := str(prop.get("type", ""))
		var is_int := type == "integer"
		var field := {
			"key": key,
			"kind": _kind(prop, type),
			"label": _pick(prop, "title", ru, key),
			"hint": _pick(prop, "description", ru, ""),
			"min": prop.get("minimum", null),
			"max": prop.get("maximum", null),
			"step": 1 if is_int else prop.get("multipleOf", 0.01),
			"is_int": is_int,
			"options": Array(prop.get("enum", [])) if prop.get("enum", []) is Array else [],
			"default": prop.get("default", null),
		}
		out.append(field)
	return out


static func _kind(prop: Dictionary, type: String) -> String:
	match type:
		"boolean":
			return "bool"
		"integer", "number":
			return "slider" if prop.has("minimum") and prop.has("maximum") else "spin"
		"string":
			return "enum" if prop.get("enum", null) is Array else "text"
	return "other"


static func _pick(prop: Dictionary, base: String, ru: bool, fallback: String) -> String:
	var first := base + "_ru" if ru else base
	var second := base if ru else base + "_ru"
	for k in [first, second]:
		var v = prop.get(k, null)
		if v is String and v != "":
			return v
	return fallback


# The defaults of the schema, key -> default, for the keys that have one.
static func defaults(schema: Dictionary) -> Dictionary:
	var out := {}
	var props = schema.get("properties", {})
	if props is Dictionary:
		for key: String in props:
			if props[key] is Dictionary and props[key].has("default"):
				out[key] = props[key]["default"]
	return out


# Config data with the missing keys taken from the schema defaults (the user config may be older than the schema).
static func with_defaults(schema: Dictionary, data: Dictionary) -> Dictionary:
	var out := defaults(schema)
	out.merge(data, true)
	return out


# The validator of Mod Loader does not check enum (M1), so a value of an enum field is checked here first.
static func enum_ok(field: Dictionary, value: Variant) -> bool:
	return field["kind"] != "enum" or value in field["options"]

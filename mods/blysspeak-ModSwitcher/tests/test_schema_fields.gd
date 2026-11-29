extends "support.gd"
# UC3, R3.1, R3.2: config_schema to fields, every row of the Data table, ru and en labels with fallbacks, unknown types, order.

const SchemaFields = preload("../core/schema_fields.gd")

const SCHEMA := {
	"type": "object",
	"properties": {
		"flag": {"type": "boolean", "default": true, "title": "Flag", "title_ru": "Флаг", "description": "A switch", "description_ru": "Переключатель"},
		"count": {"type": "integer", "default": 5, "minimum": 0, "maximum": 10, "title": "Count"},
		"speed": {"type": "number", "default": 1.5, "minimum": 0.5, "maximum": 3.0, "multipleOf": 0.5, "title_ru": "Скорость"},
		"ratio": {"type": "number", "default": 0.3, "minimum": 0, "maximum": 1},
		"free": {"type": "integer", "default": 42, "minimum": 0},
		"mode": {"type": "string", "default": "b", "enum": ["a", "b", "c"]},
		"label": {"type": "string", "default": "hi"},
		"nested": {"type": "object", "default": {}},
		"list": {"type": "array"},
	},
}


func _by_key(locale: String) -> Dictionary:
	var out := {}
	for f in SchemaFields.fields(SCHEMA, locale):
		out[f["key"]] = f
	return out


func test_order_follows_the_schema() -> void:
	var keys := SchemaFields.fields(SCHEMA, "en").map(func(f: Dictionary) -> String: return f["key"])
	eq(keys, ["flag", "count", "speed", "ratio", "free", "mode", "label", "nested", "list"], "order")


func test_kinds_of_the_data_table() -> void:
	var f := _by_key("en")
	eq(f["flag"]["kind"], "bool", "boolean")
	eq(f["count"]["kind"], "slider", "integer with both bounds")
	eq(f["count"]["step"], 1, "integer step")
	eq(f["count"]["is_int"], true, "integer flag")
	eq(f["speed"]["kind"], "slider", "number with both bounds")
	eq(f["speed"]["step"], 0.5, "multipleOf is the step")
	eq(f["ratio"]["step"], 0.01, "number without multipleOf")
	eq(f["free"]["kind"], "spin", "one bound only")
	eq(f["mode"]["kind"], "enum", "string with enum")
	eq(f["mode"]["options"], ["a", "b", "c"], "enum options")
	eq(f["label"]["kind"], "text", "string")
	eq(f["nested"]["kind"], "other", "object")
	eq(f["list"]["kind"], "other", "array")


func test_labels_and_hints_with_fallbacks() -> void:
	var ru := _by_key("ru_RU")
	var en := _by_key("en")
	eq(ru["flag"]["label"], "Флаг", "ru title")
	eq(en["flag"]["label"], "Flag", "en title")
	eq(ru["flag"]["hint"], "Переключатель", "ru hint")
	eq(en["flag"]["hint"], "A switch", "en hint")
	eq(ru["count"]["label"], "Count", "ru falls back to title")
	eq(en["speed"]["label"], "Скорость", "en falls back to title_ru")
	eq(en["mode"]["label"], "mode", "no titles: the key")
	eq(en["mode"]["hint"], "", "no descriptions: empty")


func test_defaults_and_enum() -> void:
	var data := SchemaFields.with_defaults(SCHEMA, {"count": 7})
	eq(data["count"], 7, "user value kept")
	eq(data["flag"], true, "missing key from default")
	ok(not data.has("list"), "no default, no key")
	var mode: Dictionary = _by_key("en")["mode"]
	eq(SchemaFields.enum_ok(mode, "c"), true, "value in enum")
	eq(SchemaFields.enum_ok(mode, "z"), false, "value outside enum")
	eq(SchemaFields.enum_ok(_by_key("en")["label"], "z"), true, "not an enum field")


func test_empty_or_broken_schema() -> void:
	eq(SchemaFields.fields({}, "en").size(), 0, "no properties")
	eq(SchemaFields.fields({"properties": []}, "en").size(), 0, "properties not a dictionary")

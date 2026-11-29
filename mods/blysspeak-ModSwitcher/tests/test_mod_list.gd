extends "support.gd"
# UC2, R2.1, R2.2, R2.5, R2.6, R2.8: rows of the list, the game version line, the restart banner condition.

const ModList = preload("../core/mod_list.gd")

const SELF := "blysspeak-ModSwitcher"


func _mod(id: String, mod_name: String, extra: Dictionary = {}) -> Dictionary:
	var m := {"id": id, "name": mod_name, "version": "1.0.0", "authors": ["a"], "description": "", "game_versions": [], "schema": {}, "is_active": true, "is_locked": false}
	m.merge(extra, true)
	return m


func test_rows_sorted_by_name_and_authors_joined() -> void:
	var mods: Array[Dictionary] = [
		_mod("x-Zeta", "zeta"),
		_mod(SELF, "ModSwitcher"),
		_mod("x-Alpha", "Alpha", {"authors": ["Ann", "Bob"]}),
	]
	var rows := ModList.rows(mods, SELF)
	eq(rows.map(func(r: Dictionary) -> String: return r["id"]), ["x-Alpha", SELF, "x-Zeta"], "order by name, case blind")
	eq(rows[0]["author_line"], "Ann, Bob", "authors joined")


func test_settings_and_switch() -> void:
	var mods: Array[Dictionary] = [
		_mod(SELF, "ModSwitcher"),
		_mod("x-Locked", "Locked", {"is_locked": true}),
		_mod("x-Schema", "Schema", {"schema": {"properties": {"on": {"type": "boolean", "default": true}}}}),
		_mod("x-Empty", "Empty", {"schema": {"properties": {}}}),
		_mod("x-Off", "Off", {"is_active": false}),
	]
	var by_id := {}
	for r in ModList.rows(mods, SELF):
		by_id[r["id"]] = r
	eq(by_id[SELF]["switchable"], false, "manager itself")
	eq(by_id["x-Locked"]["switchable"], false, "locked")
	eq(by_id["x-Off"]["switchable"], true, "a mod that is off can be switched")
	eq(by_id["x-Schema"]["has_settings"], true, "non-empty schema")
	eq(by_id["x-Empty"]["has_settings"], false, "empty properties")
	eq(by_id["x-Off"]["has_settings"], false, "no schema")


func test_game_line() -> void:
	eq(ModList.game_line([], "3.0.16"), {"kind": "unknown", "versions": ""}, "none stated")
	eq(ModList.game_line(["3.0.2"], "3.0.16"), {"kind": "match", "versions": "3.0.2"}, "same major.minor")
	eq(ModList.game_line(["2.2.12"], "3.0.16"), {"kind": "mismatch", "versions": "2.2.12"}, "other version")
	eq(ModList.game_line(["2.2.12", "3.0"], "3.0.16"), {"kind": "match", "versions": "2.2.12, 3.0"}, "one of two matches")


func test_differs_from_start() -> void:
	var start := {"a": true, "b": false}
	eq(ModList.differs(start, {"a": true, "b": false}), false, "same")
	eq(ModList.differs(start, {"a": false, "b": false}), true, "one changed")
	eq(ModList.differs(start, {"a": true, "b": false, "c": true}), false, "a new id has no start state")

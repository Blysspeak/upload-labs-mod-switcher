extends RefCounted
# UC2 (specs/mod-switcher.md): the rows of the mod list, built from plain dictionaries so tests need no game.
# One mod in:  {id, name, version, authors: Array, description, game_versions: Array, schema: Dictionary, is_active, is_locked}
# One row out: the same keys plus author_line (authors joined by ", "), has_settings (the schema has properties) and
# switchable (false for the manager itself and for a locked mod: those show "always on").


# The mods of ModLoaderStore.mod_data as the dictionaries rows() takes.
static func from_store(mod_data: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in mod_data:
		var data = mod_data[id] # ModData; untyped so this file loads without Mod Loader in the logic tests
		var manifest = data.manifest
		out.append({
			"id": id,
			"name": manifest.name if manifest != null and manifest.name != "" else id,
			"version": manifest.version_number if manifest != null else "",
			"authors": Array(manifest.authors) if manifest != null else [],
			"description": manifest.description if manifest != null else "",
			"game_versions": Array(manifest.compatible_game_version) if manifest != null else [],
			"schema": manifest.config_schema if manifest != null else {},
			"is_active": data.is_active,
			"is_locked": data.is_locked,
		})
	return out


static func rows(mods: Array[Dictionary], self_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for mod in mods:
		var row := mod.duplicate()
		row["author_line"] = ", ".join(PackedStringArray(mod.get("authors", [])))
		var schema: Dictionary = mod.get("schema", {})
		var props = schema.get("properties", {})
		row["has_settings"] = props is Dictionary and not props.is_empty()
		row["switchable"] = mod["id"] != self_id and not mod.get("is_locked", false)
		out.append(row)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var na: String = String(a["name"]).to_lower()
		var nb: String = String(b["name"]).to_lower()
		return na < nb if na != nb else String(a["id"]) < String(b["id"]))
	return out


# R2.8: the line under the version. kind is "unknown" (no versions stated), "match" (one has the major.minor of the game) or
# "mismatch"; versions is the stated list joined by ", ".
static func game_line(game_versions: Array, current: String) -> Dictionary:
	if game_versions.is_empty():
		return {"kind": "unknown", "versions": ""}
	var want := _major_minor(current)
	var kind := "mismatch"
	for v in game_versions:
		if _major_minor(String(v)) == want:
			kind = "match"
	return {"kind": kind, "versions": ", ".join(PackedStringArray(game_versions))}


static func _major_minor(version: String) -> String:
	var parts := version.strip_edges().split(".")
	return parts[0] + "." + (parts[1] if parts.size() > 1 else "0")


# R2.3: true when some mod is on or off differently from the start of the game. start and now map mod id -> is_active.
static func differs(start: Dictionary, now: Dictionary) -> bool:
	for id in now:
		if start.get(id, now[id]) != now[id]:
			return true
	return false

extends Node
# Dev-only runner of the in-game checks, added by mod_main.gd only when MODSWITCHER_MOD_TEST=1 (tools/test-modswitcher.sh).
# Not packed into the release zip (tools/build-mod.sh leaves dev/ out).
# It runs the files dev/checks/<id>.gd of CHECKS that exist, in that order. Each file is a RefCounted with `func run(hook)` and
# reports through hook.report(name, ok, detail); the names it may report are listed, one per line, in dev/checks/<id>.txt, and
# tools/test-modswitcher.sh fails when a listed name has no PASS line.
# Output: one "MODSWITCHER_TEST PASS|FAIL <name>" line per check and "MODSWITCHER_TEST DONE failed=<bool>" at the end.
# Screenshot mode (MODSWITCHER_SHOT_ID=<id> MODSWITCHER_SHOT_PATH=<png>, a normal window): dev/checks/<id>.gd gets
# `func shot(hook)` to put the scene on the screen, then the viewport is saved to the PNG.

const CHECKS_DIR := "res://mods-unpacked/blysspeak-ModSwitcher/dev/checks"
const CHECKS: Array[String] = ["core", "list", "settings"]
const DEADLINE_SEC := 120.0

var failed := false


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		get_window().size = Vector2i(1920, 1080)
	get_tree().create_timer(DEADLINE_SEC).timeout.connect(func() -> void:
		report("deadline", false, "not finished in %d s" % int(DEADLINE_SEC))
		finish())
	Signals.boot.connect(_on_boot, CONNECT_ONE_SHOT)


func report(check_name: String, ok: bool, detail: String = "") -> void:
	if not ok:
		failed = true
	print("MODSWITCHER_TEST %s %s%s" % ["PASS" if ok else "FAIL", check_name, (" :: " + detail) if detail != "" else ""])


func finish() -> void:
	print("MODSWITCHER_TEST DONE failed=%s" % failed)
	get_tree().quit(1 if failed else 0)


func frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


# A key press and its release, as a keyboard sends them.
func key(keycode: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = keycode
		e.physical_keycode = keycode
		e.pressed = pressed
		Input.parse_input_event(e)
		await frames()


func open_settings() -> void:
	Signals.set_menu.emit(Utils.menu_types.SIDE, Utils.menus.SETTINGS)
	await frames(10)


# The VBoxContainer that runs settings_tab.gd, then its Preferences list (the game has two nodes called SettingsContainer).
func settings_container() -> Node:
	for node: Node in get_tree().root.find_children("Settings", "VBoxContainer", true, false):
		var script: Script = node.get_script()
		if script != null and script.resource_path == "res://scripts/settings_tab.gd":
			return node.get_node_or_null("TabContainer/Preferences/MarginContainer/SettingsContainer")
	return null


func _load_check(id: String) -> RefCounted:
	var path := CHECKS_DIR.path_join(id + ".gd")
	if not ResourceLoader.exists(path):
		return null
	return load(path).new()


func _on_boot() -> void:
	await get_tree().create_timer(3.0).timeout
	var shot_id := OS.get_environment("MODSWITCHER_SHOT_ID")
	if shot_id != "":
		await _shot(shot_id, OS.get_environment("MODSWITCHER_SHOT_PATH"))
		finish()
		return
	for id in CHECKS:
		var check := _load_check(id)
		if check != null:
			await check.run(self)
	finish()


func _shot(id: String, path: String) -> void:
	var check := _load_check(id)
	if check == null or not check.has_method("shot") or path == "":
		report("screenshot", false, "no dev/checks/%s.gd with shot(hook), or no MODSWITCHER_SHOT_PATH" % id)
		return
	await check.shot(self)
	await frames(30)
	var err := get_viewport().get_texture().get_image().save_png(path)
	print("MODSWITCHER_TEST SHOT %s err=%d" % [path, err])
	report("screenshot saved", err == OK, path)

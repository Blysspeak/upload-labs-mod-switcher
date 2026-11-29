extends Node
# Mod Switcher (specs/mod-switcher.md). UC1: the Mods row in Preferences and the one manager window.
# The mod extends no game script (R1.5): the row is added through node_added, the window is a child of the HUD screen layer.
# The window lives in this node: open_window() makes it or brings the one there is, close_window() frees it.

const MOD_DIR := "blysspeak-ModSwitcher"
const TEST_HOOK := "res://mods-unpacked/blysspeak-ModSwitcher/dev/test_hook.gd"

const SettingsRow := preload("ui/settings_row.gd")
const ManagerWindow := preload("ui/manager_window.gd")

var _window: Control
var _start_state: Dictionary = {} # mod id -> is_active at the game start


func _ready() -> void:
	var row := SettingsRow.new()
	row.name = "ModSwitcherSettingsRow"
	row.open_pressed.connect(open_window)
	add_child(row)
	# Opening the settings again (or any other menu) closes the window (R1.3).
	Signals.menu_set.connect(func(_menu: int, _tab: int) -> void: close_window())
	ModLoaderLog.info("ModSwitcher loaded", MOD_DIR)

	# Dev-only: tools/test-modswitcher.sh sets MODSWITCHER_MOD_TEST=1. dev/ is not packed into the release zip.
	if OS.get_environment("MODSWITCHER_MOD_TEST") == "1" and ResourceLoader.exists(TEST_HOOK):
		var hook := Node.new()
		hook.set_script(load(TEST_HOOK))
		hook.name = "ModSwitcherTestHook"
		add_child(hook)


func window() -> Control:
	return _window if is_instance_valid(_window) and not _window.is_queued_for_deletion() else null


# The window is the last child of HUD/Main, so it is drawn over the settings; there is only ever one.
func open_window() -> void:
	var layer: Node = _hud_main()
	if layer == null:
		push_error("ModSwitcher: no HUD/Main, the window is not opened")
		return
	if window() == null:
		# R2.3: is_active of every mod as the game started, taken once, before the first switch can happen.
		if _start_state.is_empty():
			for id: String in ModLoaderStore.mod_data:
				_start_state[id] = ModLoaderStore.mod_data[id].is_active
		_window = ManagerWindow.new()
		_window.name = "ModSwitcherWindow"
		_window.start_state = _start_state
		_window.closed.connect(close_window)
		layer.add_child(_window)
	else:
		layer.move_child(_window, -1)


func close_window() -> void:
	if window() != null:
		_window.queue_free()
	_window = null


func _hud_main() -> Node:
	var hud: Node = get_tree().root.find_child("HUD", true, false)
	return hud.get_node_or_null("Main") if hud != null else null

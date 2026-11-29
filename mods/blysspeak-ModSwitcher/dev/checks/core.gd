extends RefCounted
# UC1 checks (names in core.txt): the Mods row in Preferences, the one manager window, the strings. Run by dev/test_hook.gd.

const I18n := preload("../../core/i18n.gd")

var _hook: Node


func run(hook: Node) -> void:
	_hook = hook
	await hook.open_settings()
	var container: Node = hook.settings_container()
	if container == null:
		for check_name in ["core: the Mods row stands in Preferences after the font or language block", "core: Open shows one manager window, Esc closes it", "core: texts follow the game language"]:
			hook.report(check_name, false, "settings container not found")
		return
	_check_row(container)
	await _check_window(container)
	await _check_mouse_stays()
	await _check_language(container)


func _check_row(container: Node) -> void:
	var anchor: Node = container.get_node_or_null("BlyssFont")
	if anchor == null:
		anchor = container.get_node_or_null("Language")
	var row: Control = container.get_node_or_null("ModSwitcherRow")
	var expected := -1
	if anchor != null:
		expected = anchor.get_index() + 1
		while String(container.get_child(expected).name).begins_with("Operator"):
			expected += 1
	var label: Label = row.get_node_or_null("Label") if row != null else null
	var ok: bool = row != null and row.get_index() == expected and row.custom_minimum_size.y == 64 and label != null and label.get_theme_font_size("font_size") == 32
	var detail := "anchor=%s row=%s expected=%d before=%s" % [anchor.name if anchor != null else "none", row.get_index() if row != null else "none", expected, container.get_child(expected - 1).name if expected > 0 else "-"]
	_hook.report("core: the Mods row stands in Preferences after the font or language block", ok, detail)


func _check_window(container: Node) -> void:
	var mod: Node = _hook.get_parent()
	var open: Button = container.get_node("ModSwitcherRow/Open")
	open.pressed.emit()
	await _hook.frames(3)
	var w: Control = mod.window()
	var layer: Node = w.get_parent() if w != null else null
	var on_top: bool = w != null and layer.name == "Main" and layer.get_parent().name == "HUD" and w.get_index() == layer.get_child_count() - 1
	open.pressed.emit()
	await _hook.frames(3)
	var one: bool = mod.window() == w and layer.find_children("ModSwitcherWindow", "", false, false).size() == 1
	await _hook.key(KEY_ESCAPE)
	await _hook.frames(3)
	var esc_closed: bool = mod.window() == null and not is_instance_valid(w)
	var settings_still: bool = _hook.settings_container() != null and (_hook.settings_container() as Control).is_visible_in_tree()
	open.pressed.emit()
	await _hook.frames(3)
	var w2: Control = mod.window()
	w2.get_node("Column/Head/Close").pressed.emit()
	await _hook.frames(3)
	var cross_closed: bool = mod.window() == null
	open.pressed.emit()
	await _hook.frames(3)
	await _hook.open_settings()
	var reopen_closed: bool = mod.window() == null
	_hook.report("core: Open shows one manager window, Esc closes it", on_top and one and esc_closed and settings_still and cross_closed and reopen_closed,
		"on_top=%s one=%s esc=%s settings_still=%s cross=%s reopen=%s" % [on_top, one, esc_closed, settings_still, cross_closed, reopen_closed])


# A real mouse over the window: the press and the wheel go to the window, not to the desktop under it (camera_2d.gd closes
# the menu on any unhandled LMB press and zooms on the wheel). Events go through Viewport.push_input, as the windowing system sends them.
func _check_mouse_stays() -> void:
	var mod: Node = _hook.get_parent()
	mod.open_window()
	await _hook.frames(3)
	var w: Control = mod.window()
	var card: Control = w.get_node("Column/Body/CardScroll")
	# Screen pixels: the HUD layer has its own scale (the UI size setting), so canvas coordinates are not viewport ones.
	var pos: Vector2 = card.get_global_transform_with_canvas() * Vector2(card.size.x * 0.5, card.size.y - 40)
	var camera: Camera2D = _hook.get_tree().root.find_child("Camera2D", true, false)
	var zoom_before: Vector2 = camera.zoom
	var menu_events: Array = []
	var spy := func(menu: int, tab: int) -> void: menu_events.append([menu, tab, Engine.get_process_frames()])
	Signals.menu_set.connect(spy)
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	_hook.get_viewport().push_input(motion)
	await _hook.frames(3)
	var hovered: Control = _hook.get_viewport().gui_get_hovered_control()
	var focus: Control = _hook.get_viewport().gui_get_focus_owner()
	for pressed in [true, false]:
		var wheel := InputEventMouseButton.new()
		wheel.button_index = MOUSE_BUTTON_WHEEL_UP
		wheel.pressed = pressed
		wheel.factor = 1.0
		wheel.position = pos
		wheel.global_position = pos
		_hook.get_viewport().push_input(wheel)
	await _hook.frames(20)
	var zoom_same: bool = camera.zoom.is_equal_approx(zoom_before)
	var open_after_wheel: bool = is_instance_valid(w) and mod.window() == w
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		click.position = pos
		click.global_position = pos
		_hook.get_viewport().push_input(click)
		await _hook.frames(2)
	await _hook.frames(3)
	var still_open: bool = is_instance_valid(w) and mod.window() == w
	if not still_open:
		Signals.menu_set.disconnect(spy)
		_hook.report("core: a click and the wheel over the window stay in the window", false, "zoom %s -> %s, open after wheel=%s, open after click=false, menu_set=%s hovered=%s focus=%s window_rect=%s pos=%s" % [zoom_before, camera.zoom, open_after_wheel, menu_events, hovered.get_path() if hovered != null else "none", focus.get_path() if focus != null else "none", w.get_global_rect() if is_instance_valid(w) else "freed", pos])
		return
	# A press and release on a row of the list, as the player picks another mod.
	var list: Control = w.get_node("Column/Body/ListScroll/List")
	var row: Control = list.get_child(list.get_child_count() - 1)
	var row_pos: Vector2 = row.get_global_transform_with_canvas() * (row.size * 0.5)
	# Picking a row rebuilds the list, so the row node is freed by the time we look: keep its name.
	var row_name: StringName = row.name
	for pressed in [true, false]:
		var pick := InputEventMouseButton.new()
		pick.button_index = MOUSE_BUTTON_LEFT
		pick.pressed = pressed
		pick.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		pick.position = row_pos
		pick.global_position = row_pos
		_hook.get_viewport().push_input(pick)
		await _hook.frames(2)
	await _hook.frames(3)
	Signals.menu_set.disconnect(spy)
	var row_ok: bool = is_instance_valid(w) and mod.window() == w and "Row_" + w.picked() == row_name
	still_open = still_open and row_ok
	mod.close_window()
	await _hook.frames(2)
	_hook.report("core: a click and the wheel over the window stay in the window", zoom_same and still_open,
		"zoom %s -> %s, window open after clicks=%s (row picked=%s)" % [zoom_before, camera.zoom, still_open, row_ok])


func _check_language(container: Node) -> void:
	var mod: Node = _hook.get_parent()
	var before := TranslationServer.get_locale()
	var label: Label = container.get_node("ModSwitcherRow/Label")
	var open: Button = container.get_node("ModSwitcherRow/Open")
	open.pressed.emit()
	await _hook.frames(3)
	var title: Label = mod.window().get_node("Column/Head/Title")
	TranslationServer.set_locale("en")
	await _hook.frames(2)
	var en_ok: bool = label.text == "Mods" and open.text == "Open" and title.text == "Mod Switcher"
	TranslationServer.set_locale("ru")
	await _hook.frames(2)
	var ru_ok: bool = label.text == "Моды" and open.text == "Открыть" and title.text == "Переключатель модов"
	TranslationServer.set_locale(before)
	await _hook.frames(2)
	var off: bool = label.auto_translate_mode == Node.AUTO_TRANSLATE_MODE_DISABLED and open.auto_translate_mode == Node.AUTO_TRANSLATE_MODE_DISABLED and title.auto_translate_mode == Node.AUTO_TRANSLATE_MODE_DISABLED
	mod.close_window()
	await _hook.frames(2)
	_hook.report("core: texts follow the game language", en_ok and ru_ok and off, "en=%s ru=%s auto_translate_off=%s" % [en_ok, ru_ok, off])


# Screenshot scene: the settings with the manager window open over them.
func shot(hook: Node) -> void:
	await hook.open_settings()
	hook.get_parent().open_window()
	await hook.frames(5)

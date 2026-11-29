extends RefCounted
# UC2 checks (names in list.txt): the list of mods, the card, the icon, the game version line, switching and the banner.
# Run by dev/test_hook.gd after core.gd, with ModSwitcher, Operator and the fixture mod on.

const ModIcon := preload("../../core/mod_icon.gd")

const FIXTURE := "blysspeak-SwitcherFixture"
const OPERATOR := "blysspeak-Operator"
const SELF := "blysspeak-ModSwitcher"

var _hook: Node
var _w: Control


func run(hook: Node) -> void:
	_hook = hook
	var mod: Node = hook.get_parent()
	await hook.open_settings()
	mod.open_window()
	await hook.frames(3)
	_w = mod.window()
	if _w == null:
		for check_name in _names():
			hook.report(check_name, false, "window did not open")
		return
	await _check_list_and_card()
	await _check_icons()
	await _check_game_line()
	await _check_switch()
	await _check_self_locked()
	mod.close_window()
	await hook.frames(2)


func _names() -> Array[String]:
	return [
		"list: every loaded mod has a row, picking it shows its card with version, author and description",
		"list: the fixture mod shows its icon.png, a mod without one shows the letter placeholder",
		"list: a mod made for another game version shows the yellow game line with the current version",
		"list: switching a mod off writes is_active false to the profile and shows the restart banner, switching back hides it",
		"list: the manager row cannot be switched off",
	]


func _card(node_name: String) -> Node:
	return _w.get_node("Column/Body/CardScroll/Card").find_child(node_name, true, false)


func _row(id: String) -> Control:
	return _w.get_node_or_null("Column/Body/ListScroll/List/Row_" + id)


func _click_row(id: String) -> void:
	var row := _row(id)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	row.gui_input.emit(e)
	await _hook.frames(3)


func _check_list_and_card() -> void:
	var missing: Array[String] = []
	for id: String in ModLoaderStore.mod_data:
		if _row(id) == null:
			missing.append(id)
	var first: Control = _w.get_node("Column/Body/ListScroll/List").get_child(0)
	var first_picked: bool = first.name == "Row_" + _w.picked()
	await _click_row(FIXTURE)
	var manifest: ModManifest = ModLoaderStore.mod_data[FIXTURE].manifest
	var name_ok: bool = _card("Name").text == "SwitcherFixture"
	var version_ok: bool = String(_card("Version").text).ends_with("1.2.3")
	var author_ok: bool = String(_card("Author").text).ends_with("blysspeak, fixture")
	var desc_ok: bool = _card("Description").text == manifest.description and "\n" in String(_card("Description").text)
	_hook.report(_names()[0], missing.is_empty() and first_picked and _w.picked() == FIXTURE and name_ok and version_ok and author_ok and desc_ok,
		"missing=%s first_picked=%s picked=%s name=%s version=%s author=%s desc=%s" % [missing, first_picked, _w.picked(), name_ok, version_ok, author_ok, desc_ok])


func _check_icons() -> void:
	var card_icon: TextureRect = _card("Icon")
	var fixture_icon: bool = card_icon != null and card_icon.texture != null and card_icon.texture.get_width() == 256 and _row(FIXTURE).find_child("Icon", true, false) != null
	# A mod with no icon.png in its folder: its row has the letter square.
	var without := ""
	for id: String in ModLoaderStore.mod_data:
		if not FileAccess.file_exists(ModIcon.path(id)):
			without = id
			break
	var placeholder_ok := false
	if without != "":
		var square: Node = _row(without).find_child("Placeholder", true, false)
		var mod_name: String = ModLoaderStore.mod_data[without].manifest.name
		placeholder_ok = square != null and square.get_node("Letter").text == mod_name.substr(0, 1).to_upper()
	_hook.report(_names()[1], fixture_icon and placeholder_ok, "fixture_icon=%s without_icon=%s placeholder=%s" % [fixture_icon, without, placeholder_ok])


func _check_game_line() -> void:
	var line: Label = _card("Game")
	var current := str(ProjectSettings.get_setting("application/config/version"))
	var yellow: bool = line.get_theme_color("font_color") == _w.YELLOW
	var fixture_text: String = line.text # the card is rebuilt on the next pick, this label goes with it
	var text_ok: bool = "2.2.12" in fixture_text and current in fixture_text
	await _click_row(SELF)
	var own: Label = _card("Game")
	var own_ok: bool = own.get_theme_color("font_color") != _w.YELLOW and not (", " in own.text)
	_hook.report(_names()[2], yellow and text_ok and own_ok, "fixture: %s yellow=%s; manager: %s" % [fixture_text, yellow, own.text])


func _check_switch() -> void:
	await _click_row(OPERATOR)
	var banner: Control = _w.get_node("Column/Banner")
	var banner_before: bool = banner.visible
	var mod: Node = _hook.get_parent()
	# A real mouse press and release on the switch, as the player flips it (Operator makes buttons fire on the press).
	await _mouse_click(_card("Switch"))
	var open_after_off: bool = is_instance_valid(_w) and mod.window() == _w
	var off_store: bool = not ModLoaderStore.mod_data[OPERATOR].is_active
	var off_file: bool = _profile_active(OPERATOR) == false
	var banner_on: bool = banner.visible and _w.get_node("Column/Banner").find_child("Restart", true, false).visible
	var row_state: String = _row(OPERATOR).find_child("State", true, false).text
	await _mouse_click(_card("Switch"))
	var open_after_on: bool = is_instance_valid(_w) and mod.window() == _w
	var back_file: bool = _profile_active(OPERATOR) == true
	var banner_off: bool = not banner.visible
	_hook.report(_names()[3], not banner_before and off_store and off_file and banner_on and row_state in ["выключен", "off"] and back_file and banner_off and open_after_off and open_after_on,
		"banner_before=%s off_store=%s off_file=%s banner_on=%s row_state=%s back_file=%s banner_off=%s open_after_off=%s open_after_on=%s" % [banner_before, off_store, off_file, banner_on, row_state, back_file, banner_off, open_after_off, open_after_on])


func _mouse_click(target: Control) -> void:
	if target == null:
		return
	var pos: Vector2 = target.get_global_transform_with_canvas() * (target.size * 0.5)
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	_hook.get_viewport().push_input(motion)
	await _hook.frames(2)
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


func _check_self_locked() -> void:
	await _click_row(SELF)
	var no_switch: bool = _card("Switch") == null and _card("Locked") != null
	_hook.report(_names()[4], no_switch, "switch=%s locked=%s" % [_card("Switch"), _card("Locked")])


# is_active of the mod in the current profile as it is on disk.
func _profile_active(id: String) -> Variant:
	var json = JSON.parse_string(FileAccess.get_file_as_string("user://mod_user_profiles.json"))
	if not (json is Dictionary):
		return null
	var profile: Dictionary = json["profiles"][json["current_profile"]]
	return profile["mod_list"].get(id, {}).get("is_active")


# Screenshot scene: the window with the fixture mod picked.
func shot(hook: Node) -> void:
	await hook.open_settings()
	hook.get_parent().open_window()
	await hook.frames(5)
	hook.get_parent().window().pick(FIXTURE)

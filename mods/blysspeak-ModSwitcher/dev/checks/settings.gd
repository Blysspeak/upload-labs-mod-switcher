extends RefCounted
# UC3 checks (names in settings.txt): the settings of the fixture mod in its card, saving, refusing, defaults.
# Run by dev/test_hook.gd after list.gd, with ModSwitcher, Operator and the fixture mod on.

const FIXTURE := "blysspeak-SwitcherFixture"
const KEYS: Array[String] = ["flag", "count", "speed", "free", "mode", "label", "nested"]
const KINDS := {"flag": "CheckButton", "count": "HBoxContainer", "speed": "HBoxContainer", "free": "SpinBox", "mode": "OptionButton", "label": "LineEdit", "nested": "Label"}

var _hook: Node
var _w: Control


func run(hook: Node) -> void:
	_hook = hook
	var mod: Node = hook.get_parent()
	await hook.open_settings()
	mod.open_window()
	await hook.frames(3)
	_w = mod.window()
	_w.pick(FIXTURE)
	await hook.frames(3)
	await _check_controls()
	await _check_change()
	await _check_invalid()
	await _check_defaults()
	await _check_operator()
	mod.close_window()
	await hook.frames(2)


func _card() -> Node:
	return _w.get_node("Column/Body/CardScroll/Card")


func _field(key: String) -> Node:
	return _card().get_node_or_null("Field_" + key)


func _control(key: String) -> Node:
	var f := _field(key)
	return f.get_node("Line/Control") if f != null else null


func _fixture() -> Node:
	return ModLoader.get_node_or_null(FIXTURE)


func _user_file() -> Dictionary:
	var json = JSON.parse_string(FileAccess.get_file_as_string("user://mod_configs/%s/user.json" % FIXTURE))
	return json if json is Dictionary else {}


func _check_controls() -> void:
	var before := TranslationServer.get_locale()
	TranslationServer.set_locale("ru")
	_w.reload()
	await _hook.frames(3)
	var order: Array = []
	for c in _card().get_children():
		if String(c.name).begins_with("Field_"):
			order.append(String(c.name).trim_prefix("Field_"))
	var kinds_ok := true
	var bad := ""
	for key in KEYS:
		var c := _control(key)
		if c == null or c.get_class() != KINDS[key]:
			kinds_ok = false
			bad += " %s=%s" % [key, c.get_class() if c != null else "none"]
	var ru_label: String = _field("flag").get_node("Line/Label").text
	var ru_hint: String = _field("flag").get_node("Hint").text
	var fallback: String = _field("speed").get_node("Line/Label").text
	var slider: HSlider = _control("count").get_node("Slider")
	var values_ok: bool = (_control("flag") as CheckButton).button_pressed == true and slider.value == 5 and (_control("mode") as OptionButton).get_item_text((_control("mode") as OptionButton).selected) == "b" and (_control("label") as LineEdit).text == "hi"
	TranslationServer.set_locale(before)
	_w.reload()
	await _hook.frames(3)
	var ok: bool = order == Array(KEYS) and kinds_ok and ru_label == "Флаг" and ru_hint == "Переключатель" and fallback == "Speed" and values_ok
	_hook.report("settings: the test mod's schema shows one control per property", ok,
		"order=%s kinds_ok=%s%s ru_label=%s ru_hint=%s fallback=%s values=%s" % [order, kinds_ok, bad, ru_label, ru_hint, fallback, values_ok])


func _check_change() -> void:
	var fixture := _fixture()
	var changes_before: int = fixture.changes if fixture != null else -1
	var slider: HSlider = _control("count").get_node("Slider")
	slider.value = 8
	await _hook.frames(3)
	var current: ModConfig = ModLoaderConfig.get_current_config(FIXTURE)
	var file := _user_file()
	var saved: bool = file.get("count", -1) == 8.0 and file.get("flag", null) == true
	var made_current: bool = current != null and current.name == "user" and current.data.get("count") == 8
	var reached: bool = fixture != null and fixture.changes == changes_before + 1 and fixture.last_config_data.get("count") == 8
	var shown: bool = (_control("count").get_node("Value") as Label).text == "8"
	_hook.report("settings: a change is saved to the user config, made current and current_config_changed fires", saved and made_current and reached and shown,
		"saved=%s file=%s current=%s reached=%s shown=%s" % [saved, file, current.name if current != null else "none", reached, shown])


func _check_invalid() -> void:
	var edit: LineEdit = _control("label")
	edit.text = "far too long"
	edit.text_submitted.emit(edit.text)
	await _hook.frames(3)
	var error: Label = _field("label").get_node("Error")
	var back: bool = edit.text == "hi"
	var shown: bool = error.visible and error.text != ""
	var not_saved: bool = _user_file().get("label", "") == "hi"
	_hook.report("settings: an invalid value is refused and the field goes back", back and shown and not_saved,
		"text=%s error=%s saved_label=%s" % [edit.text, error.text, _user_file().get("label", "-")])


func _check_defaults() -> void:
	(_control("flag") as CheckButton).button_pressed = false
	await _hook.frames(2)
	var changed: bool = _user_file().get("flag", true) == false
	(_card().get_node("Defaults") as Button).pressed.emit()
	await _hook.frames(3)
	var file := _user_file()
	var back: bool = file.get("flag") == true and file.get("count") == 5.0 and file.get("mode") == "b" and file.get("label") == "hi"
	var redrawn: bool = (_control("flag") as CheckButton).button_pressed and (_control("count").get_node("Slider") as HSlider).value == 5
	_hook.report("settings: Defaults writes the schema defaults", changed and back and redrawn, "changed=%s file=%s redrawn=%s" % [changed, file, redrawn])


# R4.1: Operator in the manager, six switches titled from title_ru, rts off brings the vanilla tools back and on hides them.
func _check_operator() -> void:
	var check_name := "settings: Operator shows six switches with Russian titles, flipping rts brings the vanilla tools back"
	var before := TranslationServer.get_locale()
	TranslationServer.set_locale("ru")
	_w.pick("blysspeak-Operator")
	await _hook.frames(3)
	var ids: Array[String] = ["rts", "ratios", "add_menu", "wires", "press", "upgrade"]
	var switches := 0
	for id in ids:
		if _control(id) is CheckButton:
			switches += 1
	var title: String = _field("rts").get_node("Line/Label").text if _field("rts") != null else ""
	var hint_ok: bool = _field("rts") != null and _field("rts").get_node_or_null("Hint") != null
	var bar: Node = _hook.get_tree().root.find_child("ToolsBar", true, false)
	var cursor: BaseButton = bar.get_node_or_null("Tools/Cursor") if bar != null else null
	(_control("rts") as CheckButton).button_pressed = false
	await _hook.frames(3)
	var back: bool = cursor != null and cursor.visible
	(_control("rts") as CheckButton).button_pressed = true
	await _hook.frames(3)
	var hidden: bool = cursor != null and not cursor.visible
	TranslationServer.set_locale(before)
	_hook.report(check_name, switches == 6 and title == "Управление как в стратегиях" and hint_ok and back and hidden,
		"switches=%d title=%s hint=%s tools_back=%s hidden_again=%s" % [switches, title, hint_ok, back, hidden])


# Screenshot scene: the card of the fixture mod scrolled to its settings.
func shot(hook: Node) -> void:
	await hook.open_settings()
	hook.get_parent().open_window()
	await hook.frames(5)
	var w: Control = hook.get_parent().window()
	w.pick(FIXTURE)
	await hook.frames(10)
	var scroll: ScrollContainer = w.get_node("Column/Body/CardScroll")
	scroll.scroll_vertical = int(scroll.get_node("Card/SettingsTitle").position.y) - 20

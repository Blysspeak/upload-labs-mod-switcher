extends PanelContainer
# UC1-UC3 (specs/mod-switcher.md): the manager window, a child of the HUD screen layer over the settings.
# Head: the title and the close button. Body: the list of mods on the left (R2.1) and the card of the picked mod on the right
# (R2.6-R2.8). Foot: the restart banner (R2.3, R2.4), shown while the mods are on or off differently from the game start.
# Esc or the close button sends closed; mod_main.gd frees the window. Esc is swallowed on press and on release, so the game
# does not close its menu with the same key.
# The data comes from Mod Loader every time the window is built: ModLoaderStore.mod_data for the mods, the profile through
# ModLoaderUserProfile for switching (R2.2). start_state (mod id -> is_active at the game start) is owned by mod_main.gd.

signal closed

const I18n := preload("../core/i18n.gd")
const ModList := preload("../core/mod_list.gd")
const ModIcon := preload("../core/mod_icon.gd")
const SchemaFields := preload("../core/schema_fields.gd")

const SELF_ID := "blysspeak-ModSwitcher"
const USER_CONFIG := "user" # ADR-0002: the config the manager writes
const ORANGE := Color("ff8500")
const YELLOW := Color("e8c547")
const BACK := Color("151a25")
const PANEL := Color("1b2130")
const ROW_PICKED := Color("262f42")
const LINE := Color("2c3446")
const TEXT := Color("dfe6f3")
const DIM := Color("8a94a8")
const MARGIN := 0.12 # share of the screen left free on every side
const LIST_WIDTH := 560
const LIST_ICON := 64
const CARD_ICON := 256

var start_state: Dictionary = {}

var _rows: Array[Dictionary] = []
var _picked := ""
var _title: Label
var _list: VBoxContainer
var _card: VBoxContainer
var _banner: PanelContainer
var _banner_text: Label
var _restart: Button
var _swallow_esc := false


func _ready() -> void:
	anchor_left = MARGIN
	anchor_top = MARGIN
	anchor_right = 1.0 - MARGIN
	anchor_bottom = 1.0 - MARGIN
	mouse_filter = Control.MOUSE_FILTER_STOP
	# camera_2d.gd zooms and pans by polling the wheel and arrow actions in _process, past the GUI, unless some control has
	# the focus: the window keeps the focus while it is open (a LineEdit of a setting may hold it instead).
	focus_mode = Control.FOCUS_ALL
	add_theme_stylebox_override("panel", box(BACK, LINE, 10, 1, 20, 16, true))
	_build()
	reload()


func _process(_delta: float) -> void:
	if get_viewport().gui_get_focus_owner() == null:
		grab_focus()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_instance_valid(_title):
		reload()


# Godot passes a wheel event up past MOUSE_FILTER_STOP (so outer scroll containers can scroll), and an unaccepted one ends in
# camera_2d.gd handle_unhandled_input, which zooms the desktop under the window. The scroll lists inside get it first.
func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
		accept_event()


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or (event as InputEventKey).keycode != KEY_ESCAPE:
		return
	if event.pressed:
		_swallow_esc = true
		get_viewport().set_input_as_handled()
		closed.emit()
	elif _swallow_esc:
		_swallow_esc = false
		get_viewport().set_input_as_handled()


func picked() -> String:
	return _picked


# Rebuild the list and the card from Mod Loader (after a switch, a language change, a pick).
func reload() -> void:
	_rows = ModList.rows(ModList.from_store(ModLoaderStore.mod_data), SELF_ID)
	if _picked == "" or not _rows.any(func(r: Dictionary) -> bool: return r["id"] == _picked):
		_picked = _rows[0]["id"] if not _rows.is_empty() else ""
	_title.text = I18n.t("window_title")
	_build_list()
	_build_card()
	_update_banner()


func pick(mod_id: String) -> void:
	_picked = mod_id
	_build_list()
	_build_card()


func _build() -> void:
	var column := VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override("separation", 12)
	add_child(column)

	var head := HBoxContainer.new()
	head.name = "Head"
	column.add_child(head)
	_title = label(44, ORANGE)
	_title.name = "Title"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	var close := Button.new()
	close.name = "Close"
	close.text = "x"
	close.flat = true
	close.focus_mode = Control.FOCUS_NONE
	close.custom_minimum_size = Vector2(56, 56)
	close.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	close.add_theme_font_size_override("font_size", 36)
	close.add_theme_color_override("font_color", DIM)
	close.add_theme_color_override("font_hover_color", TEXT)
	close.add_theme_stylebox_override("hover", box(Color("222a3a"), Color("222a3a"), 5))
	close.pressed.connect(func() -> void: closed.emit())
	head.add_child(close)

	var body := HSplitContainer.new()
	body.name = "Body"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.split_offset = LIST_WIDTH
	column.add_child(body)
	var list_scroll := ScrollContainer.new()
	list_scroll.name = "ListScroll"
	list_scroll.custom_minimum_size = Vector2(LIST_WIDTH, 0)
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(list_scroll)
	_list = VBoxContainer.new()
	_list.name = "List"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	list_scroll.add_child(_list)
	var card_scroll := ScrollContainer.new()
	card_scroll.name = "CardScroll"
	card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card_scroll.add_theme_stylebox_override("panel", box(PANEL, PANEL, 8, 0, 20, 16))
	body.add_child(card_scroll)
	_card = VBoxContainer.new()
	_card.name = "Card"
	_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card.add_theme_constant_override("separation", 10)
	card_scroll.add_child(_card)

	_banner = PanelContainer.new()
	_banner.name = "Banner"
	_banner.add_theme_stylebox_override("panel", box(Color("2a2214"), ORANGE, 6, 1, 16, 8))
	column.add_child(_banner)
	var banner_row := HBoxContainer.new()
	_banner.add_child(banner_row)
	_banner_text = label(30, TEXT)
	_banner_text.name = "Text"
	_banner_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_banner_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner_row.add_child(_banner_text)
	_restart = Button.new()
	_restart.name = "Restart"
	_restart.focus_mode = Control.FOCUS_NONE
	_restart.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_restart.add_theme_font_size_override("font_size", 30)
	_restart.pressed.connect(_on_restart)
	banner_row.add_child(_restart)


func _build_list() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for row in _rows:
		var id: String = row["id"]
		var item := PanelContainer.new()
		item.name = "Row_" + id.validate_node_name()
		item.mouse_filter = Control.MOUSE_FILTER_STOP
		item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var fill := ROW_PICKED if id == _picked else Color(0, 0, 0, 0)
		item.add_theme_stylebox_override("panel", box(fill, fill, 6, 0, 10, 6))
		item.gui_input.connect(_on_row_input.bind(id))
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_theme_constant_override("separation", 12)
		item.add_child(line)
		line.add_child(ModIcon.node(id, row["name"], LIST_ICON))
		var texts := VBoxContainer.new()
		texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
		texts.add_theme_constant_override("separation", 0)
		line.add_child(texts)
		var name_label := label(32, TEXT)
		name_label.name = "Name"
		name_label.text = row["name"]
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.custom_minimum_size = Vector2(LIST_WIDTH - LIST_ICON - 60, 0)
		texts.add_child(name_label)
		var state := label(24, ORANGE if row["is_active"] else DIM)
		state.name = "State"
		state.text = I18n.t("mod_on" if row["is_active"] else "mod_off")
		texts.add_child(state)
		_list.add_child(item)


func _build_card() -> void:
	for c in _card.get_children():
		_card.remove_child(c)
		c.queue_free()
	var row := _row(_picked)
	if row.is_empty():
		return
	var top := HBoxContainer.new()
	top.name = "Top"
	top.add_theme_constant_override("separation", 20)
	_card.add_child(top)
	top.add_child(ModIcon.node(row["id"], row["name"], CARD_ICON))
	var info := VBoxContainer.new()
	info.name = "Info"
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 6)
	top.add_child(info)

	var name_label := label(44, ORANGE)
	name_label.name = "Name"
	name_label.text = row["name"]
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(name_label)
	var version := label(30, TEXT)
	version.name = "Version"
	version.text = I18n.t("mod_version") % row["version"]
	info.add_child(version)
	info.add_child(_game_label(row["game_versions"]))
	var author := label(30, DIM)
	author.name = "Author"
	author.text = I18n.t("mod_author") % row["author_line"]
	author.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(author)
	info.add_child(_switch(row))

	var description := label(28, TEXT)
	description.name = "Description"
	description.text = row["description"]
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card.add_child(description)
	_card.add_child(HSeparator.new())
	_build_settings(row)


# R2.8: "For game <versions>", yellow with "you have <current>" when no version matches the game by major.minor.
func _game_label(game_versions: Array) -> Label:
	var current := str(ProjectSettings.get_setting("application/config/version", ""))
	var line := ModList.game_line(game_versions, current)
	var l := label(30, DIM)
	l.name = "Game"
	match line["kind"]:
		"unknown":
			l.text = I18n.t("mod_game_unknown")
		"match":
			l.text = I18n.t("mod_game") % line["versions"]
		_:
			l.text = "%s, %s" % [I18n.t("mod_game") % line["versions"], I18n.t("mod_game_mismatch") % current]
			l.add_theme_color_override("font_color", YELLOW)
	return l


# R2.2: the switch of is_active, or "always on" for the manager itself and for a locked mod.
func _switch(row: Dictionary) -> Control:
	if not row["switchable"]:
		var locked := label(30, DIM)
		locked.name = "Locked"
		locked.text = I18n.t("mod_locked")
		return locked
	var check := CheckButton.new()
	check.name = "Switch"
	check.focus_mode = Control.FOCUS_NONE
	check.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	check.add_theme_font_size_override("font_size", 30)
	check.text = I18n.t("mod_on" if row["is_active"] else "mod_off")
	check.button_pressed = row["is_active"]
	check.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	check.toggled.connect(_on_switch.bind(row["id"], check))
	return check


# UC3: one control per property of config_schema, in the order of the schema (R3.1), labels by the game language (R3.2),
# values from the current config (R3.3). A mod with no schema, or one whose configs Mod Loader did not load (a mod that is
# off), says it has no settings (R2.5, R2.6).
func _build_settings(row: Dictionary) -> void:
	var data = ModLoaderStore.mod_data[row["id"]]
	if not row["has_settings"] or data.current_config == null:
		var none := label(30, DIM)
		none.name = "NoSettings"
		none.text = I18n.t("mod_no_settings")
		_card.add_child(none)
		return
	var head := label(36, ORANGE)
	head.name = "SettingsTitle"
	head.text = I18n.t("mod_settings")
	_card.add_child(head)
	var schema: Dictionary = row["schema"]
	var values := SchemaFields.with_defaults(schema, data.current_config.data)
	for field in SchemaFields.fields(schema, TranslationServer.get_locale()):
		_card.add_child(_field_box(row["id"], field, values.get(field["key"])))
	var reset := Button.new()
	reset.name = "Defaults"
	reset.focus_mode = Control.FOCUS_NONE
	reset.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	reset.add_theme_font_size_override("font_size", 28)
	reset.text = I18n.t("settings_reset")
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	reset.pressed.connect(_on_defaults.bind(row["id"]))
	_card.add_child(reset)


# One field: the label and the control on one line, the hint and the error line under them. Named Field_<key>; the control
# is "Line/Control" (for a slider, an HBox with "Slider" and "Value").
func _field_box(mod_id: String, field: Dictionary, value: Variant) -> Control:
	var box_node := VBoxContainer.new()
	box_node.name = "Field_" + String(field["key"]).validate_node_name()
	box_node.add_theme_constant_override("separation", 2)
	var line := HBoxContainer.new()
	line.name = "Line"
	line.custom_minimum_size = Vector2(0, 64)
	box_node.add_child(line)
	var title := label(32, TEXT)
	title.name = "Label"
	title.text = field["label"]
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(title)
	var error := label(24, YELLOW)
	error.name = "Error"
	error.visible = false
	var control := _control(mod_id, field, value, error)
	control.name = "Control"
	line.add_child(control)
	if field["hint"] != "":
		var hint := label(24, DIM)
		hint.name = "Hint"
		hint.text = field["hint"]
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box_node.add_child(hint)
	box_node.add_child(error)
	return box_node


# The control of a field by kind (schema_fields.gd). Every change goes through _apply_value; when it is refused the control
# goes back to the value it had, without sending its signal again.
func _control(mod_id: String, field: Dictionary, value: Variant, error: Label) -> Control:
	match field["kind"]:
		"bool":
			var check := CheckButton.new()
			check.focus_mode = Control.FOCUS_NONE
			check.button_pressed = bool(value)
			check.toggled.connect(func(on: bool) -> void:
				if not _apply_value(mod_id, field, on, error):
					check.set_pressed_no_signal(not on))
			return check
		"slider":
			var holder := HBoxContainer.new()
			var slider := HSlider.new()
			slider.name = "Slider"
			slider.focus_mode = Control.FOCUS_NONE
			slider.custom_minimum_size = Vector2(320, 0)
			slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			slider.min_value = float(field["min"])
			slider.max_value = float(field["max"])
			slider.step = float(field["step"])
			slider.value = float(value) if value != null else slider.min_value
			holder.add_child(slider)
			var shown := label(30, TEXT)
			shown.name = "Value"
			shown.custom_minimum_size = Vector2(90, 0)
			shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			shown.text = _number_text(slider.value, field)
			holder.add_child(shown)
			var last := [slider.value]
			slider.value_changed.connect(func(v: float) -> void:
				if _apply_value(mod_id, field, v, error):
					last[0] = v
				else:
					slider.set_value_no_signal(last[0])
				shown.text = _number_text(slider.value, field))
			return holder
		"spin":
			var spin := SpinBox.new()
			spin.step = float(field["step"])
			spin.min_value = float(field["min"]) if field["min"] != null else -1.0e9
			spin.max_value = float(field["max"]) if field["max"] != null else 1.0e9
			spin.value = float(value) if value != null else 0.0
			spin.custom_minimum_size = Vector2(220, 0)
			var last := [spin.value]
			spin.value_changed.connect(func(v: float) -> void:
				if _apply_value(mod_id, field, v, error):
					last[0] = v
				else:
					spin.set_value_no_signal(last[0]))
			return spin
		"enum":
			var opt := OptionButton.new()
			opt.focus_mode = Control.FOCUS_NONE
			opt.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			opt.add_theme_font_size_override("font_size", 28)
			for o in field["options"]:
				opt.add_item(str(o))
			opt.selected = field["options"].find(value)
			var last := [opt.selected]
			opt.item_selected.connect(func(i: int) -> void:
				if _apply_value(mod_id, field, field["options"][i], error):
					last[0] = i
				else:
					opt.select(last[0]))
			return opt
		"text":
			var edit := LineEdit.new()
			edit.custom_minimum_size = Vector2(320, 0)
			edit.add_theme_font_size_override("font_size", 28)
			edit.text = str(value) if value != null else ""
			var last := [edit.text]
			var commit := func(text: String) -> void:
				if text == last[0]:
					return
				if _apply_value(mod_id, field, text, error):
					last[0] = text
				else:
					edit.text = last[0]
			edit.text_submitted.connect(commit)
			edit.focus_exited.connect(func() -> void: commit.call(edit.text))
			return edit
	var other := label(28, DIM)
	other.text = I18n.t("settings_unsupported")
	return other


func _number_text(v: float, field: Dictionary) -> String:
	return str(int(v)) if field["is_int"] else String.num(v, 2)


# R3.4: the new data are the current values with this one changed; enum is checked here (the validator of Mod Loader skips
# it), the rest by the schema. Refused: the error line says why and false comes back. Accepted: saved to the config "user"
# and made current, and Mod Loader sends current_config_changed.
func _apply_value(mod_id: String, field: Dictionary, value: Variant, error: Label) -> bool:
	if field["is_int"] and (value is float or value is int):
		value = int(value)
	var data := _current_values(mod_id)
	data[field["key"]] = value
	var problem := "" if SchemaFields.enum_ok(field, value) else str(value)
	if problem == "":
		problem = save_config(mod_id, data)
	error.visible = problem != ""
	error.text = I18n.t("settings_invalid") % problem if problem != "" else ""
	return problem == ""


func _current_values(mod_id: String) -> Dictionary:
	var data = ModLoaderStore.mod_data[mod_id]
	var current: Dictionary = data.current_config.data if data.current_config != null else {}
	return SchemaFields.with_defaults(data.manifest.config_schema, current.duplicate(true))


# Checks data against the schema of the mod, writes it to the config "user" (made the first time) and makes that config
# current. "" when done, else the error. create_config and update_config of Mod Loader 7.0.1 test `config.is_valid` without
# calling it, so they would save data that fail the schema: the check is done here, before them.
static func save_config(mod_id: String, data: Dictionary) -> String:
	var schema: Dictionary = ModLoaderStore.mod_data[mod_id].manifest.config_schema
	var problem: String = JSONSchema.new().validate(JSON.stringify(data), JSON.stringify(schema))
	if problem != "":
		return problem
	var config: ModConfig = null
	if ModLoaderConfig.has_config(mod_id, USER_CONFIG):
		config = ModLoaderConfig.get_config(mod_id, USER_CONFIG)
		config.data = data
		config = ModLoaderConfig.update_config(config)
	else:
		config = ModLoaderConfig.create_config(mod_id, USER_CONFIG, data)
	if config == null:
		return "save failed"
	ModLoaderConfig.set_current_config(config)
	return ""


# R3.5: the defaults of the schema written the same way, then the card is drawn again with them.
func _on_defaults(mod_id: String) -> void:
	var data := _current_values(mod_id)
	data.merge(SchemaFields.defaults(ModLoaderStore.mod_data[mod_id].manifest.config_schema), true)
	if save_config(mod_id, data) == "":
		_build_card()


# The pick is deferred: rebuilding the list inside the press would free the row that is taking the event, and the release
# would then fall through to the desktop.
func _on_row_input(event: InputEvent, mod_id: String) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		pick.call_deferred(mod_id)


func _on_switch(on: bool, mod_id: String, check: CheckButton) -> void:
	var done: bool = ModLoaderUserProfile.enable_mod(mod_id) if on else ModLoaderUserProfile.disable_mod(mod_id)
	if not done:
		check.set_pressed_no_signal(not on)
		return
	var sound: Node = get_node_or_null("/root/Sound")
	if sound != null:
		sound.play("click_toggle2")
	# The card is not rebuilt: that would free the switch still holding the mouse press, and the release would fall through to
	# camera_2d.gd, which closes the menu on an unhandled click. The switch, the list and the banner are updated in place.
	_rows = ModList.rows(ModList.from_store(ModLoaderStore.mod_data), SELF_ID)
	check.text = I18n.t("mod_on" if on else "mod_off")
	_build_list()
	_update_banner()


func _update_banner() -> void:
	var now := {}
	for row in _rows:
		now[row["id"]] = row["is_active"]
	_banner.visible = ModList.differs(start_state, now)
	_banner_text.text = I18n.t("restart_needed")
	_restart.text = I18n.t("restart_now")
	_restart.visible = not ModLoaderStore.ml_options.disable_restart


func _on_restart() -> void:
	OS.set_restart_on_exit(true)
	get_tree().quit()


func _row(mod_id: String) -> Dictionary:
	for row in _rows:
		if row["id"] == mod_id:
			return row
	return {}


static func label(font_size: int, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


static func box(fill: Color, border: Color, radius: int, border_width: int = 1, margin_x: int = 0, margin_y: int = 0, shadow: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = margin_x
	sb.content_margin_right = margin_x
	sb.content_margin_top = margin_y
	sb.content_margin_bottom = margin_y
	if shadow:
		sb.shadow_color = Color(0, 0, 0, 0.45)
		sb.shadow_size = 14
		sb.shadow_offset = Vector2(0, 4)
	return sb

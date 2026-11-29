extends Node
# UC1, R1.2 (specs/mod-switcher.md): the row "Mods" with the button "Open" in the Preferences tab of the game settings.
# The same way Operator and RussianFull add their rows: watch node_added for the node that runs res://scripts/settings_tab.gd
# and add the row when that node is ready. Built from scratch, so no vanilla signal comes along; looks like the vanilla
# ShowCompleted row: HBoxContainer 64 px, Label at font size 32, the control on the right.
# Where it goes: after the block that follows BlyssFont (RussianFull) or Language. Operator puts its title and switch rows
# straight after that anchor (rows named Operator*), so this row goes after the last of them; without them, right after the anchor.

signal open_pressed

const I18n := preload("../core/i18n.gd")

const SETTINGS_SCRIPT := "res://scripts/settings_tab.gd"
const CONTAINER_PATH := "TabContainer/Preferences/MarginContainer/SettingsContainer"
const ROW_NAME := "ModSwitcherRow"
const ROW_HEIGHT := 64
const FONT_SIZE := 32

var _label: Label
var _button: Button


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_refresh_texts()


func _on_node_added(node: Node) -> void:
	var script: Script = node.get_script()
	if script != null and script.resource_path == SETTINGS_SCRIPT:
		# Deferred: the ready handlers of Operator and RussianFull run first, so their rows are in place when this one looks.
		node.ready.connect(_build.bind(node), CONNECT_ONE_SHOT | CONNECT_DEFERRED)


func _build(tab: Node) -> void:
	var container: Node = tab.get_node_or_null(CONTAINER_PATH)
	var anchor: Node = null
	if container != null:
		anchor = container.get_node_or_null("BlyssFont")
		if anchor == null:
			anchor = container.get_node_or_null("Language")
	if anchor == null:
		push_error("ModSwitcher: no Language row in the settings, the Mods row is skipped")
		return

	var row := HBoxContainer.new()
	row.name = ROW_NAME
	row.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	_label = Label.new()
	_label.name = "Label"
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_label)
	_button = Button.new()
	_button.name = "Open"
	_button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_button.add_theme_font_size_override("font_size", FONT_SIZE)
	_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_button.focus_mode = Control.FOCUS_NONE
	_button.pressed.connect(_on_open)
	row.add_child(_button)
	container.add_child(row)
	container.move_child(row, after_block(container, anchor) + 1)
	_refresh_texts()


# Index of the last row of the block that starts at the anchor (the anchor itself when no Operator rows follow it).
static func after_block(container: Node, anchor: Node) -> int:
	var at: int = anchor.get_index()
	while at + 1 < container.get_child_count() and String(container.get_child(at + 1).name).begins_with("Operator"):
		at += 1
	return at


func _refresh_texts() -> void:
	if is_instance_valid(_label):
		_label.text = I18n.t("row_title")
	if is_instance_valid(_button):
		_button.text = I18n.t("row_open")


func _on_open() -> void:
	var sound: Node = get_node_or_null("/root/Sound")
	if sound != null:
		sound.play("click_toggle2")
	open_pressed.emit()

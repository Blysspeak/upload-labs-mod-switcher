extends "support.gd"
# UC1, R1.2: the Mods row goes after the Operator block that follows the anchor, or right after the anchor without one.

const SettingsRow = preload("../ui/settings_row.gd")


func _container(names: Array) -> Node:
	var c := Node.new()
	for n: String in names:
		var child := Node.new()
		child.name = n
		c.add_child(child)
	return c


func test_after_the_operator_block() -> void:
	var c := _container(["UiScale", "Language", "BlyssFont", "OperatorTitle", "Operator_rts", "Operator_upgrade", "Notation"])
	eq(SettingsRow.after_block(c, c.get_node("BlyssFont")), 5, "last Operator row")
	c.free()


func test_right_after_the_anchor_without_operator() -> void:
	var c := _container(["UiScale", "Language", "Notation"])
	eq(SettingsRow.after_block(c, c.get_node("Language")), 1, "anchor itself")
	c.free()


func test_operator_block_at_the_end() -> void:
	var c := _container(["Language", "OperatorTitle", "Operator_rts"])
	eq(SettingsRow.after_block(c, c.get_node("Language")), 2, "block ends the list")
	c.free()

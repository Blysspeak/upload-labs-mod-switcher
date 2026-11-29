extends Node
# Test mod of Mod Switcher (tools/test-modswitcher.sh links it as blysspeak-SwitcherFixture). It only remembers the last config
# Mod Loader sent it through current_config_changed, so dev/checks/settings.gd can see that a change reached the mod.

var last_config_data: Dictionary = {}
var changes := 0


func _ready() -> void:
	ModLoader.current_config_changed.connect(_on_config_changed)


func _on_config_changed(config: ModConfig) -> void:
	if config.mod_id == name:
		last_config_data = config.data.duplicate(true)
		changes += 1

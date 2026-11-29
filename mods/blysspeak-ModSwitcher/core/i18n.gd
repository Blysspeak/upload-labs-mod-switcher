extends RefCounted
# UC1, R1.4 (specs/mod-switcher.md): every string of the manager in one table, Russian when the game locale starts with "ru",
# English otherwise. Nodes that show these strings set auto_translate_mode to DISABLED (the game would look the text up as a
# key) and re-read them on NOTIFICATION_TRANSLATION_CHANGED. No class_name: preload this file with a relative path.

# key -> [ru, en]
const TABLE: Dictionary = {
	"row_title": ["Моды", "Mods"],
	"row_open": ["Открыть", "Open"],
	"window_title": ["Переключатель модов", "Mod Switcher"],
	"mod_on": ["включён", "on"],
	"mod_off": ["выключен", "off"],
	"mod_settings": ["Настройки", "Settings"],
	"mod_no_settings": ["У мода нет настроек", "This mod has no settings"],
	"mod_author": ["Автор: %s", "Author: %s"],
	"mod_version": ["Версия %s", "Version %s"],
	"mod_game": ["Для игры %s", "For game %s"],
	"mod_game_mismatch": ["у тебя %s", "you have %s"],
	"mod_game_unknown": ["версия игры не указана", "game version not stated"],
	"mod_locked": ["нельзя выключить", "always on"],
	"restart_needed": ["Изменения вступят в силу после перезапуска игры", "Changes take effect after the game restarts"],
	"restart_now": ["Перезапустить", "Restart"],
	"settings_reset": ["По умолчанию", "Defaults"],
	"settings_invalid": ["значение не подходит: %s", "invalid value: %s"],
	"settings_unsupported": ["не настраивается здесь", "not settable here"],
}


static func is_ru() -> bool:
	return TranslationServer.get_locale().begins_with("ru")


static func pick(ru: String, en: String) -> String:
	return ru if is_ru() else en


# The string of a table key; an unknown key comes back as itself so a typo is visible on screen and in tests.
static func t(key: String) -> String:
	var pair: Array = TABLE.get(key, [])
	if pair.size() != 2:
		return key
	return pick(pair[0], pair[1])


static func keys() -> Array:
	return TABLE.keys()

extends "support.gd"
# UC1, R1.4: one table of strings, Russian for a "ru" locale and English for any other.

const I18n = preload("../core/i18n.gd")

const SPEC_KEYS: Array[String] = ["row_title", "row_open", "window_title", "mod_on", "mod_off", "mod_settings", "mod_no_settings", "mod_author", "mod_version", "mod_game", "mod_game_mismatch", "mod_game_unknown", "mod_locked", "restart_needed", "restart_now", "settings_reset", "settings_invalid", "settings_unsupported"]


func test_every_spec_key_has_both_languages() -> void:
	eq(I18n.keys().size(), SPEC_KEYS.size(), "table size")
	for key in SPEC_KEYS:
		var pair: Array = I18n.TABLE.get(key, [])
		eq(pair.size(), 2, "%s has two columns" % key)
		ok(pair.size() == 2 and pair[0] != "" and pair[1] != "", "%s has ru and en" % key)


func test_locale_picks_the_column() -> void:
	var before := TranslationServer.get_locale()
	TranslationServer.set_locale("ru_RU")
	eq(I18n.t("row_title"), "Моды", "ru_RU")
	TranslationServer.set_locale("en")
	eq(I18n.t("row_title"), "Mods", "en")
	TranslationServer.set_locale("de")
	eq(I18n.t("window_title"), "Mod Switcher", "any other locale is English")
	TranslationServer.set_locale(before)


func test_unknown_key_comes_back_as_itself() -> void:
	eq(I18n.t("no_such_key"), "no_such_key", "unknown key")

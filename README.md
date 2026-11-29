# Mod Switcher for Upload Labs

[Русский ниже](#русский)

Switch installed mods on and off right in the game and change their settings, without going through the Steam Workshop.

Settings > Preferences > Mods > Open. On the left: every mod Mod Loader found, with its picture and whether it is on. On the right: the card of the picked mod, with its picture, name, version, author, description, the game version it was made for, an on/off switch and the settings of the mod.

- Switching a mod on or off takes effect after a restart; the window offers the restart at once.
- A setting applies at once: the mod hears about it through Mod Loader.
- The game version line turns yellow when none of the versions the mod states matches the game by major.minor.
- Everything the player sees is in English and Russian, following the game language.

Requires Godot Mod Loader 7.0.1 (shipped with Upload Labs 3.0.16).

## For mod authors: show your mod and its settings

### Getting into the list

There is no registration, API call or dependency on Mod Switcher. The list is `ModLoaderStore.mod_data`: every mod Mod Loader found, a zip in the game's `mods/` folder or a Steam Workshop item, with a `manifest.json`. A switched-off mod stays in the list, marked off, so the player can switch it back on.

For the mod to load and get a proper card:

- the mod id is `namespace-name` from the manifest, and the folder inside the zip has exactly that name (`mods-unpacked/someone-MyMod/`);
- `version_number` is semver (`1.0.0`);
- when Mod Loader rejects the manifest, the reason is in its log and the mod cannot be switched on.

The card shows these manifest fields:

| card | manifest field | when it is empty |
|---|---|---|
| name | `name` | the mod id |
| version | `version_number` | nothing |
| author | `extra.godot.authors`, joined by ", " | nothing |
| description | `description` | nothing |
| game version line | `extra.godot.compatible_game_version` | "game version not stated" |
| settings | `extra.godot.config_schema` | "This mod has no settings" |

Mod Switcher itself and a mod Mod Loader marks as locked are shown as always on: their switch is not offered.

### Picture and settings

Your mod needs no code for Mod Switcher. It needs three things in its folder, all standard Mod Loader fields plus two keys:

1. `icon.png`, 256x256, in the root of the mod folder (next to `manifest.json`). No file: a square with the first letter of the mod name is shown instead.
2. `compatible_game_version` in `manifest.json`, for example `["3.0.16"]`.
3. `config_schema` in `manifest.json` for the settings. Every property becomes one control:

| `type` | condition | control |
|---|---|---|
| `boolean` | | switch |
| `integer`, `number` | both `minimum` and `maximum` | slider with the value beside it; step 1 for integer, `multipleOf` or 0.01 for number |
| `integer`, `number` | a bound is missing | number field |
| `string` | `enum` | drop-down list |
| `string` | no `enum` | text field, applied on Enter or when it loses focus |
| `object`, `array` | | shown as "not settable here" |

Labels: `title` and `description` in English, `title_ru` and `description_ru` in Russian. The missing language falls back to the other one, and with no title at all the property key is shown. Properties appear in the order of the schema.

A change is checked against the schema (`enum` included), saved to the Mod Loader config named `user` and made current.

### Minimal manifest

```json
{
	"name": "MyMod",
	"namespace": "someone",
	"version_number": "1.0.0",
	"description": "What the mod does.",
	"website_url": "",
	"dependencies": [],
	"extra": {
		"godot": {
			"authors": ["someone"],
			"incompatibilities": [],
			"optional_dependencies": [],
			"load_before": [],
			"compatible_game_version": ["3.0.16"],
			"compatible_mod_loader_version": ["7.0.1"],
			"config_schema": {
				"$schema": "https://json-schema.org/draft/2020-12/schema",
				"type": "object",
				"properties": {
					"enabled": {"type": "boolean", "default": true, "title": "Enabled", "title_ru": "Включено", "description": "Turns the feature on", "description_ru": "Включает фичу"},
					"speed": {"type": "number", "default": 1.0, "minimum": 0.5, "maximum": 3.0, "multipleOf": 0.5, "title": "Speed", "title_ru": "Скорость"}
				}
			},
			"tags": []
		}
	}
}
```

### Reading the values

```gdscript
const MOD_ID := "someone-MyMod"

func _ready() -> void:
	_apply(ModLoaderConfig.get_current_config(MOD_ID).data)
	ModLoader.current_config_changed.connect(func(config: ModConfig) -> void:
		if config.mod_id == MOD_ID:
			_apply(config.data))

func _apply(data: Dictionary) -> void:
	var enabled: bool = data.get("enabled", true)
	var speed: float = data.get("speed", 1.0)
```

Every key may be missing from older configs: read with a default, the same as in the schema.

**Your mod does not need Mod Switcher.** Without it Mod Loader gives your mod the `default` values of the schema, so it works the same; the player just cannot change them in the game.

### Stable contract

The keys `title_ru` and `description_ru`, the file name `icon.png` and the config name `user` do not change without a new major version of Mod Switcher and a line in [CHANGELOG.md](CHANGELOG.md).

A full example with every control type: [mods/blysspeak-ModSwitcher/dev/fixture-mod](mods/blysspeak-ModSwitcher/dev/fixture-mod).

## Build and test

```sh
bash tools/build-mod.sh blysspeak-ModSwitcher         # dist/blysspeak-ModSwitcher.zip, without dev/ and tests/
bash tools/test-modswitcher-logic.sh                  # logic tests, Godot 4 headless, no game needed
```

The in-game checks (`dev/test_hook.gd`, `dev/checks/`) run inside a local copy of the game project with `MODSWITCHER_MOD_TEST=1`.

## License

MIT, see [LICENSE](LICENSE).

---

## Русский

Включение и выключение модов и их настройки прямо в игре, без Steam Workshop.

Настройки > Preferences > Моды > Открыть. Слева все моды, которые нашёл Mod Loader, с картинкой и отметкой, включён ли мод. Справа карточка выбранного: картинка, имя, версия, автор, описание, версия игры, для которой он сделан, переключатель и настройки мода.

- Включение и выключение действует после перезапуска, окно сразу его предлагает.
- Настройка применяется сразу: мод узнаёт о ней через Mod Loader.
- Строка версии игры жёлтая, если ни одна из версий мода не совпадает с игрой по major.minor.
- Всё, что видит игрок, на русском и английском, по языку игры.

Нужен Godot Mod Loader 7.0.1 (идёт в Upload Labs 3.0.16).

### Автору мода

Регистрироваться, вызывать API или зависеть от менеджера не нужно. Список берётся из `ModLoaderStore.mod_data`: это каждый мод с `manifest.json`, который нашёл Mod Loader, zip в папке `mods/` игры или предмет Steam Workshop. Выключенный мод остаётся в списке с отметкой «выключен», чтобы его можно было включить обратно.

Чтобы мод загрузился и карточка была полной:

- id мода `namespace-name` из манифеста, и папка внутри zip называется ровно так (`mods-unpacked/someone-MyMod/`);
- `version_number` в semver (`1.0.0`);
- если Mod Loader отклонил манифест, причина в его логе, и такой мод не включится.

Карточка берёт из манифеста: имя `name` (пусто: id мода), версию `version_number`, авторов `extra.godot.authors` через запятую, описание `description`, строку версии игры `extra.godot.compatible_game_version` (пусто: «версия игры не указана»), настройки `extra.godot.config_schema` (пусто: «У мода нет настроек»). Сам менеджер и мод, который Mod Loader пометил как locked, показаны «нельзя выключить», переключателя у них нет.

Кода для менеджера писать не нужно. Для картинки и настроек в папке мода нужны три вещи:

1. `icon.png` 256x256 в корне папки мода рядом с `manifest.json`. Нет файла: показывается квадрат с первой буквой имени.
2. `compatible_game_version` в `manifest.json`, например `["3.0.16"]`.
3. `config_schema` в `manifest.json`. Каждое свойство становится одним элементом по таблице выше: `boolean` переключатель, число с `minimum` и `maximum` ползунок, без границы поле числа, строка с `enum` выпадающий список, прочая строка поле ввода, `object` и `array` не настраиваются.

Подписи: `title` и `description` по-английски, `title_ru` и `description_ru` по-русски; нет нужного языка, берётся другой, нет ничего, ключ свойства. Порядок как в схеме. Значение проверяется по схеме (и `enum`), пишется в конфиг Mod Loader с именем `user` и делается текущим. Читать значения: `ModLoaderConfig.get_current_config(id).data` и сигнал `ModLoader.current_config_changed`, пример выше.

**Мод не зависит от менеджера.** Без него Mod Loader отдаёт значения `default` схемы, мод работает так же, игрок просто не может их поменять в игре.

Ключи `title_ru`, `description_ru`, имя `icon.png` и имя конфига `user` не меняются без новой major-версии менеджера и записи в [CHANGELOG.md](CHANGELOG.md).

Лицензия MIT.

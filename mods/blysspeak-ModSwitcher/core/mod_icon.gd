extends RefCounted
# UC2, R2.7 (specs/mod-switcher.md): the picture of a mod is icon.png in the root of its folder. It is read with FileAccess and
# Image.load_png_from_buffer, so it comes out of a Workshop zip as well (the zip is mounted under res://mods-unpacked/).
# The image field of the manifest is not used: Mod Loader 7.0.1 never fills it (mod_manifest.gd:40).
# No file, or not a PNG: a square with the first letter of the mod name stands in its place.

const ROOT := "res://mods-unpacked"
const BACK := Color("222a3a")
const LETTER := Color("ff8500")

static var _cache: Dictionary = {} # mod id -> Texture2D or null


static func path(mod_id: String) -> String:
	return ROOT.path_join(mod_id).path_join("icon.png")


# The texture of icon.png of the mod, or null when there is none.
static func texture(mod_id: String) -> Texture2D:
	if _cache.has(mod_id):
		return _cache[mod_id]
	var tex: Texture2D = null
	var bytes := FileAccess.get_file_as_bytes(path(mod_id))
	if not bytes.is_empty():
		var img := Image.new()
		if img.load_png_from_buffer(bytes) == OK:
			tex = ImageTexture.create_from_image(img)
	_cache[mod_id] = tex
	return tex


# The picture node of a given side: TextureRect named "Icon", or the letter square named "Placeholder".
static func node(mod_id: String, mod_name: String, side: int) -> Control:
	var tex := texture(mod_id)
	if tex != null:
		var rect := TextureRect.new()
		rect.name = "Icon"
		rect.texture = tex
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.custom_minimum_size = Vector2(side, side)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return rect
	var square := PanelContainer.new()
	square.name = "Placeholder"
	square.custom_minimum_size = Vector2(side, side)
	square.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = BACK
	sb.set_corner_radius_all(maxi(4, side / 8))
	square.add_theme_stylebox_override("panel", sb)
	var label := Label.new()
	label.name = "Letter"
	label.text = letter(mod_name)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", int(side * 0.55))
	label.add_theme_color_override("font_color", LETTER)
	square.add_child(label)
	return square


static func letter(mod_name: String) -> String:
	var s := mod_name.strip_edges()
	return s.substr(0, 1).to_upper() if s != "" else "?"

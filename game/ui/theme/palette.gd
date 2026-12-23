class_name Palette
## UI colour tokens — source of truth: docs/functional/08-art-and-audio.md#ui-palette.
## main_theme.tres uses the same values; keep both in sync. The accent follows the player's theme
## (Cosmetics: gold by default, silver, emerald or ruby bought in Nibelheim): apply_theme() sets it here and
## in the project theme; screens built afterwards use it.

const BG: Color = Color(0.055, 0.059, 0.071) # #0E0F12
const SURFACE: Color = Color(0.094, 0.102, 0.125) # #181A20
const SURFACE_RAISED: Color = Color(0.133, 0.145, 0.176) # #22252D
const BORDER: Color = Color(0.204, 0.22, 0.267) # #343844

const TEXT: Color = Color(0.91, 0.878, 0.8) # #E8E0CC
const TEXT_MUTED: Color = Color(0.631, 0.639, 0.659) # #A1A3A8
const TEXT_DISABLED: Color = Color(0.494, 0.506, 0.565) # #7E8190
const INK: Color = Color(0.11, 0.102, 0.09) # #1C1A17 — text on ACCENT

const GOLD: Color = Color(0.78, 0.659, 0.388) # #C7A863 — gold of Nothung
const GOLD_HOVER: Color = Color(0.831, 0.725, 0.478) # #D4B97A
const GOLD_PRESSED: Color = Color(0.69, 0.569, 0.306) # #B0914E
## Accent, hover and pressed per theme ("" = gold).
const THEMES: Dictionary = {
	"": [GOLD, GOLD_HOVER, GOLD_PRESSED],
	"theme_silver": [Color(0.725, 0.753, 0.784), Color(0.8, 0.824, 0.851), Color(0.616, 0.647, 0.682)], # #B9C0C8
	"theme_emerald": [Color(0.239, 0.71, 0.498), Color(0.361, 0.773, 0.588), Color(0.2, 0.6, 0.42)], # #3DB57F
	"theme_ruby": [Color(0.878, 0.412, 0.498), Color(0.91, 0.541, 0.612), Color(0.784, 0.353, 0.431)], # #E0697F
}

# The theme's accent (gold until apply_theme()).
static var ACCENT: Color = GOLD
static var ACCENT_HOVER: Color = GOLD_HOVER
static var ACCENT_PRESSED: Color = GOLD_PRESSED
## The border of the duel's play areas: grey with gold, the theme's colour (toned down) otherwise.
static var DUEL_FRAME: Color = Color(0.204, 0.22, 0.267)

const LIFE: Color = Color(0.894, 0.416, 0.369) # #E46A5E
const ENERGY: Color = Color(0.357, 0.659, 0.8) # #5BA8CC
const HEAL: Color = Color(0.373, 0.659, 0.451) # #5FA873


## Uses a theme's colours ("" or an unknown ID: gold), here and in the project theme (main_theme.tres:
## its gold borders, primary buttons and accent labels).
static func apply_theme(theme_id: String) -> void:
	var colors: Array = THEMES.get(theme_id, THEMES[""])
	var before: Array[Color] = [ACCENT, ACCENT_HOVER, ACCENT_PRESSED]
	var after: Array[Color] = [colors[0], colors[1], colors[2]]
	ACCENT = after[0]
	ACCENT_HOVER = after[1]
	ACCENT_PRESSED = after[2]
	DUEL_FRAME = BORDER if not THEMES.has(theme_id) or theme_id.is_empty() else ACCENT.darkened(0.35)
	var theme: Theme = ThemeDB.get_project_theme()
	if theme == null or before == after:
		return
	var patched: Dictionary = {}
	for type_name: StringName in theme.get_type_list():
		for color_name: StringName in theme.get_color_list(type_name):
			var index: int = _accent_index(theme.get_color(color_name, type_name), before)
			if index >= 0:
				theme.set_color(color_name, type_name, after[index])
		for box_name: StringName in theme.get_stylebox_list(type_name):
			var box: StyleBoxFlat = theme.get_stylebox(box_name, type_name) as StyleBoxFlat
			# A style box shared by several types is patched once.
			if box == null or patched.has(box):
				continue
			patched[box] = true
			var bg: int = _accent_index(box.bg_color, before)
			if bg >= 0:
				box.bg_color = after[bg]
			var border: int = _accent_index(box.border_color, before)
			if border >= 0:
				box.border_color = after[border]


static func _accent_index(color: Color, accents: Array[Color]) -> int:
	for index: int in accents.size():
		if color.is_equal_approx(accents[index]):
			return index
	return -1

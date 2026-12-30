class_name MusicFrame
extends CanvasLayer

## The music frame (docs/functional/07-ui-ux.md): a small frame at the top right while a campaign
## music plays — the spectrum (bars, one colour, flat at the bottom), the
## piece's title under it, and on the right a button that mutes / unmutes the music
## (AudioManager.set_music_muted()). Above the dialogue and the ending screen; freed by its owner.

const LAYER: int = 20
const SPECTRUM_SIZE: Vector2 = Vector2(260, 64)
const BUTTON_SIZE: int = 80
const ICON_SIZE: float = 46.0

var _title_key: String
var _mute_icon: TextureRect


## Shows the frame over `parent` with the piece's title (a translation key).
static func open(parent: Node, title_key: String) -> MusicFrame:
	var frame := MusicFrame.new()
	frame.name = "MusicFrame"
	frame._title_key = title_key
	parent.add_child(frame)
	return frame


func _ready() -> void:
	layer = LAYER
	var panel := PanelContainer.new()
	panel.name = "MusicPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP # a tap on it does not go on to the dialogue
	var style := StyleBoxFlat.new()
	style.bg_color = Color(Palette.SURFACE, 0.88)
	style.border_color = Palette.BORDER
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.offset_right = -MenuUI.SCREEN_MARGIN
	panel.offset_left = -MenuUI.SCREEN_MARGIN
	panel.offset_top = MenuUI.SCREEN_MARGIN
	add_child(panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	row.add_child(column)
	var spectrum := SpectrumView.new()
	spectrum.name = "Spectrum"
	spectrum.custom_minimum_size = SPECTRUM_SIZE
	column.add_child(spectrum)
	var title: Label = MenuUI.label(_title_key, 18, Palette.TEXT_MUTED)
	title.name = "MusicTitle"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size = Vector2(SPECTRUM_SIZE.x, 0)
	column.add_child(title)

	var mute := Button.new()
	mute.name = "MuteButton"
	mute.custom_minimum_size = Vector2(BUTTON_SIZE, BUTTON_SIZE)
	mute.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mute.pressed.connect(_toggle_mute)
	row.add_child(mute)
	_mute_icon = MenuUI.button_icon(mute, "sound_on", Palette.TEXT, ICON_SIZE)
	_show_mute_state()


func _toggle_mute() -> void:
	AudioManager.set_music_muted(not AudioManager.music_muted)
	_show_mute_state()


## The icon shows the state: a speaker playing, or crossed out once muted.
func _show_mute_state() -> void:
	var icon: String = "sound_off" if AudioManager.music_muted else "sound_on"
	_mute_icon.texture = load("res://ui/icons/%s.svg" % icon) as Texture2D
	_mute_icon.set_meta(&"icon", icon)


## Bars over log-spaced frequency bands from the Music bus's analyser, rising from a flat bottom
## line; one colour (the accent).
class SpectrumView:
	extends Control

	const BANDS: int = 20
	const MIN_HZ: float = 40.0
	const MAX_HZ: float = 2500.0  # the brass and the pedal: little above
	const MIN_DB: float = -60.0
	## Bars rise at once and fall back slowly.
	const FALL_PER_SECOND: float = 1.6
	const BAR_GAP: float = 4.0

	var levels: PackedFloat32Array = PackedFloat32Array()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		levels.resize(BANDS)

	func _process(delta: float) -> void:
		var spectrum: AudioEffectSpectrumAnalyzerInstance = AudioManager.music_spectrum()
		for band: int in BANDS:
			var target: float = 0.0
			if spectrum != null:
				var from: float = MIN_HZ * pow(MAX_HZ / MIN_HZ, float(band) / BANDS)
				var to: float = MIN_HZ * pow(MAX_HZ / MIN_HZ, float(band + 1) / BANDS)
				var magnitude: float = spectrum.get_magnitude_for_frequency_range(from, to).length()
				target = clampf((linear_to_db(maxf(magnitude, 0.00001)) - MIN_DB) / -MIN_DB, 0.0, 1.0)
			levels[band] = maxf(target, levels[band] - FALL_PER_SECOND * delta)
		queue_redraw()

	func _draw() -> void:
		var color: Color = Palette.ACCENT
		var width: float = (size.x - BAR_GAP * (BANDS - 1)) / BANDS
		for band: int in BANDS:
			var height: float = maxf(levels[band] * (size.y - 4.0), 2.0)
			var x: float = band * (width + BAR_GAP)
			draw_rect(Rect2(x, size.y - height, width, height), color)
		draw_line(Vector2(0, size.y - 1), Vector2(size.x, size.y - 1), color, 2.0)

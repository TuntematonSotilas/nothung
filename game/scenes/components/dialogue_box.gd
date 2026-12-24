class_name DialogueBox
extends Control

## A campaign dialogue (docs/functional/05-game-modes.md#campaign), full screen, told like a visual
## novel: the stage's backdrop (if painted), a black band across the bottom, raised a little, and the
## speaker alone, half over the band — against the left edge for the hero, the right edge for the
## others: their cut-out portrait (assets/art/portraits/<speaker>.png), else a stand-in silhouette in
## their faction's colour. Their name (in that colour) and line (or the hero's replies) are centred in
## the band beside them; "Tap to continue" is centred at the bottom of the band. A tap shows the next line; Back (top left, or the device's back) closes it. An Interlude (InterludePlayer) drives
## it step by step: play_lines() chains the lines of each step, show_choices() offers the hero's
## replies in the band.

signal finished
## Back closed the dialogue before its end.
signal cancelled

## The band's height (it starts about two thirds down the screen; empty black under the text).
const BAND_HEIGHT: int = 680
## The speaker's height; half of it is over the band.
const PORTRAIT_HEIGHT: int = 640
## Between the speaker and the text column.
const TEXT_GAP: int = 24
const PORTRAIT_PATH: String = "res://assets/art/portraits/%s.png"
## Stands in for a speaker without a portrait, tinted with their faction's colour.
const PLACEHOLDER_PORTRAIT: String = "res://assets/art/placeholders/portrait_silhouette.png"
## Contrast of a speaker's colour (name, silhouette) against the black band.
const SPEAKER_COLOR_CONTRAST: float = 7.0
## A speaker arriving fades in, the one leaving fades out (seconds, at animation speed 1; instant at 0).
const PORTRAIT_FADE: float = 0.6
## How far below their place an arriving speaker starts, rising into it while fading in.
const PORTRAIT_RISE: int = 40
## The most a fade moves on in one frame (seconds): a slow frame cannot swallow it.
const FADE_MAX_STEP: float = 1.0 / 30.0
## A portrait's bottom edge, from the screen's bottom: at the band's middle.
const PORTRAIT_BOTTOM: int = -(BAND_HEIGHT - PORTRAIT_HEIGHT / 2)

var _lines: Array[DialogueLineData] = []
var _index: int = -1
## Called once the lines of play_lines() are shown, instead of closing.
var _lines_done: Callable = Callable()
## Driven by an InterludePlayer: no line until play_lines().
var _manual: bool = false
var _choosing: bool = false
## Who stands on the left (the stage's hero; else the first speaker); the others on the right.
var _hero: StringName = &""
## The stage's backdrop; an Interlude step's illustration replaces it while the step plays.
var _backdrop: Texture2D
var _backdrop_rect: TextureRect
var _left: PanelContainer
var _right: PanelContainer
## The one speaking now, and on which side; a new speaker fades in.
var _speaker: StringName = &""
## Whether the hero has already appeared: back after someone else, they reappear at once (the others
## arrive again each time they take the floor).
var _hero_shown: bool = false
## Fades running: portrait → {from, to, rise, time, duration}.
var _fades: Dictionary = {}
## The stage's portraits, loaded when the box opens so that a speaker's first line does not wait for
## (or, on a phone, stutter on) their picture.
var _portraits: Array[Texture2D] = []
var _on_left: bool = true
## The text column, beside the speaker.
var _column: MarginContainer
var _hint: Label
var _choices: VBoxContainer
var _name: Label
var _text: Label


## Shows `lines` over `parent`, then calls `done` (also when there is no line). `stage` gives the
## backdrop and the hero.
static func play(parent: Control, lines: Array[DialogueLineData], done: Callable = Callable(), stage: CampaignStageData = null) -> DialogueBox:
	var box := DialogueBox.new()
	box._lines = lines
	box._set_stage(stage)
	if done.is_valid():
		box.finished.connect(done)
	parent.add_child(box)
	return box


## An empty box over `parent`, for play_lines() and show_choices().
static func open(parent: Control, stage: CampaignStageData = null) -> DialogueBox:
	var box := DialogueBox.new()
	box._manual = true
	box._set_stage(stage)
	parent.add_child(box)
	return box


func _set_stage(stage: CampaignStageData) -> void:
	name = "DialogueBox"
	if stage == null:
		return
	var hero: DialogueLineData = stage.hero()
	if hero != null:
		_hero = hero.speaker
	_backdrop = stage.backdrop_texture()
	_preload_portraits(stage)


func _preload_portraits(stage: CampaignStageData) -> void:
	var speakers: Dictionary = {}
	for line: DialogueLineData in stage.before:
		speakers[line.speaker] = true
	for node: InterludeNodeData in stage.nodes:
		for line: DialogueLineData in node.lines:
			speakers[line.speaker] = true
		for choice: InterludeChoiceData in node.choices:
			speakers[choice.speaker] = true
	for speaker: StringName in speakers:
		var path: String = PORTRAIT_PATH % speaker
		if ResourceLoader.exists(path):
			_portraits.append(load(path) as Texture2D)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var background := ColorRect.new()
	background.color = Palette.BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	_backdrop_rect = TextureRect.new()
	_backdrop_rect.name = "Backdrop"
	_backdrop_rect.texture = _backdrop
	_backdrop_rect.visible = _backdrop != null
	_backdrop_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_backdrop_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop_rect)

	add_child(_build_text_box())
	# Centred on the screen at the bottom of the band, whoever speaks.
	_hint = MenuUI.label("UI_DIALOGUE_TAP", 22, Palette.TEXT_MUTED)
	_hint.name = "TapHint"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_top = -MenuUI.SCREEN_MARGIN - 40
	_hint.offset_bottom = -MenuUI.SCREEN_MARGIN
	add_child(_hint)
	# The speaker stands half over the band, against the screen's edge on their side.
	_left = _make_portrait("LeftPortrait", false)
	add_child(_left)
	_right = _make_portrait("RightPortrait", true)
	add_child(_right)

	var back_button: Button = MenuUI.button("UI_BACK", 88, 26)
	back_button.name = "DialogueBackButton"
	back_button.offset_left = MenuUI.SCREEN_MARGIN
	back_button.offset_right = MenuUI.SCREEN_MARGIN + 200
	back_button.offset_top = MenuUI.SCREEN_MARGIN
	back_button.offset_bottom = MenuUI.SCREEN_MARGIN + 88
	back_button.pressed.connect(back)
	add_child(back_button)

	_left.modulate.a = 0.0
	_right.modulate.a = 0.0
	if not _manual:
		next_line()


## The black band across the bottom: the speaker's name, the line (or the hero's replies) centred
## in a column beside the speaker.
func _build_text_box() -> PanelContainer:
	var box := PanelContainer.new()
	box.name = "TextBox"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color.BLACK
	box.add_theme_stylebox_override("panel", style)
	box.anchor_left = 0.0
	box.anchor_right = 1.0
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_top = -BAND_HEIGHT
	_column = MarginContainer.new()
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_theme_constant_override("margin_top", 32)
	# Room for the tap hint under the column.
	_column.add_theme_constant_override("margin_bottom", MenuUI.SCREEN_MARGIN + 56)
	box.add_child(_column)
	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 14)
	_column.add_child(content)
	var above := Control.new()
	above.mouse_filter = Control.MOUSE_FILTER_IGNORE
	above.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(above)
	_name = MenuUI.label("", 36, Palette.ACCENT)
	_name.name = "SpeakerName"
	_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_name)
	_text = MenuUI.label("", 32, Palette.TEXT)
	_text.name = "LineText"
	_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_text)
	_choices = VBoxContainer.new()
	_choices.name = "Choices"
	_choices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choices.add_theme_constant_override("separation", 14)
	_choices.visible = false
	content.add_child(_choices)
	var below := Control.new()
	below.mouse_filter = Control.MOUSE_FILTER_IGNORE
	below.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(below)
	return box


## A speaker's place: bottom at the band's middle, against the left (or right) edge; its picture
## (portrait or silhouette) as only child. _style_portrait() sets its width.
static func _make_portrait(node_name: String, on_right: bool) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.name = node_name
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.anchor_left = 1.0 if on_right else 0.0
	frame.anchor_right = frame.anchor_left
	frame.anchor_top = 1.0
	frame.anchor_bottom = 1.0
	_place_portrait(0.0, frame)
	var icon := TextureRect.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(icon)
	return frame


## The speaker's cut-out portrait, or the stand-in silhouette in their faction's colour; returns the
## width it takes.
static func _style_portrait(frame: PanelContainer, speaker: StringName, faction: StringName) -> int:
	var icon: TextureRect = frame.get_child(0) as TextureRect
	var path: String = PORTRAIT_PATH % speaker
	var has_portrait: bool = ResourceLoader.exists(path)
	var art: Texture2D = load(path if has_portrait else PLACEHOLDER_PORTRAIT) as Texture2D
	var width: int = roundi(PORTRAIT_HEIGHT * float(art.get_width()) / art.get_height())
	frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	icon.texture = art
	icon.modulate = Color.WHITE if has_portrait else speaker_color(faction)
	if frame.anchor_left == 1.0:
		frame.offset_left = -width
		frame.offset_right = 0
	else:
		frame.offset_left = 0
		frame.offset_right = width
	return width


## One tap, one line. On a phone a touch also comes as an emulated mouse click
## (input_devices/pointing/emulate_mouse_from_touch): only the click counts then, or each tap would
## skip a line.
func _gui_input(event: InputEvent) -> void:
	var tap: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and event.pressed and not _touch_emulates_mouse())
	if event is InputEventScreenTouch and _touch_emulates_mouse():
		accept_event()
	if tap:
		accept_event()
		next_line()


static func _touch_emulates_mouse() -> bool:
	return bool(ProjectSettings.get_setting("input_devices/pointing/emulate_mouse_from_touch", true))


## Shows the next line; after the last one, calls play_lines()' `done`, or closes.
func next_line() -> void:
	if _choosing:
		return
	_index += 1
	if _index >= _lines.size():
		_lines_end()
		return
	_show_line(_lines[_index])


## Plays `lines`, then calls `done` (the box stays open).
## Shows `texture` behind the lines (an Interlude step's illustration); null shows the stage's
## backdrop again. A new picture fades in.
func set_backdrop(texture: Texture2D) -> void:
	var shown: Texture2D = texture if texture != null else _backdrop
	if shown == _backdrop_rect.texture:
		return
	_backdrop_rect.texture = shown
	_backdrop_rect.visible = shown != null
	if shown != null and Settings.animation_speed > 0.0:
		_backdrop_rect.modulate.a = 0.0
		create_tween().tween_property(_backdrop_rect, "modulate:a", 1.0, 0.4 / Settings.animation_speed)


## The picture behind the lines, or null.
func backdrop_texture() -> Texture2D:
	return _backdrop_rect.texture


func play_lines(lines: Array[DialogueLineData], done: Callable) -> void:
	_lines = lines
	_index = -1
	_lines_done = done
	next_line()


## The hero's replies, as buttons in the band under their name (the hero standing on the left); `chosen` gets the index of the one tapped.
func show_choices(choices: Array[InterludeChoiceData], chosen: Callable) -> void:
	_choosing = true
	for child: Node in _choices.get_children():
		_choices.remove_child(child)
		child.queue_free()
	if not choices.is_empty():
		_speak(choices[0].speaker, choices[0].faction)
	_text.visible = false
	_hint.visible = false
	for index: int in choices.size():
		var button: Button = MenuUI.button(choices[index].text, 96, 28)
		button.name = "ChoiceButton_%d" % (index + 1)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		for state: String in ["normal", "hover", "pressed", "focus"]:
			var style: StyleBoxFlat = MenuUI._tile_style(Palette.SURFACE_RAISED if state != "normal" else Palette.BG, Palette.ACCENT, 6 if state == "pressed" else 2)
			style.content_margin_left = 28
			style.content_margin_right = 28
			button.add_theme_stylebox_override(state, style)
		button.pressed.connect(_choose.bind(index, chosen))
		_choices.add_child(button)
	_choices.visible = true


func is_choosing() -> bool:
	return _choosing


## Closes the box without `finished` (the Interlude shows its ending next).
func close() -> void:
	if not is_queued_for_deletion():
		queue_free()


func _choose(index: int, chosen: Callable) -> void:
	if not _choosing:
		return
	_choosing = false
	_choices.visible = false
	chosen.call(index)


func _lines_end() -> void:
	if _lines_done.is_valid():
		var done: Callable = _lines_done
		_lines_done = Callable()
		done.call()
	else:
		_finish()


## Closes the dialogue before its end: `cancelled`, not `finished` (a duel's introduction does not
## start the duel; an Interlude ends without an ending).
func back() -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	cancelled.emit()


func _show_line(line: DialogueLineData) -> void:
	_speak(line.speaker, line.faction)
	_text.text = tr(line.text)
	_text.visible = true
	_hint.visible = true


## Shows `speaker` alone, on their side (the hero left, the others right), and their name.
func _speak(speaker: StringName, faction: StringName) -> void:
	if _hero == &"":
		_hero = speaker
	var on_left: bool = speaker == _hero
	var shown: PanelContainer = _left if on_left else _right
	var width: int = _style_portrait(shown, speaker, faction)
	if speaker != _speaker:
		if on_left and _hero_shown:
			# The hero, back after someone else: there at once.
			_stop_fade(shown)
			shown.modulate.a = 1.0
			_place_portrait(0.0, shown)
		else:
			# Someone else speaks: they arrive from transparent, even back after another speaker.
			shown.modulate.a = 0.0
			_fade(shown, 1.0, true)
		_hero_shown = _hero_shown or on_left
		_fade(_right if on_left else _left, 0.0)
	_speaker = speaker
	_on_left = on_left
	# The text column takes the band beside the speaker.
	_column.add_theme_constant_override("margin_left", width + TEXT_GAP if on_left else MenuUI.SCREEN_MARGIN)
	_column.add_theme_constant_override("margin_right", MenuUI.SCREEN_MARGIN if on_left else width + TEXT_GAP)
	_name.text = tr("CAMPAIGN_SPEAKER_%s_NAME" % String(speaker).to_upper())
	_name.add_theme_color_override("font_color", speaker_color(faction))


## Fades a portrait to `alpha`, replacing the fade it was in; `rise`: it also comes up from
## PORTRAIT_RISE below its place, slowing down as it arrives. Driven by _process() in steps of at most
## FADE_MAX_STEP: a slow frame (a portrait loading on a phone) slows it down instead of skipping it.
func _fade(portrait: PanelContainer, alpha: float, rise: bool = false) -> void:
	_stop_fade(portrait)
	if Settings.animation_speed <= 0.0:
		portrait.modulate.a = alpha
		_place_portrait(0.0, portrait)
		return
	if is_equal_approx(portrait.modulate.a, alpha) and not rise:
		return
	if rise:
		_place_portrait(PORTRAIT_RISE, portrait)
	_fades[portrait] = {
		"from": portrait.modulate.a, "to": alpha, "rise": rise, "time": 0.0,
		"duration": PORTRAIT_FADE / Settings.animation_speed,
	}
	set_process(true)


func _process(delta: float) -> void:
	var step: float = minf(delta, FADE_MAX_STEP)
	for portrait: Control in _fades.keys():
		var fade: Dictionary = _fades[portrait]
		fade["time"] = float(fade["time"]) + step
		var progress: float = clampf(float(fade["time"]) / float(fade["duration"]), 0.0, 1.0)
		# Ease out (cubic): quick at first, slowing down as it arrives.
		var eased: float = 1.0 - pow(1.0 - progress, 3.0)
		portrait.modulate.a = lerpf(float(fade["from"]), float(fade["to"]), eased)
		if fade["rise"]:
			_place_portrait(PORTRAIT_RISE * (1.0 - eased), portrait)
		if progress >= 1.0:
			_fades.erase(portrait)
	if _fades.is_empty():
		set_process(false)


func _stop_fade(portrait: Control) -> void:
	_fades.erase(portrait)


## Puts a portrait `below` pixels under its place (0: in place).
static func _place_portrait(below: float, portrait: Control) -> void:
	portrait.offset_bottom = PORTRAIT_BOTTOM + below
	portrait.offset_top = portrait.offset_bottom - PORTRAIT_HEIGHT


## A faction's colour, lightened until it reads on the black band (the speaker's name, the silhouette).
static func speaker_color(faction: StringName) -> Color:
	var colors: Dictionary = CardPalette.FACTIONS.get(faction, CardPalette.FACTIONS[&"neutral"])
	var color: Color = colors["frame"]
	while CardPalette.contrast(color, Color.BLACK) < SPEAKER_COLOR_CONTRAST:
		color = color.lightened(0.08)
	return color


## The side the current speaker stands on ("left" for the hero).
func speaker_side() -> String:
	return "left" if _on_left else "right"


func line_index() -> int:
	return _index


func _finish() -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	finished.emit()

class_name DialogueBox
extends Control

## A campaign dialogue (docs/functional/05-game-modes.md#campaign), full screen, told like a visual
## novel: the stage's backdrop (if painted), a black band across the bottom with the speaker's name
## and line, and the speaker standing on it — against the left edge for the hero, the right edge for
## the others (the faction icon framed in the faction colour, until character art exists). A tap
## shows the next line; Back (top left, or the device's back) closes it. An Interlude (InterludePlayer) drives
## it step by step: play_lines() chains the lines of each step, show_choices() offers the hero's
## replies in the band.

signal finished
## Back closed the dialogue before its end.
signal cancelled

## A standing figure: tall, like a visual novel's characters.
const PORTRAIT_SIZE: Vector2 = Vector2(440, 700)

var _lines: Array[DialogueLineData] = []
var _index: int = -1
## Called once the lines of play_lines() are shown, instead of closing.
var _lines_done: Callable = Callable()
## Driven by an InterludePlayer: no line until play_lines().
var _manual: bool = false
var _choosing: bool = false
## Who stands on the left (the stage's hero; else the first speaker); the others on the right.
var _hero: StringName = &""
var _backdrop: Texture2D
var _left: PanelContainer
var _right: PanelContainer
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


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var background := ColorRect.new()
	background.color = Palette.BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	if _backdrop != null:
		var backdrop := TextureRect.new()
		backdrop.name = "Backdrop"
		backdrop.texture = _backdrop
		backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(backdrop)

	var column := VBoxContainer.new()
	column.name = "DialogueScene"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.add_theme_constant_override("separation", 0)
	add_child(column)
	var top := Control.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(top)
	# The speaker stands on the band, against the screen's edge on their side.
	var stage_row := HBoxContainer.new()
	stage_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(stage_row)
	_left = _make_portrait("LeftPortrait")
	stage_row.add_child(_left)
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_row.add_child(gap)
	_right = _make_portrait("RightPortrait")
	stage_row.add_child(_right)
	column.add_child(_build_text_box())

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


## The black band across the bottom: the speaker's name, the line (or the hero's replies), the tap hint.
func _build_text_box() -> PanelContainer:
	var box := PanelContainer.new()
	box.name = "TextBox"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color.BLACK
	style.content_margin_left = MenuUI.SCREEN_MARGIN
	style.content_margin_right = MenuUI.SCREEN_MARGIN
	style.content_margin_top = 32
	style.content_margin_bottom = MenuUI.SCREEN_MARGIN
	box.add_theme_stylebox_override("panel", style)
	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 14)
	box.add_child(content)
	_name = MenuUI.label("", 36, Palette.ACCENT)
	_name.name = "SpeakerName"
	_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	content.add_child(_name)
	_text = MenuUI.label("", 32, Palette.TEXT)
	_text.name = "LineText"
	_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(0, 190)
	content.add_child(_text)
	_choices = VBoxContainer.new()
	_choices.name = "Choices"
	_choices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choices.add_theme_constant_override("separation", 14)
	_choices.visible = false
	content.add_child(_choices)
	_hint = MenuUI.label("UI_DIALOGUE_TAP", 22, Palette.TEXT_MUTED)
	_hint.name = "TapHint"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	content.add_child(_hint)
	return box


## A portrait frame (styled per speaker by _style_portrait()), its icon as only child.
static func _make_portrait(node_name: String) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.name = node_name
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.custom_minimum_size = PORTRAIT_SIZE
	frame.size_flags_vertical = Control.SIZE_SHRINK_END
	var icon := TextureRect.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(icon)
	return frame


## The speaker's faction icon in a frame of the faction colour.
static func _style_portrait(frame: PanelContainer, faction: StringName) -> void:
	var colors: Dictionary = CardPalette.FACTIONS.get(faction, CardPalette.FACTIONS[&"neutral"])
	var style: StyleBoxFlat = MenuUI._tile_style(Color(Palette.SURFACE, 0.85), colors["frame"], 6)
	style.set_content_margin_all(70)
	frame.add_theme_stylebox_override("panel", style)
	var icon: TextureRect = frame.get_child(0) as TextureRect
	icon.texture = load("res://ui/icons/faction_%s.svg" % faction) as Texture2D
	icon.modulate = colors["frame"]


func _gui_input(event: InputEvent) -> void:
	var tap: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and event.pressed)
	if tap:
		accept_event()
		next_line()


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
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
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
	_style_portrait(shown, faction)
	shown.modulate.a = 1.0
	(_right if on_left else _left).modulate.a = 0.0
	_name.text = tr("CAMPAIGN_SPEAKER_%s_NAME" % String(speaker).to_upper())
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if on_left else HORIZONTAL_ALIGNMENT_RIGHT


## The side the current speaker stands on ("left" for the hero).
func speaker_side() -> String:
	return "left" if _left.modulate.a > 0.0 else "right"


func line_index() -> int:
	return _index


func _finish() -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	finished.emit()

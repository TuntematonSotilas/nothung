class_name DialogueBox
extends Control

## A campaign dialogue (docs/functional/05-game-modes.md#campaign) over the current screen: the
## speaker's portrait (the faction icon framed in the faction colour, until character art exists),
## name and line — full screen (a stage's introduction, an Interlude), or in a box at the bottom (after a won duel). A tap shows
## the next line; Skip jumps to the end.

signal finished

const PORTRAIT_SIZE: int = 150
const FULLSCREEN_PORTRAIT_SIZE: int = 360

## Full screen (an Interlude): opaque background, large portrait, the line centred under it.
var fullscreen: bool = false
var _lines: Array[DialogueLineData] = []
var _index: int = -1
var _portrait_frame: PanelContainer
var _portrait: TextureRect
var _name: Label
var _text: Label


## Shows `lines` over `parent`, then calls `done` (also when there is no line).
static func play(parent: Control, lines: Array[DialogueLineData], done: Callable = Callable(), full: bool = false) -> DialogueBox:
	var box := DialogueBox.new()
	box.name = "DialogueBox"
	box._lines = lines
	box.fullscreen = full
	if done.is_valid():
		box.finished.connect(done)
	parent.add_child(box)
	return box


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Palette.BG if fullscreen else Color(Palette.BG, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var skip: Button = MenuUI.button("UI_SKIP", 88, 26)
	skip.name = "SkipButton"
	skip.anchor_left = 1.0
	skip.anchor_right = 1.0
	skip.offset_left = -MenuUI.SCREEN_MARGIN - 200
	skip.offset_right = -MenuUI.SCREEN_MARGIN
	skip.offset_top = MenuUI.SCREEN_MARGIN
	skip.offset_bottom = MenuUI.SCREEN_MARGIN + 88
	skip.pressed.connect(_finish)
	add_child(skip)

	_portrait_frame = PanelContainer.new()
	_portrait_frame.name = "Portrait"
	_portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var portrait_size: int = FULLSCREEN_PORTRAIT_SIZE if fullscreen else PORTRAIT_SIZE
	_portrait_frame.custom_minimum_size = Vector2(portrait_size, portrait_size)
	_portrait = TextureRect.new()
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_frame.add_child(_portrait)
	_name = MenuUI.label("", 40 if fullscreen else 32, Palette.ACCENT)
	_name.name = "SpeakerName"
	_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_text = MenuUI.label("", 34 if fullscreen else 30, Palette.TEXT)
	_text.name = "LineText"
	_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var hint: Label = MenuUI.label("UI_DIALOGUE_TAP", 20 if not fullscreen else 24, Palette.TEXT_MUTED)
	hint.name = "TapHint"
	if fullscreen:
		_build_fullscreen(hint)
	else:
		_build_box(hint)
	next_line()


## After a won duel, over the campaign list: a box at the bottom, the portrait on the left of the name and line.
func _build_box(hint: Label) -> void:
	var panel := PanelContainer.new()
	panel.name = "DialoguePanel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = MenuUI._tile_style(Palette.SURFACE, Palette.ACCENT, 3)
	style.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", style)
	panel.anchor_left = 0.0
	panel.anchor_right = 1.0
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = MenuUI.SCREEN_MARGIN
	panel.offset_right = -MenuUI.SCREEN_MARGIN
	panel.offset_bottom = -MenuUI.SCREEN_MARGIN - 40
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(panel)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 28)
	panel.add_child(row)
	_portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_portrait_frame)
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 10)
	row.add_child(texts)
	texts.add_child(_name)
	_text.custom_minimum_size = Vector2(0, 150)
	texts.add_child(_text)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	texts.add_child(hint)


## A stage's introduction (before a duel, an Interlude): full screen, the large portrait, the name and the line centred under it, the tap
## hint at the bottom.
func _build_fullscreen(hint: Label) -> void:
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, MenuUI.SCREEN_MARGIN + 24)
	margin.add_theme_constant_override("margin_top", MenuUI.SCREEN_MARGIN + 120)
	margin.add_theme_constant_override("margin_bottom", MenuUI.SCREEN_MARGIN + 40)
	add_child(margin)
	var column := VBoxContainer.new()
	column.name = "DialogueColumn"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 28)
	margin.add_child(column)
	var top := Control.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(top)
	_portrait_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_portrait_frame)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_name)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.custom_minimum_size = Vector2(0, 260)
	column.add_child(_text)
	var bottom := Control.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(bottom)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)


func _gui_input(event: InputEvent) -> void:
	var tap: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and event.pressed)
	if tap:
		accept_event()
		next_line()


## Shows the next line, or closes after the last one.
func next_line() -> void:
	_index += 1
	if _index >= _lines.size():
		_finish()
		return
	var line: DialogueLineData = _lines[_index]
	var colors: Dictionary = CardPalette.FACTIONS.get(line.faction, CardPalette.FACTIONS[&"neutral"])
	var frame: StyleBoxFlat = MenuUI._tile_style(Palette.BG if not fullscreen else Palette.SURFACE, colors["frame"], 6 if fullscreen else 4)
	frame.set_content_margin_all(60 if fullscreen else 22)
	_portrait_frame.add_theme_stylebox_override("panel", frame)
	_portrait.texture = load("res://ui/icons/faction_%s.svg" % line.faction) as Texture2D
	_portrait.modulate = colors["frame"]
	_name.text = tr("CAMPAIGN_SPEAKER_%s_NAME" % String(line.speaker).to_upper())
	_text.text = tr(line.text)


func line_index() -> int:
	return _index


func _finish() -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	finished.emit()

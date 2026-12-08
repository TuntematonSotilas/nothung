class_name InterludePlayer
extends Node

## Plays an Interlude (docs/functional/05-game-modes.md#interludes-non-combat-stages) in a full-screen
## DialogueBox: each step's lines, then the hero's replies to choose from; the chosen reply is said,
## then the story goes on to its step or ending. Skip jumps to the next choice (never past one), or to
## the ending. The ending is recorded (CampaignProgress.record_ending()) and shown full screen:
## its name, "What if…" when it leaves the libretto, its reward (or "Already found"), the endings
## found; Continue calls `done`.

var stage: CampaignStageData
var _box: DialogueBox
var _parent: Control
var _done: Callable
var _node: InterludeNodeData
## After the lines being played: the step's lines (null) or the chosen reply.
var _reply: InterludeChoiceData
var _skipping: bool = false


## Plays `stage` over `parent`, then calls `done` once its ending is shown and closed.
static func play(parent: Control, interlude: CampaignStageData, done: Callable = Callable()) -> InterludePlayer:
	var player := InterludePlayer.new()
	player.name = "InterludePlayer"
	player.stage = interlude
	player._parent = parent
	player._done = done
	player._box = DialogueBox.open(parent, true)
	player._box.on_skip = player.skip
	parent.add_child(player)
	player._enter(interlude.nodes[0])
	return player


## Skip: through the steps up to the next choice, or to the ending.
func skip() -> void:
	if _box.is_choosing():
		return
	_skipping = true
	_box.end_lines()


func _enter(node: InterludeNodeData) -> void:
	_node = node
	_reply = null
	_box.play_lines(node.lines, _after_lines)
	if _skipping:
		_box.end_lines()


func _after_lines() -> void:
	if _reply != null:
		_go_to(_reply.next, _reply.ending)
	elif not _node.choices.is_empty():
		_skipping = false
		_box.show_choices(_node.choices, _choose)
	else:
		_go_to(_node.next, _node.ending)


func _choose(index: int) -> void:
	_reply = _node.choices[index]
	var lines: Array[DialogueLineData] = [_reply.as_line()]
	_box.play_lines(lines, _after_lines)


func _go_to(next: StringName, ending: StringName) -> void:
	if not String(ending).is_empty():
		_end(stage.ending(ending))
	else:
		_enter(stage.node(next))


func _end(ending: InterludeEndingData) -> void:
	_skipping = false
	var change: Dictionary = CampaignProgress.record_ending(stage, ending)
	var screen: Control = _ending_screen(ending, change)
	_parent.add_child(screen)
	_box.close()


## Full screen: "Ending found", its name, "What if…", the reward, "Endings: 2 / 3", Continue.
func _ending_screen(ending: InterludeEndingData, change: Dictionary) -> Control:
	var screen := ColorRect.new()
	screen.name = "InterludeEnding"
	screen.color = Palette.BG
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_STOP
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, MenuUI.SCREEN_MARGIN + 24)
	margin.add_theme_constant_override("margin_top", MenuUI.SCREEN_MARGIN + 120)
	margin.add_theme_constant_override("margin_bottom", MenuUI.SCREEN_MARGIN + 40)
	screen.add_child(margin)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 28)
	margin.add_child(column)
	var icon := TextureRect.new()
	icon.texture = load("res://ui/icons/interlude.svg") as Texture2D
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(160, 160)
	icon.modulate = Palette.ACCENT
	column.add_child(icon)
	column.add_child(_centered("UI_INTERLUDE_ENDING_FOUND", 28, Palette.TEXT_MUTED))
	var title: Label = _centered("", 48, Palette.ACCENT)
	title.name = "EndingName"
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	title.text = tr(ending.name_key())
	column.add_child(title)
	if not ending.canon:
		var what_if: Label = _centered("UI_INTERLUDE_WHAT_IF", 26, Palette.TEXT_MUTED)
		what_if.name = "WhatIf"
		column.add_child(what_if)
	var reward: Label = _centered("", 30, Palette.ACCENT if change["new"] else Palette.TEXT_MUTED)
	reward.name = "EndingReward"
	reward.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if change["new"]:
		var parts: PackedStringArray = []
		if ending.rhinegold > 0:
			parts.append(tr("UI_REWARD").format({"amount": ending.rhinegold}))
		if ending.xp > 0:
			parts.append(tr("UI_XP_GAINED").format({"amount": ending.xp}))
		reward.text = " · ".join(parts)
	else:
		reward.text = tr("UI_INTERLUDE_ALREADY_FOUND")
	column.add_child(reward)
	var count: Label = _centered("", 26, Palette.TEXT)
	count.name = "EndingsCount"
	count.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	count.text = tr("UI_INTERLUDE_ENDINGS").format({
		"found": CampaignProgress.endings_found(stage).size(),
		"total": stage.endings.size(),
	})
	column.add_child(count)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 40)
	column.add_child(spacer)
	var next: Button = MenuUI.button("UI_CONTINUE", 104, 32)
	next.name = "ContinueButton"
	next.theme_type_variation = &"ButtonPrimary"
	next.pressed.connect(_close.bind(screen, ending))
	column.add_child(next)
	return screen


func _close(screen: Control, ending: InterludeEndingData) -> void:
	screen.queue_free()
	queue_free()
	if _done.is_valid():
		_done.call(ending.id)


func _centered(key: String, font_size: int, color: Color) -> Label:
	var label: Label = MenuUI.label(key, font_size, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

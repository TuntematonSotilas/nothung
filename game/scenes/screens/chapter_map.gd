extends Control

## Campaign chapter map (docs/functional/05-game-modes.md#campaign): the chapter's fixed illustration
## with its stages as nodes, in story order and joined by a path. Done stages can be replayed, the
## next one is open (highlighted), later ones are locked. A tap on a node shows the stage and Play:
## its dialogue, then the duel (or the Interlude). Coming back from a won duel plays its "after"
## dialogue (CampaignProgress.pending_after).

const DUEL_SCENE: String = "res://scenes/screens/duel.tscn"
const NODE_SIZE: int = 112
const BOSS_NODE_SIZE: int = 136
const KIND_ICONS: Dictionary = {
	CampaignStageData.Kind.TUTORIAL: "attack",
	CampaignStageData.Kind.DUEL: "attack",
	CampaignStageData.Kind.BOSS: "boss",
	CampaignStageData.Kind.INTERLUDE: "interlude",
}
const KIND_KEYS: Dictionary = {
	CampaignStageData.Kind.TUTORIAL: "UI_CAMPAIGN_KIND_TUTORIAL",
	CampaignStageData.Kind.DUEL: "UI_CAMPAIGN_KIND_DUEL",
	CampaignStageData.Kind.BOSS: "UI_CAMPAIGN_KIND_BOSS",
	CampaignStageData.Kind.INTERLUDE: "UI_CAMPAIGN_KIND_INTERLUDE",
}
const DIFFICULTY_KEYS: Array[String] = ["UI_DIFFICULTY_EASY", "UI_DIFFICULTY_NORMAL", "UI_DIFFICULTY_HARD"]

var _chapter: CampaignChapterData
var _progress: Label
var _canvas: Control
var _path: Control
var _overlay: Control


func _ready() -> void:
	var chapters: Array[CampaignChapterData] = CardDatabase.chapters()
	for chapter: CampaignChapterData in chapters:
		if CampaignProgress.is_chapter_open(chapter):
			_chapter = chapter
	var column: VBoxContainer = MenuUI.screen_column(self, 20)
	column.add_child(MenuUI.header("UI_CAMPAIGN", MenuUI.rhinegold_counter()))
	if _chapter == null:
		return
	var title: Label = MenuUI.label(_chapter.name_key(), 38, Palette.ACCENT)
	title.name = "ChapterTitle"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	_progress = MenuUI.label("", 24, Palette.TEXT_MUTED)
	_progress.name = "ChapterProgress"
	_progress.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_progress)

	# The map keeps its proportions; nodes are anchored at their place on it.
	var frame := AspectRatioContainer.new()
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.ratio = 1080.0 / 1600.0
	if _chapter.map != null:
		frame.ratio = float(_chapter.map.get_width()) / float(_chapter.map.get_height())
	column.add_child(frame)
	_canvas = Control.new()
	_canvas.name = "MapCanvas"
	_canvas.clip_contents = true
	frame.add_child(_canvas)
	var picture: Control
	if _chapter.map != null:
		var texture := TextureRect.new()
		texture.texture = _chapter.map
		texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		texture.stretch_mode = TextureRect.STRETCH_SCALE
		picture = texture
	else:
		var plain := ColorRect.new()
		plain.color = Palette.SURFACE
		picture = plain
	picture.name = "MapPicture"
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.add_child(picture)
	_path = Control.new()
	_path.name = "MapPath"
	_path.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_path.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_path.draw.connect(_draw_path)
	_canvas.add_child(_path)
	_canvas.resized.connect(_path.queue_redraw)
	_refresh()
	if CampaignProgress.pending_after != &"":
		var stage: CampaignStageData = CardDatabase.get_stage(CampaignProgress.pending_after)
		CampaignProgress.pending_after = &""
		if stage != null:
			DialogueBox.play(self, stage.after, _on_stage_finished.bind(stage))


func chapter() -> CampaignChapterData:
	return _chapter


func _refresh() -> void:
	for child: Node in _canvas.get_children():
		if child.name.begins_with("Stage_"):
			_canvas.remove_child(child)
			child.queue_free()
	var done: int = 0
	for stage: CampaignStageData in _chapter.stages:
		if CampaignProgress.is_done(stage):
			done += 1
		_canvas.add_child(_stage_node(stage))
	_progress.text = tr("UI_CAMPAIGN_PROGRESS").format({"done": done, "total": _chapter.stages.size()})
	_path.queue_redraw()


## A round node with the kind's icon and "Scene 3" under it; gold when done, highlighted when it is
## the next one, dim when locked.
func _stage_node(stage: CampaignStageData) -> Control:
	var done: bool = CampaignProgress.is_done(stage)
	var open: bool = CampaignProgress.is_open(stage)
	var current: bool = open and not done
	var diameter: int = BOSS_NODE_SIZE if stage.kind == CampaignStageData.Kind.BOSS else NODE_SIZE
	var holder := VBoxContainer.new()
	holder.name = "Stage_%s" % stage.id
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_theme_constant_override("separation", 2)
	holder.anchor_left = stage.position.x
	holder.anchor_right = stage.position.x
	holder.anchor_top = stage.position.y
	holder.anchor_bottom = stage.position.y
	var width: float = 220.0
	holder.offset_left = -width * 0.5
	holder.offset_right = width * 0.5
	holder.offset_top = -diameter * 0.5
	holder.offset_bottom = diameter * 0.5 + 34
	var button := Button.new()
	button.name = "StageButton"
	button.custom_minimum_size = Vector2(diameter, diameter)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	var border: Color = Palette.ACCENT if done or current else Palette.BORDER
	if stage.kind == CampaignStageData.Kind.BOSS and not done:
		border = Palette.LIFE if open else Color(Palette.LIFE, 0.45)
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Palette.SURFACE if open else Color(Palette.BG, 0.9)
		style.border_color = border
		style.set_border_width_all(8 if current else 4)
		style.set_corner_radius_all(diameter)
		button.add_theme_stylebox_override(state, style)
	var tint: Color = Palette.ACCENT if done else (Palette.TEXT if open else Color(Palette.TEXT_MUTED, 0.6))
	var icon: TextureRect = MenuUI.button_icon(button, KIND_ICONS[stage.kind], tint, diameter * 0.55)
	button.pressed.connect(show_stage.bind(stage))
	holder.add_child(button)
	if current:
		MenuUI.wiggle(icon)
	var caption: Label = MenuUI.label("", 22, Palette.TEXT if open else Palette.TEXT_MUTED)
	caption.name = "SceneCaption"
	caption.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	caption.text = CampaignProgress.scene_text(stage)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_constant_override("outline_size", 8)
	caption.add_theme_color_override("font_outline_color", Palette.BG)
	holder.add_child(caption)
	return holder


## The path between the stages, in story order: gold up to the next stage, dim after it.
func _draw_path() -> void:
	var stages: Array[CampaignStageData] = _chapter.stages
	for index: int in range(1, stages.size()):
		var from: Vector2 = stages[index - 1].position * _canvas.size
		var to: Vector2 = stages[index].position * _canvas.size
		var reached: bool = CampaignProgress.is_open(stages[index])
		var color: Color = Color(Palette.ACCENT, 0.85) if reached else Color(Palette.TEXT_MUTED, 0.45)
		_path.draw_dashed_line(from, to, color, 6.0, 18.0)


## The stage's panel: scene, name, kind, the duel (hero against opponent, difficulty) or the
## Interlude, the reward, then Play (greyed while locked) and Close.
func show_stage(stage: CampaignStageData) -> void:
	_close_overlay()
	var open: bool = CampaignProgress.is_open(stage)
	var done: bool = CampaignProgress.is_done(stage)
	_overlay = ColorRect.new()
	_overlay.name = "StagePanel"
	(_overlay as ColorRect).color = Color(Palette.BG, 0.85)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	var panel := PanelContainer.new()
	var style: StyleBoxFlat = MenuUI._tile_style(Palette.SURFACE, Palette.ACCENT, 3)
	style.set_content_margin_all(36)
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(860, 0)
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 18)
	panel.add_child(content)

	var scene: Label = _centered("", 24, Palette.TEXT_MUTED)
	scene.text = "%s · %s" % [CampaignProgress.scene_text(stage), tr(KIND_KEYS[stage.kind])]
	content.add_child(scene)
	var title: Label = _centered(stage.name_key(), 40, Palette.ACCENT)
	title.name = "StageName"
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_ALWAYS
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(title)
	if stage.is_duel():
		content.add_child(_versus(stage))
		var difficulty: Label = _centered("", 24, Palette.TEXT_MUTED)
		difficulty.text = tr("UI_CAMPAIGN_DIFFICULTY").format({"difficulty": tr(DIFFICULTY_KEYS[CardDatabase.chapter_of(stage).difficulty]).capitalize()})
		content.add_child(difficulty)
	else:
		var soon: Label = _centered("UI_CAMPAIGN_INTERLUDE_SOON", 24, Palette.TEXT_MUTED)
		soon.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(soon)
	var reward: Label = _centered("", 26, Palette.ACCENT if not done else Palette.TEXT_MUTED)
	reward.name = "StageReward"
	if done:
		reward.text = tr("UI_CAMPAIGN_STAGE_DONE")
	elif stage.rhinegold > 0:
		reward.text = tr("UI_CAMPAIGN_FIRST_WIN").format({"amount": stage.rhinegold})
	content.add_child(reward)
	if not open:
		var locked: Label = _centered("UI_CAMPAIGN_LOCKED", 24, Palette.TEXT_MUTED)
		locked.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(locked)
	var play: Button = MenuUI.button("UI_PLAY", 104, 32)
	play.name = "PlayStageButton"
	play.theme_type_variation = &"ButtonPrimary"
	play.disabled = not open
	play.pressed.connect(play_stage.bind(stage))
	content.add_child(play)
	var close: Button = MenuUI.button("UI_CLOSE", 88, 26)
	close.name = "CloseStageButton"
	close.pressed.connect(_close_overlay)
	content.add_child(close)


## Plays the stage: its dialogue, then the duel; an Interlude (its choices come later) is done once
## its story is told.
func play_stage(stage: CampaignStageData) -> void:
	if not CampaignProgress.is_open(stage):
		return
	_close_overlay()
	DialogueBox.play(self, stage.before, _start_stage.bind(stage))


func _start_stage(stage: CampaignStageData) -> void:
	if not stage.is_duel():
		CampaignProgress.complete(stage)
		_on_stage_finished(stage)
		return
	DuelSetup.next = CampaignProgress.setup_for(stage)
	SceneRouter.go_to(DUEL_SCENE, false)


## After a stage: the map shows the next one; a finished chapter says so.
func _on_stage_finished(_stage: CampaignStageData) -> void:
	_refresh()
	if CampaignProgress.is_chapter_finished(_chapter):
		MenuUI.toast(self, tr("UI_CAMPAIGN_CHAPTER_DONE").format({"chapter": tr(_chapter.name_key())}), "victory")


func handle_back() -> bool:
	if _overlay != null and is_instance_valid(_overlay):
		_close_overlay()
		return true
	return false


func _close_overlay() -> void:
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null


## "Wotan (faction icon) against Fasolt (faction icon)".
func _versus(stage: CampaignStageData) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Versus"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	row.add_child(_side(stage.player_deck.leader))
	row.add_child(MenuUI.label("UI_VERSUS", 26, Palette.TEXT_MUTED))
	row.add_child(_side(stage.opponent_deck.leader))
	return row


func _side(leader: LeaderData) -> HBoxContainer:
	var side := HBoxContainer.new()
	side.add_theme_constant_override("separation", 10)
	var colors: Dictionary = CardPalette.FACTIONS.get(leader.faction, CardPalette.FACTIONS[&"neutral"])
	var icon := TextureRect.new()
	icon.texture = load("res://ui/icons/faction_%s.svg" % leader.faction) as Texture2D
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(44, 44)
	icon.modulate = colors["frame"]
	side.add_child(icon)
	side.add_child(MenuUI.label("LEADER_%s_NAME" % String(leader.id).to_upper(), 30, Palette.TEXT))
	return side


func _centered(key: String, font_size: int, color: Color) -> Label:
	var label: Label = MenuUI.label(key, font_size, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if key.is_empty():
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return label

extends Control

## Campaign (docs/functional/05-game-modes.md#campaign): one scrolling list of every chapter — the
## opera's name and progress, its acts (Das Rheingold: its scenes) and one row per stage. Done stages
## can be replayed, the next one is highlighted, later ones (and chapters not open yet) are locked.
## A tap on a row shows the stage and Play: a duel's introduction (full screen), then the duel; an
## Interlude plays with its choices (InterludePlayer) up to one of its endings; the epilogue is a
## dialogue, done once read. The chapter in view plays its music, if it has one (CHAPTER_MUSIC).

const DUEL_SCENE: String = "res://scenes/screens/duel.tscn"
const KIND_ICONS: Dictionary = {
	CampaignStageData.Kind.TUTORIAL: "attack",
	CampaignStageData.Kind.DUEL: "attack",
	CampaignStageData.Kind.BOSS: "boss",
	CampaignStageData.Kind.INTERLUDE: "interlude",
	CampaignStageData.Kind.EPILOGUE: "ring",
}
const KIND_KEYS: Dictionary = {
	CampaignStageData.Kind.TUTORIAL: "UI_CAMPAIGN_KIND_TUTORIAL",
	CampaignStageData.Kind.DUEL: "UI_CAMPAIGN_KIND_DUEL",
	CampaignStageData.Kind.BOSS: "UI_CAMPAIGN_KIND_BOSS",
	CampaignStageData.Kind.INTERLUDE: "UI_CAMPAIGN_KIND_INTERLUDE",
	CampaignStageData.Kind.EPILOGUE: "UI_CAMPAIGN_KIND_EPILOGUE",
}
const DIFFICULTY_KEYS: Array[String] = ["UI_DIFFICULTY_EASY", "UI_DIFFICULTY_NORMAL", "UI_DIFFICULTY_HARD"]
## The music of a chapter, played by AudioManager while that chapter is in view (rendered by
## tools/music/, docs/tools/audio-tools.md).
const CHAPTER_MUSIC: Dictionary = {
	&"rheingold": "res://assets/audio/music/rhine_motif.ogg",
}

var _scroll: ScrollContainer
var _list: VBoxContainer
var _overlay: Control


func _ready() -> void:
	var column: VBoxContainer = MenuUI.screen_column(self, 24)
	column.add_child(MenuUI.header("UI_CAMPAIGN", MenuUI.rhinegold_counter()))
	_scroll = ScrollContainer.new()
	_scroll.name = "CampaignScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.name = "CampaignList"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 12)
	_scroll.add_child(_list)
	_scroll.get_v_scroll_bar().value_changed.connect(_on_scrolled)
	_refresh()
	_update_music.call_deferred()


func _exit_tree() -> void:
	AudioManager.stop_music()


func _on_scrolled(_value: float) -> void:
	_update_music()


## The chapter in view: the last one whose heading is above the middle of the visible list.
func chapter_in_view() -> StringName:
	var line: float = _scroll.scroll_vertical + _scroll.size.y * 0.5
	var current: StringName = &""
	for chapter: CampaignChapterData in CardDatabase.chapters():
		var heading: Control = _list.get_node_or_null(NodePath("Chapter_%s" % chapter.id)) as Control
		if heading != null and (current.is_empty() or heading.position.y <= line):
			current = chapter.id
	return current


func _update_music() -> void:
	if not is_inside_tree():
		return
	var path: String = CHAPTER_MUSIC.get(chapter_in_view(), "")
	AudioManager.play_music(load(path) as AudioStream if not path.is_empty() else null)


## Lets a swipe that starts on anything in the list (headings, gaps, rows) reach the scroll.
static func _pass_to_scroll(control: Control) -> void:
	if control.mouse_filter == Control.MOUSE_FILTER_STOP:
		control.mouse_filter = Control.MOUSE_FILTER_PASS
	for child: Node in control.get_children():
		if child is Control:
			_pass_to_scroll(child)


func _refresh() -> void:
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var next: Control = null
	for chapter: CampaignChapterData in CardDatabase.chapters():
		var open: bool = CampaignProgress.is_chapter_open(chapter)
		_list.add_child(_chapter_heading(chapter, open))
		var act: int = -1
		var scene: int = -1
		# An opera with acts may open with a prologue (act 0): "Prologue", no scene heading.
		var has_acts: bool = CampaignProgress.has_acts(chapter)
		for stage: CampaignStageData in chapter.stages:
			if stage.kind == CampaignStageData.Kind.EPILOGUE:
				if act != -2:
					act = -2
					_list.add_child(_group_heading(tr("UI_CAMPAIGN_EPILOGUE"), 30, "Epilogue_%s" % chapter.id, open))
			else:
				if stage.act != act:
					act = stage.act
					scene = -1
					if act > 0:
						_list.add_child(_group_heading(CampaignProgress.act_text(act), 30, "Act_%s_%d" % [chapter.id, act], open))
					elif has_acts:
						_list.add_child(_group_heading(tr("UI_CAMPAIGN_PROLOGUE"), 30, "Prologue_%s" % chapter.id, open))
				if stage.scene != scene and not (act == 0 and has_acts):
					scene = stage.scene
					var key: String = TranslationServer.translate("UI_CAMPAIGN_SCENE").format({"scene": scene})
					_list.add_child(_group_heading(key, 26, "Scene_%s_%d_%d" % [chapter.id, act, scene], open))
			var row: Button = _stage_row(stage)
			_list.add_child(row)
			if next == null and CampaignProgress.is_open(stage) and not CampaignProgress.is_done(stage):
				next = row
	_pass_to_scroll(_list)
	if next != null:
		_scroll_to.call_deferred(next)


func _scroll_to(row: Control) -> void:
	await get_tree().process_frame
	if is_instance_valid(row) and is_instance_valid(_scroll):
		_scroll.ensure_control_visible(row)


## The opera's name, "2 / 9 stages" on the right; a chapter not open yet is greyed and says why.
func _chapter_heading(chapter: CampaignChapterData, open: bool) -> VBoxContainer:
	var block := VBoxContainer.new()
	block.name = "Chapter_%s" % chapter.id
	block.add_theme_constant_override("separation", 4)
	if _list.get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size.y = 24
		block.add_child(gap)
	var line := HBoxContainer.new()
	block.add_child(line)
	var title: Label = MenuUI.label(chapter.name_key(), 38, Palette.ACCENT if open else Palette.TEXT_MUTED)
	title.name = "ChapterTitle"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(title)
	var done: int = 0
	for stage: CampaignStageData in chapter.stages:
		if CampaignProgress.is_done(stage):
			done += 1
	var progress: Label = MenuUI.label("", 24, Palette.TEXT_MUTED)
	progress.name = "ChapterProgress"
	progress.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	progress.text = tr("UI_CAMPAIGN_PROGRESS").format({"done": done, "total": chapter.stages.size()})
	progress.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(progress)
	if not open:
		var locked: Label = MenuUI.label("UI_CAMPAIGN_CHAPTER_LOCKED", 22, Palette.TEXT_MUTED)
		locked.name = "ChapterLocked"
		block.add_child(locked)
	var rule := ColorRect.new()
	rule.color = Color(Palette.ACCENT, 0.6) if open else Palette.BORDER
	rule.custom_minimum_size = Vector2(0, 2)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.add_child(rule)
	return block


## "Act II" or "Scene 3", over the stages that follow.
func _group_heading(text: String, font_size: int, node_name: String, open: bool) -> Label:
	var heading: Label = MenuUI.label("", font_size, Palette.TEXT if open else Palette.TEXT_MUTED)
	heading.name = node_name
	heading.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	heading.text = text
	return heading


## A stage: its kind's icon, name and kind, then its state on the right — Done (gold), Play for the
## next one (highlighted, its icon wiggles), or the first-win reward greyed while locked.
func _stage_row(stage: CampaignStageData) -> Button:
	var done: bool = CampaignProgress.is_done(stage)
	var open: bool = CampaignProgress.is_open(stage)
	var current: bool = open and not done
	var row := Button.new()
	row.name = "Stage_%s" % stage.id
	row.focus_mode = Control.FOCUS_NONE
	row.custom_minimum_size = Vector2(0, 116)
	var border: Color = Palette.ACCENT if done or current else Palette.BORDER
	if stage.kind == CampaignStageData.Kind.BOSS and not done:
		border = Palette.LIFE if open else Color(Palette.LIFE, 0.45)
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style: StyleBoxFlat = MenuUI._tile_style(Palette.SURFACE, border, 5 if current else 3)
		row.add_theme_stylebox_override(state, style)
	# A swipe over the rows scrolls the list: the row lets it through, and a press that scrolled is
	# not a tap.
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	PressPick.attach(row, _scroll).tapped.connect(show_stage.bind(stage))
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 24
	line.offset_right = -24
	line.add_theme_constant_override("separation", 22)
	row.add_child(line)
	var icon_tint: Color = Palette.ACCENT if done else (Palette.TEXT if open else Color(Palette.TEXT_MUTED, 0.6))
	var icon := TextureRect.new()
	icon.name = "KindIcon"
	icon.texture = load("res://ui/icons/%s.svg" % KIND_ICONS[stage.kind]) as Texture2D
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(60, 60)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.modulate = icon_tint
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(icon)
	if current:
		MenuUI.wiggle(icon)
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 2)
	line.add_child(texts)
	var title: Label = MenuUI.label(stage.name_key(), 30, Palette.TEXT if open else Palette.TEXT_MUTED)
	title.name = "StageTitle"
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	texts.add_child(title)
	if stage.kind == CampaignStageData.Kind.TUTORIAL:
		texts.add_child(_tutorial_badge())
	else:
		texts.add_child(MenuUI.label(KIND_KEYS[stage.kind], 22, Palette.TEXT_MUTED))
	var state: Label = MenuUI.label("", 24, Palette.TEXT_MUTED)
	state.name = "StageState"
	state.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	state.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var state_box: Control = state
	if done and stage.is_interlude():
		# The endings still to find stand out: one pip per ending (gold when found, hollow when not),
		# the count in gold only once all are found.
		var found: int = CampaignProgress.endings_found(stage).size()
		state.text = tr("UI_CAMPAIGN_ENDINGS_FOUND").format({"found": found, "total": stage.endings.size()})
		state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		state.add_theme_color_override("font_color", Palette.ACCENT if found >= stage.endings.size() else Palette.TEXT)
		var box := VBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		box.add_theme_constant_override("separation", 6)
		box.add_child(_ending_pips(found, stage.endings.size(), 20))
		box.add_child(state)
		state_box = box
	elif done:
		state.text = tr("UI_CAMPAIGN_STAGE_DONE")
		state.add_theme_color_override("font_color", Palette.ACCENT)
	elif current:
		state.text = tr("UI_CAMPAIGN_NEXT")
		state.add_theme_color_override("font_color", Palette.ACCENT)
		state.add_theme_font_size_override("font_size", 28)
	elif stage.rhinegold > 0:
		state.text = tr("UI_REWARD").format({"amount": stage.rhinegold})
	line.add_child(state_box)
	if not open:
		row.modulate = Color(1, 1, 1, 0.7)
	return row


## One pip per ending: gold when found, hollow when still to find.
static func _ending_pips(found: int, total: int, size: int) -> HBoxContainer:
	var pips := HBoxContainer.new()
	pips.name = "EndingPips"
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips.alignment = BoxContainer.ALIGNMENT_CENTER
	pips.add_theme_constant_override("separation", roundi(size * 0.45))
	for index: int in total:
		var pip := Panel.new()
		pip.name = "Pip_%d" % index
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.custom_minimum_size = Vector2(size, size)
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(size)
		style.anti_aliasing = true
		if index < found:
			style.bg_color = Palette.ACCENT
		else:
			style.bg_color = Color(0, 0, 0, 0)
			style.border_color = Palette.TEXT_MUTED
			style.set_border_width_all(maxi(2, roundi(size * 0.14)))
		pip.add_theme_stylebox_override("panel", style)
		pips.add_child(pip)
	return pips


## The tutorial stage's kind, as a gold badge ("TUTORIAL") so it can be found to play it again.
static func _tutorial_badge() -> PanelContainer:
	var badge := PanelContainer.new()
	badge.name = "TutorialBadge"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.ACCENT
	style.set_corner_radius_all(8)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	badge.add_theme_stylebox_override("panel", style)
	var label: Label = MenuUI.label("UI_CAMPAIGN_KIND_TUTORIAL", 20, Palette.BG)
	label.uppercase = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(label)
	return badge


## The stage's panel: scene, name, kind, the duel (hero against opponent, difficulty, special rules) or the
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
	scene.name = "StageScene"
	# The epilogue's place and kind are the same word: say it once.
	if stage.kind == CampaignStageData.Kind.EPILOGUE:
		scene.text = tr(KIND_KEYS[stage.kind])
	else:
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
		var rules: PackedStringArray = PackedStringArray(CampaignProgress.rule_texts(stage))
		if not rules.is_empty():
			var rules_label: Label = _centered("", 26, Palette.TEXT)
			rules_label.name = "StageRules"
			rules_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			rules_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			rules_label.text = "\n".join(rules)
			content.add_child(rules_label)
	elif stage.is_interlude():
		content.add_child(_endings(stage))
	var reward: Label = _centered("", 26, Palette.ACCENT if not done else Palette.TEXT_MUTED)
	reward.name = "StageReward"
	if stage.is_interlude():
		var found: int = CampaignProgress.endings_found(stage).size()
		reward.text = tr("UI_INTERLUDE_ENDINGS").format({"found": found, "total": stage.endings.size()})
		reward.add_theme_color_override("font_color", Palette.ACCENT if found >= stage.endings.size() else Palette.TEXT)
		content.add_child(_ending_pips(found, stage.endings.size(), 26))
	elif done:
		reward.text = tr("UI_CAMPAIGN_STAGE_DONE")
	elif stage.rhinegold > 0:
		var reward_key: String = "UI_CAMPAIGN_FIRST_WIN" if stage.is_duel() else "UI_CAMPAIGN_FIRST_READ"
		reward.text = tr(reward_key).format({"amount": stage.rhinegold})
	content.add_child(reward)
	# An Interlude played but not to all its endings says so, to invite a replay.
	var found_endings: int = CampaignProgress.endings_found(stage).size() if stage.is_interlude() else 0
	if found_endings > 0 and found_endings < stage.endings.size():
		var left: Label = _centered("", 26, Palette.ACCENT)
		left.name = "EndingsLeft"
		left.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		left.text = tr("UI_INTERLUDE_ENDINGS_LEFT").format({"left": stage.endings.size() - found_endings})
		content.add_child(left)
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


## Plays the stage: a duel's introduction, full screen, then the duel; an Interlude with its choices,
## done once one of its endings is reached; the epilogue's dialogue, done once read to its end.
func play_stage(stage: CampaignStageData) -> void:
	if not CampaignProgress.is_open(stage):
		return
	_close_overlay()
	if stage.is_interlude():
		InterludePlayer.play(self, stage, _on_interlude_done.bind(stage))
		return
	if stage.kind == CampaignStageData.Kind.EPILOGUE:
		DialogueBox.play(self, stage.before, _on_epilogue_read.bind(stage), stage)
		return
	DialogueBox.play(self, stage.before, _start_stage.bind(stage), stage)


func _on_interlude_done(_ending: StringName, stage: CampaignStageData) -> void:
	_on_stage_finished(stage)


## The epilogue read: done (its Rhinegold the first time, said in a toast), then the chapter's end.
func _on_epilogue_read(stage: CampaignStageData) -> void:
	var change: Dictionary = CampaignProgress.record_epilogue(stage)
	_on_stage_finished(stage)
	if int(change.get("rhinegold", 0)) > 0:
		MenuUI.toast(self, tr("UI_REWARD").format({"amount": change["rhinegold"]}), "victory")


func _start_stage(stage: CampaignStageData) -> void:
	DuelSetup.next = CampaignProgress.setup_for(stage)
	SceneRouter.go_to(DUEL_SCENE, false)


## After a stage: the list shows the next one; a finished chapter says so.
func _on_stage_finished(stage: CampaignStageData) -> void:
	_refresh()
	var chapter: CampaignChapterData = CardDatabase.chapter_of(stage)
	if chapter != null and CampaignProgress.is_chapter_finished(chapter):
		MenuUI.toast(self, tr("UI_CAMPAIGN_CHAPTER_DONE").format({"chapter": tr(chapter.name_key())}), "victory")


## Back closes, in order: an Interlude's ending (as Continue), a dialogue, the stage panel.
func handle_back() -> bool:
	var ending: Node = find_child("InterludeEnding", false, false)
	if ending != null and not ending.is_queued_for_deletion():
		(ending.find_child("ContinueButton", true, false) as Button).pressed.emit()
		return true
	var box: DialogueBox = find_child("DialogueBox", false, false) as DialogueBox
	if box != null and not box.is_queued_for_deletion():
		box.back()
		return true
	if _overlay != null and is_instance_valid(_overlay):
		_close_overlay()
		return true
	return false


func _close_overlay() -> void:
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null


## An Interlude's endings: the ones found by name, the others "???";
## each with its reward.
func _endings(stage: CampaignStageData) -> VBoxContainer:
	var found: Array = CampaignProgress.endings_found(stage)
	var list := VBoxContainer.new()
	list.name = "Endings"
	list.add_theme_constant_override("separation", 8)
	for ending: InterludeEndingData in stage.endings:
		var known: bool = found.has(String(ending.id))
		var row: Label = _centered("", 26, Palette.TEXT if known else Palette.TEXT_MUTED)
		row.name = "Ending_%s" % ending.id
		row.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		var title: String = tr(ending.name_key()) if known else tr("UI_INTERLUDE_UNKNOWN_ENDING")
		var reward: String = "%s · %s" % [
			tr("UI_REWARD").format({"amount": ending.rhinegold}),
			tr("UI_XP_GAINED").format({"amount": ending.xp}),
		]
		row.text = "%s — %s" % [title, tr("UI_INTERLUDE_ENDING_FOUND") if known else reward]
		list.add_child(row)
	return list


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

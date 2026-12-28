extends Control

## Main menu, from top to bottom: Nibelheim (forge icon, with the Rhinegold) on the left, the player
## level (level, XP bar) in the middle, Achievements (trophy) and Settings (cog) on the right; the title; in the middle, the current deck (Leader portrait, name, Leader) with
## My decks and Change deck under it (with their icons), then Campaign and Quick match side by
## side; Collection, smaller, at the bottom.
## The Android back button quits from here (the menu is the root of the history).
## An interrupted match (SaveManager) is offered first: Resume or Abandon.

const QUICK_MATCH_SCENE: String = "res://scenes/screens/quick_match.tscn"
const SETTINGS_SCENE: String = "res://scenes/screens/settings_menu.tscn"
const COLLECTION_SCENE: String = "res://scenes/screens/collection.tscn"
const DECKS_SCENE: String = "res://scenes/screens/deck_list.tscn"
const NIBELHEIM_SCENE: String = "res://scenes/screens/nibelheim.tscn"
const ACHIEVEMENTS_SCENE: String = "res://scenes/screens/achievements.tscn"
const DUEL_SCENE: String = "res://scenes/screens/duel.tscn"
const CAMPAIGN_SCENE: String = "res://scenes/screens/campaign.tscn"
const PORTRAIT_SIZE: Vector2 = Vector2(300, 390)
const PORTRAIT_BORDER: int = 5
const PORTRAIT_RADIUS: int = 18


func _ready() -> void:
	Achievements.refresh_reached()
	_build()
	if SaveManager.has_match():
		_offer_resume()
	elif should_offer_tutorial():
		_offer_tutorial()


## The first launch: never asked, and the campaign never started.
static func should_offer_tutorial() -> bool:
	return not bool(SaveManager.profile.get("tutorial_offered", false)) and not CampaignProgress.started()


## Asks once whether to play the tutorial; yes opens the campaign, where it is the first scene.
func _offer_tutorial() -> void:
	SaveManager.profile["tutorial_offered"] = true
	SaveManager.save_profile()
	_show_prompt("UI_TUTORIAL_OFFER_TEXT", [
		["UI_TUTORIAL_OFFER_YES", "PlayTutorialButton", true, func() -> void: SceneRouter.go_to(CAMPAIGN_SCENE)],
		["UI_TUTORIAL_OFFER_NO", "SkipTutorialButton", false, Callable()],
	], "UI_TUTORIAL_OFFER_TITLE", "TutorialPrompt")


func _build() -> void:
	var column: VBoxContainer = MenuUI.screen_column(self, 28)
	# The home background chosen in Settings (bought in Nibelheim), over the plain background.
	var home: Texture2D = Cosmetics.texture(Cosmetics.home_background())
	if home != null:
		var backdrop: TextureRect = Cosmetics.backdrop(home)
		backdrop.name = "HomeBackdrop"
		backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(backdrop)
		move_child(backdrop, 1)

	var top := HBoxContainer.new()
	top.name = "TopBar"
	top.add_theme_constant_override("separation", 20)
	column.add_child(top)
	var forge := VBoxContainer.new()
	forge.add_theme_constant_override("separation", 4)
	top.add_child(forge)
	var nibelheim: Button = _icon_button("UI_NIBELHEIM", "nibelheim", Palette.ACCENT)
	nibelheim.name = "NibelheimButton"
	nibelheim.pressed.connect(func() -> void: SceneRouter.go_to(NIBELHEIM_SCENE))
	forge.add_child(nibelheim)
	var rhinegold: Label = MenuUI.label("", 24, Palette.ACCENT)
	rhinegold.name = "RhinegoldLabel"
	rhinegold.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rhinegold.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	rhinegold.text = "%d %s" % [SaveManager.rhinegold(), tr("UI_RHINEGOLD")]
	forge.add_child(rhinegold)
	# The player level in the middle of the top bar; it glows while a level reward waits to be claimed.
	var level := CenterContainer.new()
	level.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(level)
	level.add_child(_level_button())
	var achievements: Button = _icon_button("", "achievements", Palette.ACCENT)
	achievements.name = "AchievementsButton"
	achievements.tooltip_text = "UI_ACHIEVEMENTS"
	achievements.custom_minimum_size = Vector2(96, 96)
	achievements.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	achievements.pressed.connect(func() -> void: SceneRouter.go_to(ACHIEVEMENTS_SCENE))
	top.add_child(achievements)
	# An achievement to claim: the trophy wiggles (the button stays still).
	if Achievements.has_claimable():
		achievements.set_meta(&"claimable", true)
		achievements.icon = null
		MenuUI.wiggle(MenuUI.button_icon(achievements, "achievements", Palette.ACCENT, 52))
	var settings: Button = _icon_button("", "settings", Palette.TEXT)
	settings.name = "SettingsButton"
	settings.tooltip_text = "UI_SETTINGS"
	settings.custom_minimum_size = Vector2(96, 96)
	settings.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	settings.pressed.connect(func() -> void: SceneRouter.go_to(SETTINGS_SCENE))
	top.add_child(settings)

	var title: Label = MenuUI.label("UI_APP_NAME", 80, Palette.TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var subtitle: Label = MenuUI.label("UI_APP_SUBTITLE", 26, Palette.ACCENT)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(subtitle)

	var middle := VBoxContainer.new()
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	middle.add_theme_constant_override("separation", 20)
	column.add_child(middle)
	middle.add_child(_current_deck())
	var deck_buttons := HBoxContainer.new()
	deck_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	deck_buttons.add_theme_constant_override("separation", 16)
	middle.add_child(deck_buttons)
	# My decks first, then Change deck; each with its icon next to the text, centred.
	var decks: Button = _deck_button("UI_MY_DECKS", "my_decks")
	decks.name = "MyDecksButton"
	decks.pressed.connect(func() -> void: SceneRouter.go_to(DECKS_SCENE))
	deck_buttons.add_child(decks)
	var change: Button = _deck_button("UI_CHANGE_DECK", "refresh")
	change.name = "ChangeDeckButton"
	change.disabled = MenuUI.playable_decks().is_empty()
	_dim_content(change)
	change.pressed.connect(func() -> void: DeckPicker.open(self, _rebuild))
	deck_buttons.add_child(change)

	# The game modes sit with the deck, in the middle of the screen.
	var gap := Control.new()
	gap.custom_minimum_size.y = 36
	middle.add_child(gap)
	var modes := HBoxContainer.new()
	modes.add_theme_constant_override("separation", 20)
	middle.add_child(modes)
	var campaign: Button = MenuUI.button("UI_CAMPAIGN", 120, 32)
	campaign.name = "CampaignButton"
	campaign.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	campaign.pressed.connect(func() -> void: SceneRouter.go_to(CAMPAIGN_SCENE))
	modes.add_child(campaign)
	var quick_match: Button = MenuUI.button("UI_QUICK_MATCH", 120, 32)
	quick_match.name = "QuickMatchButton"
	quick_match.theme_type_variation = &"ButtonPrimary"
	quick_match.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quick_match.pressed.connect(func() -> void: SceneRouter.go_to(QUICK_MATCH_SCENE))
	modes.add_child(quick_match)

	var collection: Button = MenuUI.button("UI_COLLECTION", 72, 24)
	collection.name = "CollectionButton"
	collection.custom_minimum_size.x = 320
	collection.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	collection.pressed.connect(func() -> void: SceneRouter.go_to(COLLECTION_SCENE))
	column.add_child(collection)


## Icon (from ui/icons, tinted) and optional text.
func _icon_button(text_key: String, icon_name: String, tint: Color) -> Button:
	var button: Button = MenuUI.button(text_key, 88, 26)
	button.icon = load("res://ui/icons/%s.svg" % icon_name) as Texture2D
	# Next to a text the icon keeps its own size, capped; alone it fills the button.
	button.expand_icon = text_key.is_empty()
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT if not text_key.is_empty() else HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_constant_override("icon_max_width", 52)
	button.add_theme_constant_override("h_separation", 14)
	for state: String in ["icon_normal_color", "icon_pressed_color", "icon_hover_color", "icon_hover_pressed_color", "icon_focus_color"]:
		button.add_theme_color_override(state, tint)
	return button


## The deck Quick match will play: the Leader portrait framed in the faction colour, then — unframed —
## deck name and Leader. Change deck (under it) picks another one. Without a deck ready to play, says
## where to complete one.
func _current_deck() -> Control:
	var entry: Dictionary = MenuUI.current_deck()
	var content := VBoxContainer.new()
	content.name = "CurrentDeck"
	content.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_theme_constant_override("separation", 8)
	var leader: LeaderData = CardDatabase.get_leader(StringName(str(entry.get("leader", ""))))
	var faction: StringName = leader.faction if leader != null else &"neutral"
	content.add_child(_portrait(leader, CardPalette.FACTIONS[faction]))
	if entry.is_empty():
		var none: Label = MenuUI.label("UI_NO_PLAYABLE_DECK", 22, Palette.LIFE)
		none.name = "NoPlayableDeck"
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		none.custom_minimum_size.x = PORTRAIT_SIZE.x
		content.add_child(none)
		return content
	var deck_name: Label = MenuUI.label(MenuUI.deck_name(entry), 30, Palette.TEXT)
	deck_name.name = "CurrentDeckName"
	deck_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	deck_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(deck_name)
	var leader_name: Label = MenuUI.label("LEADER_%s_NAME" % String(leader.id).to_upper(), 24, Palette.TEXT_MUTED)
	leader_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(leader_name)
	return content


## The Leader's art, or the faction icon on the faction colour until the art exists; framed in the
## faction colour.
func _portrait(leader: LeaderData, colors: Dictionary) -> Control:
	var frame := Control.new()
	frame.name = "PortraitFrame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.custom_minimum_size = PORTRAIT_SIZE
	# The picture is clipped to a rounded shape, then the rounded border is drawn over it: both follow
	# the same curve.
	var mask := Panel.new()
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	mask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fill := StyleBoxFlat.new()
	# A painted Leader stands, cut out, on the cards' background; the faction icon on the faction's dark colour.
	fill.bg_color = CardPalette.BACKGROUND if leader != null and leader.art != null else (colors["frame"] as Color).darkened(0.55)
	fill.set_corner_radius_all(PORTRAIT_RADIUS)
	fill.anti_aliasing = true
	mask.add_theme_stylebox_override("panel", fill)
	frame.add_child(mask)
	var picture := TextureRect.new()
	picture.name = "LeaderPortrait"
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if leader != null and leader.art != null:
		picture.texture = leader.art
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	else:
		var faction: String = String(leader.faction) if leader != null else "neutral"
		picture.texture = load("res://ui/icons/faction_%s.svg" % faction) as Texture2D
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.modulate = (colors["frame"] as Color).lightened(0.35)
		picture.offset_left = 80
		picture.offset_right = -80
		picture.offset_top = 100
		picture.offset_bottom = -100
	mask.add_child(picture)
	var border := Panel.new()
	border.name = "PortraitBorder"
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var line := StyleBoxFlat.new()
	line.draw_center = false
	line.border_color = colors["frame"]
	line.set_border_width_all(PORTRAIT_BORDER)
	line.set_corner_radius_all(PORTRAIT_RADIUS)
	line.anti_aliasing = true
	border.add_theme_stylebox_override("panel", line)
	frame.add_child(border)
	return frame


## The level bar; with rewards waiting, the XP rune wiggling (MenuUI.wiggle()) and
## "Reward to claim!", and the whole
## badge is a button (LevelButton, over it) that claims them (claim_level_rewards()).
func _level_button() -> PanelContainer:
	var badge := PanelContainer.new()
	badge.name = "LevelBadge"
	var pending: bool = not PlayerLevel.pending_rewards().is_empty()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	badge.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	badge.add_child(box)
	# A reward to claim: the XP rune, left of the bar and centred on it, wiggles.
	var rune: TextureRect = null
	if pending:
		rune = TextureRect.new()
		rune.name = "LevelRewardIcon"
		rune.texture = load("res://ui/icons/xp.svg") as Texture2D
		rune.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rune.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rune.custom_minimum_size = Vector2(40, 40)
		rune.modulate = Palette.ACCENT
		MenuUI.wiggle(rune)
	box.add_child(MenuUI.level_bar(220, rune))
	if pending:
		var ready: Label = MenuUI.label("UI_LEVEL_REWARD_READY", 20, Palette.ACCENT)
		ready.name = "LevelRewardReady"
		ready.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(ready)
	for child: Node in box.find_children("*", "Control", true, false):
		(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Transparent, over the badge (a PanelContainer gives every child its whole rect).
	var button := Button.new()
	button.name = "LevelButton"
	button.focus_mode = Control.FOCUS_NONE
	button.flat = true
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.disabled = not pending
	badge.add_child(button)
	if pending:
		button.pressed.connect(claim_level_rewards)
	return badge


## A deck button (My decks, Change deck): icon then text, centred together (a Button lays its own icon
## out at the edge).
func _deck_button(text_key: String, icon_name: String) -> Button:
	var button: Button = MenuUI.button("", 88, 26)
	button.custom_minimum_size.x = 340
	var center := CenterContainer.new()
	center.name = "Content"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.add_child(center)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	center.add_child(row)
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture = load("res://ui/icons/%s.svg" % icon_name) as Texture2D
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(40, 40)
	icon.modulate = Palette.TEXT
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var label: Label = MenuUI.label(text_key, 26, Palette.TEXT)
	label.name = "Text"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	return button


## A disabled deck button greys its icon and text like a plain button's.
func _dim_content(button: Button) -> void:
	if not button.disabled:
		return
	(button.find_child("Icon", true, false) as Control).modulate = Palette.TEXT_DISABLED
	(button.find_child("Text", true, false) as Label).add_theme_color_override("font_color", Palette.TEXT_DISABLED)


## Claims the level rewards waiting: their Rhinegold, a message at the top, the menu rebuilt.
func claim_level_rewards() -> void:
	var claim: Dictionary = PlayerLevel.claim_rewards()
	if (claim["levels"] as Array).is_empty():
		return
	_rebuild()
	MenuUI.toast(self, PlayerLevel.claimed_text(claim), "xp")


func _rebuild() -> void:
	for child: Node in get_children():
		if child.name != "ResumePrompt":
			remove_child(child)
			child.queue_free()
	_build()


## Replays the saved match first: one that no longer replays (update, unknown card, rejected action)
## is set aside and explained instead of being offered.
func _offer_resume() -> void:
	var record: MatchRecord = MatchRecord.from_dict(SaveManager.load_match())
	if record == null or record.replay(CardDatabase) == null:
		SaveManager.keep_failed_match()
		_show_prompt("UI_RESUME_FAILED", [["UI_CLOSE", "CloseResumeFailedButton", true, Callable()]])
		return
	_show_prompt("UI_RESUME_MATCH_TEXT", [
		["UI_RESUME", "ResumeMatchButton", true, _resume.bind(record)],
		["UI_ABANDON", "AbandonMatchButton", false, SaveManager.delete_match],
	], "UI_RESUME_MATCH_TITLE")


func _resume(record: MatchRecord) -> void:
	var decks: Array[DeckData] = record.rebuild_decks(CardDatabase)
	var setup := DuelSetup.new(decks[0], decks[1], record.difficulty as AIProfile.Difficulty)
	var stage: CampaignStageData = CardDatabase.get_stage(record.campaign_stage) if record.campaign_stage != &"" else null
	if stage != null:
		# A campaign duel: its rewards, and leaving goes back to the campaign.
		setup.campaign_stage = stage
		setup.personality = stage.ai_personality as AIProfile.Personality
	else:
		setup.rewards = true
	setup.resume = record
	DuelSetup.next = setup
	SceneRouter.go_to(DUEL_SCENE)


## Modal panel over the menu; every button closes it, then runs its action.
## buttons: [text key, node name, primary, action].
func _show_prompt(text_key: String, buttons: Array, title_key: String = "", node_name: String = "ResumePrompt") -> void:
	var overlay := ColorRect.new()
	overlay.name = node_name
	overlay.color = Color(Palette.BG, 0.9)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 820
	var style: StyleBoxFlat = MenuUI._tile_style(Palette.SURFACE, Palette.ACCENT, 3)
	style.set_content_margin_all(40)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 28)
	panel.add_child(content)
	if not title_key.is_empty():
		var title: Label = MenuUI.label(title_key, 40, Palette.ACCENT)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(title)
	var text: Label = MenuUI.label(text_key, 28)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(text)
	for entry: Array in buttons:
		var button: Button = MenuUI.button(entry[0])
		button.name = entry[1]
		if entry[2]:
			button.theme_type_variation = &"ButtonPrimary"
		var action: Callable = entry[3]
		button.pressed.connect(func() -> void:
			overlay.queue_free()
			if action.is_valid():
				action.call())
		content.add_child(button)

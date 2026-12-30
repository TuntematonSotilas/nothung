extends Control

## Credits (opened from Settings, docs/functional/07-ui-ux.md): the game and its author, after Wagner;
## the music (score, sample banks); the sound effects; the game-icons.net icons by author (CC BY 3.0); the engine, its
## licence and, folded behind a button, its third-party components. The content comes from Credits
## (data/credits.gd).

const TEXT_WIDTH: int = 900


func _ready() -> void:
	var column: VBoxContainer = MenuUI.screen_column(self, 24)
	column.add_child(MenuUI.header("UI_CREDITS"))
	var scroll := ScrollContainer.new()
	scroll.name = "CreditsScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var body := VBoxContainer.new()
	body.name = "CreditsBody"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	scroll.add_child(body)

	var game: VBoxContainer = _section(body, "GameSection", "")
	game.add_child(_line(tr("UI_APP_NAME"), 48, Palette.ACCENT))
	game.add_child(_line(tr("UI_APP_SUBTITLE"), 26, Palette.TEXT_MUTED))
	game.add_child(_line(tr("UI_CREDITS_CREATED_BY").format({"author": Credits.AUTHOR}), 28))
	game.add_child(_line(tr("UI_CREDITS_AFTER_WAGNER"), 24, Palette.TEXT_MUTED))

	var music: VBoxContainer = _section(body, "MusicSection", "UI_CREDITS_MUSIC")
	music.add_child(_line(tr("UI_CREDITS_MUSIC_INTRO"), 24, Palette.TEXT_MUTED))
	for track: Dictionary in Credits.MUSIC:
		var entry: VBoxContainer = _entry(music, "Music_%s" % String(track["file"]).get_basename())
		entry.add_child(_line(tr(track["title"]), 28))
		entry.add_child(_line(tr("UI_CREDITS_SCORE").format({"score": track["score"]}), 22, Palette.TEXT_MUTED))
		entry.add_child(_line(tr("UI_CREDITS_SAMPLES").format({"samples": track["samples"]}), 22, Palette.TEXT_MUTED))

	var sounds: VBoxContainer = _section(body, "SoundsSection", "UI_CREDITS_SOUNDS")
	for sound: Dictionary in Credits.SOUNDS:
		var credit: String = sound["credit"]
		var entry: VBoxContainer = _entry(sounds, "Sound_%s" % String(sound["file"]).get_basename())
		entry.add_child(_line(tr(sound["label"]), 26))
		entry.add_child(_line(tr(credit) if credit.begins_with("UI_") else credit, 22, Palette.TEXT_MUTED))

	var icons: VBoxContainer = _section(body, "IconsSection", "UI_CREDITS_ICONS")
	icons.add_child(_line(tr("UI_CREDITS_ICONS_INTRO").format({"source": Credits.ICONS_SOURCE, "licence": Credits.ICONS_LICENCE}), 24, Palette.TEXT_MUTED))
	for pair: Array in Credits.icons_by_author():
		var entry: VBoxContainer = _entry(icons, "Icons_%s" % pair[0])
		entry.add_child(_line(pair[0], 28))
		entry.add_child(_line(", ".join(pair[1] as PackedStringArray), 22, Palette.TEXT_MUTED))

	var engine: VBoxContainer = _section(body, "EngineSection", "UI_CREDITS_ENGINE")
	engine.add_child(_line(tr("UI_CREDITS_ENGINE_INTRO"), 24, Palette.TEXT_MUTED))
	var licence: Label = _line(Engine.get_license_text(), 18, Palette.TEXT_MUTED)
	licence.name = "EngineLicence"
	engine.add_child(licence)
	# The components' list is long (licences Godot asks to include): folded until asked for.
	var unfold: Button = MenuUI.button("UI_CREDITS_THIRD_PARTY", 88, 24)
	unfold.name = "ThirdPartyButton"
	unfold.toggle_mode = true
	engine.add_child(unfold)
	var components: Label = _line("\n".join(Credits.engine_components()), 18, Palette.TEXT_MUTED)
	components.name = "EngineComponents"
	components.visible = false
	engine.add_child(components)
	unfold.toggled.connect(func(shown: bool) -> void: components.visible = shown)


## A section: a gap, its heading (none for the first) and a column for its lines.
func _section(body: VBoxContainer, node_name: String, heading_key: String) -> VBoxContainer:
	var section := VBoxContainer.new()
	section.name = node_name
	section.add_theme_constant_override("separation", 12)
	if not heading_key.is_empty():
		var gap := Control.new()
		gap.custom_minimum_size.y = 24
		section.add_child(gap)
		var heading: Label = MenuUI.label(heading_key, 30, Palette.ACCENT)
		heading.name = "Heading"
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		section.add_child(heading)
	body.add_child(section)
	return section


func _entry(section: VBoxContainer, node_name: String) -> VBoxContainer:
	var entry := VBoxContainer.new()
	entry.name = node_name.validate_node_name()
	entry.add_theme_constant_override("separation", 2)
	section.add_child(entry)
	return entry


## Text already translated (or a proper name): centred, wrapped, not translated again.
func _line(text: String, font_size: int, color: Color = Palette.TEXT) -> Label:
	var label: Label = MenuUI.label("", font_size, color)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = TEXT_WIDTH
	label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return label

class_name CardView
extends Button

signal zoom_requested(data: CardData, instance: CardInstance)
signal drop_requested(drag_data: Dictionary, target_uid: int, target_player: int)
signal drag_started(drag_data: Dictionary)
signal drag_moved(drag_data: Dictionary, position: Vector2)
signal drag_released(drag_data: Dictionary, position: Vector2)

const CARD_SIZE: Vector2 = Vector2(216, 310)
const LONG_PRESS_DURATION: float = 0.55
## Space between the frame and the card face (at hand size).
const FACE_MARGIN: float = 14.0
## Every frame is a rectangle; units keep a thin border, spells / artifacts / relics a double border
## whose motif tells the type (CardFrameBand). Corner radius at hand size.
const UNIT_RADIUS: float = 8.0
const BAND_RADIUS: float = 4.0
## Space between the double border and the card face (at hand size).
const BAND_FACE_GAP: float = 4.0
const KEYWORD_ORDER: Array[StringName] = [&"guard", &"flying", &"charge", &"invisible", &"valhalla"]
const KEYWORD_ICON_PATHS: Dictionary = {
	&"guard": "res://ui/icons/trait_guard.svg",
	&"flying": "res://ui/icons/trait_flying.svg",
	&"charge": "res://ui/icons/trait_charge.svg",
	&"invisible": "res://ui/icons/trait_invisible.svg",
	&"valhalla": "res://ui/icons/trait_valhalla.svg",
}

var card_data: CardData
var card_instance: CardInstance
var _selected: bool = false
## &"ready" (can attack now), &"target" (valid enemy target of the current selection),
## &"friendly_target" (valid target among the player's own cards) or &"".
var _highlight: StringName = &""
var _draggable: bool = false
var _drop_player: int = -1
var _drag_kind: String = "hand"
var _zoom_allowed: bool = true
var _zoom_blocked: bool = false
var _long_press_triggered: bool = false
var _drag_triggered: bool = false
var _drag_active: bool = false
var _long_press_timer: Timer
var _press_position: Vector2
var _press_active: bool = false
var _view_scale: float = 1.0
var _view_scale_configured: bool = false
var _show_face_rules: bool = true
var _face_k: float = 1.0
var _content: VBoxContainer
var _name_banner: PanelContainer
var _cost_stone: PanelContainer
var _cost_icon: TextureRect
var _cost_label: Label
var _frame_band: CardFrameBand
var _type_label: Label
var _type_icon: TextureRect
var _rarity_badge: PanelContainer
var _rarity_label: Label
var _name_label: Label
var _art: TextureRect
var _no_art_spacer: Control
var _rules_label: Label
var _keyword_row: HBoxContainer
var _relic_badge: PanelContainer
var _relic_icon: TextureRect
var _relic_label: Label
var _stats_row: HBoxContainer
var _attack_stone: PanelContainer
var _attack_icon: TextureRect
var _attack_label: Label
var _health_stone: PanelContainer
var _health_label: Label
var _health_icon: TextureRect


func _ready() -> void:
	if not _view_scale_configured:
		_apply_view_scale()
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_apply_styles()
	add_theme_color_override("font_color", Palette.TEXT)
	_long_press_timer = Timer.new()
	_long_press_timer.one_shot = true
	_long_press_timer.wait_time = LONG_PRESS_DURATION
	_long_press_timer.timeout.connect(_on_long_press_timeout)
	add_child(_long_press_timer)
	add_to_group("duel_card_views")
	set_process_input(true)


## Binds this view to a card definition and optional match instance.
func set_card(
	data: CardData,
	instance: CardInstance = null,
	draggable: bool = false,
	drop_player: int = -1,
	drag_kind: String = "hand",
	zoom_allowed: bool = true,
	show_face_rules: bool = true
) -> void:
	card_data = data
	card_instance = instance
	_draggable = draggable
	_drop_player = drop_player
	_drag_kind = drag_kind
	_zoom_allowed = zoom_allowed
	_show_face_rules = show_face_rules
	_refresh_text()
	if is_inside_tree():
		_apply_styles()


## Returns whether the last press was consumed by the zoom gesture.
func consume_long_press() -> bool:
	var triggered: bool = _long_press_triggered
	_long_press_triggered = false
	return triggered


## Copy of the card as currently drawn: the match may already have changed its stats (animations replay the old ones).
func shown_instance() -> CardInstance:
	if card_instance == null:
		return null
	var copy: CardInstance = card_instance.duplicate_instance()
	if _attack_stone != null and _attack_stone.visible:
		copy.attack = int(_attack_label.text)
		copy.health = int(_health_label.text)
	return copy


func consume_drag() -> bool:
	var triggered: bool = _drag_triggered
	_drag_triggered = false
	return triggered


## Highlights a selected card or target.
func set_selected(value: bool) -> void:
	_selected = value
	if is_inside_tree():
		_apply_styles()


## Highlights a unit ready to attack (&"ready"), a valid enemy target (&"target", red) or a valid own
## target (&"friendly_target", green); &"" clears it.
func set_highlight(kind: StringName) -> void:
	_highlight = kind
	if is_inside_tree():
		_apply_styles()


func set_zoom_blocked(value: bool) -> void:
	_zoom_blocked = value


func set_view_scale(value: float) -> void:
	_view_scale = value
	_view_scale_configured = true
	_apply_view_scale()


func _apply_view_scale() -> void:
	custom_minimum_size = CARD_SIZE * _view_scale
	_apply_face_scale()


func _input(event: InputEvent) -> void:
	if not _zoom_allowed or _zoom_blocked:
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed and is_topmost_at(touch.position):
			_begin_press(touch.position)
		elif not touch.pressed:
			_end_press(touch.position)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mouse: InputEventMouseButton = event as InputEventMouseButton
		if mouse.pressed and is_topmost_at(mouse.position):
			_begin_press(mouse.position)
		elif not mouse.pressed:
			_end_press(mouse.position)
	elif event is InputEventScreenDrag and (_press_active or _drag_active):
		_cancel_moved_press((event as InputEventScreenDrag).position)
	elif event is InputEventMouseMotion and (_press_active or _drag_active):
		_cancel_moved_press((event as InputEventMouseMotion).position)


## Whether a press at `position` (global) is on this card and not on a sibling card drawn over it (the
## overlapping hand: the next card, or the raised selected card), so only the card seen there reacts.
func is_topmost_at(position: Vector2) -> bool:
	if not is_visible_in_tree() or not get_global_rect().has_point(position):
		return false
	var parent: Node = get_parent()
	if parent == null:
		return true
	var own_index: int = get_index()
	for sibling: Node in parent.get_children():
		if sibling == self or not sibling is CardView:
			continue
		var other: CardView = sibling as CardView
		if not other.is_visible_in_tree() or not other.get_global_rect().has_point(position):
			continue
		if other.z_index > z_index or (other.z_index == z_index and other.get_index() > own_index):
			return false
	return true


func _begin_press(position: Vector2) -> void:
	_press_position = position
	_press_active = true
	_drag_triggered = false
	_start_long_press()


func _end_press(position: Vector2) -> void:
	if _drag_active:
		_drag_active = false
		_drag_triggered = true
		# Handle the input before emitting: the listener may play the card and remove this view from the tree.
		get_viewport().set_input_as_handled()
		drag_released.emit(_drag_data(), position)
		if not is_inside_tree():
			return
	if _press_active:
		_press_active = false
		_stop_long_press()


func _cancel_moved_press(position: Vector2) -> void:
	if _drag_active:
		drag_moved.emit(_drag_data(), position)
	elif _press_active and position.distance_to(_press_position) > 18.0:
		_press_active = false
		_stop_long_press()
		_drag_active = _draggable and card_instance != null
		if _drag_active:
			drag_started.emit(_drag_data())
			drag_moved.emit(_drag_data(), position)


func _get_drag_data(_at_position: Vector2) -> Variant:
	# Touch drags use the custom preview and release path for consistent Android rendering.
	return null


func _drag_data() -> Dictionary:
	return {"kind": _drag_kind, "uid": card_instance.uid}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return (
		data is Dictionary
		and (data as Dictionary).get("kind", "") == "hand"
		and card_instance != null
		and _drop_player >= 0
	)


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if _can_drop_data(_at_position, data):
		drop_requested.emit(data as Dictionary, card_instance.uid, _drop_player)


func _start_long_press() -> void:
	_long_press_triggered = false
	_long_press_timer.start()


func _stop_long_press() -> void:
	_long_press_timer.stop()


func _on_long_press_timeout() -> void:
	if card_data == null:
		return
	_long_press_triggered = true
	zoom_requested.emit(card_data, card_instance)


## "unit", "spell", "artifact" or "relic": names the type icon and the UI_TYPE_* translation key.
static func type_id_of(data: CardData) -> String:
	return "relic" if data.is_relic() else String(CardData.Type.keys()[data.type]).to_lower()


## Returns the localized rules shown on art-less card faces and in enlarged card views.
static func rules_text_for(data: CardData, instance: CardInstance = null) -> String:
	if data == null:
		return ""
	var key: String = "CARD_%s_RULES" % String(data.id).to_upper()
	var rules: String = TranslationServer.translate(key)
	if rules == key:
		return ""
	var invisible: String = TranslationServer.translate("UI_TRAIT_INVISIBLE")
	if (
		instance != null
		and instance.statuses.has(&"revealed")
		and instance.has_keyword(&"invisible")
		and rules.contains(invisible)
	):
		rules = rules.replace(invisible, struck_through(invisible))
	return rules


## Standard traits with an icon, in a consistent order regardless of the Resource's array order.
static func keyword_ids(data: CardData) -> Array[StringName]:
	var result: Array[StringName] = []
	if data == null:
		return result
	for keyword: StringName in KEYWORD_ORDER:
		if data.keywords.has(keyword) or data.relic_keywords.has(keyword):
			result.append(keyword)
	return result


## The card's rules without the lines that only name a standard trait ("Flying."): the trait legend of
## the enlarged views explains those.
static func rules_without_traits(data: CardData, instance: CardInstance = null) -> String:
	var rules: String = rules_text_for(data, instance)
	var trait_lines: Array[String] = []
	for keyword: StringName in keyword_ids(data):
		var trait_name: String = TranslationServer.translate("UI_TRAIT_%s" % String(keyword).to_upper())
		trait_lines.append(trait_name + ".")
		trait_lines.append(struck_through(trait_name) + ".")
	var kept: PackedStringArray = []
	for line: String in rules.split("\n"):
		if not trait_lines.has(line.strip_edges()):
			kept.append(line)
	return "\n".join(kept).strip_edges()


## The enlarged views' legend under the card: one row per standard trait, then the rarity. Each row:
## the icon (the rarity's badge) with its name under it, and what it means. A revealed Invisible unit's
## row is struck through and dimmed, as on the card.
## The enlarged views' "Rarity: Common" line, set at the top right above the card.
static func rarity_label(data: CardData, font_size: int) -> Label:
	var label: Label = Label.new()
	label.name = "RarityLabel"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.text = TranslationServer.translate("UI_RARITY_LABEL").format({
		"rarity": TranslationServer.translate("UI_RARITY_%s" % String(CardData.Rarity.keys()[data.rarity]))})
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	return label


static func trait_legend(data: CardData, instance: CardInstance, width: float, font_size: int) -> VBoxContainer:
	var legend: VBoxContainer = VBoxContainer.new()
	legend.name = "TraitLegend"
	legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	legend.custom_minimum_size.x = width
	legend.add_theme_constant_override("separation", roundi(font_size * 0.6))
	if data == null:
		return legend
	var revealed: bool = instance != null and instance.statuses.has(&"revealed") and instance.has_keyword(&"invisible")
	for keyword: StringName in keyword_ids(data):
		var dimmed: bool = keyword == &"invisible" and revealed
		var icon: TextureRect = TextureRect.new()
		icon.texture = load(str(KEYWORD_ICON_PATHS[keyword])) as Texture2D
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.modulate = Palette.TEXT_MUTED if dimmed else CardPalette.TEXT_LIGHT
		var key: String = "UI_TRAIT_%s" % String(keyword).to_upper()
		var trait_name: String = TranslationServer.translate(key)
		legend.add_child(_legend_row("Trait_%s" % String(keyword), icon, struck_through(trait_name) if dimmed else trait_name,
				TranslationServer.translate(key + "_HELP"), font_size, dimmed))
	return legend


## A legend row: `icon` with `title` under it (a fixed column, so the texts line up), then `help`.
static func _legend_row(row_name: String, icon: Control, title: String, help: String, font_size: int, dimmed: bool) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = row_name
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", roundi(font_size * 0.8))
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "Key"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.custom_minimum_size.x = roundi(font_size * 5.5)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", roundi(font_size * 0.2))
	row.add_child(column)
	icon.name = "Icon"
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.custom_minimum_size = Vector2.ONE * roundi(font_size * 1.6)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(icon)
	var name_label: Label = Label.new()
	name_label.name = "Name"
	name_label.text = title
	name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", roundi(font_size * 0.85))
	name_label.add_theme_color_override("font_color", Palette.TEXT_MUTED if dimmed else Palette.ACCENT)
	column.add_child(name_label)
	var text: Label = Label.new()
	text.name = "Text"
	text.text = help
	text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_font_size_override("font_size", font_size)
	text.add_theme_color_override("font_color", Palette.TEXT_MUTED if dimmed else Palette.TEXT)
	row.add_child(text)
	return row


func _refresh_text() -> void:
	text = ""
	_ensure_content()
	if card_data == null:
		_content.visible = false
		tooltip_text = ""
		return
	_content.visible = true
	var card_name: String = tr("CARD_%s_NAME" % String(card_data.id).to_upper())
	_cost_label.text = str(card_data.cost)
	var type_id: String = type_id_of(card_data)
	_type_label.text = tr("UI_TYPE_%s" % type_id.to_upper())
	_rarity_label.text = CardPalette.rarity_letter(card_data.rarity)
	_set_icon(_type_icon, "res://ui/icons/type_%s.svg" % type_id)
	_name_label.text = card_name
	var is_unit: bool = card_data.type == CardData.Type.UNIT
	_attack_stone.visible = is_unit
	_health_stone.visible = is_unit
	if is_unit:
		_attack_label.text = str(card_instance.attack if card_instance != null else card_data.attack)
		_health_label.text = str(card_instance.health if card_instance != null else card_data.health)
	_art.texture = card_data.art
	_art.visible = card_data.art != null
	_no_art_spacer.visible = card_data.art == null
	_rules_label.text = rules_text_for(card_data, card_instance)
	_rules_label.visible = _show_face_rules and card_data.art == null and not _rules_label.text.is_empty()
	_refresh_keyword_icons()
	var relic: CardInstance = card_instance.relic if card_instance != null else null
	_relic_badge.visible = relic != null
	if relic != null:
		_relic_label.text = tr("CARD_%s_NAME" % String(relic.data.id).to_upper())
	_apply_face_colors()
	# The face margin depends on the type (double border or not).
	_apply_face_scale()
	tooltip_text = card_name
	if relic != null:
		tooltip_text += "\n" + _relic_label.text


func _refresh_keyword_icons() -> void:
	for child: Node in _keyword_row.get_children():
		_keyword_row.remove_child(child)
		child.free()
	_keyword_row.visible = false
	for keyword: StringName in keyword_ids(card_data):
		var icon_path: String = str(KEYWORD_ICON_PATHS[keyword])
		var texture: Texture2D = load(icon_path) as Texture2D
		if texture == null:
			push_error("Could not load keyword icon: %s" % icon_path)
			continue
		var icon: TextureRect = TextureRect.new()
		icon.name = "KeywordIcon_%s" % String(keyword)
		icon.texture = texture
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(18, 18)
		icon.modulate = Color(CardPalette.TEXT_LIGHT, 0.65)
		icon.mouse_filter = Control.MOUSE_FILTER_PASS
		icon.tooltip_text = tr("UI_TRAIT_%s" % String(keyword).to_upper())
		if keyword == &"invisible" and is_revealed():
			icon.modulate = Palette.TEXT_MUTED
			icon.tooltip_text = struck_through(icon.tooltip_text)
		_keyword_row.add_child(icon)
	_keyword_row.visible = _keyword_row.get_child_count() > 0


## `text` struck through with a combining stroke after each letter (U+0336): the game font has no
## strikethrough line of its own, so RichTextLabel's [s] would not show.
static func struck_through(text: String) -> String:
	var out: String = ""
	for character: String in text:
		out += character + String.chr(0x0336)
	return out


## An Invisible unit that has attacked: revealed, its Invisible trait is shown struck through.
func is_revealed() -> bool:
	return card_instance != null and card_instance.statuses.has(&"revealed") and card_instance.has_keyword(&"invisible")


## Card face: cost and rarity badge (the frame colour gives the faction); name banner; illustration and keyword icons;
## attack / health (units) and the card type at the bottom.
## Children of a Button do not change its size, so the card keeps its fixed size whatever the text.
func _ensure_content() -> void:
	if _content != null:
		return
	# No clipping: the highlight glow and the name banner draw outside the face (texts clip themselves).
	clip_contents = false
	# Double border of spells / artifacts / relics, behind the face.
	_frame_band = CardFrameBand.new()
	_frame_band.name = "FrameBand"
	_frame_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame_band.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_frame_band)
	_content = VBoxContainer.new()
	_content.name = "CardFace"
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_content)

	var top: HBoxContainer = HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(top)
	_cost_stone = _make_stone("CostStone")
	top.add_child(_cost_stone)
	var cost_row: HBoxContainer = _stone_row(_cost_stone)
	_cost_icon = _make_icon("energy", Palette.ENERGY)
	cost_row.add_child(_cost_icon)
	_cost_label = _make_label("CostLabel", Palette.ENERGY)
	cost_row.add_child(_cost_label)
	var top_gap: Control = Control.new()
	top_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(top_gap)
	# Rarity badge in the corner: a letter (C / R / E / L) on the rarity colour, so colour is never the only cue.
	_rarity_badge = PanelContainer.new()
	_rarity_badge.name = "RarityBadge"
	_rarity_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rarity_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_rarity_badge)
	_rarity_label = _make_label("RarityLabel", CardPalette.TEXT_DARK)
	_rarity_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_rarity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rarity_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rarity_badge.add_child(_rarity_label)

	_name_label = _make_label("NameLabel", Palette.TEXT)
	# Left-aligned with the stats, so they stay visible when hand cards overlap.
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_label.max_lines_visible = 2
	# The name sits on a banner in the faction colour.
	_name_banner = PanelContainer.new()
	_name_banner.name = "NameBanner"
	_name_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_banner.add_child(_name_label)
	_content.add_child(_name_banner)

	_art = TextureRect.new()
	_art.name = "Artwork"
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_art.clip_contents = true
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.visible = false
	_content.add_child(_art)

	_no_art_spacer = Control.new()
	_no_art_spacer.name = "NoArtworkSpacer"
	_no_art_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_no_art_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(_no_art_spacer)

	_rules_label = _make_label("RulesLabel", Palette.TEXT)
	_rules_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rules_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_content.add_child(_rules_label)

	# The Relic carried by a unit (Nothung, Tarnhelm…), just above its stats: it is not in the artifact column.
	_relic_badge = PanelContainer.new()
	_relic_badge.name = "RelicBadge"
	_relic_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_relic_badge.visible = false
	_content.add_child(_relic_badge)
	var relic_row: HBoxContainer = HBoxContainer.new()
	relic_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	relic_row.add_theme_constant_override("separation", 3)
	_relic_badge.add_child(relic_row)
	# The Relic type icon once drawn (ui/icons/type_relic.svg), hidden until then like the type icons.
	_relic_icon = _make_icon_slot("RelicIcon")
	_set_icon(_relic_icon, "res://ui/icons/type_relic.svg")
	relic_row.add_child(_relic_icon)
	_relic_label = _make_label("RelicName", CardPalette.TEXT_LIGHT)
	_relic_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_relic_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_relic_label.clip_text = true
	relic_row.add_child(_relic_label)

	# Attack and health side by side at bottom-left (still visible when hand cards overlap), type at bottom-right.
	_stats_row = HBoxContainer.new()
	_stats_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_stats_row)
	_attack_stone = _make_stone("AttackStone")
	_stats_row.add_child(_attack_stone)
	var attack_row: HBoxContainer = _stone_row(_attack_stone)
	_attack_icon = _make_icon("attack", Palette.TEXT)
	attack_row.add_child(_attack_icon)
	_attack_label = _make_label("AttackLabel", Palette.TEXT)
	attack_row.add_child(_attack_label)
	_health_stone = _make_stone("HealthStone")
	_stats_row.add_child(_health_stone)
	var health_row: HBoxContainer = _stone_row(_health_stone)
	_health_icon = _make_icon("life", Palette.LIFE)
	health_row.add_child(_health_icon)
	_health_label = _make_label("HealthLabel", Palette.LIFE)
	health_row.add_child(_health_label)
	# Card type at the bottom right: its name, then its icon once drawn (ui/icons/type_<type>.svg).
	var stats_gap: Control = Control.new()
	stats_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stats_row.add_child(stats_gap)
	_type_label = _make_label("TypeLabel", Palette.TEXT_MUTED)
	_type_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_stats_row.add_child(_type_label)
	_type_icon = _make_icon_slot("TypeIcon")
	_stats_row.add_child(_type_icon)
	_keyword_row = HBoxContainer.new()
	_keyword_row.name = "KeywordIcons"
	_keyword_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_keyword_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_keyword_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_keyword_row.visible = false
	_stats_row.add_child(_keyword_row)
	_apply_face_scale()


func _make_label(node_name: String, color: Color) -> Label:
	var label: Label = Label.new()
	label.name = node_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	return label


func _make_icon(icon_name: String, color: Color) -> TextureRect:
	var icon: TextureRect = TextureRect.new()
	icon.name = icon_name.to_pascal_case() + "Icon"
	icon.texture = load("res://ui/icons/%s.svg" % icon_name) as Texture2D
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.modulate = color
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


## Icon loaded from a file that may not exist yet (type icons); hidden until it does.
func _make_icon_slot(node_name: String) -> TextureRect:
	var icon: TextureRect = TextureRect.new()
	icon.name = node_name
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


func _set_icon(icon: TextureRect, path: String) -> void:
	icon.texture = load(path) as Texture2D if ResourceLoader.exists(path) else null
	icon.visible = icon.texture != null


## Holder of an icon + number (cost, attack, health); drawn bare, without a pill.
func _make_stone(node_name: String) -> PanelContainer:
	var stone: PanelContainer = PanelContainer.new()
	stone.name = node_name
	stone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return stone


func _stone_row(stone: PanelContainer) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 2)
	stone.add_child(row)
	return row


## Light text on the dark card background; the name takes the faction's text colour (dark on the
## light Valkyries / Neutral banners).
func _apply_face_colors() -> void:
	var colors: Dictionary = CardPalette.colors_for(card_data)
	var ink: Color = CardPalette.TEXT_LIGHT
	_name_label.add_theme_color_override("font_color", colors["text"])
	_type_label.add_theme_color_override("font_color", Color(ink, 0.75))
	_type_icon.modulate = Color(ink, 0.75)


## Fonts, icons and margins follow the card's actual size (board cards are smaller than hand cards).
func _apply_face_scale() -> void:
	if _content == null:
		return
	var card_size: Vector2 = size if size.x > 0.0 and size.y > 0.0 else custom_minimum_size
	# Board cards are squatter than hand cards: width drives the size, height only caps it.
	var k: float = minf(card_size.x / CARD_SIZE.x, card_size.y / CARD_SIZE.y * 1.25)
	if k <= 0.0:
		k = _view_scale
	_face_k = k
	var margin: float = _face_margin()
	_content.offset_left = margin
	# Less room above the cost than on the other sides: it sat too low.
	_content.offset_top = margin - _top_trim()
	_content.offset_right = -margin
	_content.offset_bottom = -margin
	_content.add_theme_constant_override("separation", roundi(4 * k))
	_keyword_row.add_theme_constant_override("separation", roundi(3 * k))
	_cost_label.add_theme_font_size_override("font_size", roundi(20 * k))
	_type_label.add_theme_font_size_override("font_size", roundi(13 * k))
	_name_label.add_theme_font_size_override("font_size", roundi(18 * k))
	_attack_label.add_theme_font_size_override("font_size", roundi(18 * k))
	_health_label.add_theme_font_size_override("font_size", roundi(18 * k))
	_rules_label.add_theme_font_size_override("font_size", roundi(12 * k))
	_stats_row.add_theme_constant_override("separation", roundi(6 * k))
	for icon: TextureRect in [_cost_icon, _attack_icon, _health_icon]:
		icon.custom_minimum_size = Vector2.ONE * roundi(18 * k)
	_type_icon.custom_minimum_size = Vector2.ONE * roundi(18 * k)
	_rarity_label.add_theme_font_size_override("font_size", roundi(14 * k))
	_rarity_badge.custom_minimum_size = Vector2.ONE * roundi(20 * k)
	_relic_label.add_theme_font_size_override("font_size", roundi(14 * k))
	_relic_icon.custom_minimum_size = Vector2.ONE * roundi(15 * k)
	for icon: TextureRect in _keyword_row.get_children():
		icon.custom_minimum_size = Vector2.ONE * roundi(18 * k)
	_apply_styles()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_apply_face_scale()


## Frame, double border, name banner, rarity badge and stones; called when the card, its state or its size changes.
func _apply_styles() -> void:
	add_theme_stylebox_override("normal", _card_style())
	add_theme_stylebox_override("hover", _card_style(true))
	add_theme_stylebox_override("pressed", _card_style(true))
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if _content == null:
		return
	var colors: Dictionary = CardPalette.colors_for(card_data)
	var k: float = _face_k
	_frame_band.visible = _has_band()
	if _frame_band.visible:
		_frame_band.pattern = CardFrameBand.pattern_for(card_data)
		_frame_band.color = colors["frame"]
		_frame_band.k = k
		_frame_band.outer_line = _frame_width()
		_frame_band.queue_redraw()
	# Full-width band: drawn out to the frame (the inner line of a double border) on both sides, the
	# name stays aligned with the face.
	var banner: StyleBoxFlat = StyleBoxFlat.new()
	banner.bg_color = colors["frame"]
	var frame_edge: float = CardFrameBand.WIDTH * k if _has_band() else float(_frame_width())
	var to_frame: float = _face_margin() - frame_edge
	banner.expand_margin_left = to_frame
	banner.expand_margin_right = to_frame
	banner.content_margin_left = 0.0
	banner.content_margin_right = 0.0
	banner.content_margin_top = 3.0 * k
	banner.content_margin_bottom = 3.0 * k
	_name_banner.add_theme_stylebox_override("panel", banner)
	var rarity_color: Color = CardPalette.rarity_color(card_data.rarity if card_data != null else CardData.Rarity.COMMON)
	var badge: StyleBoxFlat = StyleBoxFlat.new()
	badge.bg_color = rarity_color
	badge.set_corner_radius_all(roundi(4 * k))
	badge.content_margin_left = 3.0 * k
	badge.content_margin_right = 3.0 * k
	_rarity_badge.add_theme_stylebox_override("panel", badge)
	_rarity_label.add_theme_color_override("font_color", CardPalette.ink_on(rarity_color))
	# Relic badge: dark pill, bordered in the Relic's faction colour.
	if card_instance != null and card_instance.relic != null:
		var relic_color: Color = CardPalette.colors_for(card_instance.relic.data)["frame"]
		var pill: StyleBoxFlat = StyleBoxFlat.new()
		pill.bg_color = Color(0.0, 0.0, 0.0, 0.55)
		pill.border_color = relic_color
		pill.set_border_width_all(maxi(1, roundi(2 * k)))
		pill.set_corner_radius_all(roundi(8 * k))
		pill.content_margin_left = 5.0 * k
		pill.content_margin_right = 5.0 * k
		pill.content_margin_top = 1.0 * k
		pill.content_margin_bottom = 1.0 * k
		_relic_badge.add_theme_stylebox_override("panel", pill)
		_relic_icon.modulate = relic_color.lightened(0.3)
	# Cost, attack and health are bare icon + number (no pill around them).
	for stone: PanelContainer in [_cost_stone, _attack_stone, _health_stone]:
		stone.add_theme_stylebox_override("panel", StyleBoxEmpty.new())


## Spells, artifacts and relics have the double border; units a single thin one.
func _has_band() -> bool:
	return card_data != null and card_data.type != CardData.Type.UNIT


## How much the top margin is smaller than the others (just inside the frame, or the double border).
func _top_trim() -> float:
	return (BAND_FACE_GAP * 0.5 if _has_band() else FACE_MARGIN * 0.5) * _face_k


func _face_margin() -> float:
	return (CardFrameBand.WIDTH + BAND_FACE_GAP if _has_band() else FACE_MARGIN) * _face_k


## Thickness of the faction-coloured frame.
func _frame_width() -> int:
	return maxi(2, roundi(3 * _face_k))


func _shape_radius() -> float:
	return (BAND_RADIUS if _has_band() else UNIT_RADIUS) * _face_k


## Rectangular frame, with small rounded corners.
func _shaped_box(radius: float) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.set_corner_radius_all(roundi(radius))
	box.anti_aliasing = true
	return box


## Frame (border) in the faction colour (dark gold for the Ring) on a dark background, which the
## illustrations will cover. Selection, "ready" and "target" add an outer glow instead of
## recolouring the frame, so the faction stays readable.
func _card_style(hovered: bool = false) -> StyleBoxFlat:
	var colors: Dictionary = CardPalette.colors_for(card_data)
	var style: StyleBoxFlat = _shaped_box(_shape_radius())
	style.bg_color = CardPalette.BACKGROUND.lightened(0.06) if hovered else CardPalette.BACKGROUND
	style.border_color = colors["frame"]
	style.set_border_width_all(_frame_width())
	var glow: Color = Color.TRANSPARENT
	if _highlight == &"target" or _highlight == &"friendly_target":
		glow = Palette.LIFE if _highlight == &"target" else Palette.HEAL
		style.bg_color = style.bg_color.lerp(glow, 0.15)
	elif _selected:
		glow = Palette.ACCENT
	elif _highlight == &"ready":
		glow = Color(Palette.ACCENT, 0.75)
	if glow.a > 0.0:
		style.shadow_color = glow
		style.shadow_size = roundi((12 if _selected or _highlight in [&"target", &"friendly_target"] else 7) * _face_k)
	for side: int in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, 12.0)
	return style

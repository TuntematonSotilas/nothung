extends GdUnitTestSuite


func test_long_press_requests_zoom_and_is_consumed() -> void:
	var view: CardView = auto_free(CardView.new())
	view.set_card(CardDatabase.get_card(&"freia"))
	view.size = Vector2(100, 100)
	add_child(view)
	await get_tree().process_frame
	assert_bool(view.is_processing_input()).is_true()
	var zoomed_card_ids: Array[StringName] = []
	view.zoom_requested.connect(func(data: CardData, _instance: CardInstance) -> void:
		zoomed_card_ids.append(data.id)
	)

	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.position = Vector2(20, 20)
	touch.pressed = true
	view._input(touch)
	await get_tree().create_timer(0.65).timeout
	touch.pressed = false
	view._input(touch)

	assert_array(zoomed_card_ids).contains([&"freia"])
	assert_bool(view.consume_long_press()).is_true()
	assert_bool(view.consume_long_press()).is_false()


func test_a_long_press_on_overlapping_hand_cards_opens_the_one_seen_on_top() -> void:
	# The hand overlaps its cards: the next card covers the right part of the previous one.
	var hand: HBoxContainer = auto_free(HBoxContainer.new()) as HBoxContainer
	hand.add_theme_constant_override("separation", -60)
	add_child(hand)
	var under: CardView = CardView.new()
	under.set_card(CardDatabase.get_card(&"freia"))
	hand.add_child(under)
	var over: CardView = CardView.new()
	over.set_card(CardDatabase.get_card(&"fricka"))
	hand.add_child(over)
	await get_tree().process_frame
	var overlap: Vector2 = Vector2(over.get_global_rect().position.x + 10, over.get_global_rect().get_center().y)
	assert_bool(under.get_global_rect().has_point(overlap)).is_true()
	assert_bool(over.is_topmost_at(overlap)).is_true()
	assert_bool(under.is_topmost_at(overlap)).is_false()
	var zoomed: Array[StringName] = []
	for view: CardView in [under, over]:
		view.zoom_requested.connect(func(data: CardData, _instance: CardInstance) -> void: zoomed.append(data.id))
	var touch := InputEventScreenTouch.new()
	touch.position = overlap
	touch.pressed = true
	under._input(touch)
	over._input(touch)
	await get_tree().create_timer(0.65).timeout
	touch.pressed = false
	under._input(touch)
	over._input(touch)
	assert_array(zoomed).is_equal([&"fricka"])
	# The visible part of the card underneath is still its own.
	assert_bool(under.is_topmost_at(under.get_global_rect().position + Vector2(10, 10))).is_true()
	# A raised card (the selected one) is on top of the next card.
	under.z_index = 1
	assert_bool(under.is_topmost_at(overlap)).is_true()
	assert_bool(over.is_topmost_at(overlap)).is_false()


func test_card_drop_emits_source_and_target_information() -> void:
	var card_data: CardData = CardDatabase.get_card(&"freia")
	var instance: CardInstance = CardInstance.new(card_data, 0, 42)
	var view: CardView = auto_free(CardView.new())
	view.set_card(card_data, instance, false, 1)
	var dropped: Array[Dictionary] = []
	view.drop_requested.connect(func(data: Dictionary, target_uid: int, target_player: int) -> void:
		dropped.append({
			"kind": data["kind"],
			"uid": data["uid"],
			"target_uid": target_uid,
			"target_player": target_player,
		})
	)

	view._drop_data(Vector2.ZERO, {"kind": "hand", "uid": 9})

	assert_array(dropped).is_equal([{
		"kind": "hand",
		"uid": 9,
		"target_uid": 42,
		"target_player": 1,
	}])


func test_drag_release_emits_drop_position_and_is_consumed() -> void:
	var card_data: CardData = CardDatabase.get_card(&"freia")
	var instance: CardInstance = CardInstance.new(card_data, 0, 42)
	var view: CardView = auto_free(CardView.new())
	view.set_card(card_data, instance, true, -1)
	view.position = Vector2(20, 20)
	view.size = Vector2(100, 100)
	add_child(view)
	await get_tree().process_frame
	var releases: Array[Dictionary] = []
	view.drag_released.connect(func(data: Dictionary, position: Vector2) -> void:
		releases.append({"data": data, "position": position})
	)

	view._input(_mouse_button(Vector2(40, 40), true))
	view._input(_mouse_motion(Vector2(80, 90)))
	view._input(_mouse_button(Vector2(180, 190), false))

	assert_array(releases).is_equal([{
		"data": {"kind": "hand", "uid": 42},
		"position": Vector2(180, 190),
	}])
	assert_bool(view.consume_drag()).is_true()
	assert_bool(view.consume_drag()).is_false()
	assert_bool(view._get_drag_data(Vector2.ZERO) == null).is_true()


func test_drag_motion_emits_position_for_custom_preview() -> void:
	var card_data: CardData = CardDatabase.get_card(&"freia")
	var instance: CardInstance = CardInstance.new(card_data, 0, 43)
	var view: CardView = auto_free(CardView.new())
	view.set_card(card_data, instance, true)
	view.size = Vector2(100, 100)
	add_child(view)
	await get_tree().process_frame
	var positions: Array[Vector2] = []
	view.drag_moved.connect(func(_data: Dictionary, position: Vector2) -> void:
		positions.append(position)
	)

	view._input(_mouse_button(Vector2(40, 40), true))
	view._input(_mouse_motion(Vector2(80, 90)))
	view._input(_mouse_motion(Vector2(120, 130)))

	assert_array(positions).is_equal([Vector2(80, 90), Vector2(120, 130)])


func _mouse_button(position: Vector2, pressed: bool) -> InputEventMouseButton:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = position
	event.pressed = pressed
	return event


func _mouse_motion(position: Vector2) -> InputEventMouseMotion:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = position
	return event


func test_card_face_replaces_keyword_text_with_icons() -> void:
	var view: CardView = auto_free(CardView.new())
	view.set_card(CardDatabase.get_card(&"gerhilde"))
	add_child(view)
	await get_tree().process_frame

	var rules_label: Label = view.find_child("RulesLabel", true, false) as Label
	var spacer: Control = view.find_child("NoArtworkSpacer", true, false) as Control
	assert_bool(rules_label.visible).is_true()
	assert_str(rules_label.text).is_equal(CardView.rules_text_for(view.card_data))
	var icons: HBoxContainer = view.find_child("KeywordIcons", true, false) as HBoxContainer
	var stats_row: HBoxContainer = icons.get_parent() as HBoxContainer
	assert_bool(spacer.visible).is_true()
	assert_bool(spacer.get_index() < rules_label.get_index()).is_true()
	assert_bool(rules_label.get_index() < stats_row.get_index()).is_true()
	assert_bool(icons.visible).is_true()
	assert_int(icons.get_child_count()).is_equal(2)
	assert_str(icons.get_child(0).name).is_equal("KeywordIcon_flying")
	assert_str(icons.get_child(1).name).is_equal("KeywordIcon_charge")
	var type_icon: TextureRect = view.find_child("TypeIcon", true, false) as TextureRect
	var type_label: Label = view.find_child("TypeLabel", true, false) as Label
	assert_object(icons.get_parent()).is_same(type_icon.get_parent())
	assert_int(icons.get_index()).is_equal(type_icon.get_index() + 1)
	assert_str((icons.get_child(0) as TextureRect).tooltip_text).is_equal(tr("UI_TRAIT_FLYING"))
	assert_float((icons.get_child(0) as TextureRect).modulate.a).is_less(type_label.get_theme_color("font_color").a)
	assert_bool(CardView.rules_text_for(view.card_data).is_empty()).is_false()


func test_wotans_ravens_card_displays_its_artwork() -> void:
	var data: CardData = CardDatabase.get_card(&"wotans_ravens")
	var view: CardView = auto_free(CardView.new())
	view.set_card(data)
	add_child(view)

	var art: TextureRect = view.find_child("Artwork", true, false) as TextureRect
	var rules_label: Label = view.find_child("RulesLabel", true, false) as Label
	assert_object(data.art).is_not_null()
	assert_object(art.texture).is_same(data.art)
	assert_bool(art.visible).is_true()
	assert_int(art.stretch_mode).is_equal(TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	assert_bool(rules_label.visible).is_false()


func test_relic_traits_get_icons_but_granted_traits_do_not() -> void:
	var relic_view: CardView = auto_free(CardView.new())
	relic_view.set_card(CardDatabase.get_card(&"tarnhelm"))
	var relic_icons: HBoxContainer = relic_view.find_child("KeywordIcons", true, false) as HBoxContainer
	assert_bool(relic_icons.visible).is_true()
	assert_str(relic_icons.get_child(0).name).is_equal("KeywordIcon_invisible")

	var spell_view: CardView = auto_free(CardView.new())
	spell_view.set_card(CardDatabase.get_card(&"horn_call"))
	var spell_icons: HBoxContainer = spell_view.find_child("KeywordIcons", true, false) as HBoxContainer
	assert_bool(spell_icons.visible).is_false()


func test_expanded_card_detail_keeps_effect_rules_text() -> void:
	var host: Control = auto_free(Control.new())
	host.size = Vector2(1080, 1920)
	add_child(host)
	var card: CardData = CardDatabase.get_card(&"freia")
	var detail: CardDetail = CardDetail.open(host, card, [])
	var rules_label: Label = detail.find_child("RulesText", true, false) as Label
	var face_rules: Label = detail.find_child("RulesLabel", true, false) as Label

	assert_object(rules_label).is_not_null()
	assert_str(rules_label.text).is_equal(CardView.rules_without_traits(card))
	assert_bool(face_rules.visible).is_false()


func test_the_expanded_card_explains_its_traits_with_their_icons() -> void:
	var host: Control = auto_free(Control.new())
	host.size = Vector2(1080, 1920)
	add_child(host)
	# Gerhilde: "Flying. Charge." only, so no rules text under the card, one legend row per trait.
	var card: CardData = CardDatabase.get_card(&"gerhilde")
	var detail: CardDetail = CardDetail.open(host, card, [])
	assert_object(detail.find_child("RulesText", true, false)).is_null()
	var legend: VBoxContainer = detail.find_child("TraitLegend", true, false) as VBoxContainer
	assert_int(legend.get_child_count()).is_equal(2)
	assert_str(legend.get_child(0).name).is_equal("Trait_flying")
	assert_str(legend.get_child(1).name).is_equal("Trait_charge")
	# The rarity is a line at the top right above the card, not in the legend.
	var rarity: Label = detail.find_child("RarityLabel", true, false) as Label
	assert_str(rarity.text).is_equal(tr("UI_RARITY_LABEL").format({"rarity": tr("UI_RARITY_COMMON")}))
	assert_int(rarity.horizontal_alignment).is_equal(HORIZONTAL_ALIGNMENT_RIGHT)
	# The trait's icon with its name under it, then what it does.
	var icon: TextureRect = legend.get_child(0).find_child("Icon", true, false) as TextureRect
	assert_str(icon.texture.resource_path).is_equal(CardView.KEYWORD_ICON_PATHS[&"flying"])
	var name_label: Label = legend.get_child(0).find_child("Name", true, false) as Label
	assert_str(name_label.text).is_equal(tr("UI_TRAIT_FLYING"))
	assert_object(name_label.get_parent()).is_same(icon.get_parent())
	assert_str((legend.get_child(0).find_child("Text", false, false) as Label).text).is_equal(tr("UI_TRAIT_FLYING_HELP"))


func test_rules_keep_their_effects_without_the_trait_lines() -> void:
	assert_str(CardView.rules_without_traits(CardDatabase.get_card(&"gerhilde"))).is_empty()
	# A trait inside an effect stays: the Tarnhelm gives Invisible.
	var tarnhelm: CardData = CardDatabase.get_card(&"tarnhelm")
	assert_str(CardView.rules_without_traits(tarnhelm)).is_equal(CardView.rules_text_for(tarnhelm))


func test_a_revealed_invisible_unit_s_legend_row_is_dimmed() -> void:
	var toad := CardInstance.new(CardDatabase.get_card(&"alberich_toad"), 1, 600)
	toad.statuses.append(&"revealed")
	var legend: VBoxContainer = auto_free(CardView.trait_legend(toad.data, toad, 600, 22)) as VBoxContainer
	var row: Node = legend.find_child("Trait_invisible", false, false)
	assert_str((row.find_child("Icon", true, false) as TextureRect).modulate.to_html(false)).is_equal(Palette.TEXT_MUTED.to_html(false))
	assert_str((row.find_child("Name", true, false) as Label).text).is_equal(CardView.struck_through(tr("UI_TRAIT_INVISIBLE")))


func test_an_invisible_unit_icon_is_dimmed_once_revealed() -> void:
	var toad := CardInstance.new(CardDatabase.get_card(&"alberich_toad"), 1, 600)
	var view: CardView = auto_free(CardView.new())
	add_child(view)
	view.set_card(toad.data, toad)
	var icon: TextureRect = view.find_child("KeywordIcon_invisible", true, false) as TextureRect
	assert_object(icon).is_not_null()
	assert_str(icon.tooltip_text).is_equal(tr("UI_TRAIT_INVISIBLE"))
	# It attacked: revealed.
	toad.statuses.append(&"revealed")
	view.set_card(toad.data, toad)
	assert_bool(view.is_revealed()).is_true()
	icon = view.find_child("KeywordIcon_invisible", true, false) as TextureRect
	assert_str(icon.tooltip_text).is_equal(CardView.struck_through(tr("UI_TRAIT_INVISIBLE")))
	assert_str(icon.modulate.to_html(false)).is_equal(Palette.TEXT_MUTED.to_html(false))

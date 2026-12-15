extends GdUnitTestSuite

## The tutorial duel's explanations (TutorialGuide): which one is due, in order, once each.


func test_the_first_turn_explains_the_goal_the_leader_then_an_affordable_unit() -> void:
	var state: GameState = _state()
	var own: PlayerState = state.player(0)
	own.energy = 2
	own.hand.add(CardInstance.new(_card(&"big", CardData.Type.UNIT, 5), 0, 901))
	own.hand.add(CardInstance.new(_card(&"small", CardData.Type.UNIT, 1), 0, 902))
	own.hand.add(CardInstance.new(_card(&"bolt", CardData.Type.SPELL, 1), 0, 903))
	var guide := TutorialGuide.new()
	var shown: Array[StringName] = []
	var tip: Dictionary = guide.next_tip(state, 0, false, false)
	while not tip.is_empty():
		shown.append(tip["id"])
		if tip["id"] == &"unit":
			assert_int(int(tip["uid"])).is_equal(902)
		if tip["id"] == &"card_icons":
			# No card with traits in hand: an affordable unit, its type and trait icons framed.
			assert_int(int(tip["uid"])).is_equal(902)
			assert_str(String(tip["part"])).is_equal("icons")
		guide.mark_seen(tip["id"])
		tip = guide.next_tip(state, 0, false, false)
	assert_array(shown).is_equal([&"goal", &"energy", &"unit", &"card_icons", &"spell", &"end_turn"])
	# Undo, once a card is played.
	assert_str(String(guide.next_tip(state, 0, true, false)["id"])).is_equal("undo")


func test_traits_are_explained_on_the_enemy_turn_too_but_cards_wait_for_the_player() -> void:
	var state: GameState = _state()
	state.active_player = 1
	var guard_card: CardData = _card(&"wall", CardData.Type.UNIT, 2)
	guard_card.keywords.append(&"guard")
	var wall := CardInstance.new(guard_card, 1, 911)
	state.player(1).board.add(wall)
	state.player(0).hand.add(CardInstance.new(_card(&"small", CardData.Type.UNIT, 1), 0, 912))
	var guide := TutorialGuide.new()
	var tip: Dictionary = guide.next_tip(state, 0, false, false)
	assert_str(String(tip["id"])).is_equal("guard")
	assert_int(int(tip["uid"])).is_equal(911)
	# Just the trait's icon on the card is framed.
	assert_str(String(tip["part"])).is_equal("guard")
	guide.mark_seen(&"guard")
	assert_dict(guide.next_tip(state, 0, false, false)).is_empty()


func test_skipping_stops_every_explanation() -> void:
	var guide := TutorialGuide.new()
	guide.enabled = false
	assert_dict(guide.next_tip(_state(), 0, true, true)).is_empty()
	# Every explanation has its texts.
	for id: StringName in TutorialGuide.TIPS:
		assert_str(tr(TutorialGuide.title_key(id))).is_not_equal(TutorialGuide.title_key(id))
		assert_str(tr(TutorialGuide.text_key(id))).is_not_equal(TutorialGuide.text_key(id))


## Player 0's main phase, empty hands and boards.
func _state() -> GameState:
	var engine := Match.new(CardDatabase.get_deck(&"nibelungs_starter"), CardDatabase.get_deck(&"gods_starter"), 1)
	var state: GameState = engine.get_state()
	state.phase = GameState.Phase.MAIN
	state.active_player = 0
	for player: PlayerState in state.players:
		player.hand.cards.clear()
		player.board.cards.clear()
	return state


func _card(id: StringName, type: CardData.Type, cost: int) -> CardData:
	var card := CardData.new()
	card.id = id
	card.faction = &"neutral"
	card.type = type
	card.cost = cost
	card.attack = 1
	card.health = 2
	return card

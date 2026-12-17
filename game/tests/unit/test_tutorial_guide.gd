extends GdUnitTestSuite

## The tutorial duel's explanations (TutorialGuide): which one is due, in order, once each.


func test_the_first_turn_explains_the_leaders_then_a_card_part_by_part() -> void:
	var state: GameState = _state()
	var own: PlayerState = state.player(0)
	own.energy = 2
	own.hand.add(CardInstance.new(_card(&"big", CardData.Type.UNIT, 5), 0, 901))
	own.hand.add(CardInstance.new(_card(&"small", CardData.Type.UNIT, 1), 0, 902))
	own.hand.add(CardInstance.new(_card(&"bolt", CardData.Type.SPELL, 1), 0, 903))
	var guide := TutorialGuide.new()
	var shown: Array[StringName] = []
	var tip: Dictionary = guide.next_tip(state, 0, false)
	var parts: Array[String] = []
	while not tip.is_empty():
		shown.append(tip["id"])
		if tip["id"] == &"unit":
			assert_int(int(tip["uid"])).is_equal(902)
		if TutorialGuide.CARD_PARTS.has(tip["id"]):
			# No unit with a trait in hand: the affordable unit, one part after the other.
			assert_int(int(tip["uid"])).is_equal(902)
			parts.append(String(tip["part"]))
		guide.mark_seen(tip["id"])
		tip = guide.next_tip(state, 0, false)
	assert_array(shown).is_equal([
		&"goal", &"life", &"energy", &"ability", &"card_cost", &"card_attack", &"card_health", &"card_type",
		&"unit", &"spell", &"end_turn",
	])
	assert_array(parts).is_equal(["cost", "attack", "health", "type"])
	# Undo, once a card is played.
	assert_str(String(guide.next_tip(state, 0, true)["id"])).is_equal("undo")


func test_the_showcase_card_s_traits_follow_its_other_parts() -> void:
	var state: GameState = _state()
	var guard_card: CardData = _card(&"wall", CardData.Type.UNIT, 2)
	guard_card.keywords.append(&"guard")
	state.player(0).hand.add(CardInstance.new(_card(&"small", CardData.Type.UNIT, 1), 0, 921))
	state.player(0).hand.add(CardInstance.new(guard_card, 0, 922))
	var guide := TutorialGuide.new()
	for id: StringName in [&"goal", &"life", &"energy", &"ability"]:
		guide.mark_seen(id)
	var shown: Array[StringName] = []
	for step: int in 5:
		var tip: Dictionary = guide.next_tip(state, 0, false)
		# The unit with a trait is the showcase, though another one is cheaper.
		assert_int(int(tip["uid"])).is_equal(922)
		shown.append(tip["id"])
		guide.mark_seen(tip["id"])
	assert_array(shown).is_equal([&"card_cost", &"card_attack", &"card_health", &"card_type", &"guard"])


func test_traits_wait_for_the_leaders_and_card_then_show_on_the_enemy_turn_too() -> void:
	var state: GameState = _state()
	state.active_player = 1
	var guard_card: CardData = _card(&"wall", CardData.Type.UNIT, 2)
	guard_card.keywords.append(&"guard")
	var wall := CardInstance.new(guard_card, 1, 911)
	state.player(1).board.add(wall)
	state.player(0).hand.add(CardInstance.new(_card(&"small", CardData.Type.UNIT, 1), 0, 912))
	var guide := TutorialGuide.new()
	# The enemy starts and plays a Guard unit: nothing yet, the basics come first.
	assert_dict(guide.next_tip(state, 0, false)).is_empty()
	# The player's turn: the Leaders and the card, then Guard.
	state.active_player = 0
	var shown: Array[StringName] = []
	var tip: Dictionary = guide.next_tip(state, 0, false)
	while not tip.is_empty() and tip["id"] != &"guard":
		shown.append(tip["id"])
		guide.mark_seen(tip["id"])
		tip = guide.next_tip(state, 0, false)
	assert_array(shown).is_equal(TutorialGuide.INTRO)
	assert_int(int(tip["uid"])).is_equal(911)
	# Just the trait's icon on the card is framed.
	assert_str(String(tip["part"])).is_equal("guard")
	# Once the basics are behind, a trait shows on the enemy's turn too.
	var charge_card: CardData = _card(&"rider", CardData.Type.UNIT, 2)
	charge_card.keywords.append(&"charge")
	state.player(1).board.add(CardInstance.new(charge_card, 1, 913))
	guide.mark_seen(&"guard")
	state.active_player = 1
	assert_str(String(guide.next_tip(state, 0, false)["id"])).is_equal("charge")


func test_skipping_stops_every_explanation() -> void:
	var guide := TutorialGuide.new()
	guide.enabled = false
	assert_dict(guide.next_tip(_state(), 0, true)).is_empty()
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

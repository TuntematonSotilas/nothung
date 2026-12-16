extends GdUnitTestSuite

## A campaign duel's special rules (MatchRules): the start, and the objectives besides winning.


func test_the_rules_set_life_energy_cards_in_play_and_the_ring_at_the_start() -> void:
	var rules := MatchRules.new()
	rules.life = [0, 35]
	rules.energy = [2, 0]
	var guard: CardData = _card(&"guard", 1, 3)
	rules.cards_1.append(guard)
	rules.cards_1.append(guard)
	var trinket := CardData.new()
	trinket.id = &"trinket"
	trinket.type = CardData.Type.ARTIFACT
	rules.cards_0.append(trinket)
	rules.ring_holder = 1
	var engine := Match.new(_deck(&"gods"), _deck(&"nibelungs"), 7, rules)
	var state: GameState = engine.get_state()
	assert_int(state.player(0).life).is_equal(20)
	assert_int(state.player(1).life).is_equal(35)
	assert_int(state.player(1).board.size()).is_equal(2)
	assert_int(state.player(0).artifacts.size()).is_equal(1)
	assert_int(state.ring_holder).is_equal(1)
	_start(engine)
	# Two more maximum Energy from player 0's first turn.
	if state.active_player == 1:
		assert_bool(engine.apply(EndTurnAction.new(1))).is_true()
	assert_int(state.player(0).max_energy).is_equal(Match.FIRST_TURN_MAX_ENERGY + 2)
	# The rules stay in copies (AI simulations).
	assert_object(state.duplicate_state().rules).is_same(rules)


func test_a_hand_rule_deals_that_card_in_the_opening_hand() -> void:
	for seed: int in [1, 2, 3, 4, 5]:
		var deck: DeckData = _deck(&"nibelungs")
		var dealt: CardData = deck.cards[deck.cards.size() - 1]
		var rules := MatchRules.new()
		rules.hand_0.append(dealt)
		var engine := Match.new(deck, _deck(&"gods"), seed, rules)
		var found: bool = false
		for card: CardInstance in engine.get_state().player(0).hand.cards:
			found = found or card.data.id == dealt.id
		assert_bool(found).override_failure_message("Not dealt with seed %d" % seed).is_true()


func test_surviving_the_turns_wins() -> void:
	var rules := MatchRules.new()
	rules.objective = MatchRules.Objective.SURVIVE
	rules.turns = 3
	var engine := Match.new(_deck(&"gods"), _deck(&"nibelungs"), 11, rules)
	var state: GameState = engine.get_state()
	_start(engine)
	while state.phase != GameState.Phase.GAME_OVER and state.player(0).turns_taken <= 3:
		assert_bool(engine.apply(EndTurnAction.new(state.active_player))).is_true()
	assert_int(state.phase).is_equal(GameState.Phase.GAME_OVER)
	assert_int(state.winner).is_equal(0)
	assert_int(state.player(0).turns_taken).is_equal(3)


func test_destroying_the_target_wins() -> void:
	var rules := MatchRules.new()
	var target: CardData = _card(&"target", 0, 1)
	rules.cards_1.append(target)
	rules.objective = MatchRules.Objective.DESTROY
	rules.target = target
	var engine := Match.new(_deck(&"gods"), _deck(&"nibelungs"), 3, rules)
	var state: GameState = engine.get_state()
	_start(engine)
	if state.active_player == 1:
		assert_bool(engine.apply(EndTurnAction.new(1))).is_true()
	# A charging unit of player 0 attacks the target.
	var attacker: CardInstance = state.player(0).hand.cards[0]
	assert_bool(engine.apply(PlayCardAction.new(0, attacker.uid))).is_true()
	var victim: CardInstance = state.player(1).board.cards[0]
	assert_bool(engine.apply(AttackAction.new(0, attacker.uid, victim.uid))).is_true()
	assert_int(state.phase).is_equal(GameState.Phase.GAME_OVER)
	assert_int(state.winner).is_equal(0)


func test_a_quick_match_has_no_rules() -> void:
	var engine := Match.new(_deck(&"gods"), _deck(&"nibelungs"), 5)
	assert_object(engine.get_state().rules).is_null()
	assert_bool(MatchRules.new().is_empty()).is_true()


func _start(engine: Match) -> void:
	assert_bool(engine.apply(RedrawAction.new(0))).is_true()
	assert_bool(engine.apply(RedrawAction.new(1))).is_true()


func _card(id: StringName, attack: int, health: int) -> CardData:
	var card := CardData.new()
	card.id = id
	card.faction = &"neutral"
	card.type = CardData.Type.UNIT
	card.attack = attack
	card.health = health
	return card


func _deck(faction: StringName) -> DeckData:
	var deck := DeckData.new()
	deck.id = faction
	var leader := LeaderData.new()
	leader.id = StringName(String(faction) + "_leader")
	leader.faction = faction
	deck.leader = leader
	for index: int in 10:
		var card := CardData.new()
		card.id = StringName("%s_unit_%d" % [faction, index])
		card.faction = faction
		card.type = CardData.Type.UNIT
		card.cost = 0
		card.attack = 5
		card.health = 20
		card.keywords.append(&"charge")
		deck.cards.append(card)
		deck.cards.append(card)
	return deck

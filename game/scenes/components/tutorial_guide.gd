class_name TutorialGuide
extends RefCounted

## The tutorial duel's explanations (docs/functional/05-game-modes.md#tutorial): the first time a card
## kind, a trait or an action shows up, the duel pauses on it — the rest dimmed, just the part concerned
## framed by a pulsing outline — and a panel explains it. Each tip shows once per duel; "Skip the explanations" stops them.
## Texts: TUTORIAL_<ID>_TITLE / TUTORIAL_<ID>_TEXT.

## Where a tip points: a card (its uid; "part": &"cost", &"attack", &"health", &"type" or a trait id for
## just that part of it) or a part of the duel screen (the enemy Leader's Life, your Life, your Energy…).
enum Anchor { CARD, ENEMY_LIFE, OWN_LIFE, OWN_ENERGY, ABILITY, END_TURN, UNDO, RING }

## Tips in the order they are checked: the Leaders first (the enemy's Life, your Life, Energy and
## ability), then one card of the opening hand part by part (cost, Attack, Health, type, its traits),
## then the card kinds and actions as they come up. The traits apply to the enemy's units too, but
## only once the Leaders and the card have been explained (INTRO), on the player's first turn.
const TIPS: Array[StringName] = [
	&"goal", &"life", &"energy", &"ability", &"card_cost", &"card_attack", &"card_health", &"card_type",
	&"guard", &"charge", &"flying", &"invisible", &"valhalla", &"unit", &"spell", &"artifact", &"relic",
	&"undo", &"summoned", &"attack", &"ring", &"end_turn",
]
## Tips that wait for the player's turn (the traits and the Ring also show during the enemy's).
const PLAYER_TURN_ONLY: Array[StringName] = [
	&"goal", &"life", &"energy", &"ability", &"card_cost", &"card_attack", &"card_health", &"card_type",
	&"unit", &"spell", &"artifact", &"relic", &"undo", &"summoned", &"attack", &"end_turn",
]
## The card parts explained one after the other on the showcase card.
const CARD_PARTS: Dictionary = {
	&"card_cost": &"cost", &"card_attack": &"attack", &"card_health": &"health", &"card_type": &"type",
}
const TRAITS: Array[StringName] = [&"guard", &"charge", &"flying", &"invisible", &"valhalla"]
## The Leaders and the showcase card: every other tip waits until these are behind (an enemy that
## starts and plays a Guard unit does not get Guard explained before the basics).
const INTRO: Array[StringName] = [
	&"goal", &"life", &"energy", &"ability", &"card_cost", &"card_attack", &"card_health", &"card_type",
]

var enabled: bool = true
var _seen: Dictionary = {}
## The hand card whose parts are explained (a unit with a trait, the stage deals one); -1 until chosen.
var _showcase_uid: int = -1
## True once no INTRO tip is left to show (seen, or not possible) on one of the player's turns.
var _intro_done: bool = false


## The next tip to show, or {} — {"id", "anchor": Anchor, "uid": card uid for Anchor.CARD, "part"}.
## `undo_shown`: whether the duel shows Undo play.
func next_tip(state: GameState, player_id: int, undo_shown: bool) -> Dictionary:
	if not enabled or state.phase != GameState.Phase.MAIN:
		return {}
	var own_turn: bool = state.active_player == player_id
	if not _intro_done:
		if not own_turn:
			return {}
		for id: StringName in INTRO:
			if _seen.has(id):
				continue
			var intro_tip: Dictionary = _find(id, state, player_id, undo_shown)
			if not intro_tip.is_empty():
				intro_tip["id"] = id
				return intro_tip
		_intro_done = true
	for id: StringName in TIPS:
		if _seen.has(id) or (PLAYER_TURN_ONLY.has(id) and not own_turn):
			continue
		var tip: Dictionary = _find(id, state, player_id, undo_shown)
		if not tip.is_empty():
			tip["id"] = id
			return tip
	return {}


func mark_seen(id: StringName) -> void:
	_seen[id] = true


func has_seen(id: StringName) -> bool:
	return _seen.has(id)


static func title_key(id: StringName) -> String:
	return "TUTORIAL_%s_TITLE" % String(id).to_upper()


static func text_key(id: StringName) -> String:
	return "TUTORIAL_%s_TEXT" % String(id).to_upper()


func _find(id: StringName, state: GameState, player_id: int, undo_shown: bool) -> Dictionary:
	var own: PlayerState = state.player(player_id)
	if CARD_PARTS.has(id):
		var showcase: CardInstance = _showcase(own)
		if showcase == null or (id in [&"card_attack", &"card_health"] and not showcase.data.is_unit()):
			return {}
		return {"anchor": Anchor.CARD, "uid": showcase.uid, "part": CARD_PARTS[id]}
	match id:
		&"goal":
			return {"anchor": Anchor.ENEMY_LIFE}
		&"life":
			return {"anchor": Anchor.OWN_LIFE}
		&"energy":
			return {"anchor": Anchor.OWN_ENERGY}
		&"unit":
			return _hand_card(own, func(data: CardData) -> bool: return data.is_unit())
		&"spell":
			return _hand_card(own, func(data: CardData) -> bool: return data.type == CardData.Type.SPELL)
		&"artifact":
			return _hand_card(own, func(data: CardData) -> bool:
				return data.type == CardData.Type.ARTIFACT and not data.is_relic())
		&"relic":
			return _hand_card(own, func(data: CardData) -> bool:
				return data.type == CardData.Type.ARTIFACT and data.is_relic())
		&"undo":
			return {"anchor": Anchor.UNDO} if undo_shown else {}
		&"summoned":
			# A unit that arrived this turn without Charge: it waits for the next turn.
			for unit: CardInstance in own.board.cards:
				if not unit.can_attack and not unit.exhausted and not unit.has_keyword(&"charge"):
					return {"anchor": Anchor.CARD, "uid": unit.uid}
		&"attack":
			for unit: CardInstance in own.board.cards:
				if unit.can_attack and not unit.exhausted:
					return {"anchor": Anchor.CARD, "uid": unit.uid}
		&"ability":
			return {"anchor": Anchor.ABILITY}
		&"ring":
			return {"anchor": Anchor.RING} if state.ring_holder >= 0 else {}
		&"end_turn":
			# Once the first explanations of the turn are behind.
			return {"anchor": Anchor.END_TURN}
		_:
			if TRAITS.has(id):
				# The showcase card's traits first, right after its other parts.
				var showcase: CardInstance = own.hand.find(_showcase_uid) if _showcase_uid >= 0 else null
				if showcase != null and CardView.keyword_ids(showcase.data).has(id):
					return {"anchor": Anchor.CARD, "uid": showcase.uid, "part": id}
				for player: PlayerState in [own, state.player(1 - player_id)]:
					for unit: CardInstance in player.board.cards:
						if unit.has_keyword(id):
							return {"anchor": Anchor.CARD, "uid": unit.uid, "part": id}
	return {}


## The hand card explained part by part, chosen once: a unit with a trait, else any unit (an
## affordable one first); null once it has left the hand.
func _showcase(player: PlayerState) -> CardInstance:
	if _showcase_uid < 0:
		var tip: Dictionary = _hand_card(player, func(data: CardData) -> bool:
			return data.is_unit() and not CardView.keyword_ids(data).is_empty())
		if tip.is_empty():
			tip = _hand_card(player, func(data: CardData) -> bool: return data.is_unit())
		if tip.is_empty():
			return null
		_showcase_uid = int(tip["uid"])
	return player.hand.find(_showcase_uid)


## A hand card of that kind, an affordable one first.
func _hand_card(player: PlayerState, matches: Callable) -> Dictionary:
	var found: CardInstance = null
	for card: CardInstance in player.hand.cards:
		if matches.call(card.data):
			if card.data.cost <= player.energy:
				return {"anchor": Anchor.CARD, "uid": card.uid}
			if found == null:
				found = card
	return {"anchor": Anchor.CARD, "uid": found.uid} if found != null else {}

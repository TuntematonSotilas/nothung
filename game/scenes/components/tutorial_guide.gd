class_name TutorialGuide
extends RefCounted

## The tutorial duel's explanations (docs/functional/05-game-modes.md#tutorial): the first time a card
## kind, a trait or an action shows up, the duel pauses on it — the rest dimmed, the thing framed in
## gold — and a panel explains it. Each tip shows once per duel; "Skip the explanations" stops them.
## Texts: TUTORIAL_<ID>_TITLE / TUTORIAL_<ID>_TEXT.

## Where a tip points: a card (its uid) or a part of the duel screen.
enum Anchor { CARD, ENEMY_LEADER, OWN_LEADER, ABILITY, END_TURN, UNDO, RING }

## Tips in the order they are checked; the traits apply to the enemy's units too.
const TIPS: Array[StringName] = [
	&"goal", &"energy", &"unit", &"spell", &"artifact", &"relic", &"undo", &"summoned", &"attack",
	&"ability", &"guard", &"charge", &"flying", &"invisible", &"valhalla", &"ring", &"end_turn",
]
## Tips that wait for the player's turn (the traits and the Ring also show during the enemy's).
const PLAYER_TURN_ONLY: Array[StringName] = [
	&"goal", &"energy", &"unit", &"spell", &"artifact", &"relic", &"undo", &"summoned", &"attack",
	&"ability", &"end_turn",
]
const TRAITS: Array[StringName] = [&"guard", &"charge", &"flying", &"invisible", &"valhalla"]

var enabled: bool = true
var _seen: Dictionary = {}


## The next tip to show, or {} — {"id", "anchor": Anchor, "uid": card uid for Anchor.CARD}.
## `undo_shown` / `ability_usable`: whether the duel shows Undo play and an enabled ability button.
func next_tip(state: GameState, player_id: int, undo_shown: bool, ability_usable: bool) -> Dictionary:
	if not enabled or state.phase != GameState.Phase.MAIN:
		return {}
	var own_turn: bool = state.active_player == player_id
	for id: StringName in TIPS:
		if _seen.has(id) or (PLAYER_TURN_ONLY.has(id) and not own_turn):
			continue
		var tip: Dictionary = _find(id, state, player_id, undo_shown, ability_usable)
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


func _find(id: StringName, state: GameState, player_id: int, undo_shown: bool, ability_usable: bool) -> Dictionary:
	var own: PlayerState = state.player(player_id)
	match id:
		&"goal":
			return {"anchor": Anchor.ENEMY_LEADER}
		&"energy":
			return {"anchor": Anchor.OWN_LEADER}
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
			return {"anchor": Anchor.ABILITY} if ability_usable else {}
		&"ring":
			return {"anchor": Anchor.RING} if state.ring_holder >= 0 else {}
		&"end_turn":
			# Once the first explanations of the turn are behind.
			return {"anchor": Anchor.END_TURN}
		_:
			if TRAITS.has(id):
				for player: PlayerState in [own, state.player(1 - player_id)]:
					for unit: CardInstance in player.board.cards:
						if unit.has_keyword(id):
							return {"anchor": Anchor.CARD, "uid": unit.uid}
	return {}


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

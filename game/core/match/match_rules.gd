class_name MatchRules
extends Resource

## Special rules of a campaign duel (docs/functional/05-game-modes.md#campaign), applied by Match at
## its start and kept in GameState; null in Quick match. Per-player arrays are indexed by player:
## 0 the human, 1 the AI. Source: the "Special rules" table of campaign/<chapter>.md.

## WIN: bring the enemy Leader to 0 Life (always wins). SURVIVE: also wins at the end of player 0's
## `turns`-th turn. DESTROY: also wins when an enemy unit `target` is destroyed.
enum Objective { WIN, SURVIVE, DESTROY }

## Starting Life (0: the Leader's).
@export var life: Array[int] = [0, 0]
## Extra maximum Energy from the first turn.
@export var energy: Array[int] = [0, 0]
## Cards in play at the start: units on the board, artifacts (not relics) among the artifacts.
@export var cards_0: Array[CardData] = []
@export var cards_1: Array[CardData] = []
## Cards of the side's deck always dealt in its opening hand (the tutorial's showcase unit).
@export var hand_0: Array[CardData] = []
@export var hand_1: Array[CardData] = []
## Who holds the Ring at the start (-1: nobody).
@export var ring_holder: int = -1
## Player 0's objective.
@export var objective: Objective = Objective.WIN
@export var turns: int = 0
@export var target: CardData


func cards_of(player_id: int) -> Array[CardData]:
	return cards_0 if player_id == 0 else cards_1


func hand_of(player_id: int) -> Array[CardData]:
	return hand_0 if player_id == 0 else hand_1


func is_empty() -> bool:
	return life == [0, 0] and energy == [0, 0] and cards_0.is_empty() and cards_1.is_empty() \
			and hand_0.is_empty() and hand_1.is_empty() and ring_holder == -1 and objective == Objective.WIN


## Destroy: whether `unit` is the enemy unit player 0 must destroy (a unit of player 1).
func is_target(unit: CardInstance) -> bool:
	return objective == Objective.DESTROY and target != null and unit.owner == 1 \
			and unit.data.id == target.id


## Survive: how close player 0 is to their last turn, from 0 to 1 (1 during the last one).
func survive_urgency(state: GameState) -> float:
	if objective != Objective.SURVIVE or turns <= 0:
		return 0.0
	return clampf(float(state.player(0).turns_taken + 1) / float(turns), 0.0, 1.0)

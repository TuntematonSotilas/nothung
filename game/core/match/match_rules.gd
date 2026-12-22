class_name MatchRules
extends Resource

## Special rules of a campaign duel (docs/functional/05-game-modes.md#campaign), applied by Match at
## its start and kept in GameState; null in Quick match. Per-player arrays are indexed by player:
## 0 the human, 1 the AI. Source: the "Special rules" table of campaign/<chapter>.md.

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


func cards_of(player_id: int) -> Array[CardData]:
	return cards_0 if player_id == 0 else cards_1


func hand_of(player_id: int) -> Array[CardData]:
	return hand_0 if player_id == 0 else hand_1


func is_empty() -> bool:
	return life == [0, 0] and energy == [0, 0] and cards_0.is_empty() and cards_1.is_empty() \
			and hand_0.is_empty() and hand_1.is_empty() and ring_holder == -1


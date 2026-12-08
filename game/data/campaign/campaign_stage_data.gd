class_name CampaignStageData
extends Resource

## A stage of a campaign chapter (docs/functional/05-game-modes.md#campaign): a duel against a fixed
## opponent, or an Interlude; named after its act and scene. Source: campaign/<chapter>.md.

enum Kind { TUTORIAL, DUEL, BOSS, INTERLUDE }

@export var id: StringName
## The opera's act (0 when it has none, like Das Rheingold) and scene.
@export var act: int = 0
@export var scene: int = 1
@export var kind: Kind = Kind.DUEL
## The player's side (hero and deck, set by the story) and the opponent's; null for an Interlude.
@export var player_deck: DeckData
@export var opponent_deck: DeckData
## Paid on the first win.
@export var rhinegold: int = 0
## Dialogue before the stage, and after it once it is won.
@export var before: Array[DialogueLineData] = []
@export var after: Array[DialogueLineData] = []


func is_duel() -> bool:
	return kind != Kind.INTERLUDE


## Translation key of its name.
func name_key() -> String:
	return "CAMPAIGN_%s_NAME" % String(id).to_upper()

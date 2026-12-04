class_name CampaignChapterData
extends Resource

## A campaign chapter, one per opera (docs/functional/05-game-modes.md#campaign): its map, the AI
## difficulty of its duels and its stages in story order. Source: campaign/<chapter>.md.

@export var id: StringName
## Sorts the chapters (the prologue is 0).
@export var order: int = 0
@export var difficulty: AIProfile.Difficulty = AIProfile.Difficulty.NORMAL
## The chapter's fixed illustration; null until it exists.
@export var map: Texture2D
@export var stages: Array[CampaignStageData] = []


## Translation key of its name.
func name_key() -> String:
	return "CAMPAIGN_%s_NAME" % String(id).to_upper()

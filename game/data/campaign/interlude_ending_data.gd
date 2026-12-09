class_name InterludeEndingData
extends Resource

## An ending of an Interlude (docs/functional/05-game-modes.md#interludes-non-combat-stages): found
## the first time, it pays its Rhinegold and XP. A non-canon ending never changes the story that
## follows (nothing marks it on screen). Source: campaign/<chapter>.md.

@export var id: StringName
## Follows the libretto.
@export var canon: bool = true
@export var rhinegold: int = 0
@export var xp: int = 0
## The stage it belongs to, for its translation key.
@export var stage: StringName


## Translation key of its name.
func name_key() -> String:
	return "CAMPAIGN_%s_ENDING_%s_NAME" % [String(stage).to_upper(), String(id).to_upper()]

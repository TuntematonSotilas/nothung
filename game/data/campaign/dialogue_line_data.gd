class_name DialogueLineData
extends Resource

## One line of a campaign dialogue (docs/functional/05-game-modes.md#campaign): who speaks, the
## speaker's faction (the portrait is its icon until character art exists) and the text's
## translation key. Source: campaign/<chapter>.md.

## Speaker ID: its name is CAMPAIGN_SPEAKER_<ID>_NAME.
@export var speaker: StringName
@export var faction: StringName = &"neutral"
## Translation key of the line (CAMPAIGN_<STAGE>_BEFORE_<n> / _AFTER_<n>).
@export var text: String = ""

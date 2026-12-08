class_name InterludeChoiceData
extends Resource

## A reply of the hero in an Interlude (docs/functional/05-game-modes.md#interludes-non-combat-stages):
## shown as a button, then said by the hero; it leads to a step or an ending.
## Source: campaign/<chapter>.md.

## Speaker ID (the hero): its name is CAMPAIGN_SPEAKER_<ID>_NAME.
@export var speaker: StringName
@export var faction: StringName = &"neutral"
## Translation key of the reply (CAMPAIGN_<STAGE>_<NODE>_CHOICE_<n>).
@export var text: String = ""
## The step it leads to, or the ending.
@export var next: StringName
@export var ending: StringName


## The reply as a dialogue line, said by the hero once chosen.
func as_line() -> DialogueLineData:
	var line := DialogueLineData.new()
	line.speaker = speaker
	line.faction = faction
	line.text = text
	return line

class_name InterludeNodeData
extends Resource

## A step of an Interlude (docs/functional/05-game-modes.md#interludes-non-combat-stages): its lines,
## then either the hero's replies to choose from, or the next step, or an ending.
## Source: campaign/<chapter>.md.

@export var id: StringName
@export var lines: Array[DialogueLineData] = []
## 2–3 replies of the hero; empty when the step goes on by itself.
@export var choices: Array[InterludeChoiceData] = []
## The next step (when there is no choice and no ending).
@export var next: StringName
## The ending reached after the lines (when there is no choice).
@export var ending: StringName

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
## The art behind its dialogues: res://assets/art/dialogues/<id>.png; "" for none (plain background).
@export var backdrop: String = ""
## A duel's special rules (MatchRules), or null; the AI's personality (AIProfile.Personality).
@export var rules: MatchRules
@export var ai_personality: int = 0
## Paid on the first win.
@export var rhinegold: int = 0
## A duel's introduction, told before it.
@export var before: Array[DialogueLineData] = []
## An Interlude's steps (the first one starts it) and endings; empty for a duel.
@export var nodes: Array[InterludeNodeData] = []
@export var endings: Array[InterludeEndingData] = []


func is_duel() -> bool:
	return kind != Kind.INTERLUDE


## The backdrop's texture, or null.
func backdrop_texture() -> Texture2D:
	var path: String = "res://assets/art/dialogues/%s.png" % backdrop
	if not backdrop.is_empty() and ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


## Who the player plays, as a speaker (speaker and faction, no text): a duel's Leader, an
## Interlude's replier; null if unknown.
func hero() -> DialogueLineData:
	var line := DialogueLineData.new()
	if player_deck != null and player_deck.leader != null:
		line.speaker = player_deck.leader.id
		line.faction = player_deck.leader.faction
		return line
	for step: InterludeNodeData in nodes:
		if not step.choices.is_empty():
			line.speaker = step.choices[0].speaker
			line.faction = step.choices[0].faction
			return line
	return null


## The Interlude step with this id, or null.
func node(node_id: StringName) -> InterludeNodeData:
	for step: InterludeNodeData in nodes:
		if step.id == node_id:
			return step
	return null


func ending(ending_id: StringName) -> InterludeEndingData:
	for end: InterludeEndingData in endings:
		if end.id == ending_id:
			return end
	return null


## Translation key of its name.
func name_key() -> String:
	return "CAMPAIGN_%s_NAME" % String(id).to_upper()

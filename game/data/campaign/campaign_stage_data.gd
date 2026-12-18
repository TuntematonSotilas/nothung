class_name CampaignStageData
extends Resource

## A stage of a campaign chapter (docs/functional/05-game-modes.md#campaign): a duel against a fixed
## opponent, an Interlude, or the epilogue (a dialogue, done once read); named after its act and
## scene. Source: campaign/<chapter>.md.

enum Kind { TUTORIAL, DUEL, BOSS, INTERLUDE, EPILOGUE }

## An Interlude step's illustration: the stage's id, then the step's.
const ILLUSTRATION_PATH: String = "res://assets/art/interludes/%s/%s.png"

@export var id: StringName
## The opera's act (0 when it has none, like Das Rheingold, or for an opera's prologue) and scene.
@export var act: int = 0
@export var scene: int = 1
@export var kind: Kind = Kind.DUEL
## The player's side (hero and deck, set by the story) and the opponent's; null for an Interlude or the epilogue.
@export var player_deck: DeckData
@export var opponent_deck: DeckData
## The art behind its dialogues: res://assets/art/dialogues/<id>.png; "" for none (plain background).
@export var backdrop: String = ""
## A duel's special rules (MatchRules), or null; the AI's personality (AIProfile.Personality).
@export var rules: MatchRules
@export var ai_personality: int = 0
## Paid on the first win (the epilogue: once read).
@export var rhinegold: int = 0
## A duel's introduction, told before it; the epilogue's whole dialogue.
@export var before: Array[DialogueLineData] = []
## An Interlude's steps (the first one starts it) and endings; empty for a duel.
@export var nodes: Array[InterludeNodeData] = []
@export var endings: Array[InterludeEndingData] = []


func is_duel() -> bool:
	return kind in [Kind.TUTORIAL, Kind.DUEL, Kind.BOSS]


func is_interlude() -> bool:
	return kind == Kind.INTERLUDE


## The backdrop's texture, or null.
func backdrop_texture() -> Texture2D:
	var path: String = "res://assets/art/dialogues/%s.png" % backdrop
	if not backdrop.is_empty() and ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


## An Interlude step's illustration (assets/art/interludes/<stage>/<step>.png), or null: shown behind
## the step's lines instead of the backdrop.
func illustration(node_id: StringName) -> Texture2D:
	var path: String = ILLUSTRATION_PATH % [id, node_id]
	if ResourceLoader.has_cached(path) or ResourceLoader.exists(path):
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

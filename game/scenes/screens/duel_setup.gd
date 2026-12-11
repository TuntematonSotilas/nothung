class_name DuelSetup
extends RefCounted

## What the next duel plays. Quick match and the campaign (CampaignProgress.setup_for()) set
## DuelSetup.next before opening the duel screen; the duel keeps it for rematches. Without one, the duel plays the default below.
## Decks are DeckData: a player deck (DeckRules.to_deck_data) or a starter deck from CardDatabase.

static var next: DuelSetup

var player_deck: DeckData
var opponent_deck: DeckData
var difficulty: AIProfile.Difficulty = AIProfile.Difficulty.NORMAL
## The AI's style (a campaign opponent's; Balanced in Quick match).
var personality: AIProfile.Personality = AIProfile.Personality.BALANCED
## An interrupted match to resume (main menu prompt); used once, a rematch starts a new match.
var resume: MatchRecord
## Whether a win pays Rhinegold (Quick match: Progression.quick_match_reward()).
var rewards: bool = false
## The background of the player's play area (a Cosmetics board ID, "" = none): the deck's board.
var player_board: String = ""
## The campaign stage this duel plays, or null (Quick match): its results pay the campaign rewards
## (CampaignProgress.record_duel()) and leaving goes back to the campaign screen.
var campaign_stage: CampaignStageData


func _init(deck: DeckData = null, opponent: DeckData = null, level: AIProfile.Difficulty = AIProfile.Difficulty.NORMAL) -> void:
	player_deck = deck if deck != null else CardDatabase.get_deck(&"gods_starter")
	opponent_deck = opponent if opponent != null else CardDatabase.get_deck(&"nibelungs_starter")
	difficulty = level

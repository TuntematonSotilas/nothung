extends GdUnitTestSuite

## Campaign: data from campaign/*.md, progress (stages in order, rewards on the first win, undo),
## the campaign list, dialogues and campaign duels.

var _saved: Dictionary = {}


func before_test() -> void:
	_saved = {
		"speed": Settings.animation_speed,
		"settings_path": Settings.path,
		"profile_path": SaveManager.path,
		"match_path": SaveManager.match_path,
		"profile": SaveManager.profile.duplicate(true),
	}
	var directory: String = create_temp_dir("campaign_%d" % Time.get_ticks_usec())
	Settings.path = directory + "/settings.cfg"
	SaveManager.path = directory + "/profile.json"
	SaveManager.match_path = directory + "/current_match.json"
	SaveManager.reset_profile()
	Settings.animation_speed = 0.0
	DuelSetup.next = null
	CampaignProgress.pending_after = &""


func after_test() -> void:
	Settings.animation_speed = _saved["speed"]
	Settings.path = _saved["settings_path"]
	SaveManager.path = _saved["profile_path"]
	SaveManager.match_path = _saved["match_path"]
	SaveManager.profile = _saved["profile"]
	DuelSetup.next = null
	CampaignProgress.pending_after = &""


func test_the_prologue_follows_the_four_scenes_of_das_rheingold() -> void:
	var chapters: Array[CampaignChapterData] = CardDatabase.chapters()
	assert_int(chapters.size()).is_greater_equal(1)
	var prologue: CampaignChapterData = chapters[0]
	assert_str(String(prologue.id)).is_equal("rheingold")
	assert_int(prologue.difficulty).is_equal(AIProfile.Difficulty.EASY)
	var scenes: Array[int] = []
	var kinds: Array[int] = []
	for stage: CampaignStageData in prologue.stages:
		assert_int(stage.act).is_equal(0)
		scenes.append(stage.scene)
		kinds.append(stage.kind)
		assert_str(tr(stage.name_key())).is_not_equal(stage.name_key())
		assert_bool(stage.before.is_empty()).is_false()
	assert_array(scenes).is_equal([1, 2, 3, 3, 4, 4])
	assert_int(kinds[0]).is_equal(CampaignStageData.Kind.TUTORIAL)
	assert_int(kinds[2]).is_equal(CampaignStageData.Kind.INTERLUDE)
	assert_int(kinds[3]).is_equal(CampaignStageData.Kind.BOSS)
	# The tutorial: Alberich against the Rhinemaidens, led by Woglinde.
	var tutorial: CampaignStageData = prologue.stages[0]
	assert_str(String(tutorial.player_deck.leader.id)).is_equal("alberich")
	assert_str(String(tutorial.opponent_deck.leader.id)).is_equal("woglinde")
	assert_str(String(tutorial.before[0].speaker)).is_equal("woglinde")
	assert_str(String(tutorial.before[0].faction)).is_equal("neutral")


func test_campaign_leaders_and_decks_stay_out_of_quick_match_and_nibelheim() -> void:
	assert_object(CardDatabase.get_leader(&"woglinde")).is_not_null()
	assert_object(CardDatabase.get_deck(&"rg_rhinemaidens")).is_not_null()
	assert_array(CardDatabase.leader_ids()).not_contains([&"woglinde", &"fasolt", &"fafner"])
	assert_array(CardDatabase.deck_ids()).not_contains([&"rg_rhinemaidens", &"rg_fasolt", &"rg_fafner"])
	# Campaign decks follow the engine's deck rules.
	for deck_id: StringName in [&"rg_rhinemaidens", &"rg_fasolt", &"rg_fafner"]:
		var deck: DeckData = CardDatabase.get_deck(deck_id)
		assert_bool(Match.new(deck, CardDatabase.get_deck(&"gods_starter"), 1).call("_valid_deck", deck)).is_true()
		assert_int(deck.cards.size()).is_equal(20)


func test_stages_open_in_story_order() -> void:
	var stages: Array[CampaignStageData] = CardDatabase.chapters()[0].stages
	assert_bool(CampaignProgress.is_open(stages[0])).is_true()
	assert_bool(CampaignProgress.is_open(stages[1])).is_false()
	assert_object(CampaignProgress.next_stage(CardDatabase.chapters()[0])).is_same(stages[0])
	assert_bool(CampaignProgress.complete(stages[0])).is_true()
	assert_bool(CampaignProgress.complete(stages[0])).is_false()
	assert_bool(CampaignProgress.is_open(stages[0])).is_true()
	assert_bool(CampaignProgress.is_open(stages[1])).is_true()
	assert_bool(CampaignProgress.is_open(stages[2])).is_false()
	assert_array(SaveManager.profile["campaign"]["rheingold"]["done"]).is_equal(["rg_1"])
	assert_bool(CampaignProgress.is_chapter_finished(CardDatabase.chapters()[0])).is_false()


func test_scene_names_follow_the_acts() -> void:
	var previous: String = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	var stage := CampaignStageData.new()
	stage.scene = 3
	assert_str(CampaignProgress.scene_text(stage)).is_equal("Scene 3")
	stage.act = 2
	stage.scene = 5
	assert_str(CampaignProgress.scene_text(stage)).is_equal("Act II, scene 5")
	TranslationServer.set_locale(previous)


func test_a_campaign_duel_pays_on_the_first_win_and_undo_takes_it_back() -> void:
	var stage: CampaignStageData = CardDatabase.get_stage(&"rg_2")
	CampaignProgress.complete(CardDatabase.get_stage(&"rg_1"))
	var setup: DuelSetup = CampaignProgress.setup_for(stage)
	assert_object(setup.campaign_stage).is_same(stage)
	assert_bool(setup.rewards).is_false()
	assert_int(setup.difficulty).is_equal(AIProfile.Difficulty.EASY)
	DuelSetup.next = setup
	var duel: Control = await _open("res://scenes/screens/duel.tscn")
	assert_str(String(MatchRecord.from_dict(SaveManager.load_match()).campaign_stage)).is_equal("rg_2")
	var state: GameState = (duel.get("_match") as Match).get_state()
	state.phase = GameState.Phase.GAME_OVER
	state.winner = 0
	duel.call("_save_progress")
	duel.call("_save_progress")
	assert_bool(CampaignProgress.is_done(stage)).is_true()
	assert_int(SaveManager.rhinegold()).is_equal(stage.rhinegold)
	assert_int(PlayerLevel.total_xp()).is_equal(PlayerLevel.XP_WIN[AIProfile.Difficulty.EASY])
	# Campaign duels do not count for the Quick-match achievements.
	assert_int(Achievements.stat("wins")).is_equal(0)
	duel.call("_show_results")
	assert_str((duel.find_child("RewardLabel", true, false) as Label).text).is_equal(tr("UI_REWARD").format({"amount": stage.rhinegold}))
	assert_object(duel.find_child("ContinueButton", true, false)).is_not_null()
	assert_object(duel.find_child("RematchButton", true, false)).is_null()
	# Undoing the winning play takes it all back.
	state.phase = GameState.Phase.MAIN
	state.winner = -1
	duel.call("_save_progress")
	assert_bool(CampaignProgress.is_done(stage)).is_false()
	assert_int(SaveManager.rhinegold()).is_equal(0)
	assert_int(PlayerLevel.total_xp()).is_equal(0)
	duel.queue_free()
	await get_tree().process_frame


func test_a_replayed_stage_gives_xp_but_no_more_rhinegold() -> void:
	var stage: CampaignStageData = CardDatabase.get_stage(&"rg_1")
	var first: Dictionary = CampaignProgress.record_duel(stage, true)
	assert_int(first["rhinegold"]).is_equal(stage.rhinegold)
	var again: Dictionary = CampaignProgress.record_duel(stage, true)
	assert_int(again["rhinegold"]).is_equal(0)
	assert_str(again["stage"]).is_equal("")
	assert_int(SaveManager.rhinegold()).is_equal(stage.rhinegold)
	var lost: Dictionary = CampaignProgress.record_duel(stage, false)
	assert_int(lost["level"]["xp"]).is_equal(PlayerLevel.XP_MATCH)


func test_a_lost_campaign_duel_offers_retry_and_the_map() -> void:
	DuelSetup.next = CampaignProgress.setup_for(CardDatabase.get_stage(&"rg_1"))
	var duel: Control = await _open("res://scenes/screens/duel.tscn")
	var state: GameState = (duel.get("_match") as Match).get_state()
	state.phase = GameState.Phase.GAME_OVER
	state.winner = 1
	duel.call("_save_progress")
	duel.call("_show_results")
	assert_object(duel.find_child("RetryButton", true, false)).is_not_null()
	assert_object(duel.find_child("BackToCampaignButton", true, false)).is_not_null()
	assert_object(duel.find_child("ContinueButton", true, false)).is_null()
	assert_bool(CampaignProgress.is_done(CardDatabase.get_stage(&"rg_1"))).is_false()
	duel.queue_free()
	await get_tree().process_frame


func test_the_campaign_lists_the_scenes_and_locks_the_later_stages() -> void:
	CampaignProgress.complete(CardDatabase.get_stage(&"rg_1"))
	var map: Control = await _open("res://scenes/screens/campaign.tscn")
	assert_object(map.find_child("Chapter_rheingold", true, false)).is_not_null()
	assert_str((map.find_child("ChapterProgress", true, false) as Label).text).is_equal(tr("UI_CAMPAIGN_PROGRESS").format({"done": 1, "total": 6}))
	# Das Rheingold has no acts: its four scenes head the stages.
	for scene: int in [1, 2, 3, 4]:
		assert_object(map.find_child("Scene_rheingold_0_%d" % scene, true, false)).is_not_null()
	assert_object(map.find_child("Act_rheingold_*", true, false)).is_null()
	for stage: CampaignStageData in CardDatabase.chapters()[0].stages:
		assert_object(map.find_child("Stage_%s" % stage.id, true, false)).is_not_null()
	assert_str((map.find_child("Stage_rg_1", true, false).find_child("StageState", true, false) as Label).text).is_equal(tr("UI_CAMPAIGN_STAGE_DONE"))
	assert_str((map.find_child("Stage_rg_2", true, false).find_child("StageState", true, false) as Label).text).is_equal(tr("UI_CAMPAIGN_NEXT"))
	map.call("show_stage", CardDatabase.get_stage(&"rg_3"))
	assert_bool((map.find_child("PlayStageButton", true, false) as Button).disabled).is_true()
	map.call("show_stage", CardDatabase.get_stage(&"rg_2"))
	await get_tree().process_frame
	var play: Button = map.find_child("PlayStageButton", true, false) as Button
	assert_bool(play.disabled).is_false()
	assert_str((map.find_child("StageReward", true, false) as Label).text).is_equal(
		tr("UI_CAMPAIGN_FIRST_WIN").format({"amount": CardDatabase.get_stage(&"rg_2").rhinegold})
	)
	map.queue_free()
	await get_tree().process_frame


func test_a_duel_is_introduced_full_screen() -> void:
	var map: Control = await _open("res://scenes/screens/campaign.tscn")
	map.call("play_stage", CardDatabase.get_stage(&"rg_1"))
	await get_tree().process_frame
	var dialogue: DialogueBox = map.find_child("DialogueBox", true, false) as DialogueBox
	assert_object(dialogue).is_not_null()
	assert_bool(dialogue.fullscreen).is_true()
	assert_str((dialogue.find_child("LineText", true, false) as Label).text).is_equal(tr("CAMPAIGN_RG_1_BEFORE_1"))
	dialogue.queue_free()
	map.queue_free()
	await get_tree().process_frame


func test_an_interlude_is_done_once_its_story_is_told() -> void:
	CampaignProgress.complete(CardDatabase.get_stage(&"rg_1"))
	CampaignProgress.complete(CardDatabase.get_stage(&"rg_2"))
	var map: Control = await _open("res://scenes/screens/campaign.tscn")
	var interlude: CampaignStageData = CardDatabase.get_stage(&"rg_3")
	map.call("play_stage", interlude)
	var dialogue: DialogueBox = map.find_child("DialogueBox", true, false) as DialogueBox
	assert_object(dialogue).is_not_null()
	# An Interlude is told full screen.
	assert_bool(dialogue.fullscreen).is_true()
	assert_object(dialogue.find_child("DialogueColumn", true, false)).is_not_null()
	assert_str((dialogue.find_child("SpeakerName", true, false) as Label).text).is_equal(tr("CAMPAIGN_SPEAKER_MIME_NAME"))
	assert_str((dialogue.find_child("LineText", true, false) as Label).text).is_equal(tr(interlude.before[0].text))
	dialogue.next_line()
	assert_int(dialogue.line_index()).is_equal(1)
	assert_bool(CampaignProgress.is_done(interlude)).is_false()
	(dialogue.find_child("SkipButton", true, false) as Button).pressed.emit()
	assert_bool(CampaignProgress.is_done(interlude)).is_true()
	assert_bool(CampaignProgress.is_open(CardDatabase.get_stage(&"rg_4"))).is_true()
	map.queue_free()
	await get_tree().process_frame


func test_the_campaign_tells_what_follows_a_won_duel() -> void:
	CampaignProgress.complete(CardDatabase.get_stage(&"rg_1"))
	CampaignProgress.pending_after = &"rg_1"
	var map: Control = await _open("res://scenes/screens/campaign.tscn")
	var dialogue: DialogueBox = map.find_child("DialogueBox", true, false) as DialogueBox
	assert_object(dialogue).is_not_null()
	assert_bool(dialogue.fullscreen).is_false()
	assert_str((dialogue.find_child("LineText", true, false) as Label).text).is_equal(tr("CAMPAIGN_RG_1_AFTER_1"))
	assert_str(String(CampaignProgress.pending_after)).is_equal("")
	map.queue_free()
	await get_tree().process_frame


func test_a_saved_campaign_duel_resumes_as_a_campaign_duel() -> void:
	var stage: CampaignStageData = CardDatabase.get_stage(&"rg_1")
	var record: MatchRecord = MatchRecord.create(stage.player_deck, stage.opponent_deck, 7)
	record.campaign_stage = stage.id
	var copy: MatchRecord = MatchRecord.from_dict(record.to_dict())
	assert_str(String(copy.campaign_stage)).is_equal("rg_1")
	assert_str(str(record.to_dict()["mode"])).is_equal("campaign")
	assert_str(String(copy.rebuild_decks(CardDatabase)[1].leader.id)).is_equal("woglinde")


func _open(scene_path: String) -> Control:
	var screen: Control = (load(scene_path) as PackedScene).instantiate() as Control
	add_child(screen)
	await get_tree().process_frame
	return screen

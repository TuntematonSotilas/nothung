extends GdUnitTestSuite

## Campaign: data from campaign/*.md, progress (stages in order, rewards on the first win, undo),
## the campaign list, dialogues, Interludes (choices, endings) and campaign duels.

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


func after_test() -> void:
	Settings.animation_speed = _saved["speed"]
	Settings.path = _saved["settings_path"]
	SaveManager.path = _saved["profile_path"]
	SaveManager.match_path = _saved["match_path"]
	SaveManager.profile = _saved["profile"]
	DuelSetup.next = null
	AudioManager.stop_music()
	AudioManager.set_music_muted(false)


func test_the_rhine_depths_interlude_plays_its_music_until_its_end() -> void:
	var map: Control = await _open("res://scenes/screens/campaign.tscn")
	await get_tree().process_frame
	# The list itself is silent.
	assert_object(AudioManager.current_music()).is_null()
	var interlude: CampaignStageData = CardDatabase.get_stage(&"rg_1")
	map.call("play_stage", interlude)
	assert_object(AudioManager.current_music()).is_not_null()
	assert_str(AudioManager.current_music().resource_path).is_equal(CampaignProgress.STAGE_MUSIC[&"rg_1"])
	# Through the choices and the ending screen, then faded out after Continue.
	var dialogue: DialogueBox = map.find_child("DialogueBox", true, false) as DialogueBox
	_tap_to_choice(dialogue)
	(dialogue.find_child("ChoiceButton_2", true, false) as Button).pressed.emit()
	_tap_to_choice(dialogue)
	(dialogue.find_child("ChoiceButton_1", true, false) as Button).pressed.emit()
	while is_instance_valid(dialogue) and not dialogue.is_queued_for_deletion():
		dialogue.next_line()
	await get_tree().process_frame
	var screen: Control = map.find_child("InterludeEnding", true, false) as Control
	assert_object(screen).is_not_null()
	assert_object(AudioManager.current_music()).is_not_null()
	assert_object(map.find_child("MusicFrame", true, false)).is_not_null()
	(screen.find_child("ContinueButton", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_object(AudioManager.current_music()).is_null()
	assert_object(map.find_child("MusicFrame", true, false)).is_null()
	# Back leaves it and its music too.
	map.call("play_stage", interlude)
	assert_object(AudioManager.current_music()).is_not_null()
	assert_bool(map.call("handle_back")).is_true()
	await get_tree().process_frame
	assert_object(AudioManager.current_music()).is_null()
	# The Price of Valhalla (scene 2, open once the tutorial is won) has its own, its title in the frame.
	CampaignProgress.complete(CardDatabase.get_stage(&"rg_2"))
	map.call("play_stage", CardDatabase.get_stage(&"rg_3"))
	assert_str(AudioManager.current_music().resource_path).is_equal("res://assets/audio/music/valhalla_motif.ogg")
	var title: Label = map.find_child("MusicTitle", true, false) as Label
	assert_str(title.text).is_equal("MUSIC_VALHALLA_MOTIF")
	assert_bool(map.call("handle_back")).is_true()
	await get_tree().process_frame
	assert_object(AudioManager.current_music()).is_null()
	# A duel's introduction is silent: the duel plays its music.
	map.call("play_stage", CardDatabase.get_stage(&"rg_2"))
	assert_object(AudioManager.current_music()).is_null()
	map.queue_free()
	await get_tree().process_frame


func test_the_music_frame_shows_the_spectrum_the_title_and_mutes_the_music() -> void:
	var previous: String = TranslationServer.get_locale()
	TranslationServer.set_locale("fr")
	var map: Control = await _open("res://scenes/screens/campaign.tscn")
	await get_tree().process_frame
	map.call("play_stage", CardDatabase.get_stage(&"rg_1"))
	await get_tree().process_frame
	var frame: MusicFrame = map.find_child("MusicFrame", true, false) as MusicFrame
	assert_object(frame).is_not_null()
	# Above the dialogue, at the top right.
	assert_int(frame.layer).is_greater(0)
	var panel: Control = frame.find_child("MusicPanel", true, false) as Control
	var viewport: Vector2 = panel.get_viewport_rect().size
	assert_float(panel.get_global_rect().end.x).is_equal_approx(viewport.x - MenuUI.SCREEN_MARGIN, 1.0)
	assert_float(panel.get_global_rect().position.y).is_equal_approx(MenuUI.SCREEN_MARGIN, 1.0)
	assert_object(frame.find_child("Spectrum", true, false)).is_not_null()
	var title: Label = frame.find_child("MusicTitle", true, false) as Label
	assert_str(tr(title.text)).is_equal("Le Rhin — L’Or du Rhin, prélude")
	# The button mutes the music, which goes on, then brings it back.
	var mute: Button = frame.find_child("MuteButton", true, false) as Button
	var icon: TextureRect = mute.find_child("Icon", true, false) as TextureRect
	assert_str(String(icon.get_meta(&"icon"))).is_equal("sound_on")
	mute.pressed.emit()
	assert_bool(AudioManager.music_muted).is_true()
	assert_object(AudioManager.current_music()).is_not_null()
	assert_str(String(icon.get_meta(&"icon"))).is_equal("sound_off")
	mute.pressed.emit()
	assert_bool(AudioManager.music_muted).is_false()
	assert_str(String(icon.get_meta(&"icon"))).is_equal("sound_on")
	# Back takes it away with the Interlude.
	assert_bool(map.call("handle_back")).is_true()
	await get_tree().process_frame
	assert_object(map.find_child("MusicFrame", true, false)).is_null()
	TranslationServer.set_locale(previous)
	map.queue_free()
	await get_tree().process_frame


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
		# A duel is introduced by its dialogue; an Interlude tells its story in its steps.
		assert_bool(stage.before.is_empty()).is_equal(not stage.is_duel())
	assert_array(scenes).is_equal([1, 1, 2, 2, 3, 3, 4, 4, 4])
	# An Interlude opens each scene.
	for index: int in [0, 2, 4, 6]:
		assert_int(kinds[index]).is_equal(CampaignStageData.Kind.INTERLUDE)
	assert_int(kinds[1]).is_equal(CampaignStageData.Kind.TUTORIAL)
	assert_int(kinds[5]).is_equal(CampaignStageData.Kind.BOSS)
	# The tutorial: Alberich against the Rhinemaidens, led by Woglinde.
	var tutorial: CampaignStageData = prologue.stages[1]
	assert_str(String(tutorial.player_deck.leader.id)).is_equal("alberich")
	assert_str(String(tutorial.opponent_deck.leader.id)).is_equal("woglinde")
	assert_str(String(tutorial.before[0].speaker)).is_equal("alberich")
	assert_str(String(tutorial.before[0].faction)).is_equal("nibelungs")


func test_chapter_one_follows_the_three_acts_of_die_walkure() -> void:
	var chapter: CampaignChapterData = CardDatabase.get_chapter(&"walkure")
	assert_object(chapter).is_same(CardDatabase.chapters()[1])
	assert_int(chapter.difficulty).is_equal(AIProfile.Difficulty.NORMAL)
	assert_str(tr(chapter.name_key())).is_not_equal(chapter.name_key())
	var acts: Array[int] = []
	var kinds: Array[int] = []
	for stage: CampaignStageData in chapter.stages:
		acts.append(stage.act)
		kinds.append(stage.kind)
		assert_str(tr(stage.name_key())).is_not_equal(stage.name_key())
		assert_bool(stage.before.is_empty()).is_equal(not stage.is_duel())
	assert_array(acts).is_equal([1, 1, 1, 2, 2, 2, 3, 3, 3])
	# An Interlude opens each act; a boss ends acts II and III. The annunciation of death is an
	# Interlude too: in the libretto, Brünnhilde and Siegmund do not fight.
	for index: int in [0, 3, 4, 6]:
		assert_int(kinds[index]).is_equal(CampaignStageData.Kind.INTERLUDE)
	assert_str(String(chapter.stages[4].hero().speaker)).is_equal("siegmund")
	assert_object(chapter.stages[4].player_deck).is_null()
	assert_int(kinds[5]).is_equal(CampaignStageData.Kind.BOSS)
	assert_int(kinds[8]).is_equal(CampaignStageData.Kind.BOSS)
	# Siegmund in acts I and II, Brünnhilde in act III; the Interludes' heroes follow.
	assert_str(String(chapter.stages[1].player_deck.leader.id)).is_equal("siegmund")
	assert_str(String(chapter.stages[1].opponent_deck.leader.id)).is_equal("hunding")
	assert_str(String(chapter.stages[8].player_deck.leader.id)).is_equal("brunnhilde")
	assert_str(String(chapter.stages[8].opponent_deck.leader.id)).is_equal("wotan")
	assert_str(String(chapter.stages[0].hero().speaker)).is_equal("siegmund")
	assert_str(String(chapter.stages[6].hero().speaker)).is_equal("brunnhilde")
	# Special rules: a plain duel against Hunding (won at 0 Life, like every duel); Brünnhilde rides
	# against Wotan's gods with 1 more Energy; Wotan with 30 Life.
	assert_object(chapter.stages[1].rules).is_null()
	assert_array(chapter.stages[7].rules.energy).is_equal([1, 0])
	assert_int(chapter.stages[8].rules.life[1]).is_equal(30)
	# It opens once the prologue is finished.
	assert_bool(CampaignProgress.is_open(chapter.stages[0])).is_false()
	for stage: CampaignStageData in CardDatabase.chapters()[0].stages:
		CampaignProgress.complete(stage)
	assert_bool(CampaignProgress.is_open(chapter.stages[0])).is_true()


func test_chapter_two_follows_the_three_acts_of_siegfried() -> void:
	var chapter: CampaignChapterData = CardDatabase.get_chapter(&"siegfried")
	assert_object(chapter).is_same(CardDatabase.chapters()[2])
	assert_int(chapter.difficulty).is_equal(AIProfile.Difficulty.NORMAL)
	var acts: Array[int] = []
	var kinds: Array[int] = []
	for stage: CampaignStageData in chapter.stages:
		acts.append(stage.act)
		kinds.append(stage.kind)
		assert_str(tr(stage.name_key())).is_not_equal(stage.name_key())
		assert_bool(stage.before.is_empty()).is_equal(not stage.is_duel())
		# Siegfried in every duel.
		if stage.is_duel():
			assert_str(String(stage.player_deck.leader.id)).is_equal("siegfried")
	assert_array(acts).is_equal([1, 1, 2, 2, 2, 2, 3, 3])
	for index: int in [0, 2, 6]:
		assert_int(kinds[index]).is_equal(CampaignStageData.Kind.INTERLUDE)
	assert_int(kinds[3]).is_equal(CampaignStageData.Kind.BOSS)
	assert_int(kinds[7]).is_equal(CampaignStageData.Kind.BOSS)
	# The Wanderer's wager is his; Fafner holds the Ring in his lair; the forging starts with the broken sword.
	assert_str(String(chapter.stages[0].hero().speaker)).is_equal("wanderer")
	assert_str(String(chapter.stages[2].hero().speaker)).is_equal("siegfried")
	assert_int(chapter.stages[3].rules.ring_holder).is_equal(1)
	assert_array(chapter.stages[5].rules.energy).is_equal([1, 0])
	assert_str(String(chapter.stages[1].rules.cards_0[0].id)).is_equal("nothung_broken")
	assert_str(String(chapter.stages[1].opponent_deck.leader.id)).is_equal("mime")


func test_chapter_three_follows_gotterdammerung_and_ends_with_the_epilogue() -> void:
	var chapter: CampaignChapterData = CardDatabase.get_chapter(&"gotterdammerung")
	assert_object(chapter).is_same(CardDatabase.chapters()[3])
	assert_int(chapter.difficulty).is_equal(AIProfile.Difficulty.HARD)
	var acts: Array[int] = []
	var kinds: Array[int] = []
	var heroes: Array[String] = []
	for stage: CampaignStageData in chapter.stages:
		acts.append(stage.act)
		kinds.append(stage.kind)
		assert_str(tr(stage.name_key())).is_not_equal(stage.name_key())
		if stage.is_duel():
			heroes.append(String(stage.player_deck.leader.id))
			assert_bool(stage.before.is_empty()).is_false()
	# The opera's prologue (act 0), then its three acts; the epilogue last.
	assert_array(acts).is_equal([0, 1, 1, 1, 2, 2, 3, 3, 3, 3])
	for index: int in [0, 1, 4, 6]:
		assert_int(kinds[index]).is_equal(CampaignStageData.Kind.INTERLUDE)
	assert_int(kinds[7]).is_equal(CampaignStageData.Kind.BOSS)
	assert_int(kinds[8]).is_equal(CampaignStageData.Kind.BOSS)
	assert_int(kinds[9]).is_equal(CampaignStageData.Kind.EPILOGUE)
	# Siegfried, then Brünnhilde for Hagen's call and the immolation; Hagen in the last duels.
	assert_array(heroes).is_equal(["siegfried", "siegfried", "brunnhilde", "siegfried", "brunnhilde"])
	assert_str(String(chapter.stages[8].opponent_deck.leader.id)).is_equal("hagen")
	assert_str(String(chapter.stages[2].opponent_deck.leader.id)).is_equal("gunther")
	assert_str(String(chapter.stages[1].hero().speaker)).is_equal("hagen")
	assert_str(String(chapter.stages[4].hero().speaker)).is_equal("hagen")
	# Brünnhilde holds the Ring when it is torn away; Siegfried holds it at his death.
	assert_int(chapter.stages[3].rules.ring_holder).is_equal(1)
	assert_int(chapter.stages[7].rules.ring_holder).is_equal(0)
	# The epilogue is a dialogue only, paid once read.
	var epilogue: CampaignStageData = chapter.stages[9]
	assert_bool(epilogue.is_duel()).is_false()
	assert_bool(epilogue.is_interlude()).is_false()
	assert_int(epilogue.before.size()).is_greater(3)
	assert_int(epilogue.rhinegold).is_greater(0)
	assert_str(CampaignProgress.scene_text(epilogue)).is_equal(tr("UI_CAMPAIGN_EPILOGUE"))
	assert_str(CampaignProgress.scene_text(chapter.stages[0])).is_equal(tr("UI_CAMPAIGN_PROLOGUE"))


func test_the_epilogue_is_read_then_done_and_finishes_the_campaign() -> void:
	for chapter: CampaignChapterData in CardDatabase.chapters():
		for stage: CampaignStageData in chapter.stages:
			if stage.id != &"gd_10":
				CampaignProgress.complete(stage)
	var epilogue: CampaignStageData = CardDatabase.get_stage(&"gd_10")
	var map: Control = await _open("res://scenes/screens/campaign.tscn")
	# Its own heading, the prologue's too; no scene heading for them.
	assert_object(map.find_child("Epilogue_gotterdammerung", true, false)).is_not_null()
	assert_object(map.find_child("Prologue_gotterdammerung", true, false)).is_not_null()
	assert_object(map.find_child("Scene_gotterdammerung_0_1", true, false)).is_null()
	map.call("show_stage", epilogue)
	# "Epilogue" once, not "Epilogue · Epilogue".
	assert_str((map.find_child("StageScene", true, false) as Label).text).is_equal(tr("UI_CAMPAIGN_KIND_EPILOGUE"))
	assert_str((map.find_child("StageReward", true, false) as Label).text).is_equal(
		tr("UI_CAMPAIGN_FIRST_READ").format({"amount": epilogue.rhinegold}))
	assert_object(map.find_child("Versus", true, false)).is_null()
	(map.find_child("PlayStageButton", true, false) as Button).pressed.emit()
	var dialogue: DialogueBox = map.find_child("DialogueBox", false, false) as DialogueBox
	assert_object(dialogue).is_not_null()
	# Back closes it unread: not done.
	dialogue.back()
	await get_tree().process_frame
	assert_bool(CampaignProgress.is_done(epilogue)).is_false()
	map.call("play_stage", epilogue)
	dialogue = map.find_child("DialogueBox", false, false) as DialogueBox
	for line: DialogueLineData in epilogue.before:
		dialogue.next_line()
	await get_tree().process_frame
	assert_bool(CampaignProgress.is_done(epilogue)).is_true()
	assert_int(SaveManager.rhinegold()).is_equal(epilogue.rhinegold)
	assert_bool(Achievements.is_reached("ring_returned")).is_true()
	# Read again: nothing more.
	map.call("play_stage", epilogue)
	dialogue = map.find_child("DialogueBox", false, false) as DialogueBox
	for line: DialogueLineData in epilogue.before:
		dialogue.next_line()
	await get_tree().process_frame
	assert_int(SaveManager.rhinegold()).is_equal(epilogue.rhinegold)
	map.queue_free()
	await get_tree().process_frame


func test_every_interlude_offers_choices_that_lead_to_its_endings() -> void:
	var stages: Array[CampaignStageData] = []
	for chapter: CampaignChapterData in CardDatabase.chapters():
		stages.append_array(chapter.stages)
	for stage: CampaignStageData in stages:
		if not stage.is_interlude():
			assert_bool(stage.nodes.is_empty()).is_true()
			continue
		assert_int(stage.endings.size()).is_between(2, 3)
		var canon: int = 0
		for ending: InterludeEndingData in stage.endings:
			canon += int(ending.canon)
			assert_int(ending.rhinegold).is_greater(0)
			assert_int(ending.xp).is_greater(0)
			assert_str(tr(ending.name_key())).is_not_equal(ending.name_key())
		assert_int(canon).is_equal(1)
		var choice_points: int = 0
		for node: InterludeNodeData in stage.nodes:
			assert_bool(node.lines.is_empty()).is_false()
			for line: DialogueLineData in node.lines:
				assert_str(tr(line.text)).is_not_equal(line.text)
			if not node.choices.is_empty():
				choice_points += 1
				assert_int(node.choices.size()).is_between(2, 3)
				for choice: InterludeChoiceData in node.choices:
					assert_str(tr(choice.text)).is_not_equal(choice.text)
					assert_bool(choice.ending != &"" or stage.node(choice.next) != null).is_true()
		assert_int(choice_points).is_greater_equal(2)


func test_campaign_leaders_and_decks_stay_out_of_quick_match_and_nibelheim() -> void:
	assert_object(CardDatabase.get_leader(&"woglinde")).is_not_null()
	assert_object(CardDatabase.get_deck(&"rg_rhinemaidens")).is_not_null()
	assert_array(CardDatabase.leader_ids()).not_contains([&"woglinde", &"fasolt", &"fafner"])
	assert_array(CardDatabase.deck_ids()).not_contains([&"rg_rhinemaidens", &"rg_fasolt", &"rg_fafner"])
	# Campaign decks follow the engine's deck rules.
	assert_array(CardDatabase.leader_ids()).not_contains([&"siegmund", &"hunding", &"mime"])
	for deck_id: StringName in [&"rg_rhinemaidens", &"rg_alberich", &"rg_fasolt", &"rg_fafner", &"wk_siegmund", &"wk_hunding", &"sf_mime"]:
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
	var stage: CampaignStageData = CardDatabase.get_stage(&"rg_4")
	for done: StringName in [&"rg_1", &"rg_2", &"rg_3"]:
		CampaignProgress.complete(CardDatabase.get_stage(done))
	var setup: DuelSetup = CampaignProgress.setup_for(stage)
	assert_object(setup.campaign_stage).is_same(stage)
	assert_bool(setup.rewards).is_false()
	assert_int(setup.difficulty).is_equal(AIProfile.Difficulty.EASY)
	DuelSetup.next = setup
	var duel: Control = await _open("res://scenes/screens/duel.tscn")
	assert_str(String(MatchRecord.from_dict(SaveManager.load_match()).campaign_stage)).is_equal("rg_4")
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
	var stage: CampaignStageData = CardDatabase.get_stage(&"rg_2")
	var first: Dictionary = CampaignProgress.record_duel(stage, true)
	assert_int(first["rhinegold"]).is_equal(stage.rhinegold)
	var again: Dictionary = CampaignProgress.record_duel(stage, true)
	assert_int(again["rhinegold"]).is_equal(0)
	assert_str(again["stage"]).is_equal("")
	assert_int(SaveManager.rhinegold()).is_equal(stage.rhinegold)
	var lost: Dictionary = CampaignProgress.record_duel(stage, false)
	assert_int(lost["level"]["xp"]).is_equal(PlayerLevel.XP_MATCH)


func test_a_campaign_duel_plays_its_music_until_the_result() -> void:
	DuelSetup.next = CampaignProgress.setup_for(CardDatabase.get_stage(&"rg_2"))
	var duel: Control = await _open("res://scenes/screens/duel.tscn")
	assert_str(AudioManager.current_music().resource_path).is_equal("res://assets/audio/music/rhinegold_motif.ogg")
	var state: GameState = (duel.get("_match") as Match).get_state()
	state.phase = GameState.Phase.GAME_OVER
	state.winner = 0
	duel.call("_show_results")
	assert_object(AudioManager.current_music()).is_null()
	duel.queue_free()
	await get_tree().process_frame
	# Leaving a duel stops its music; Quick match has none.
	duel = await _open("res://scenes/screens/duel.tscn")
	assert_object(AudioManager.current_music()).is_not_null()
	duel.queue_free()
	await get_tree().process_frame
	assert_object(AudioManager.current_music()).is_null()
	DuelSetup.next = DuelSetup.new()
	duel = await _open("res://scenes/screens/duel.tscn")
	assert_object(AudioManager.current_music()).is_null()
	duel.queue_free()
	await get_tree().process_frame


func test_a_lost_campaign_duel_offers_retry_and_the_campaign() -> void:
	DuelSetup.next = CampaignProgress.setup_for(CardDatabase.get_stage(&"rg_2"))
	var duel: Control = await _open("res://scenes/screens/duel.tscn")
	var state: GameState = (duel.get("_match") as Match).get_state()
	state.phase = GameState.Phase.GAME_OVER
	state.winner = 1
	duel.call("_save_progress")
	duel.call("_show_results")
	assert_object(duel.find_child("RetryButton", true, false)).is_not_null()
	assert_object(duel.find_child("BackToCampaignButton", true, false)).is_not_null()
	assert_object(duel.find_child("ContinueButton", true, false)).is_null()
	assert_bool(CampaignProgress.is_done(CardDatabase.get_stage(&"rg_2"))).is_false()
	duel.queue_free()
	await get_tree().process_frame


func test_the_campaign_lists_the_scenes_and_locks_the_later_stages() -> void:
	var interlude: CampaignStageData = CardDatabase.get_stage(&"rg_1")
	CampaignProgress.record_ending(interlude, interlude.endings[0])
	var map: Control = await _open("res://scenes/screens/campaign.tscn")
	assert_object(map.find_child("Chapter_rheingold", true, false)).is_not_null()
	assert_str((map.find_child("ChapterProgress", true, false) as Label).text).is_equal(tr("UI_CAMPAIGN_PROGRESS").format({"done": 1, "total": 9}))
	# Das Rheingold has no acts: its four scenes head the stages.
	for scene: int in [1, 2, 3, 4]:
		assert_object(map.find_child("Scene_rheingold_0_%d" % scene, true, false)).is_not_null()
	assert_object(map.find_child("Act_rheingold_*", true, false)).is_null()
	for stage: CampaignStageData in CardDatabase.chapters()[0].stages:
		assert_object(map.find_child("Stage_%s" % stage.id, true, false)).is_not_null()
	# A played Interlude shows its endings found.
	assert_str((map.find_child("Stage_rg_1", true, false).find_child("StageState", true, false) as Label).text).is_equal(
		tr("UI_CAMPAIGN_ENDINGS_FOUND").format({"found": 1, "total": interlude.endings.size()})
	)
	# The endings still to find stand out: one pip per ending, gold when found, the count not gold yet.
	var pips: HBoxContainer = map.find_child("Stage_rg_1", true, false).find_child("EndingPips", true, false) as HBoxContainer
	assert_int(pips.get_child_count()).is_equal(interlude.endings.size())
	assert_that((pips.get_child(0).get_theme_stylebox("panel") as StyleBoxFlat).bg_color).is_equal(Palette.ACCENT)
	assert_float((pips.get_child(1).get_theme_stylebox("panel") as StyleBoxFlat).bg_color.a).is_equal(0.0)
	assert_that((map.find_child("Stage_rg_1", true, false).find_child("StageState", true, false) as Label).get_theme_color("font_color")).is_equal(Palette.TEXT)
	map.call("show_stage", interlude)
	assert_str((map.find_child("EndingsLeft", true, false) as Label).text).is_equal(
		tr("UI_INTERLUDE_ENDINGS_LEFT").format({"left": interlude.endings.size() - 1})
	)
	map.call("_close_overlay")
	await get_tree().process_frame
	assert_str((map.find_child("Stage_rg_2", true, false).find_child("StageState", true, false) as Label).text).is_equal(tr("UI_CAMPAIGN_NEXT"))
	# The tutorial wears a badge, to be found again; the other stages do not.
	assert_object(map.find_child("Stage_rg_2", true, false).find_child("TutorialBadge", true, false)).is_not_null()
	assert_object(map.find_child("Stage_rg_4", true, false).find_child("TutorialBadge", true, false)).is_null()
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


func test_a_swipe_over_the_list_scrolls_it_and_a_tap_opens_the_stage() -> void:
	var map: Control = await _open("res://scenes/screens/campaign.tscn")
	await get_tree().process_frame
	# Nothing in the list stops a swipe before the scroll.
	var stoppers: Array[String] = []
	var queue: Array[Node] = [map.find_child("CampaignList", true, false)]
	while not queue.is_empty():
		var node: Node = queue.pop_back()
		if node is Control and (node as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
			stoppers.append(String(node.name))
		queue.append_array(node.get_children())
	assert_array(stoppers).is_empty()
	# A press that scrolled the list is a swipe: no panel.
	var scroll: ScrollContainer = map.find_child("CampaignScroll", true, false) as ScrollContainer
	var row: Button = map.find_child("Stage_rg_4", true, false) as Button
	scroll.scroll_vertical = 0
	row.button_down.emit()
	scroll.scroll_vertical = 200
	row.pressed.emit()
	assert_object(map.find_child("PlayStageButton", true, false)).is_null()
	# A tap opens it.
	row.button_down.emit()
	row.pressed.emit()
	assert_object(map.find_child("PlayStageButton", true, false)).is_not_null()
	map.queue_free()
	await get_tree().process_frame


func test_an_interlude_panel_lists_the_endings_found_and_missing() -> void:
	var interlude: CampaignStageData = CardDatabase.get_stage(&"rg_1")
	CampaignProgress.record_ending(interlude, interlude.endings[0])
	var map: Control = await _open("res://scenes/screens/campaign.tscn")
	map.call("show_stage", interlude)
	var found: Label = map.find_child("Ending_%s" % interlude.endings[0].id, true, false) as Label
	var missing: Label = map.find_child("Ending_%s" % interlude.endings[1].id, true, false) as Label
	assert_str(found.text).starts_with(tr(interlude.endings[0].name_key()))
	assert_str(missing.text).starts_with(tr("UI_INTERLUDE_UNKNOWN_ENDING"))
	assert_str((map.find_child("StageReward", true, false) as Label).text).is_equal(
		tr("UI_INTERLUDE_ENDINGS").format({"found": 1, "total": interlude.endings.size()})
	)
	map.queue_free()
	await get_tree().process_frame


func test_a_speaker_going_on_stays_the_hero_comes_back_at_once_the_others_arrive_again() -> void:
	Settings.animation_speed = 1.0
	var lines: Array[DialogueLineData] = []
	for speaker: StringName in [&"alberich", &"woglinde", &"woglinde", &"alberich", &"woglinde"]:
		var line := DialogueLineData.new()
		line.speaker = speaker
		line.text = "CAMPAIGN_RG_2_BEFORE_1"
		lines.append(line)
	var host := Control.new()
	add_child(host)
	# Alberich, the first speaker, is the hero: he arrives once.
	var dialogue: DialogueBox = DialogueBox.play(host, lines)
	var left_frame: Control = dialogue.find_child("LeftPortrait", true, false) as Control
	var right_frame: Control = dialogue.find_child("RightPortrait", true, false) as Control
	dialogue.next_line()
	await _fades_done(dialogue)
	assert_float(right_frame.modulate.a).is_equal(1.0)
	# Woglinde again: she stays as she is, no fade and no rise.
	dialogue.next_line()
	assert_int(dialogue.line_index()).is_equal(2)
	assert_float(right_frame.modulate.a).is_equal(1.0)
	assert_float(right_frame.offset_bottom).is_equal(float(DialogueBox.PORTRAIT_BOTTOM))
	# Alberich, the hero, back after Woglinde: there at once, in place.
	dialogue.next_line()
	assert_float(left_frame.modulate.a).is_equal(1.0)
	assert_float(left_frame.offset_bottom).is_equal(float(DialogueBox.PORTRAIT_BOTTOM))
	# Woglinde back after him: she arrives again, fading in and rising.
	dialogue.next_line()
	assert_float(right_frame.modulate.a).is_less(1.0)
	assert_float(right_frame.offset_bottom).is_greater(float(DialogueBox.PORTRAIT_BOTTOM))
	host.queue_free()
	Settings.animation_speed = 0.0
	await get_tree().process_frame


func test_a_slow_frame_does_not_swallow_a_speaker_arriving_and_portraits_load_with_the_box() -> void:
	Settings.animation_speed = 1.0
	var host := Control.new()
	add_child(host)
	var stage: CampaignStageData = CardDatabase.get_stage(&"rg_2")
	var dialogue: DialogueBox = DialogueBox.play(host, stage.before, Callable(), stage)
	# Alberich's portrait is loaded as soon as the box opens.
	assert_array((dialogue.get("_portraits") as Array).map(func(texture: Texture2D) -> String: return texture.resource_path)).contains(["res://assets/art/portraits/alberich.png"])
	# A frame of a whole second (a picture loading on a phone) moves the fade on by one step only.
	var left_frame: Control = dialogue.find_child("LeftPortrait", true, false) as Control
	dialogue.call("_process", 1.0)
	assert_float(left_frame.modulate.a).is_greater(0.0)
	assert_float(left_frame.modulate.a).is_less(0.5)
	assert_float(left_frame.offset_bottom).is_greater(float(DialogueBox.PORTRAIT_BOTTOM))
	host.queue_free()
	Settings.animation_speed = 0.0
	await get_tree().process_frame


func test_a_tap_on_a_phone_shows_one_line_not_two() -> void:
	# On Android a touch comes twice: the touch, then the emulated mouse click.
	var host := Control.new()
	add_child(host)
	var stage: CampaignStageData = CardDatabase.get_stage(&"rg_2")
	var dialogue: DialogueBox = DialogueBox.play(host, stage.before, Callable(), stage)
	assert_int(dialogue.line_index()).is_equal(0)
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	dialogue.call("_gui_input", touch)
	dialogue.call("_gui_input", click)
	assert_int(dialogue.line_index()).is_equal(1)
	host.queue_free()
	await get_tree().process_frame


func test_a_duel_is_introduced_full_screen() -> void:
	CampaignProgress.complete(CardDatabase.get_stage(&"rg_1"))
	var map: Control = await _open("res://scenes/screens/campaign.tscn")
	map.call("play_stage", CardDatabase.get_stage(&"rg_2"))
	await get_tree().process_frame
	var dialogue: DialogueBox = map.find_child("DialogueBox", true, false) as DialogueBox
	assert_object(dialogue).is_not_null()
	assert_object(dialogue.find_child("TextBox", true, false)).is_not_null()
	assert_str((dialogue.find_child("LineText", true, false) as Label).text).is_equal(tr("CAMPAIGN_RG_2_BEFORE_1"))
	# The hero (the stage's Leader) stands on the left, the one they talk to on the right.
	assert_str(dialogue.speaker_side()).is_equal("left")
	# Alberich and Woglinde have their cut-out portraits; a speaker without one (Fasolt, so far) gets the
	# stand-in silhouette in their faction's colour, as their name. "Tap to continue" stays centred.
	var left: TextureRect = dialogue.find_child("LeftPortrait", true, false).get_child(0) as TextureRect
	assert_str(left.texture.resource_path).is_equal("res://assets/art/portraits/alberich.png")
	# Woglinde arrives with a fade, rising a little into place, while Alberich fades out (instant at
	# animation speed 0).
	Settings.animation_speed = 1.0
	dialogue.next_line()
	assert_str(dialogue.speaker_side()).is_equal("right")
	var right_frame: Control = dialogue.find_child("RightPortrait", true, false) as Control
	var left_frame: Control = dialogue.find_child("LeftPortrait", true, false) as Control
	assert_float(right_frame.modulate.a).is_less(1.0)
	assert_float(right_frame.offset_bottom).is_greater(float(DialogueBox.PORTRAIT_BOTTOM))
	await _fades_done(dialogue)
	assert_float(right_frame.modulate.a).is_equal(1.0)
	assert_float(right_frame.offset_bottom).is_equal(float(DialogueBox.PORTRAIT_BOTTOM))
	assert_float(right_frame.offset_top).is_equal(float(DialogueBox.PORTRAIT_BOTTOM - DialogueBox.PORTRAIT_HEIGHT))
	assert_float(left_frame.modulate.a).is_equal(0.0)
	Settings.animation_speed = 0.0
	var right: TextureRect = dialogue.find_child("RightPortrait", true, false).get_child(0) as TextureRect
	assert_str(right.texture.resource_path).is_equal("res://assets/art/portraits/woglinde.png")
	assert_object(right.modulate).is_equal(Color.WHITE)
	var stand_in: PanelContainer = DialogueBox._make_portrait("StandIn", true)
	DialogueBox._style_portrait(stand_in, &"fasolt", &"neutral")
	var silhouette: TextureRect = stand_in.get_child(0) as TextureRect
	assert_str(silhouette.texture.resource_path).is_equal(DialogueBox.PLACEHOLDER_PORTRAIT)
	assert_object(silhouette.modulate).is_equal(DialogueBox.speaker_color(&"neutral"))
	stand_in.free()
	var name_label: Label = dialogue.find_child("SpeakerName", true, false) as Label
	assert_object(name_label.get_theme_color("font_color")).is_equal(DialogueBox.speaker_color(&"neutral"))
	var hint: Label = dialogue.find_child("TapHint", true, false) as Label
	assert_float(hint.get_global_rect().get_center().x).is_equal_approx(dialogue.get_global_rect().get_center().x, 2.0)
	dialogue.queue_free()
	map.queue_free()
	await get_tree().process_frame


func test_an_interlude_plays_the_hero_s_chosen_reply_then_the_next_step() -> void:
	var map: Control = await _open("res://scenes/screens/campaign.tscn")
	var interlude: CampaignStageData = CardDatabase.get_stage(&"rg_1")
	map.call("play_stage", interlude)
	var dialogue: DialogueBox = map.find_child("DialogueBox", true, false) as DialogueBox
	assert_object(dialogue).is_not_null()
	assert_object(dialogue.find_child("TextBox", true, false)).is_not_null()
	var start: InterludeNodeData = interlude.nodes[0]
	assert_str(_line(dialogue)).is_equal(tr(start.lines[0].text))
	assert_str((dialogue.find_child("SpeakerName", true, false) as Label).text).is_equal(tr("CAMPAIGN_SPEAKER_WOGLINDE_NAME"))
	# Taps go through the step's lines, then the hero's replies show (taps no longer go on).
	for index: int in range(1, start.lines.size()):
		dialogue.next_line()
		assert_str(_line(dialogue)).is_equal(tr(start.lines[index].text))
	dialogue.next_line()
	assert_bool(dialogue.is_choosing()).is_true()
	assert_object(dialogue.find_child("ChoiceButton_%d" % (start.choices.size() + 1), true, false)).is_null()
	# The hero, lit on the left, answers: their name over the replies in the text box.
	assert_str((dialogue.find_child("SpeakerName", true, false) as Label).text).is_equal(tr("CAMPAIGN_SPEAKER_ALBERICH_NAME"))
	assert_str(dialogue.speaker_side()).is_equal("left")
	assert_object(dialogue.find_child("TextBox", true, false).find_child("ChoiceButton_1", true, false)).is_not_null()
	dialogue.next_line()
	assert_bool(dialogue.is_choosing()).is_true()
	# The chosen reply is said by the hero, then the story goes on to its step.
	var choice: InterludeChoiceData = start.choices[1]
	(dialogue.find_child("ChoiceButton_2", true, false) as Button).pressed.emit()
	assert_bool(dialogue.is_choosing()).is_false()
	assert_str(_line(dialogue)).is_equal(tr(choice.text))
	assert_str((dialogue.find_child("SpeakerName", true, false) as Label).text).is_equal(tr("CAMPAIGN_SPEAKER_ALBERICH_NAME"))
	dialogue.next_line()
	assert_str(_line(dialogue)).is_equal(tr(interlude.node(choice.next).lines[0].text))
	assert_bool(CampaignProgress.is_done(interlude)).is_false()
	map.queue_free()
	await get_tree().process_frame


func test_an_interlude_step_shows_its_illustration_and_the_next_step_the_backdrop() -> void:
	var interlude: CampaignStageData = CardDatabase.get_stage(&"rg_1")
	var start: InterludeNodeData = interlude.nodes[0]
	# A painted step: assets/art/interludes/<stage>/<step>.png (cached here, no file needed).
	var image: Image = Image.create(4, 4, false, Image.FORMAT_RGB8)
	var picture: ImageTexture = ImageTexture.create_from_image(image)
	picture.take_over_path(CampaignStageData.ILLUSTRATION_PATH % [interlude.id, start.id])
	assert_object(interlude.illustration(start.id)).is_same(picture)
	var map: Control = await _open("res://scenes/screens/campaign.tscn")
	map.call("play_stage", interlude)
	var dialogue: DialogueBox = map.find_child("DialogueBox", true, false) as DialogueBox
	assert_object(dialogue.backdrop_texture()).is_same(picture)
	assert_bool((dialogue.find_child("Backdrop", true, false) as TextureRect).visible).is_true()
	# Its reply keeps it; the next step, not painted, goes back to the stage's (plain) backdrop.
	for index: int in start.lines.size():
		dialogue.next_line()
	(dialogue.find_child("ChoiceButton_2", true, false) as Button).pressed.emit()
	assert_object(dialogue.backdrop_texture()).is_same(picture)
	dialogue.next_line()
	assert_object(interlude.illustration(start.choices[1].next)).is_null()
	assert_object(dialogue.backdrop_texture()).is_null()
	assert_bool((dialogue.find_child("Backdrop", true, false) as TextureRect).visible).is_false()
	picture.take_over_path("")
	map.queue_free()
	await get_tree().process_frame


func test_back_leaves_an_interlude_without_an_ending() -> void:
	var map: Control = await _open("res://scenes/screens/campaign.tscn")
	var interlude: CampaignStageData = CardDatabase.get_stage(&"rg_1")
	map.call("play_stage", interlude)
	var dialogue: DialogueBox = map.find_child("DialogueBox", true, false) as DialogueBox
	assert_object(dialogue.find_child("SkipButton", true, false)).is_null()
	_tap_to_choice(dialogue)
	(dialogue.find_child("DialogueBackButton", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_object(map.find_child("DialogueBox", true, false)).is_null()
	assert_object(map.find_child("InterludePlayer", true, false)).is_null()
	assert_bool(CampaignProgress.is_done(interlude)).is_false()
	assert_array(CampaignProgress.endings_found(interlude)).is_empty()
	# The device's back closes a duel's introduction without starting the duel.
	CampaignProgress.complete(interlude)
	map.call("play_stage", CardDatabase.get_stage(&"rg_2"))
	assert_object(map.find_child("DialogueBox", true, false)).is_not_null()
	assert_bool(map.call("handle_back")).is_true()
	await get_tree().process_frame
	assert_object(map.find_child("DialogueBox", true, false)).is_null()
	assert_object(DuelSetup.next).is_null()
	map.queue_free()
	await get_tree().process_frame


func test_an_ending_pays_once_and_completes_the_interlude() -> void:
	var map: Control = await _open("res://scenes/screens/campaign.tscn")
	var interlude: CampaignStageData = CardDatabase.get_stage(&"rg_1")
	map.call("play_stage", interlude)
	var dialogue: DialogueBox = map.find_child("DialogueBox", true, false) as DialogueBox
	# Straight to the gold, then the canon reply: Love forsworn.
	_tap_to_choice(dialogue)
	(dialogue.find_child("ChoiceButton_2", true, false) as Button).pressed.emit()
	_tap_to_choice(dialogue)
	(dialogue.find_child("ChoiceButton_1", true, false) as Button).pressed.emit()
	while is_instance_valid(dialogue) and not dialogue.is_queued_for_deletion():
		dialogue.next_line()
	await get_tree().process_frame
	var ending: InterludeEndingData = interlude.ending(&"love_forsworn")
	var screen: Control = map.find_child("InterludeEnding", true, false) as Control
	assert_object(screen).is_not_null()
	assert_str((screen.find_child("EndingName", true, false) as Label).text).is_equal(tr(ending.name_key()))
	assert_str((screen.find_child("EndingReward", true, false) as Label).text).is_equal("%s · %s" % [
		tr("UI_REWARD").format({"amount": ending.rhinegold}), tr("UI_XP_GAINED").format({"amount": ending.xp}),
	])
	assert_bool(CampaignProgress.is_done(interlude)).is_true()
	assert_bool(CampaignProgress.is_open(CardDatabase.get_stage(&"rg_2"))).is_true()
	assert_int(SaveManager.rhinegold()).is_equal(ending.rhinegold)
	assert_int(PlayerLevel.total_xp()).is_equal(ending.xp)
	(screen.find_child("ContinueButton", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_object(map.find_child("InterludeEnding", true, false)).is_null()
	# The same ending again: already found, no new reward.
	var again: Dictionary = CampaignProgress.record_ending(interlude, ending)
	assert_bool(again["new"]).is_false()
	assert_int(SaveManager.rhinegold()).is_equal(ending.rhinegold)
	assert_int(PlayerLevel.total_xp()).is_equal(ending.xp)
	assert_array(CampaignProgress.endings_found(interlude)).is_equal(["love_forsworn"])
	map.queue_free()
	await get_tree().process_frame


func test_nothing_is_told_after_a_won_duel() -> void:
	for stage: CampaignStageData in CardDatabase.chapters()[0].stages:
		assert_bool("after" in stage).is_false()
	CampaignProgress.complete(CardDatabase.get_stage(&"rg_1"))
	CampaignProgress.complete(CardDatabase.get_stage(&"rg_2"))
	var map: Control = await _open("res://scenes/screens/campaign.tscn")
	assert_object(map.find_child("DialogueBox", true, false)).is_null()
	map.queue_free()
	await get_tree().process_frame


func test_a_saved_campaign_duel_resumes_as_a_campaign_duel() -> void:
	var stage: CampaignStageData = CardDatabase.get_stage(&"rg_2")
	var record: MatchRecord = MatchRecord.create(stage.player_deck, stage.opponent_deck, 7)
	record.campaign_stage = stage.id
	var copy: MatchRecord = MatchRecord.from_dict(record.to_dict())
	assert_str(String(copy.campaign_stage)).is_equal("rg_2")
	assert_str(str(record.to_dict()["mode"])).is_equal("campaign")
	assert_str(String(copy.rebuild_decks(CardDatabase)[1].leader.id)).is_equal("woglinde")


func test_campaign_duels_play_their_special_rules() -> void:
	# On the Heights: a plain duel against an aggressive Fasolt, won like any other (no objective: a
	# duel is won only at 0 Life). The boss: Alberich holds the Ring.
	var heights: CampaignStageData = CardDatabase.get_stage(&"rg_4")
	assert_object(heights.rules).is_null()
	assert_int(CampaignProgress.setup_for(heights).personality).is_equal(AIProfile.Personality.AGGRESSIVE)
	var boss: CampaignStageData = CardDatabase.get_stage(&"rg_6")
	assert_int(boss.rules.ring_holder).is_equal(1)
	# Wotan gets 1 more Energy; Alberich keeps his Leader's Life (the boss was too hard).
	assert_array(boss.rules.energy).is_equal([1, 0])
	assert_array(boss.rules.life).is_equal([0, 0])
	# The tutorial only deals its showcase unit in the opening hand, which the panel does not list.
	var tutorial: CampaignStageData = CardDatabase.get_stage(&"rg_2")
	assert_array(tutorial.rules.hand_0.map(func(card: CardData) -> StringName: return card.id)).is_equal([&"hoard_bearers"])
	assert_array(CampaignProgress.rule_texts(tutorial)).is_empty()
	# The panel lists them, the player's side first.
	for done: StringName in [&"rg_1", &"rg_2", &"rg_3", &"rg_4", &"rg_5"]:
		CampaignProgress.complete(CardDatabase.get_stage(done))
	var map: Control = await _open("res://scenes/screens/campaign.tscn")
	map.call("show_stage", boss)
	var rules: Label = map.find_child("StageRules", true, false) as Label
	assert_str(rules.text).is_equal("\n".join(CampaignProgress.rule_texts(boss)))
	assert_str(rules.text.get_slice("\n", 0)).is_equal(tr("UI_RULE_ENERGY").format({"leader": tr("LEADER_WOTAN_NAME"), "energy": 1}))
	map.queue_free()
	# The duel plays them; a resume replays them.
	DuelSetup.next = CampaignProgress.setup_for(boss)
	var duel: Control = await _open("res://scenes/screens/duel.tscn")
	var state: GameState = (duel.get("_match") as Match).get_state()
	assert_object(state.rules).is_same(boss.rules)
	assert_int(state.ring_holder).is_equal(1)
	var record: MatchRecord = MatchRecord.from_dict(SaveManager.load_match())
	assert_object(record.replay(CardDatabase).get_state().rules).is_same(boss.rules)
	duel.queue_free()
	await get_tree().process_frame


func test_the_tutorial_duel_pauses_to_explain_and_can_skip_the_explanations() -> void:
	DuelSetup.next = CampaignProgress.setup_for(CardDatabase.get_stage(&"rg_2"))
	var duel: Control = await _open("res://scenes/screens/duel.tscn")
	var guide: TutorialGuide = duel.get("_tutorial") as TutorialGuide
	assert_object(guide).is_not_null()
	# The tutorial always deals its showcase unit, the Hoard Bearers (Guard), in the opening hand.
	var match_state: GameState = (duel.get("_match") as Match).get_state()
	var dealt: bool = false
	for card: CardInstance in match_state.player(0).hand.cards:
		dealt = dealt or card.data.id == &"hoard_bearers"
	assert_bool(dealt).is_true()
	duel.call("_confirm_redraw")
	var overlay: Node = await _tutorial_overlay(duel)
	assert_object(overlay).is_not_null()
	# The duel waits (an animation is running) and frames what is explained.
	assert_bool((duel.get("_fx") as DuelFx).is_busy()).is_true()
	var title: Label = overlay.find_child("TutorialTitle", true, false) as Label
	assert_str(title.text).is_not_empty()
	# The goal comes first (on the player's first turn, the AI may play before) and frames just the
	# enemy Leader's Life, with a pulsing outline that is not the UI gold.
	var frame: Panel = overlay.find_child("TutorialFrame", true, false) as Panel
	assert_str(title.text).is_equal(tr(TutorialGuide.title_key(&"goal")))
	var life: Control = (duel.get("_enemy_life_label") as Control).get_parent() as Control
	assert_bool(Rect2(frame.position, frame.size).encloses(life.get_global_rect())).is_true()
	assert_bool(frame.size.x < (duel.get("_enemy_leader_panel") as Control).size.x * 0.5).is_true()
	var style: StyleBoxFlat = frame.get_theme_stylebox("panel") as StyleBoxFlat
	assert_object(style.border_color).is_not_equal(Palette.ACCENT)
	# Skip the explanations is the small button on the left, Got it on the right.
	var skip: Button = overlay.find_child("TutorialSkipButton", true, false) as Button
	var next: Button = overlay.find_child("TutorialNextButton", true, false) as Button
	assert_bool(skip.get_global_rect().position.x < next.get_global_rect().position.x).is_true()
	assert_bool(skip.flat).is_true()
	# The Leaders, then the card's cost: the card shown enlarged above the hand, its cost framed on it,
	# the panel above it.
	for step: int in 4:
		(overlay.find_child("TutorialNextButton", true, false) as Button).pressed.emit()
		overlay = await _tutorial_overlay(duel)
	title = overlay.find_child("TutorialTitle", true, false) as Label
	assert_str(title.text).is_equal(tr(TutorialGuide.title_key(&"card_cost")))
	var card: CardView = overlay.find_child("TutorialCard", true, false) as CardView
	assert_str(String(card.card_data.id)).is_equal("hoard_bearers")
	var hand_card: CardView = duel.call("_find_view", guide.get("_showcase_uid")) as CardView
	var card_rect: Rect2 = card.get_global_rect()
	assert_bool(card_rect.size.x > hand_card.get_global_rect().size.x * 1.5).is_true()
	assert_bool(card_rect.end.y <= hand_card.get_global_rect().position.y).is_true()
	# The hand card is dimmed with the rest: only the enlarged one is lit.
	var hand_dimmed: bool = false
	for dim: Node in overlay.get_children():
		if dim is ColorRect and (dim as ColorRect).get_global_rect().encloses(hand_card.get_global_rect()):
			hand_dimmed = true
	assert_bool(hand_dimmed).is_true()
	frame = overlay.find_child("TutorialFrame", true, false) as Panel
	assert_bool(card_rect.encloses(Rect2(frame.position, frame.size))).is_true()
	var panel: Control = overlay.find_child("TutorialPanel", true, false) as Control
	assert_bool(panel.get_global_rect().end.y <= card_rect.position.y).is_true()
	skip = overlay.find_child("TutorialSkipButton", true, false) as Button
	skip.pressed.emit()
	await get_tree().process_frame
	assert_bool(guide.enabled).is_false()
	duel.queue_free()
	await get_tree().process_frame
	# Other duels explain nothing.
	DuelSetup.next = CampaignProgress.setup_for(CardDatabase.get_stage(&"rg_4"))
	var other: Control = await _open("res://scenes/screens/duel.tscn")
	assert_object(other.get("_tutorial")).is_null()
	other.queue_free()
	await get_tree().process_frame


func test_winning_the_tutorial_says_it_can_be_played_again() -> void:
	var stage: CampaignStageData = CardDatabase.get_stage(&"rg_2")
	DuelSetup.next = CampaignProgress.setup_for(stage)
	var duel: Control = await _open("res://scenes/screens/duel.tscn")
	var state: GameState = (duel.get("_match") as Match).get_state()
	state.phase = GameState.Phase.GAME_OVER
	state.winner = 0
	duel.call("_show_results")
	# A frame centred above the result, nothing to close: Continue stays at hand.
	var text: Label = duel.find_child("TutorialDoneText", true, false) as Label
	assert_str(text.text).is_equal(tr("UI_TUTORIAL_DONE_TEXT").format({"stage": tr(stage.name_key())}))
	await get_tree().process_frame
	var frame: Control = duel.find_child("TutorialDone", true, false) as Control
	var heading: Control = duel.find_child("ResultHeading", true, false) as Control
	var screen: Rect2 = duel.get_viewport().get_visible_rect()
	assert_float(absf(frame.get_global_rect().get_center().x - screen.size.x / 2.0)).is_less(2.0)
	assert_float(frame.get_global_rect().end.y).is_less(heading.get_global_rect().position.y)
	assert_object(duel.find_child("TutorialDoneButton", true, false)).is_null()
	assert_object(duel.find_child("ContinueButton", true, false)).is_not_null()
	duel.queue_free()
	await get_tree().process_frame
	# Not after another duel.
	DuelSetup.next = CampaignProgress.setup_for(CardDatabase.get_stage(&"rg_4"))
	var other: Control = await _open("res://scenes/screens/duel.tscn")
	var other_state: GameState = (other.get("_match") as Match).get_state()
	other_state.phase = GameState.Phase.GAME_OVER
	other_state.winner = 0
	other.call("_show_results")
	assert_object(other.find_child("TutorialDone", true, false)).is_null()
	other.queue_free()
	await get_tree().process_frame
	SaveManager.delete_match()


func _tutorial_overlay(duel: Control) -> Node:
	for frame: int in 900:
		await get_tree().process_frame
		var overlay: Node = duel.find_child("TutorialOverlay", true, false)
		# Ready once its panel is there (a card part's tip lays out the enlarged card first).
		if overlay != null and not overlay.is_queued_for_deletion() \
				and overlay.find_child("TutorialNextButton", true, false) != null:
			return overlay
	return null


## Taps through the lines up to the hero's replies.
func _tap_to_choice(dialogue: DialogueBox) -> void:
	var taps: int = 0
	while not dialogue.is_choosing() and taps < 50:
		dialogue.next_line()
		taps += 1


func _line(dialogue: DialogueBox) -> String:
	return (dialogue.find_child("LineText", true, false) as Label).text


func _open(scene_path: String) -> Control:
	var screen: Control = (load(scene_path) as PackedScene).instantiate() as Control
	add_child(screen)
	await get_tree().process_frame
	return screen


## Waits for a dialogue's portrait fades to end. A fade moves on at most 1/30 s per frame, so a
## timer can run out first on a slow machine.
func _fades_done(dialogue: DialogueBox) -> void:
	for frame: int in 600:
		if not dialogue.is_processing():
			return
		await get_tree().process_frame

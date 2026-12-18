class_name CampaignProgress
extends RefCounted

## Campaign progress (docs/functional/05-game-modes.md#campaign), kept in the profile's "campaign"
## section: {"<chapter_id>": {"done": ["rg_1", …], "endings": {"rg_1": ["love_forsworn"]}}}. Stages
## open in story order, a chapter once the previous one is finished. A duel pays its Rhinegold on the
## first win; every finished duel gives the XP of a Quick match at the chapter's difficulty (a loss
## too). An Interlude is done once an ending is found; each ending pays its Rhinegold and XP once.
## The epilogue is done once read, paying its Rhinegold the first time.


static func is_done(stage: CampaignStageData) -> bool:
	return _done(CardDatabase.chapter_of(stage)).has(String(stage.id))


## Whether a chapter can be played: the first one, or the previous one finished.
static func is_chapter_open(chapter: CampaignChapterData) -> bool:
	var chapters: Array[CampaignChapterData] = CardDatabase.chapters()
	var index: int = chapters.find(chapter)
	return index <= 0 or is_chapter_finished(chapters[index - 1])


static func is_chapter_finished(chapter: CampaignChapterData) -> bool:
	for stage: CampaignStageData in chapter.stages:
		if not is_done(stage):
			return false
	return true


## Done stages can be replayed; the next one is open; later ones are locked.
static func is_open(stage: CampaignStageData) -> bool:
	var chapter: CampaignChapterData = CardDatabase.chapter_of(stage)
	if chapter == null or not is_chapter_open(chapter):
		return false
	var index: int = chapter.stages.find(stage)
	return index == 0 or is_done(stage) or is_done(chapter.stages[index - 1])


## The stage to play next in a chapter (the first not done), or null when it is finished.
static func next_stage(chapter: CampaignChapterData) -> CampaignStageData:
	for stage: CampaignStageData in chapter.stages:
		if not is_done(stage):
			return stage
	return null


## Marks a stage done (an Interlude once its story is told, a duel once won). Returns whether it
## was new.
static func complete(stage: CampaignStageData) -> bool:
	var done: Array = _done(CardDatabase.chapter_of(stage))
	if done.has(String(stage.id)):
		return false
	done.append(String(stage.id))
	SaveManager.save_profile()
	SaveManager.profile_changed.emit()
	return true


## The duel's setup: the hero and deck set by the story, the fixed opponent, the chapter's difficulty.
static func setup_for(stage: CampaignStageData) -> DuelSetup:
	var chapter: CampaignChapterData = CardDatabase.chapter_of(stage)
	var setup := DuelSetup.new(stage.player_deck, stage.opponent_deck, chapter.difficulty)
	setup.campaign_stage = stage
	setup.personality = stage.ai_personality as AIProfile.Personality
	return setup


## A duel's special rules, as lines for the stage panel: the objective first, then each side's
## start (Life, Energy, cards in play, the Ring). Empty without special rules.
static func rule_texts(stage: CampaignStageData) -> Array[String]:
	var texts: Array[String] = []
	var rules: MatchRules = stage.rules
	if rules == null:
		return texts
	var objective: String = objective_text(rules)
	if not objective.is_empty():
		texts.append(objective)
	var decks: Array[DeckData] = [stage.player_deck, stage.opponent_deck]
	for side: int in 2:
		var leader: String = TranslationServer.translate("LEADER_%s_NAME" % String(decks[side].leader.id).to_upper())
		if rules.life[side] > 0:
			texts.append(TranslationServer.translate("UI_RULE_LIFE").format({"leader": leader, "life": rules.life[side]}))
		if rules.energy[side] > 0:
			texts.append(TranslationServer.translate("UI_RULE_ENERGY").format({"leader": leader, "energy": rules.energy[side]}))
		if not rules.cards_of(side).is_empty():
			var names: PackedStringArray = []
			for card: CardData in rules.cards_of(side):
				names.append(TranslationServer.translate("CARD_%s_NAME" % String(card.id).to_upper()))
			texts.append(TranslationServer.translate("UI_RULE_CARDS").format({"leader": leader, "cards": ", ".join(names)}))
		if rules.ring_holder == side:
			texts.append(TranslationServer.translate("UI_RULE_RING").format({"leader": leader}))
	return texts


## The player's objective besides winning ("Objective: survive 6 turns"), or "".
static func objective_text(rules: MatchRules) -> String:
	if rules == null:
		return ""
	match rules.objective:
		MatchRules.Objective.SURVIVE:
			return TranslationServer.translate("UI_OBJECTIVE_SURVIVE").format({"turns": rules.turns})
		MatchRules.Objective.DESTROY:
			var card: String = TranslationServer.translate("CARD_%s_NAME" % String(rules.target.id).to_upper())
			return TranslationServer.translate("UI_OBJECTIVE_DESTROY").format({"card": card})
	return ""


## A finished campaign duel: its XP, and on the first win the stage done and its Rhinegold. Returns
## what changed, for revert() (undoing the winning play from the results) and the results screen:
## {"level" (PlayerLevel.add_xp()), "rhinegold", "stage" (newly done, or "")}.
static func record_duel(stage: CampaignStageData, won: bool) -> Dictionary:
	var chapter: CampaignChapterData = CardDatabase.chapter_of(stage)
	var change: Dictionary = {"rhinegold": 0, "stage": ""}
	if won and complete(stage):
		change["stage"] = String(stage.id)
		if stage.rhinegold > 0:
			change["rhinegold"] = stage.rhinegold
			SaveManager.add_rhinegold(stage.rhinegold)
	change["level"] = PlayerLevel.add_xp(PlayerLevel.match_xp(won, chapter.difficulty))
	# A boss defeated, a chapter finished: campaign achievements to claim.
	change.merge(Achievements.refresh_reached())
	return change


## The endings of an Interlude found so far (ending IDs, as strings).
static func endings_found(stage: CampaignStageData) -> Array:
	var all: Dictionary = _chapter_progress(CardDatabase.chapter_of(stage))
	if not all.get("endings") is Dictionary:
		all["endings"] = {}
	var endings: Dictionary = all["endings"]
	if not endings.get(String(stage.id)) is Array:
		endings[String(stage.id)] = []
	return endings[String(stage.id)]


## An Interlude reached an ending: the stage is done; the ending, found the first time, pays its
## Rhinegold and XP. Returns {"new", "rhinegold", "level" (PlayerLevel.add_xp(), {} when not new)}.
static func record_ending(stage: CampaignStageData, ending: InterludeEndingData) -> Dictionary:
	var change: Dictionary = {"new": false, "rhinegold": 0, "level": {}}
	var found: Array = endings_found(stage)
	if not found.has(String(ending.id)):
		found.append(String(ending.id))
		change["new"] = true
		if ending.rhinegold > 0:
			change["rhinegold"] = ending.rhinegold
			SaveManager.add_rhinegold(ending.rhinegold)
		if ending.xp > 0:
			change["level"] = PlayerLevel.add_xp(ending.xp)
	if not complete(stage):
		SaveManager.save_profile()
		SaveManager.profile_changed.emit()
	# The chapter's last stage may be an Interlude: its achievement to claim.
	change.merge(Achievements.refresh_reached())
	return change


## The epilogue read to its end: done, and the first time its Rhinegold. Returns {"new", "rhinegold"}
## and the campaign achievements reached (the chapter finished).
static func record_epilogue(stage: CampaignStageData) -> Dictionary:
	var change: Dictionary = {"new": complete(stage), "rhinegold": 0}
	if change["new"] and stage.rhinegold > 0:
		change["rhinegold"] = stage.rhinegold
		SaveManager.add_rhinegold(stage.rhinegold)
	change.merge(Achievements.refresh_reached())
	return change


## Takes back record_duel().
static func revert(change: Dictionary) -> void:
	PlayerLevel.revert(change.get("level", {}))
	Achievements.unreach(change.get("reached", []))
	if int(change.get("rhinegold", 0)) > 0:
		SaveManager.add_rhinegold(-int(change["rhinegold"]))
	var stage_id: String = change.get("stage", "")
	if not stage_id.is_empty():
		var stage: CampaignStageData = CardDatabase.get_stage(StringName(stage_id))
		if stage != null:
			_done(CardDatabase.chapter_of(stage)).erase(stage_id)
		SaveManager.save_profile()
		SaveManager.profile_changed.emit()


const ROMAN: Array[String] = ["", "I", "II", "III"]


## "Scene 3" (an opera without acts), "Act II, scene 5", "Prologue" (an opera's prologue, before
## its acts) or "Epilogue".
static func scene_text(stage: CampaignStageData) -> String:
	if stage.kind == CampaignStageData.Kind.EPILOGUE:
		return TranslationServer.translate("UI_CAMPAIGN_EPILOGUE")
	if stage.act == 0 and has_acts(CardDatabase.chapter_of(stage)):
		return TranslationServer.translate("UI_CAMPAIGN_PROLOGUE")
	if stage.act == 0:
		return TranslationServer.translate("UI_CAMPAIGN_SCENE").format({"scene": stage.scene})
	return TranslationServer.translate("UI_CAMPAIGN_ACT_SCENE").format({
		"act": ROMAN[clampi(stage.act, 0, 3)],
		"scene": stage.scene,
	})


## Whether the chapter's opera has acts (Das Rheingold has none): an act 0 stage is then its prologue.
static func has_acts(chapter: CampaignChapterData) -> bool:
	if chapter == null:
		return false
	for stage: CampaignStageData in chapter.stages:
		if stage.act > 0:
			return true
	return false


## "Act II", heading the act's scenes in the campaign list.
static func act_text(act: int) -> String:
	return TranslationServer.translate("UI_CAMPAIGN_ACT").format({"act": ROMAN[clampi(act, 0, 3)]})


static func _done(chapter: CampaignChapterData) -> Array:
	var progress: Dictionary = _chapter_progress(chapter)
	if not progress.get("done") is Array:
		progress["done"] = []
	return progress["done"]


## The profile's section for a chapter: {"done": [...], "endings": {stage: [...]}}.
static func _chapter_progress(chapter: CampaignChapterData) -> Dictionary:
	var profile: Dictionary = SaveManager.profile
	if not profile.get("campaign") is Dictionary:
		profile["campaign"] = {}
	var campaign: Dictionary = profile["campaign"]
	var key: String = String(chapter.id) if chapter != null else ""
	if not campaign.get(key) is Dictionary:
		campaign[key] = {}
	return campaign[key]

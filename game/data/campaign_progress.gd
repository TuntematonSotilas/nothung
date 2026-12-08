class_name CampaignProgress
extends RefCounted

## Campaign progress (docs/functional/05-game-modes.md#campaign), kept in the profile's "campaign"
## section: {"<chapter_id>": {"done": ["rg_1", …], "endings": {"rg_1": ["love_forsworn"]}}}. Stages
## open in story order, a chapter once the previous one is finished. A duel pays its Rhinegold on the
## first win; every finished duel gives the XP of a Quick match at the chapter's difficulty (a loss
## too). An Interlude is done once an ending is found; each ending pays its Rhinegold and XP once.

## Set when a stage is won, so the campaign screen plays its "after" dialogue when it comes back.
static var pending_after: StringName = &""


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
	return setup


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
	return change


## Takes back record_duel().
static func revert(change: Dictionary) -> void:
	PlayerLevel.revert(change.get("level", {}))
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


## "Scene 3" (an opera without acts) or "Act II, scene 5".
static func scene_text(stage: CampaignStageData) -> String:
	if stage.act == 0:
		return TranslationServer.translate("UI_CAMPAIGN_SCENE").format({"scene": stage.scene})
	return TranslationServer.translate("UI_CAMPAIGN_ACT_SCENE").format({
		"act": ROMAN[clampi(stage.act, 0, 3)],
		"scene": stage.scene,
	})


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

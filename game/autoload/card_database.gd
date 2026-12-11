extends Node

## Loads generated card, leader and deck Resources and indexes them by stable ID, and the campaign
## (res://data/campaign: chapters, campaign-only Leaders and decks).

var _cards: Dictionary = {}
var _leaders: Dictionary = {}
var _decks: Dictionary = {}
## Campaign-only Leaders and decks: found by get_leader() / get_deck(), never listed by leader_ids()
## or deck_ids() (Quick match, collection, Nibelheim).
var _campaign_leaders: Dictionary = {}
var _campaign_decks: Dictionary = {}
var _chapters: Dictionary = {}


func _ready() -> void:
	reload_database()


## Loads all generated Resources. Returns false and reports an error on invalid data.
func reload_database() -> bool:
	_cards.clear()
	_leaders.clear()
	_decks.clear()
	_campaign_leaders.clear()
	_campaign_decks.clear()
	_chapters.clear()
	var ok: bool = true
	ok = _load_directory("res://data/cards") and ok
	ok = _load_directory("res://data/leaders") and ok
	ok = _load_directory("res://data/decks") and ok
	ok = _load_directory("res://data/campaign", true) and ok
	if _cards.is_empty() or _leaders.is_empty() or _decks.is_empty():
		push_error("Card database is incomplete; run the card pipeline generator.")
		return false
	return ok


## Returns a card definition by ID, or null when the ID is unknown.
func get_card(card_id: StringName) -> CardData:
	return _cards.get(card_id, null) as CardData


## Returns a Leader definition by ID, or null when the ID is unknown.
func get_leader(leader_id: StringName) -> LeaderData:
	return _leaders.get(leader_id, _campaign_leaders.get(leader_id, null)) as LeaderData


## Returns a starter or campaign deck by ID, or null when the ID is unknown.
func get_deck(deck_id: StringName) -> DeckData:
	return _decks.get(deck_id, _campaign_decks.get(deck_id, null)) as DeckData


## The campaign chapters in story order.
func chapters() -> Array[CampaignChapterData]:
	var result: Array[CampaignChapterData] = []
	for chapter: CampaignChapterData in _chapters.values():
		result.append(chapter)
	result.sort_custom(func(a: CampaignChapterData, b: CampaignChapterData) -> bool: return a.order < b.order)
	return result


## A campaign chapter by ID, or null.
func get_chapter(chapter_id: StringName) -> CampaignChapterData:
	for chapter: CampaignChapterData in _chapters.values():
		if chapter.id == chapter_id:
			return chapter
	return null


## A campaign stage by ID, or null.
func get_stage(stage_id: StringName) -> CampaignStageData:
	for chapter: CampaignChapterData in _chapters.values():
		for stage: CampaignStageData in chapter.stages:
			if stage.id == stage_id:
				return stage
	return null


## The chapter holding a stage, or null.
func chapter_of(stage: CampaignStageData) -> CampaignChapterData:
	for chapter: CampaignChapterData in _chapters.values():
		if chapter.stages.has(stage):
			return chapter
	return null


## Returns the IDs of every registered deck (the starter decks for now).
func deck_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for deck_id: StringName in _decks.keys():
		ids.append(deck_id)
	return ids


## Returns the IDs of every Leader.
func leader_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for leader_id: StringName in _leaders.keys():
		ids.append(leader_id)
	return ids


## Returns the IDs of every card (all of them can be collected).
func card_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for card_id: StringName in _cards.keys():
		ids.append(card_id)
	return ids


## Returns the number of registered card definitions.
func card_count() -> int:
	return _cards.size()


func _load_directory(directory: String, campaign: bool = false) -> bool:
	var entries: PackedStringArray = ResourceLoader.list_directory(directory)
	if entries.is_empty():
		push_error("Generated data directory is missing: %s" % directory)
		return false
	var ok: bool = true
	entries.sort()
	for entry: String in entries:
		if entry.ends_with("/"):
			ok = _load_directory(directory.path_join(entry.trim_suffix("/")), campaign) and ok
			continue
		if not entry.ends_with(".tres"):
			continue
		var path: String = directory.path_join(entry)
		var resource: Resource = ResourceLoader.load(path)
		if resource == null:
			push_error("Could not load generated Resource: %s" % path)
			ok = false
			continue
		if resource is CardData and not campaign:
			ok = _register(_cards, (resource as CardData).id, resource, path) and ok
		elif resource is LeaderData:
			ok = _register(_campaign_leaders if campaign else _leaders, (resource as LeaderData).id, resource, path) and ok
		elif resource is DeckData:
			ok = _register(_campaign_decks if campaign else _decks, (resource as DeckData).id, resource, path) and ok
		elif resource is CampaignChapterData and campaign:
			ok = _register(_chapters, (resource as CampaignChapterData).id, resource, path) and ok
		else:
			push_error("Unexpected Resource type in generated data: %s" % path)
			ok = false
	return ok


func _register(index: Dictionary, resource_id: StringName, resource: Resource, path: String) -> bool:
	if resource_id == &"":
		push_error("Generated Resource has an empty ID: %s" % path)
		return false
	if index.has(resource_id):
		push_error("Duplicate generated Resource ID %s at %s" % [resource_id, path])
		return false
	index[resource_id] = resource
	return true

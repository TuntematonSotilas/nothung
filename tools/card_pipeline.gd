extends SceneTree

const CARD_TYPES: Dictionary = {
	"unit": CardData.Type.UNIT,
	"spell": CardData.Type.SPELL,
	"artifact": CardData.Type.ARTIFACT,
}
const RARITIES: Dictionary = {
	"common": CardData.Rarity.COMMON,
	"rare": CardData.Rarity.RARE,
	"epic": CardData.Rarity.EPIC,
	"legendary": CardData.Rarity.LEGENDARY,
}
const KEYWORDS: Array[String] = ["guard", "charge", "flying", "valhalla", "invisible"]
const TRIGGERS: Array[String] = [
	"on_play",
	"on_death",
	"on_bearer_death",
	"start_of_turn",
	"end_of_turn",
	"on_attack",
	"on_damage",
]
const TARGETS: Dictionary = {
	"self": EffectData.Target.SELF,
	"selected_unit": EffectData.Target.SELECTED_UNIT,
	"friendly_leader": EffectData.Target.FRIENDLY_LEADER,
	"enemy_leader": EffectData.Target.ENEMY_LEADER,
	"all_friendly_units": EffectData.Target.ALL_FRIENDLY_UNITS,
	"all_enemy_units": EffectData.Target.ALL_ENEMY_UNITS,
	"all_units": EffectData.Target.ALL_UNITS,
	"all_leaders": EffectData.Target.ALL_LEADERS,
	"bearer": EffectData.Target.BEARER,
}
const CARD_HEADER: PackedStringArray = [
	"id",
	"name",
	"type",
	"subtypes",
	"rarity",
	"cost",
	"atk",
	"hp",
	"keywords",
	"bearer",
	"abilities",
	"leitmotifs",
]
const LEADER_HEADER: PackedStringArray = ["id", "name", "faction", "life", "ability_name", "ability_cost", "ability"]
const DECK_HEADER: PackedStringArray = ["id", "leader", "cards"]
const LEADER_POWER_HEADER: PackedStringArray = ["leader", "power", "name", "cost", "ability", "level", "price"]
## Upgraded abilities per Leader (cards/leader_powers.md): powers 1 and 2.
const LEADER_POWER_COUNT: int = 2
const ART_DIRECTORY: String = "res://assets/art/cards"
## Campaign sources (campaign/<chapter>.md): one table per "## Section".
const CHAPTER_HEADER: PackedStringArray = ["id", "order", "name", "difficulty"]
const SPEAKER_HEADER: PackedStringArray = ["id", "name", "faction"]
const STAGE_HEADER: PackedStringArray = [
	"id", "act", "scene", "kind", "name", "player_deck", "opponent_deck", "rhinegold", "backdrop",
]
const DIALOGUE_HEADER: PackedStringArray = ["stage", "speaker", "text"]
## A duel's special rules (MatchRules) and AI personality, one per row.
const RULE_HEADER: PackedStringArray = ["stage", "rule", "side", "value"]
const RULE_SIDES: Dictionary = {"player": 0, "opponent": 1}
const PERSONALITIES: Dictionary = {
	"balanced": AIProfile.Personality.BALANCED,
	"aggressive": AIProfile.Personality.AGGRESSIVE,
	"defensive": AIProfile.Personality.DEFENSIVE,
}
## Interludes: the steps' lines and the hero's replies (same columns), and the endings.
const INTERLUDE_LINE_HEADER: PackedStringArray = ["stage", "node", "speaker", "text", "next"]
const INTERLUDE_ENDING_HEADER: PackedStringArray = ["stage", "id", "name", "canon", "rhinegold", "xp"]
## Where a step or a reply leads to an ending: "end:<ending>".
const INTERLUDE_END_PREFIX: String = "end:"
const DIFFICULTIES: Dictionary = {
	"easy": AIProfile.Difficulty.EASY,
	"normal": AIProfile.Difficulty.NORMAL,
	"hard": AIProfile.Difficulty.HARD,
}
const STAGE_KINDS: Dictionary = {
	"tutorial": CampaignStageData.Kind.TUTORIAL,
	"duel": CampaignStageData.Kind.DUEL,
	"boss": CampaignStageData.Kind.BOSS,
	"interlude": CampaignStageData.Kind.INTERLUDE,
	"epilogue": CampaignStageData.Kind.EPILOGUE,
}
## Display names of subtypes used in generated rules text (e.g. "Bearer: Wälsung.").
const SUBTYPE_NAMES: Dictionary = {"walsung": "Wälsung"}
## Display names of factions in generated rules text (e.g. "double against Wälsungs").
const FACTION_NAMES: Dictionary = {"gods": "Gods", "nibelungs": "Nibelungs", "walsungs": "Wälsungs", "valkyries": "Valkyries"}

var _repo_root: String
var _errors: Array[String] = []
var _resources: Dictionary = {}
var _cards: Dictionary = {}
var _leaders: Dictionary = {}
var _decks: Dictionary = {}
## Campaign decks and chapters (campaign/*.md); campaign Leaders go in _leaders with the others.
var _campaign_decks: Dictionary = {}
var _chapters: Dictionary = {}
var _pending_card_refs: Array[Dictionary] = []
var _translation_entries: Dictionary = {}
var _card_names: Dictionary = {}


func _initialize() -> void:
	call_deferred("_run_pipeline")


func _run_pipeline() -> void:
	_repo_root = ProjectSettings.globalize_path("res://").simplify_path().get_base_dir()
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	for argument: String in arguments:
		if argument != "--check":
			_error("arguments", 0, "Unknown argument: %s" % argument)
	if not _errors.is_empty():
		_report_errors()
		call_deferred("_exit_after_frame", 2)
		return
	var check_only: bool = arguments.has("--check")
	if not _load_sources():
		_report_errors()
		call_deferred("_exit_after_frame", 1)
		return
	if not _resolve_references():
		_report_errors()
		call_deferred("_exit_after_frame", 1)
		return
	_collect_rules_texts()
	if not _validate_decks():
		_report_errors()
		call_deferred("_exit_after_frame", 1)
		return
	var csv_path: String = "res://localization/strings.csv"
	var generated_csv: String = _updated_localization(csv_path)
	if not _errors.is_empty():
		_report_errors()
		call_deferred("_exit_after_frame", 1)
		return
	var expected: Dictionary = _serialize_resources()
	if not _errors.is_empty():
		_report_errors()
		call_deferred("_exit_after_frame", 1)
		return
	expected[csv_path] = generated_csv
	if check_only:
		if _check_outputs(expected):
			print("Card pipeline is up to date.")
			call_deferred("_exit_after_frame", 0)
			return
		_report_errors()
		call_deferred("_exit_after_frame", 1)
	else:
		if _write_outputs(expected):
			print("Generated %d cards, %d leaders, %d decks and %d campaign chapters." % [
				_cards.size(), _leaders.size(), _decks.size() + _campaign_decks.size(), _chapters.size(),
			])
			call_deferred("_exit_after_frame", 0)
			return
		_report_errors()
		call_deferred("_exit_after_frame", 1)


func _exit_after_frame(exit_code: int) -> void:
	await process_frame
	quit(exit_code)


func _load_sources() -> bool:
	var cards_dir: String = _repo_root.path_join("cards")
	var factions: PackedStringArray = DirAccess.get_files_at(cards_dir)
	factions.sort()
	for filename: String in factions:
		if not filename.ends_with(".md") or filename in ["leaders.md", "leader_powers.md", "starter_decks.md"]:
			continue
		var faction: String = filename.get_basename()
		var path: String = cards_dir.path_join(filename)
		var rows: Array[Dictionary] = _read_table(path, CARD_HEADER)
		for row: Dictionary in rows:
			var card: CardData = _parse_card(row, faction, path)
			if card == null:
				continue
			var card_id: String = String(card.id)
			if _cards.has(card_id):
				_error(path, int(row["line"]), "Duplicate card id: %s" % card_id)
				continue
			_cards[card_id] = card
			_card_names[card_id] = String(row["name"])
			_translation_entries["CARD_%s_NAME" % card_id.to_upper()] = String(row["name"])
			var resource_path: String = "res://data/cards/%s/%s.tres" % [faction, card_id]
			card.take_over_path(resource_path)
			_resources[resource_path] = card

	var leaders_path: String = cards_dir.path_join("leaders.md")
	for row: Dictionary in _read_table(leaders_path, LEADER_HEADER):
		var leader: LeaderData = _parse_leader(row, leaders_path)
		if leader == null:
			continue
		var leader_id: String = String(leader.id)
		if _leaders.has(leader_id):
			_error(leaders_path, int(row["line"]), "Duplicate leader id: %s" % leader_id)
			continue
		_leaders[leader_id] = leader
		_translation_entries["LEADER_%s_NAME" % leader_id.to_upper()] = String(row["name"])
		if leader.ability != null:
			if String(row["ability_name"]).strip_edges().is_empty():
				_error(leaders_path, int(row["line"]), "Leader ability name is required.")
			_translation_entries["LEADER_%s_ABILITY_NAME" % leader_id.to_upper()] = String(row["ability_name"])
		var leader_resource_path: String = "res://data/leaders/%s.tres" % leader_id
		leader.take_over_path(leader_resource_path)
		_resources[leader_resource_path] = leader
	_load_leader_powers(cards_dir.path_join("leader_powers.md"))

	if not _errors.is_empty():
		return false
	for row: Dictionary in _read_table(cards_dir.path_join("starter_decks.md"), DECK_HEADER):
		var deck: DeckData = _parse_deck(row, cards_dir.path_join("starter_decks.md"))
		if deck == null:
			continue
		var deck_id: String = String(deck.id)
		if _decks.has(deck_id):
			_error(cards_dir.path_join("starter_decks.md"), int(row["line"]), "Duplicate deck id: %s" % deck_id)
			continue
		_decks[deck_id] = deck
		var deck_resource_path: String = "res://data/decks/%s.tres" % deck_id
		deck.take_over_path(deck_resource_path)
		_resources[deck_resource_path] = deck
	if not _errors.is_empty():
		return false
	_load_campaign(_repo_root.path_join("campaign"))
	return _errors.is_empty()


## campaign/<chapter>.md: the chapter, its campaign-only Leaders and decks, speakers, stages and
## dialogues. Leaders first (decks of any chapter may use them), then decks, then the stages.
func _load_campaign(directory: String) -> void:
	if not DirAccess.dir_exists_absolute(directory):
		return
	var files: PackedStringArray = []
	for filename: String in DirAccess.get_files_at(directory):
		if filename.ends_with(".md"):
			files.append(directory.path_join(filename))
	files.sort()
	for path: String in files:
		for row: Dictionary in _read_table(path, LEADER_HEADER, "Leaders", true):
			var leader: LeaderData = _parse_leader(row, path)
			if leader == null:
				continue
			var leader_id: String = String(leader.id)
			if _leaders.has(leader_id):
				_error(path, int(row["line"]), "Duplicate leader id: %s" % leader_id)
				continue
			_leaders[leader_id] = leader
			_translation_entries["LEADER_%s_NAME" % leader_id.to_upper()] = String(row["name"])
			if leader.ability != null:
				_translation_entries["LEADER_%s_ABILITY_NAME" % leader_id.to_upper()] = String(row["ability_name"])
			var leader_path: String = "res://data/campaign/leaders/%s.tres" % leader_id
			leader.take_over_path(leader_path)
			_resources[leader_path] = leader
	for path: String in files:
		for row: Dictionary in _read_table(path, DECK_HEADER, "Decks", true):
			var deck: DeckData = _parse_deck(row, path)
			if deck == null:
				continue
			var deck_id: String = String(deck.id)
			if _decks.has(deck_id) or _campaign_decks.has(deck_id):
				_error(path, int(row["line"]), "Duplicate deck id: %s" % deck_id)
				continue
			_campaign_decks[deck_id] = deck
			var deck_path: String = "res://data/campaign/decks/%s.tres" % deck_id
			deck.take_over_path(deck_path)
			_resources[deck_path] = deck
	var speakers: Dictionary = {}
	for path: String in files:
		for row: Dictionary in _read_table(path, SPEAKER_HEADER, "Speakers", true):
			var speaker_id: String = String(row["id"])
			if not _valid_id(speaker_id) or String(row["name"]).is_empty() or String(row["faction"]).is_empty():
				_error(path, int(row["line"]), "A speaker needs an id, a name and a faction.")
				continue
			speakers[speaker_id] = StringName(String(row["faction"]))
			_translation_entries["CAMPAIGN_SPEAKER_%s_NAME" % speaker_id.to_upper()] = String(row["name"])
	for path: String in files:
		_load_chapter(path, speakers)
	_check_interlude_illustrations()


## Every Interlude illustration (assets/art/interludes/<stage>/<step>.png) belongs to a step of an
## Interlude: a misnamed picture would never show.
func _check_interlude_illustrations() -> void:
	var root: String = "res://assets/art/interludes"
	if not DirAccess.dir_exists_absolute(root):
		return
	for stage_id: String in DirAccess.get_directories_at(root):
		var stage: CampaignStageData = null
		for chapter: CampaignChapterData in _chapters.values():
			for candidate: CampaignStageData in chapter.stages:
				if String(candidate.id) == stage_id:
					stage = candidate
		for filename: String in DirAccess.get_files_at(root.path_join(stage_id)):
			if filename.get_extension() != "png":
				continue
			var file_path: String = root.path_join(stage_id).path_join(filename)
			if stage == null or not stage.is_interlude():
				_error(file_path, 0, "No Interlude %s for this illustration." % stage_id)
			elif stage.node(StringName(filename.get_basename())) == null:
				_error(file_path, 0, "No step %s in Interlude %s for this illustration." % [filename.get_basename(), stage_id])


func _load_chapter(path: String, speakers: Dictionary) -> void:
	var rows: Array[Dictionary] = _read_table(path, CHAPTER_HEADER, "Chapter")
	if rows.size() != 1:
		_error(path, 0, "A campaign file describes exactly one chapter.")
		return
	var row: Dictionary = rows[0]
	var line: int = int(row["line"])
	var chapter_id: String = String(row["id"])
	if not _valid_id(chapter_id) or _chapters.has(chapter_id):
		_error(path, line, "Invalid or duplicate chapter id: %s" % chapter_id)
		return
	if not DIFFICULTIES.has(String(row["difficulty"])):
		_error(path, line, "difficulty must be easy, normal or hard.")
		return
	var chapter := CampaignChapterData.new()
	chapter.id = StringName(chapter_id)
	chapter.order = _required_int(row, "order", 0, 99, path, line)
	chapter.difficulty = DIFFICULTIES[String(row["difficulty"])]
	_translation_entries[chapter.name_key()] = String(row["name"])
	var stages: Dictionary = {}
	for stage_row: Dictionary in _read_table(path, STAGE_HEADER, "Stages"):
		var stage: CampaignStageData = _parse_stage(stage_row, path)
		if stage == null:
			continue
		if stages.has(String(stage.id)) or _stage_exists(String(stage.id)):
			_error(path, int(stage_row["line"]), "Duplicate stage id: %s" % stage.id)
			continue
		stages[String(stage.id)] = stage
		chapter.stages.append(stage)
		_translation_entries[stage.name_key()] = String(stage_row["name"])
	if chapter.stages.is_empty():
		_error(path, line, "A chapter needs at least one stage.")
	for dialogue_row: Dictionary in _read_table(path, DIALOGUE_HEADER, "Dialogues", true):
		var dialogue_line: int = int(dialogue_row["line"])
		var stage_id: String = String(dialogue_row["stage"])
		var speaker_id: String = String(dialogue_row["speaker"])
		if not stages.has(stage_id) or not speakers.has(speaker_id):
			_error(path, dialogue_line, "A dialogue line needs a stage of this chapter and a known speaker.")
			continue
		if String(dialogue_row["text"]).strip_edges().is_empty():
			_error(path, dialogue_line, "A dialogue line needs a text.")
			continue
		var stage: CampaignStageData = stages[stage_id]
		var lines: Array[DialogueLineData] = stage.before
		var dialogue := DialogueLineData.new()
		dialogue.speaker = StringName(speaker_id)
		dialogue.faction = speakers[speaker_id]
		dialogue.text = "CAMPAIGN_%s_BEFORE_%d" % [stage_id.to_upper(), lines.size() + 1]
		lines.append(dialogue)
		_translation_entries[dialogue.text] = String(dialogue_row["text"])
	_load_rules(path, stages)
	_load_interludes(path, stages, speakers)
	_chapters[chapter_id] = chapter
	var chapter_path: String = "res://data/campaign/chapters/%s.tres" % chapter_id
	chapter.take_over_path(chapter_path)
	_resources[chapter_path] = chapter


## The Interludes of a chapter: endings, steps (lines) and the hero's replies, then the checks that
## make every Interlude playable to an ending.
func _load_interludes(path: String, stages: Dictionary, speakers: Dictionary) -> void:
	for row: Dictionary in _read_table(path, INTERLUDE_ENDING_HEADER, "Interlude endings", true):
		var line: int = int(row["line"])
		var stage: CampaignStageData = _interlude_of(row, stages)
		var ending_id: String = String(row["id"])
		if stage == null or not _valid_id(ending_id) or String(row["name"]).strip_edges().is_empty() \
				or not String(row["canon"]) in ["yes", "no"]:
			_error(path, line, "An ending needs an Interlude of this chapter, a valid id, a name and canon yes / no.")
			continue
		if stage.ending(StringName(ending_id)) != null:
			_error(path, line, "Duplicate ending id: %s" % ending_id)
			continue
		var ending := InterludeEndingData.new()
		ending.id = StringName(ending_id)
		ending.stage = stage.id
		ending.canon = String(row["canon"]) == "yes"
		ending.rhinegold = _required_int(row, "rhinegold", 0, 999, path, line)
		ending.xp = _required_int(row, "xp", 0, 999, path, line)
		stage.endings.append(ending)
		_translation_entries[ending.name_key()] = String(row["name"])
	# Where each step and reply leads, resolved once every step is known: [owner, target, line].
	var links: Array = []
	var node_lines: Dictionary = {}
	for row: Dictionary in _read_table(path, INTERLUDE_LINE_HEADER, "Interlude lines", true):
		var line: int = int(row["line"])
		var stage: CampaignStageData = _interlude_of(row, stages)
		var node_id: String = String(row["node"])
		var speaker_id: String = String(row["speaker"])
		if stage == null or not _valid_id(node_id) or not speakers.has(speaker_id) or String(row["text"]).strip_edges().is_empty():
			_error(path, line, "An Interlude line needs an Interlude of this chapter, a valid step, a known speaker and a text.")
			continue
		var node: InterludeNodeData = stage.node(StringName(node_id))
		if node == null:
			node = InterludeNodeData.new()
			node.id = StringName(node_id)
			stage.nodes.append(node)
			node_lines["%s/%s" % [stage.id, node_id]] = line
		elif _links_from(links, node):
			_error(path, line, "A step's next goes on its last line.")
			continue
		var dialogue := DialogueLineData.new()
		dialogue.speaker = StringName(speaker_id)
		dialogue.faction = speakers[speaker_id]
		dialogue.text = "CAMPAIGN_%s_%s_%d" % [String(stage.id).to_upper(), node_id.to_upper(), node.lines.size() + 1]
		node.lines.append(dialogue)
		_translation_entries[dialogue.text] = String(row["text"])
		if not String(row["next"]).is_empty():
			links.append([node, String(row["next"]), line])
	for row: Dictionary in _read_table(path, INTERLUDE_LINE_HEADER, "Interlude choices", true):
		var line: int = int(row["line"])
		var stage: CampaignStageData = _interlude_of(row, stages)
		var node: InterludeNodeData = stage.node(StringName(String(row["node"]))) if stage != null else null
		var speaker_id: String = String(row["speaker"])
		if node == null or not speakers.has(speaker_id) or String(row["text"]).strip_edges().is_empty() \
				or String(row["next"]).is_empty():
			_error(path, line, "A reply needs a step with lines, a known speaker, a text and a next.")
			continue
		var choice := InterludeChoiceData.new()
		choice.speaker = StringName(speaker_id)
		choice.faction = speakers[speaker_id]
		choice.text = "CAMPAIGN_%s_%s_CHOICE_%d" % [String(stage.id).to_upper(), String(node.id).to_upper(), node.choices.size() + 1]
		node.choices.append(choice)
		_translation_entries[choice.text] = String(row["text"])
		links.append([choice, String(row["next"]), line])
	var stage_of: Dictionary = {}
	for stage: CampaignStageData in stages.values():
		for node: InterludeNodeData in stage.nodes:
			stage_of[node] = stage
			for choice: InterludeChoiceData in node.choices:
				stage_of[choice] = stage
	for link: Array in links:
		var stage: CampaignStageData = stage_of[link[0]]
		var target: String = link[1]
		if target.begins_with(INTERLUDE_END_PREFIX):
			var ending_id: StringName = StringName(target.trim_prefix(INTERLUDE_END_PREFIX))
			if stage.ending(ending_id) == null:
				_error(path, link[2], "Unknown ending: %s" % ending_id)
				continue
			link[0].ending = ending_id
		elif stage.node(StringName(target)) != null:
			link[0].next = StringName(target)
		else:
			_error(path, link[2], "Unknown step: %s" % target)
	for stage: CampaignStageData in stages.values():
		if not stage.is_interlude():
			if not stage.nodes.is_empty() or not stage.endings.is_empty():
				_error(path, 0, "Only an Interlude has steps and endings: %s" % stage.id)
			# The epilogue is only its dialogue.
			if stage.kind == CampaignStageData.Kind.EPILOGUE and stage.before.is_empty():
				_error(path, 0, "The epilogue %s needs its lines in Dialogues." % stage.id)
			continue
		_check_interlude(stage, path, node_lines)


func _interlude_of(row: Dictionary, stages: Dictionary) -> CampaignStageData:
	var stage: CampaignStageData = stages.get(String(row["stage"]), null)
	return stage if stage != null and stage.is_interlude() else null


func _links_from(links: Array, owner: Object) -> bool:
	for link: Array in links:
		if link[0] == owner:
			return true
	return false


## Every step either offers 2–3 replies or goes on (to a step or an ending); every step and ending
## can be reached from the first step; every step leads to an ending.
func _check_interlude(stage: CampaignStageData, path: String, node_lines: Dictionary) -> void:
	if stage.nodes.is_empty() or stage.endings.size() < 2 or stage.endings.size() > 3:
		_error(path, 0, "Interlude %s needs steps and 2–3 endings." % stage.id)
		return
	if not stage.before.is_empty():
		_error(path, 0, "Interlude %s tells its story in its steps, not in Dialogues." % stage.id)
	for node: InterludeNodeData in stage.nodes:
		var line: int = node_lines.get("%s/%s" % [stage.id, node.id], 0)
		var goes_on: int = int(not String(node.next).is_empty()) + int(not String(node.ending).is_empty())
		if node.choices.is_empty() and goes_on != 1:
			_error(path, line, "Step %s needs a next (a step or end:<ending>) or 2–3 replies." % node.id)
		elif not node.choices.is_empty() and (goes_on != 0 or node.choices.size() < 2 or node.choices.size() > 3):
			_error(path, line, "Step %s needs 2–3 replies and no next." % node.id)
	var reached: Dictionary = {}
	var endings_reached: Dictionary = {}
	var queue: Array[InterludeNodeData] = [stage.nodes[0]]
	while not queue.is_empty():
		var node: InterludeNodeData = queue.pop_back()
		if reached.has(node.id):
			continue
		reached[node.id] = true
		var targets: Array = [[node.next, node.ending]]
		for choice: InterludeChoiceData in node.choices:
			targets.append([choice.next, choice.ending])
		for target: Array in targets:
			if not String(target[1]).is_empty():
				endings_reached[target[1]] = true
			elif not String(target[0]).is_empty() and stage.node(target[0]) != null:
				queue.append(stage.node(target[0]))
	for node: InterludeNodeData in stage.nodes:
		if not reached.has(node.id):
			_error(path, node_lines.get("%s/%s" % [stage.id, node.id], 0), "Step %s cannot be reached." % node.id)
	for ending: InterludeEndingData in stage.endings:
		if not endings_reached.has(ending.id):
			_error(path, 0, "Ending %s of %s cannot be reached." % [ending.id, stage.id])
	# Steps that lead to an ending, grown backwards until stable.
	var ends: Dictionary = {}
	var grew: bool = true
	while grew:
		grew = false
		for node: InterludeNodeData in stage.nodes:
			if ends.has(node.id):
				continue
			var leads: bool = not String(node.ending).is_empty() or ends.has(node.next)
			for choice: InterludeChoiceData in node.choices:
				leads = leads or not String(choice.ending).is_empty() or ends.has(choice.next)
			if leads:
				ends[node.id] = true
				grew = true
	for node: InterludeNodeData in stage.nodes:
		if not ends.has(node.id):
			_error(path, node_lines.get("%s/%s" % [stage.id, node.id], 0), "Step %s never leads to an ending." % node.id)


func _parse_stage(row: Dictionary, path: String) -> CampaignStageData:
	var line: int = int(row["line"])
	var stage_id: String = String(row["id"])
	if not _valid_id(stage_id) or String(row["name"]).strip_edges().is_empty():
		_error(path, line, "A stage needs a valid id and a name.")
		return null
	if not STAGE_KINDS.has(String(row["kind"])):
		_error(path, line, "kind must be tutorial, duel, boss, interlude or epilogue.")
		return null
	var stage := CampaignStageData.new()
	stage.id = StringName(stage_id)
	stage.act = _required_int(row, "act", 0, 3, path, line)
	stage.scene = _required_int(row, "scene", 1, 9, path, line)
	stage.kind = STAGE_KINDS[String(row["kind"])]
	stage.rhinegold = _required_int(row, "rhinegold", 0, 9999, path, line)
	stage.backdrop = String(row["backdrop"])
	if not stage.backdrop.is_empty() and stage.backdrop_texture() == null:
		_error(path, line, "Unknown backdrop (assets/art/dialogues/<id>.png): %s" % stage.backdrop)
		return null
	var player_id: String = String(row["player_deck"])
	var opponent_id: String = String(row["opponent_deck"])
	if not stage.is_duel():
		if not player_id.is_empty() or not opponent_id.is_empty():
			_error(path, line, "An Interlude or the epilogue has no decks.")
			return null
		return stage
	stage.player_deck = _decks.get(player_id, _campaign_decks.get(player_id, null)) as DeckData
	stage.opponent_deck = _decks.get(opponent_id, _campaign_decks.get(opponent_id, null)) as DeckData
	if stage.player_deck == null or stage.opponent_deck == null:
		_error(path, line, "Unknown player or opponent deck: %s / %s" % [player_id, opponent_id])
		return null
	return stage


## The "Special rules" table: life / energy (a side's start), card (in play at the start, repeatable),
## hand (a card of the side's deck always in its opening hand), ring (held at the start), survive / destroy (the player's objective), ai (the opponent's
## personality). Duels only.
func _load_rules(path: String, stages: Dictionary) -> void:
	for row: Dictionary in _read_table(path, RULE_HEADER, "Special rules", true):
		var line: int = int(row["line"])
		var stage: CampaignStageData = stages.get(String(row["stage"]), null)
		var rule: String = String(row["rule"])
		var value: String = String(row["value"])
		if stage == null or not stage.is_duel() or not RULE_SIDES.has(String(row["side"])):
			_error(path, line, "A special rule needs a duel of this chapter and a side (player / opponent).")
			continue
		var side: int = RULE_SIDES[String(row["side"])]
		if rule == "ai":
			if side != 1 or not PERSONALITIES.has(value):
				_error(path, line, "ai: the opponent's personality (balanced, aggressive, defensive).")
				continue
			stage.ai_personality = PERSONALITIES[value]
			continue
		if stage.rules == null:
			stage.rules = MatchRules.new()
		var rules: MatchRules = stage.rules
		match rule:
			"life":
				rules.life[side] = _required_int(row, "value", 1, 99, path, line)
			"energy":
				rules.energy[side] = _required_int(row, "value", 1, 5, path, line)
			"card":
				var card: CardData = _cards.get(value, null)
				if card == null or not (card.is_unit() or (card.type == CardData.Type.ARTIFACT and not card.is_relic())):
					_error(path, line, "card: a unit or an artifact (not a relic): %s" % value)
					continue
				rules.cards_of(side).append(card)
			"hand":
				var dealt: CardData = _cards.get(value, null)
				var deck: DeckData = stage.player_deck if side == 0 else stage.opponent_deck
				if dealt == null or deck == null or not deck.cards.has(dealt):
					_error(path, line, "hand: a card of that side's deck: %s" % value)
					continue
				rules.hand_of(side).append(dealt)
			"ring":
				rules.ring_holder = side
			"survive":
				if side != 0:
					_error(path, line, "survive is the player's objective.")
					continue
				rules.objective = MatchRules.Objective.SURVIVE
				rules.turns = _required_int(row, "value", 2, 20, path, line)
			"destroy":
				var target: CardData = _cards.get(value, null)
				if side != 0 or target == null or not target.is_unit() or not _opponent_has(stage, target):
					_error(path, line, "destroy: the player's objective, a unit of the opponent's deck or cards in play: %s" % value)
					continue
				rules.objective = MatchRules.Objective.DESTROY
				rules.target = target
			_:
				_error(path, line, "Unknown rule %s (life, energy, card, hand, ring, survive, destroy, ai)." % rule)


func _opponent_has(stage: CampaignStageData, card: CardData) -> bool:
	for data: CardData in stage.opponent_deck.cards:
		if data.id == card.id:
			return true
	return stage.rules != null and stage.rules.cards_1.has(card)


func _stage_exists(stage_id: String) -> bool:
	for chapter: CampaignChapterData in _chapters.values():
		for stage: CampaignStageData in chapter.stages:
			if String(stage.id) == stage_id:
				return true
	return false


## The Markdown table of the file, or of its "## <section>" when one is given (a missing optional
## section gives no rows).
func _read_table(path: String, required_header: PackedStringArray, section: String = "", optional: bool = false) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if not FileAccess.file_exists(path):
		_error(path, 0, "Source file does not exist.")
		return rows
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		_error(path, 0, "Could not open source file.")
		return rows
	var header: PackedStringArray
	var line_number: int = 0
	var current_section: String = ""
	while not file.eof_reached():
		line_number += 1
		var line: String = file.get_line().strip_edges()
		if line.begins_with("## "):
			current_section = line.trim_prefix("## ").strip_edges()
			continue
		if not section.is_empty() and current_section != section:
			continue
		if not line.begins_with("|") or line.begins_with("|--") or line.begins_with("| -"):
			continue
		var cells: PackedStringArray = _split_table_row(line)
		if header.is_empty():
			header = cells
			if header != required_header:
				_error(path, line_number, "Expected table columns: %s" % ", ".join(required_header))
				return rows
			continue
		if cells.size() != header.size():
			_error(path, line_number, "Expected %d columns, got %d." % [header.size(), cells.size()])
			continue
		var row: Dictionary = {}
		for index: int in header.size():
			row[header[index]] = cells[index]
		row["line"] = line_number
		rows.append(row)
	if header.is_empty() and not optional:
		_error(path, 0, "No Markdown table found%s." % ("" if section.is_empty() else " in section %s" % section))
	return rows


func _split_table_row(line: String) -> PackedStringArray:
	var cells: PackedStringArray = line.trim_prefix("|").trim_suffix("|").split("|", false)
	for index: int in cells.size():
		cells[index] = cells[index].strip_edges()
	return cells


func _parse_card(row: Dictionary, faction: String, path: String) -> CardData:
	var error_count: int = _errors.size()
	var line: int = int(row["line"])
	var card_id: String = String(row["id"])
	if not _valid_id(card_id):
		_error(path, line, "Invalid card id: %s" % card_id)
		return null
	var type_name: String = String(row["type"]).to_lower()
	var rarity_name: String = String(row["rarity"]).to_lower()
	if not CARD_TYPES.has(type_name):
		_error(path, line, "Unknown card type: %s" % type_name)
		return null
	if not RARITIES.has(rarity_name):
		_error(path, line, "Unknown rarity: %s" % rarity_name)
		return null
	var cost: int = _required_int(row, "cost", 0, 10, path, line)
	var attack: int = _optional_int(row, "atk", 0, path, line)
	var health: int = _optional_int(row, "hp", 0, path, line)
	if cost < 0 or attack < 0 or health < 0:
		return null
	var card: CardData = CardData.new()
	card.id = StringName(card_id)
	card.faction = StringName(faction)
	card.type = CARD_TYPES[type_name]
	card.rarity = RARITIES[rarity_name]
	card.cost = cost
	card.attack = attack
	card.health = health
	card.subtypes = _name_list(String(row["subtypes"]))
	card.bearer = _name_list(String(row["bearer"]))
	card.leitmotifs = _name_list(String(row["leitmotifs"]))
	# Relics may also say what they shatter into: shatters_into(card_id) in the keywords column.
	var keyword_cells: PackedStringArray = []
	for cell: String in String(row["keywords"]).split(",", false):
		var token: String = cell.strip_edges()
		if token.begins_with("shatters_into(") and token.ends_with(")"):
			_add_card_ref(card, "shatters_into", token.substr(14, token.length() - 15).strip_edges(), "artifact")
		else:
			keyword_cells.append(token)
	card.keywords = _name_list(",".join(keyword_cells))
	for keyword: StringName in card.keywords:
		if not KEYWORDS.has(String(keyword)):
			_error(path, line, "Unknown or unimplemented trait: %s" % keyword)
	if String(row["name"]).strip_edges().is_empty():
		_error(path, line, "Card name is required.")
	if card.type == CardData.Type.UNIT and (attack < 0 or health < 1):
		_error(path, line, "Units need non-negative attack and positive health.")
	if card.type == CardData.Type.SPELL and String(row["abilities"]).strip_edges().is_empty():
		_error(path, line, "Spells need at least one ability.")
	if card.is_relic():
		# A relic's atk / hp / traits are what its bearer gains.
		card.relic_attack_bonus = attack
		card.relic_health_bonus = health
		card.attack = 0
		card.health = 0
		card.relic_keywords = card.keywords
		card.keywords = []
	elif card.type != CardData.Type.UNIT and (attack != 0 or health != 0):
		_error(path, line, "Only units (and relics, for their bearer bonus) can have attack or health.")
	if not card.is_relic() and (card.shatters_into != null or _has_pending_ref(card, "shatters_into")):
		_error(path, line, "Only relics can shatter into another card.")
	_parse_abilities(String(row["abilities"]), card.abilities, path, line)
	if _errors.size() > error_count:
		return null
	card.art = _art_for("%s.png" % card_id)
	return card


## Powers 1 and 2 of each Leader with an ability, in order; their names go to LEADER_<ID>_POWER<n>_NAME.
func _load_leader_powers(path: String) -> void:
	var found: Dictionary = {}
	for row: Dictionary in _read_table(path, LEADER_POWER_HEADER):
		var line: int = int(row["line"])
		var leader_id: String = String(row["leader"])
		if not _leaders.has(leader_id):
			_error(path, line, "Unknown leader id: %s" % leader_id)
			continue
		var leader: LeaderData = _leaders[leader_id]
		var index: int = _required_int(row, "power", 1, LEADER_POWER_COUNT, path, line)
		if index < 1 or leader.ability == null or found.has("%s_%d" % [leader_id, index]) or leader.powers.size() != index - 1:
			_error(path, line, "Leader powers must be 1 then 2, once each, for a Leader with an ability.")
			continue
		if String(row["name"]).strip_edges().is_empty():
			_error(path, line, "Leader power name is required.")
			continue
		var power := LeaderPowerData.new()
		power.ability = AbilityData.new()
		power.ability.cost = _required_int(row, "cost", 0, 10, path, line)
		power.level = _required_int(row, "level", 1, 99, path, line)
		power.price = _required_int(row, "price", 0, 99999, path, line)
		var effect: EffectData = _parse_effect(String(row["ability"]), path, line)
		if effect == null:
			continue
		if effect.kind == EffectData.Kind.CREATE_RING:
			_error(path, line, "Leader abilities cannot create the Ring.")
		power.ability.effects.append(effect)
		leader.powers.append(power)
		found["%s_%d" % [leader_id, index]] = true
		_translation_entries["LEADER_%s_POWER%d_NAME" % [leader_id.to_upper(), index]] = String(row["name"])


func _parse_leader(row: Dictionary, path: String) -> LeaderData:
	var line: int = int(row["line"])
	var leader_id: String = String(row["id"])
	if not _valid_id(leader_id):
		_error(path, line, "Invalid leader id: %s" % leader_id)
		return null
	var life: int = _required_int(row, "life", 1, 99, path, line)
	var ability_cost: int = _required_int(row, "ability_cost", 0, 10, path, line)
	if life < 1 or String(row["faction"]).strip_edges().is_empty() or String(row["name"]).strip_edges().is_empty():
		_error(path, line, "Leader name, faction and valid life are required.")
		return null
	var leader: LeaderData = LeaderData.new()
	leader.id = StringName(leader_id)
	leader.faction = StringName(String(row["faction"]))
	leader.life = life
	if not String(row["ability"]).strip_edges().is_empty():
		var ability: AbilityData = AbilityData.new()
		ability.cost = ability_cost
		var effect: EffectData = _parse_effect(String(row["ability"]), path, line)
		if effect != null:
			if effect.kind == EffectData.Kind.CREATE_RING:
				_error(path, line, "Leader abilities cannot create the Ring.")
			ability.effects.append(effect)
			leader.ability = ability
	leader.art = _art_for("%s_leader.png" % leader_id)
	return leader


## Artwork is found by naming convention: res://assets/art/cards/<card_id>.png or <leader_id>_leader.png.
func _art_for(file_name: String) -> Texture2D:
	var art_path: String = ART_DIRECTORY.path_join(file_name)
	if not ResourceLoader.exists(art_path):
		return null
	return load(art_path) as Texture2D


func _parse_deck(row: Dictionary, path: String) -> DeckData:
	var line: int = int(row["line"])
	var deck_id: String = String(row["id"])
	var leader_id: String = String(row["leader"])
	if not _valid_id(deck_id):
		_error(path, line, "Invalid deck id: %s" % deck_id)
		return null
	if not _leaders.has(leader_id):
		_error(path, line, "Unknown leader id: %s" % leader_id)
		return null
	var deck: DeckData = DeckData.new()
	deck.id = StringName(deck_id)
	deck.leader = _leaders[leader_id]
	for value: String in String(row["cards"]).split(",", false):
		var card_id: String = value.strip_edges()
		if not _cards.has(card_id):
			_error(path, line, "Unknown card id: %s" % card_id)
			continue
		deck.cards.append(_cards[card_id])
	return deck


func _parse_abilities(source: String, destination: Array[AbilityData], path: String, line: int) -> void:
	if source.strip_edges().is_empty():
		return
	for clause: String in source.split(";", false):
		var separator: int = clause.find(":")
		if separator < 1:
			_error(path, line, "Ability must use trigger[condition]: effect(args).")
			continue
		var trigger_part: String = clause.substr(0, separator).strip_edges()
		var effect_text: String = clause.substr(separator + 1).strip_edges()
		var trigger: String = trigger_part
		var condition_text: String = ""
		var open_bracket: int = trigger_part.find("[")
		if open_bracket >= 0:
			if not trigger_part.ends_with("]"):
				_error(path, line, "Malformed ability condition: %s" % trigger_part)
				continue
			trigger = trigger_part.substr(0, open_bracket).strip_edges()
			condition_text = trigger_part.substr(open_bracket + 1, trigger_part.length() - open_bracket - 2).strip_edges()
		if not TRIGGERS.has(trigger):
			_error(path, line, "Unknown or unsupported trigger: %s" % trigger)
			continue
		var ability: AbilityData = AbilityData.new()
		ability.trigger = StringName(trigger)
		if not condition_text.is_empty():
			ability.condition = _parse_condition(condition_text, path, line)
		var effect: EffectData = _parse_effect(effect_text, path, line)
		if effect != null:
			ability.effects.append(effect)
		if effect != null and (condition_text.is_empty() or ability.condition != null):
			destination.append(ability)


func _parse_condition(source: String, path: String, line: int) -> ConditionData:
	var condition: ConditionData = ConditionData.new()
	if source == "holds_ring":
		condition.kind = ConditionData.Kind.HOLDS_RING
		return condition
	if source.begins_with("controls(") and source.ends_with(")"):
		var card_id: String = source.substr(9, source.length() - 10).strip_edges()
		if not _valid_id(card_id):
			_error(path, line, "Invalid card id in condition: %s" % card_id)
			return null
		condition.kind = ConditionData.Kind.CONTROLS_CARD
		condition.card_id = StringName(card_id)
		return condition
	_error(path, line, "Unknown condition: %s" % source)
	return null


func _parse_effect(source: String, path: String, line: int) -> EffectData:
	var regex: RegEx = RegEx.new()
	regex.compile("^([a-z_]+)\\((.*)\\)$")
	var found: RegExMatch = regex.search(source.strip_edges())
	if found == null:
		_error(path, line, "Malformed effect: %s" % source)
		return null
	var kind: String = found.get_string(1)
	var args: PackedStringArray = found.get_string(2).split(",", false)
	for index: int in args.size():
		args[index] = args[index].strip_edges()
	var effect: EffectData = EffectData.new()
	match kind:
		"damage":
			effect.kind = EffectData.Kind.DEAL_DAMAGE
			# Optional third argument: a faction that takes double damage, e.g. damage(selected_unit, 2, gods).
			if args.size() == 3:
				effect.bonus_faction = StringName(args[2])
				args.resize(2)
			if not _read_target_and_amount(args, effect, path, line):
				return null
		"draw":
			effect.kind = EffectData.Kind.DRAW_CARDS
			if not _read_amount(args, effect, path, line):
				return null
		"gain_energy":
			effect.kind = EffectData.Kind.GAIN_ENERGY
			if not _read_amount(args, effect, path, line):
				return null
		"summon":
			effect.kind = EffectData.Kind.SUMMON
			if not _read_card_ref(args, effect, "unit", path, line):
				return null
		"heal":
			effect.kind = EffectData.Kind.HEAL
			if not _read_target_and_amount(args, effect, path, line):
				return null
		"buff":
			effect.kind = EffectData.Kind.BUFF
			if args.size() < 3 or args.size() > 4 or not _set_target(args[0], effect, path, line):
				_error(path, line, "buff expects target, attack, health[, trait].")
				return null
			effect.amount = _argument_int(args[1], path, line)
			effect.health_amount = _argument_int(args[2], path, line)
			if args.size() == 4:
				effect.keyword = StringName(args[3])
				if not KEYWORDS.has(args[3]):
					_error(path, line, "Unknown or unsupported trait: %s" % args[3])
					return null
		"transform":
			effect.kind = EffectData.Kind.TRANSFORM
			if args.size() != 2 or not _set_target(args[0], effect, path, line):
				_error(path, line, "transform expects target, unit_card_id.")
				return null
			_add_card_ref(effect, "card", args[1], "unit")
		"create_ring":
			effect.kind = EffectData.Kind.CREATE_RING
			if not _expect_arg_count(args, 0, kind, path, line):
				return null
		"steal_ring":
			effect.kind = EffectData.Kind.STEAL_RING
			if not _expect_arg_count(args, 0, kind, path, line):
				return null
		"return_ring":
			effect.kind = EffectData.Kind.RETURN_RING
			if not _expect_arg_count(args, 0, kind, path, line):
				return null
		"resurrect":
			effect.kind = EffectData.Kind.RESURRECT
			if args.size() > 1:
				_error(path, line, "resurrect accepts zero or one unit card id.")
				return null
			if not args.is_empty():
				_add_card_ref(effect, "card", args[0], "unit")
		"create_artifact":
			effect.kind = EffectData.Kind.CREATE_ARTIFACT
			if not _read_card_ref(args, effect, "artifact", path, line):
				return null
		"take_control":
			# take_control(selected_unit, max_cost): 0 = any cost.
			effect.kind = EffectData.Kind.TAKE_CONTROL
			if not _read_target_and_amount(args, effect, path, line):
				return null
			if effect.target != EffectData.Target.SELECTED_UNIT:
				_error(path, line, "take_control only targets selected_unit.")
				return null
		"reforge":
			effect.kind = EffectData.Kind.REFORGE
			if not _read_card_ref(args, effect, "artifact", path, line):
				return null
		_:
			_error(path, line, "Unknown or unsupported effect: %s" % kind)
			return null
	return effect


func _read_target_and_amount(args: PackedStringArray, effect: EffectData, path: String, line: int) -> bool:
	if args.size() != 2 or not _set_target(args[0], effect, path, line):
		_error(path, line, "Effect expects target, amount.")
		return false
	effect.amount = _argument_int(args[1], path, line)
	return effect.amount >= 0


func _read_amount(args: PackedStringArray, effect: EffectData, path: String, line: int) -> bool:
	if args.size() != 1:
		_error(path, line, "Effect expects one integer amount.")
		return false
	effect.amount = _argument_int(args[0], path, line)
	return effect.amount >= 0


func _read_card_ref(args: PackedStringArray, effect: EffectData, expected_type: String, path: String, line: int) -> bool:
	if args.size() != 1:
		_error(path, line, "Effect expects one card id.")
		return false
	_add_card_ref(effect, "card", args[0], expected_type)
	return true


func _set_target(value: String, effect: EffectData, path: String, line: int) -> bool:
	if not TARGETS.has(value):
		_error(path, line, "Unknown effect target: %s" % value)
		return false
	effect.target = TARGETS[value]
	return true


func _has_pending_ref(resource: Resource, property: String) -> bool:
	for reference: Dictionary in _pending_card_refs:
		if reference["resource"] == resource and reference["property"] == property:
			return true
	return false


func _add_card_ref(resource: Resource, property: String, card_id: String, expected_type: String) -> void:
	_pending_card_refs.append({
		"resource": resource,
		"property": property,
		"id": card_id,
		"expected_type": expected_type,
	})


func _resolve_references() -> bool:
	for reference: Dictionary in _pending_card_refs:
		var card_id: String = reference["id"]
		if not _cards.has(card_id):
			_error("cards", 0, "Unknown card reference: %s" % card_id)
			continue
		var card: CardData = _cards[card_id]
		var expected_type: String = reference["expected_type"]
		if expected_type == "unit" and card.type != CardData.Type.UNIT:
			_error("cards", 0, "%s must reference a unit." % card_id)
			continue
		if expected_type == "artifact" and card.type != CardData.Type.ARTIFACT:
			_error("cards", 0, "%s must reference an artifact." % card_id)
			continue
		var resource: Resource = reference["resource"]
		resource.set(reference["property"], card)
	for card_id: String in _cards:
		var card: CardData = _cards[card_id]
		for ability: AbilityData in card.abilities:
			if ability.condition != null and ability.condition.kind == ConditionData.Kind.CONTROLS_CARD:
				var referenced_id: String = String(ability.condition.card_id)
				if not _cards.has(referenced_id) and not _leaders.has(referenced_id):
					_error("cards", 0, "%s references unknown controlled card or Leader %s." % [card_id, referenced_id])
			for effect: EffectData in ability.effects:
				if effect.kind == EffectData.Kind.CREATE_RING and card.faction != &"nibelungs":
					_error("cards", 0, "%s can create the Ring only from the Nibelung faction." % card_id)
	return _errors.is_empty()


## Rules texts name referenced cards (e.g. "Summon Nibelung Miner."), so they are built after references are resolved.
func _collect_rules_texts() -> void:
	for card_id: String in _cards:
		var rules: String = _rules_text(_cards[card_id])
		if not rules.is_empty():
			_translation_entries["CARD_%s_RULES" % card_id.to_upper()] = rules
	for leader_id: String in _leaders:
		var leader: LeaderData = _leaders[leader_id]
		if leader.ability != null:
			var effect_text: String = _effect_text(leader.ability.effects[0])
			_translation_entries["LEADER_%s_RULES" % leader_id.to_upper()] = "Ability (%d Energy): %s" % [
				leader.ability.cost,
				effect_text,
			]
			_translation_entries["LEADER_%s_ABILITY_TEXT" % leader_id.to_upper()] = effect_text
		for index: int in leader.powers.size():
			_translation_entries["LEADER_%s_POWER%d_TEXT" % [leader_id.to_upper(), index + 1]] = _effect_text(leader.powers[index].ability.effects[0])


func _validate_decks() -> bool:
	if _cards.size() < 1 or _leaders.size() < 1 or _decks.size() < 1:
		_error("cards", 0, "At least one card, leader and starter deck are required.")
	var all_decks: Dictionary = _decks.duplicate()
	all_decks.merge(_campaign_decks)
	for deck_id: String in all_decks:
		var deck: DeckData = all_decks[deck_id]
		var path: String = "cards/starter_decks.md" if _decks.has(deck_id) else "campaign"
		if deck.cards.size() != 20:
			_error(path, 0, "%s must contain exactly 20 cards (got %d)." % [deck_id, deck.cards.size()])
		var copies: Dictionary = {}
		for card: CardData in deck.cards:
			if card.faction != deck.leader.faction and card.faction != &"neutral":
				_error(path, 0, "%s cannot include %s from faction %s." % [deck_id, card.id, card.faction])
			var count: int = int(copies.get(card.id, 0)) + 1
			copies[card.id] = count
			var limit: int = card.deck_limit()
			if count > limit:
				_error(path, 0, "%s exceeds the %d-copy limit for %s." % [deck_id, limit, card.id])
	return _errors.is_empty()


func _updated_localization(path: String) -> String:
	var rows: Array[PackedStringArray] = []
	if not FileAccess.file_exists(ProjectSettings.globalize_path(path)):
		_error(path, 0, "Localization CSV does not exist.")
		return ""
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		_error(path, 0, "Could not open localization CSV.")
		return ""
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() > 1 or (row.size() == 1 and not row[0].is_empty()):
			rows.append(row)
	if rows.is_empty() or rows[0] != PackedStringArray(["keys", "en", "de", "es", "fr"]):
		_error(path, 1, "Expected CSV header: keys,en,de,es,fr.")
		return ""
	var existing: Dictionary = {}
	for index: int in range(1, rows.size()):
		var row: PackedStringArray = rows[index]
		if row.size() != 5:
			_error(path, index + 1, "Expected five translation columns.")
			continue
		if existing.has(row[0]):
			_error(path, index + 1, "Duplicate translation key: %s" % row[0])
			continue
		existing[row[0]] = index
	var output: Array[PackedStringArray] = [rows[0]]
	for index: int in range(1, rows.size()):
		var row: PackedStringArray = rows[index]
		if row[0].begins_with("CARD_") or row[0].begins_with("LEADER_") or row[0].begins_with("CAMPAIGN_"):
			if not _translation_entries.has(row[0]):
				continue
			var previous_source: String = row[1]
			row[1] = _translation_entries[row[0]]
			# A column still equal to the old English text was never translated: it follows the new source.
			for column: int in range(2, row.size()):
				if row[column] == previous_source:
					row[column] = row[1]
			output.append(row)
		else:
			output.append(row)
	for key: String in _translation_entries:
		if existing.has(key):
			continue
		var source_text: String = _translation_entries[key]
		output.append(PackedStringArray([key, source_text, source_text, source_text, source_text]))
	var text: String = ""
	for row: PackedStringArray in output:
		text += _csv_line(row)
	return text


func _csv_line(row: PackedStringArray) -> String:
	var escaped: PackedStringArray = []
	for cell: String in row:
		escaped.append("\"%s\"" % cell.replace("\"", "\"\""))
	return ",".join(escaped) + "\n"


func _rules_text(card: CardData) -> String:
	var lines: Array[String] = []
	for keyword: StringName in card.keywords:
		lines.append(String(keyword).capitalize() + ".")
	if card.is_relic():
		if not card.bearer.is_empty():
			var bearers: Array[String] = []
			for bearer: StringName in card.bearer:
				bearers.append(_card_names.get(String(bearer), SUBTYPE_NAMES.get(String(bearer), String(bearer).capitalize())))
			lines.append("Bearer: %s." % " or ".join(bearers))
		var gains: Array[String] = []
		if card.relic_attack_bonus != 0 or card.relic_health_bonus != 0:
			gains.append("+%d/+%d" % [card.relic_attack_bonus, card.relic_health_bonus])
		for keyword: StringName in card.relic_keywords:
			gains.append(String(keyword).capitalize())
		if not gains.is_empty():
			lines.append("Bearer gets %s." % " and ".join(gains))
		if card.shatters_into != null:
			lines.append("When its bearer dies, it shatters into %s." % _referenced_card_name(card.shatters_into))
	# Consecutive abilities with the same trigger share one line: "On play: Create the Ring and draw 1 card."
	var previous_trigger: String = ""
	for ability: AbilityData in card.abilities:
		var trigger: String = _trigger_text(ability.trigger)
		# Energy is only gained during your own turn (it is reset at the start of it): a trigger that can
		# happen on the opponent's turn says so.
		if ability.effects[0].kind == EffectData.Kind.GAIN_ENERGY and ability.trigger in [&"on_death", &"on_bearer_death", &"on_damage"]:
			trigger += " during your turn"
		if ability.condition != null:
			# Lower-case only the leading "If": card names keep their capitals.
			trigger += ", %s" % _condition_text(ability.condition).replace("If ", "if ")
		var effect_text: String = _effect_text(ability.effects[0])
		# The same effect twice stays two lines, which _merge_repeated_lines() turns into "(×2)".
		var line: String = "%s: %s" % [trigger, effect_text]
		if trigger == previous_trigger and not lines.is_empty() and lines[-1] != line:
			lines[-1] = "%s and %s" % [lines[-1].trim_suffix("."), effect_text.left(1).to_lower() + effect_text.substr(1)]
		else:
			lines.append(line)
		previous_trigger = trigger
	return "\n".join(_merge_repeated_lines(lines))


## Identical consecutive lines become one line with "(×N)", e.g. two resurrect clauses.
func _merge_repeated_lines(lines: Array[String]) -> Array[String]:
	var merged: Array[String] = []
	var counts: Array[int] = []
	for line: String in lines:
		if not merged.is_empty() and merged[-1] == line:
			counts[-1] += 1
		else:
			merged.append(line)
			counts.append(1)
	for index: int in merged.size():
		if counts[index] > 1:
			merged[index] = "%s (×%d)" % [merged[index].trim_suffix("."), counts[index]]
	return merged


func _trigger_text(trigger: StringName) -> String:
	match trigger:
		&"on_play":
			return "On play"
		&"on_death":
			return "On death"
		&"on_bearer_death":
			return "When its bearer dies"
		&"start_of_turn":
			return "At the start of your turn"
		&"end_of_turn":
			return "At the end of your turn"
		&"on_attack":
			return "When this attacks"
		&"on_damage":
			return "When this takes damage"
		_:
			return String(trigger).capitalize()


func _condition_text(condition: ConditionData) -> String:
	if condition.kind == ConditionData.Kind.HOLDS_RING:
		return "If you hold the Ring"
	if condition.kind == ConditionData.Kind.CONTROLS_CARD:
		var card_id: String = String(condition.card_id)
		if _card_names.has(card_id):
			return "If you control %s" % _card_names[card_id]
		return "If you control %s" % card_id.replace("_", " ").capitalize()
	return ""


func _effect_text(effect: EffectData) -> String:
	var target: String = _target_name(effect.target)
	match effect.kind:
		EffectData.Kind.DEAL_DAMAGE:
			if effect.bonus_faction != &"":
				return "Deal %d damage to %s (double against %s)." % [effect.amount, target, FACTION_NAMES.get(String(effect.bonus_faction), String(effect.bonus_faction).capitalize())]
			return "Deal %d damage to %s." % [effect.amount, target]
		EffectData.Kind.CREATE_ARTIFACT:
			return "Put %s into your artifacts." % _referenced_card_name(effect.card)
		EffectData.Kind.DRAW_CARDS:
			return "Draw %d %s." % [effect.amount, "card" if effect.amount == 1 else "cards"]
		EffectData.Kind.GAIN_ENERGY:
			return "Gain %d Energy." % effect.amount
		EffectData.Kind.SUMMON:
			return "Summon %s." % _referenced_card_name(effect.card)
		EffectData.Kind.HEAL:
			return "Restore %d to %s." % [effect.amount, target]
		EffectData.Kind.BUFF:
			var stats: String = "+%d/+%d" % [effect.amount, effect.health_amount]
			var trait_text: String = " and %s" % String(effect.keyword).capitalize() if effect.keyword != &"" else ""
			return "Give %s %s%s." % [target, stats, trait_text]
		EffectData.Kind.TRANSFORM:
			return "Transform %s into %s." % [target, _referenced_card_name(effect.card)]
		EffectData.Kind.CREATE_RING:
			return "Create the Ring."
		EffectData.Kind.STEAL_RING:
			return "Take the Ring."
		EffectData.Kind.RETURN_RING:
			return "Destroy the Ring."
		EffectData.Kind.RESURRECT:
			return "Resurrect %s." % (_referenced_card_name(effect.card) if effect.card != null else "a Valhalla unit")
		EffectData.Kind.TAKE_CONTROL:
			if effect.amount == 0:
				return "Take control of an enemy unit."
			return "Take control of an enemy unit costing %d or less." % effect.amount
		EffectData.Kind.REFORGE:
			return "Reforge %s." % _referenced_card_name(effect.card)
		_:
			return ""


func _target_name(target: EffectData.Target) -> String:
	match target:
		EffectData.Target.SELF:
			return "this card"
		EffectData.Target.SELECTED_UNIT:
			return "a unit"
		EffectData.Target.FRIENDLY_LEADER:
			return "your Leader"
		EffectData.Target.ENEMY_LEADER:
			return "the enemy Leader"
		EffectData.Target.ALL_FRIENDLY_UNITS:
			return "all your units"
		EffectData.Target.ALL_ENEMY_UNITS:
			return "all enemy units"
		EffectData.Target.ALL_UNITS:
			return "all units"
		EffectData.Target.ALL_LEADERS:
			return "both Leaders"
		EffectData.Target.BEARER:
			return "its bearer"
		_:
			return "the target"


func _referenced_card_name(card: CardData) -> String:
	if card == null:
		return "a card"
	return String(_card_names.get(String(card.id), String(card.id).replace("_", " ").capitalize()))


func _serialize_resources() -> Dictionary:
	var output: Dictionary = {}
	var temp_root: String = "user://card_pipeline_check"
	for path: String in _resources:
		var resource: Resource = _resources[path]
		var temp_path: String = temp_root.path_join(path.trim_prefix("res://"))
		var absolute_temp: String = ProjectSettings.globalize_path(temp_path)
		var make_dir_error: Error = DirAccess.make_dir_recursive_absolute(absolute_temp.get_base_dir())
		if make_dir_error != OK:
			_error(path, 0, "Could not create temporary output directory: %s" % error_string(make_dir_error))
			continue
		var save_error: Error = ResourceSaver.save(resource, temp_path)
		if save_error != OK:
			_error(path, 0, "Could not serialize resource: %s" % error_string(save_error))
			continue
		var file: FileAccess = FileAccess.open(temp_path, FileAccess.READ)
		if file == null:
			_error(path, 0, "Could not read serialized resource.")
			continue
		output[path] = file.get_as_text()
		file.close()
		DirAccess.remove_absolute(absolute_temp)
	return output


func _check_outputs(expected: Dictionary) -> bool:
	var current_paths: PackedStringArray = _generated_paths()
	for path: String in expected:
		var absolute_path: String = ProjectSettings.globalize_path(path)
		if not FileAccess.file_exists(absolute_path):
			_error(path, 0, "Generated output is missing; run the generator.")
			continue
		var file: FileAccess = FileAccess.open(absolute_path, FileAccess.READ)
		if file == null or file.get_as_text() != expected[path]:
			_error(path, 0, "Generated output differs from the source; run the generator.")
		current_paths.erase(path)
	for stale_path: String in current_paths:
		_error(stale_path, 0, "Stale generated resource; remove it or restore its source.")
	return _errors.is_empty()


func _write_outputs(expected: Dictionary) -> bool:
	for path: String in expected:
		var absolute_path: String = ProjectSettings.globalize_path(path)
		var make_dir_error: Error = DirAccess.make_dir_recursive_absolute(absolute_path.get_base_dir())
		if make_dir_error != OK:
			_error(path, 0, "Could not create output directory: %s" % error_string(make_dir_error))
			continue
		var file: FileAccess = FileAccess.open(absolute_path, FileAccess.WRITE)
		if file == null:
			_error(path, 0, "Could not open generated output for writing.")
			continue
		file.store_string(expected[path])
		file.close()
	return _errors.is_empty()


func _generated_paths() -> PackedStringArray:
	var paths: PackedStringArray = []
	_collect_resource_paths("res://data/cards", paths)
	_collect_resource_paths("res://data/leaders", paths)
	_collect_resource_paths("res://data/decks", paths)
	_collect_resource_paths("res://data/campaign", paths)
	return paths


func _collect_resource_paths(directory: String, paths: PackedStringArray) -> void:
	var absolute_directory: String = ProjectSettings.globalize_path(directory)
	if not DirAccess.dir_exists_absolute(absolute_directory):
		return
	for entry: String in DirAccess.get_files_at(absolute_directory):
		if entry.ends_with(".tres"):
			paths.append(directory.path_join(entry))
	for child: String in DirAccess.get_directories_at(absolute_directory):
		_collect_resource_paths(directory.path_join(child), paths)


func _name_list(source: String) -> Array[StringName]:
	var names: Array[StringName] = []
	if source.strip_edges().is_empty():
		return names
	for value: String in source.split(",", false):
		var name: String = value.strip_edges()
		if not _valid_id(name):
			_error("cards", 0, "Invalid name in comma-separated list: %s" % name)
		else:
			names.append(StringName(name))
	return names


func _required_int(row: Dictionary, field: String, minimum: int, maximum: int, path: String, line: int) -> int:
	var value: String = String(row[field])
	if not value.is_valid_int():
		_error(path, line, "%s must be an integer." % field)
		return -1
	var number: int = value.to_int()
	if number < minimum or number > maximum:
		_error(path, line, "%s must be between %d and %d." % [field, minimum, maximum])
		return -1
	return number


func _optional_int(row: Dictionary, field: String, fallback: int, path: String, line: int) -> int:
	var value: String = String(row[field])
	if value.is_empty():
		return fallback
	if not value.is_valid_int():
		_error(path, line, "%s must be an integer." % field)
		return -1
	return value.to_int()


func _argument_int(value: String, path: String, line: int) -> int:
	if not value.is_valid_int():
		_error(path, line, "Expected an integer argument, got: %s" % value)
		return -1
	var number: int = value.to_int()
	if number < 0:
		_error(path, line, "Effect amounts cannot be negative.")
		return -1
	return number


func _expect_arg_count(args: PackedStringArray, count: int, kind: String, path: String, line: int) -> bool:
	if args.size() != count:
		_error(path, line, "%s expects %d arguments." % [kind, count])
		return false
	return true


func _valid_id(value: String) -> bool:
	var regex: RegEx = RegEx.new()
	regex.compile("^[a-z][a-z0-9_]*$")
	return regex.search(value) != null


func _error(path: String, line: int, message: String) -> void:
	var location: String = "%s:%d" % [path, line] if line > 0 else path
	_errors.append("%s: %s" % [location, message])


func _report_errors() -> void:
	for message: String in _errors:
		push_error(message)

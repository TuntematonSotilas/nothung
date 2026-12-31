extends Control

const HUMAN_PLAYER: int = 0
const AI_PLAYER: int = 1
const AI_DELAY: float = 0.45
const MAX_UI_SCALE: float = 1.15
const MIN_UI_SCALE: float = 0.8
## The Leader's framed figure, left of their panel: its width, and the margin inside its frame (at UI
## scale 1).
const LEADER_FIGURE_WIDTH: int = 120
const LEADER_FIGURE_INSET: int = 4
const UI_SCALE_REFERENCE_HEIGHT: float = 2300.0
const BOARD_DIM: float = 0.5
const CARD_VIEW_SCRIPT: Script = preload("res://scenes/components/card_view.gd")
## Opacity of Invisible units that have not attacked yet.
const HIDDEN_ALPHA: float = 0.45
## The result icon's animation plays this many times, then stops.
const RESULT_PLAYS: int = 2
## Artifact column on the right of each play area: slots shown even when empty, cards at this share of
## a board card's size. The Ring and limit-exempt artifacts can make a 4th slot appear.
const ARTIFACT_SLOTS: int = 3
## The long-press zoom: the card at this scale (as CardDetail in the menus).
const ZOOM_CARD_SCALE: float = 2.6
## Tutorial: the pulsing outline around what a tip explains (not the UI gold, so it stands out), and
## the panel's title and text sizes.
const TUTORIAL_FRAME_COLOR: Color = Color("#F2F2F2")
## A tip on one part of a card shows that card enlarged by this much, the part framed on it.
const TUTORIAL_CARD_SCALE: float = 2.0
const TUTORIAL_TITLE_SIZE: int = 30
const TUTORIAL_TEXT_SIZE: int = 23
const ARTIFACT_CARD_SCALE: float = 0.6
## Pause before and after the last floating text, before the results (seconds at speed 1).
const RESULTS_PAUSE: float = 1.0
const MAIN_MENU_SCENE: String = "res://scenes/screens/main_menu.tscn"
const CAMPAIGN_SCENE: String = "res://scenes/screens/campaign.tscn"


## The player left from the opening hand (leave_before_start()).
signal left_before_start

## Leaving from the opening hand goes back to the previous screen; tests turn it off.
var navigates_on_leave: bool = true
var _match: Match
## What happened in this match, saved after every change to resume it if the app is killed.
var _record: MatchRecord
var _ui_scale: float = 1.0
var _board_card_scale: float = 1.0
var _ai_busy: bool = false
## Decks and AI difficulty, from Quick match (DuelSetup.next) or the default; kept for rematches.
var _setup: DuelSetup
var _ai_profile: AIProfile
var _ai_thread: Thread
var _selected_hand_uid: int = -1
var _selected_attacker_uid: int = -1
var _selected_ability: bool = false
var _log_lines: Array[String] = []
var _turn_label: Label
var _status_label: Label
var _enemy_leader_button: Button
## The Leader's figure, left of their panel: a tap or a drop there counts as on the Leader.
var _enemy_leader_figure: Button
var _enemy_leader_label: Label
var _enemy_life_label: Label
var _enemy_energy_label: Label
var _enemy_portrait_frame: Panel
var _enemy_artwork: TextureRect
var _enemy_portrait_initial: Label
var _enemy_ability_button: Button
var _enemy_zone_frame: PanelContainer
var _own_zone_frame: PanelContainer
var _own_life_label: Label
var _own_portrait_initial: Label
## A Leader's art cropped to the painted figure (its transparent margin left out), so the figure
## fills its place in the panel. Cached per art.
var _figures: Dictionary = {}
var _enemy_board: HFlowContainer
var _enemy_artifacts: VBoxContainer
var _own_board: HFlowContainer
var _own_artifacts: VBoxContainer
var _own_hand: HBoxContainer
var _own_leader_portrait_frame: Panel
var _own_leader_artwork: TextureRect
var _own_leader_button: Button
var _own_leader_figure: Button
var _own_leader_label: Label
var _energy_label: Label
var _log_label: Label
var _end_turn_button: Button
var _ability_button: Button
var _undo_play_button: Button
var _results_undo_button: Button
var _overlay: ColorRect
var _zoom_overlay: ColorRect
var _pause_overlay: ColorRect
var _enemy_leader_panel: PanelContainer
var _own_leader_panel: PanelContainer
## Card being dragged ({"kind", "uid"}), so targets can be highlighted during the drag.
var _drag_source: Dictionary = {}
var _zoom_source: CardView
var _drop_hint: PanelContainer
var _drop_hint_label: Label
var _drag_preview: Control
var _modal_layer: CanvasLayer
var _main_layout: VBoxContainer
var _results_shown: bool = false
## The match is over but the results wait for the last floating texts (a start-of-turn damage that
## killed a Leader is seen first).
var _results_waiting: bool = false
var _undo_snapshot: GameState
var _undo_card_uid: int = -1
var _undo_state_hash: String
var _undo_log_lines: Array[String] = []
## Events of the action being applied, animated once it resolves (see _play_fx).
var _pending_events: Array[GameEvent] = []
var _fx: DuelFx
## Rhinegold paid for this match's win (0 until then); taken back if the winning play is undone.
var _reward: int = 0
## What the finished match added to the statistics and achievements (Achievements.record_match()),
## taken back if the winning play is undone from the results; empty while the match goes on.
var _achievements_change: Dictionary = {}
## The Götterdämmerung explanation pops up once per match.
var _doom_explained: bool = false
## The tutorial duel's explanations (TutorialGuide); null in every other duel.
var _tutorial: TutorialGuide
## The "tutorial complete" panel was shown (once per match, even if a play is undone and won again).


func _ready() -> void:
	var viewport_height: float = get_viewport().get_visible_rect().size.y
	_board_card_scale = clampf(
		MAX_UI_SCALE * viewport_height / 2050.0,
		1.0,
		MAX_UI_SCALE
	)
	_ui_scale = clampf(
		MAX_UI_SCALE * viewport_height / UI_SCALE_REFERENCE_HEIGHT,
		MIN_UI_SCALE,
		MAX_UI_SCALE
	)
	_setup = DuelSetup.next if DuelSetup.next != null else DuelSetup.new()
	_build_ui()
	_start_match()
	# A campaign duel with its music plays it until the result (Quick match is silent).
	var music: String = CampaignProgress.music_of(_setup.campaign_stage)
	if not music.is_empty():
		AudioManager.play_music(load(music) as AudioStream)


func _exit_tree() -> void:
	AudioManager.stop_music()
	if _ai_busy:
		_ai_busy = false
	# A Thread must be joined before it is freed; the search stops on its own time budget.
	if _ai_thread != null and _ai_thread.is_started():
		_ai_thread.wait_to_finish()
		_ai_thread = null


func _build_ui() -> void:
	var background: ColorRect = ColorRect.new()
	background.color = Palette.BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(margin)
	# Kept out of the notch and system bars.
	SafeArea.pad(margin, {
		"left": 24 * _ui_scale, "top": 28 * _ui_scale, "right": 24 * _ui_scale, "bottom": 26 * _ui_scale,
	})
	_main_layout = VBoxContainer.new()
	_main_layout.add_theme_constant_override("separation", roundi(12 * _ui_scale))
	margin.add_child(_main_layout)
	_modal_layer = CanvasLayer.new()
	_modal_layer.name = "ModalLayer"
	_modal_layer.layer = 10
	add_child(_modal_layer)
	# Animations play above the board but below popups.
	var fx_layer: CanvasLayer = CanvasLayer.new()
	fx_layer.name = "FxLayer"
	fx_layer.layer = 5
	add_child(fx_layer)
	_fx = DuelFx.new()
	_fx.name = "DuelFx"
	_fx.ui_scale = _ui_scale
	fx_layer.add_child(_fx)
	_build_drop_hint()

	# Top bar: match / turn info, pause.
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", roundi(10 * _ui_scale))
	_main_layout.add_child(top_bar)
	var info_panel: PanelContainer = _framed_panel(Palette.SURFACE, Palette.BORDER)
	info_panel.name = "MatchInfoPanel"
	info_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(info_panel)
	var info_box: VBoxContainer = VBoxContainer.new()
	info_box.alignment = BoxContainer.ALIGNMENT_CENTER
	info_panel.add_child(info_box)
	_status_label = _label("", 17, Palette.ACCENT)
	# Long instructions wrap instead of widening the top bar (which pushed Pause off screen).
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.custom_minimum_size.x = 1
	_status_label.max_lines_visible = 2
	info_box.add_child(_status_label)
	_turn_label = _label("UI_TURN", 15, Palette.TEXT_MUTED)
	info_box.add_child(_turn_label)
	var back_button: Button = _button("UI_PAUSE", 120)
	_set_button_icon(back_button, "pause", Palette.TEXT)
	back_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back_button.pressed.connect(_on_pause_pressed)
	top_bar.add_child(back_button)

	# Opponent: leader panel, then its play area.
	var enemy: Dictionary = _leader_panel(AI_PLAYER)
	_main_layout.add_child(enemy["line"])
	_enemy_leader_panel = enemy["panel"]
	_enemy_leader_button = enemy["button"]
	_enemy_leader_figure = enemy["figure"]
	_enemy_leader_button.pressed.connect(_on_enemy_leader_pressed)
	_enemy_portrait_frame = enemy["portrait_frame"]
	_enemy_artwork = enemy["artwork"]
	_enemy_portrait_initial = enemy["initial"]
	_enemy_leader_label = enemy["name"]
	_enemy_life_label = enemy["life"]
	_enemy_energy_label = enemy["energy"]
	_enemy_ability_button = enemy["ability"]

	_enemy_zone_frame = _zone_frame("UI_ENEMY_UNITS")
	var enemy_board: Texture2D = Cosmetics.default_board_texture(_setup.opponent_deck.leader.faction)
	if enemy_board != null:
		var enemy_backdrop: TextureRect = Cosmetics.backdrop(enemy_board, BOARD_DIM)
		enemy_backdrop.name = "EnemyBoardBackdrop"
		_enemy_zone_frame.add_child(enemy_backdrop)
		_enemy_zone_frame.move_child(enemy_backdrop, 0)
	_main_layout.add_child(_enemy_zone_frame)
	_enemy_board = _board_row(true)
	_enemy_artifacts = _artifact_column()
	_zone_body(_enemy_zone_frame, _enemy_board, _enemy_artifacts)

	# Player: play area, then leader panel.
	_own_zone_frame = _zone_frame("UI_YOUR_UNITS")
	# The painted board of the player's faction.
	var board: Texture2D = Cosmetics.default_board_texture(_setup.player_deck.leader.faction)
	if board != null:
		var backdrop: TextureRect = Cosmetics.backdrop(board, BOARD_DIM)
		backdrop.name = "OwnBoardBackdrop"
		_own_zone_frame.add_child(backdrop)
		_own_zone_frame.move_child(backdrop, 0)
	_own_zone_frame.set_drag_forwarding(Callable(), _can_drop_on_own_board, _drop_on_own_board)
	_own_zone_frame.gui_input.connect(_on_own_zone_input)
	_main_layout.add_child(_own_zone_frame)
	_own_board = _board_row(true)
	_own_board.set_drag_forwarding(Callable(), _can_drop_on_own_board, _drop_on_own_board)
	_own_artifacts = _artifact_column()
	_zone_body(_own_zone_frame, _own_board, _own_artifacts)

	var own: Dictionary = _leader_panel(HUMAN_PLAYER)
	_main_layout.add_child(own["line"])
	_own_leader_panel = own["panel"]
	_own_leader_button = own["button"]
	_own_leader_figure = own["figure"]
	_own_leader_button.pressed.connect(_on_own_leader_pressed)
	_own_leader_portrait_frame = own["portrait_frame"]
	_own_leader_artwork = own["artwork"]
	_own_portrait_initial = own["initial"]
	_own_leader_label = own["name"]
	_own_life_label = own["life"]
	_energy_label = own["energy"]
	_ability_button = own["ability"]
	_ability_button.pressed.connect(_on_ability_pressed)

	var action_row: HBoxContainer = HBoxContainer.new()
	action_row.alignment = BoxContainer.ALIGNMENT_END
	action_row.add_theme_constant_override("separation", roundi(10 * _ui_scale))
	_main_layout.add_child(action_row)
	var log_panel: PanelContainer = _framed_panel(Palette.SURFACE, Palette.BORDER)
	log_panel.name = "BattleLogPanel"
	log_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_row.add_child(log_panel)
	var log_box: VBoxContainer = VBoxContainer.new()
	log_panel.add_child(log_box)
	log_box.add_child(_section_label("UI_BATTLE_LOG"))
	_log_label = _label("", 13, Palette.TEXT_MUTED)
	_log_label.custom_minimum_size.y = roundi(54 * _ui_scale)
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_label.max_lines_visible = 3
	log_box.add_child(_log_label)
	_undo_play_button = _button("UI_UNDO_PLAY", 150)
	_set_button_icon(_undo_play_button, "undo", Palette.TEXT)
	_undo_play_button.visible = false
	_undo_play_button.pressed.connect(_on_undo_play_pressed)
	action_row.add_child(_undo_play_button)
	_end_turn_button = _button("UI_END_TURN", 200)
	_set_button_icon(_end_turn_button, "end_turn", Palette.INK)
	_end_turn_button.theme_type_variation = &"ButtonPrimary"
	_end_turn_button.pressed.connect(_on_end_turn_pressed)
	_end_turn_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_undo_play_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	action_row.add_child(_end_turn_button)

	# The hand always fits the width (cards overlap when needed): no scrollbar to fight with drags.
	# A plain Control (not a container) so the cards' total width never widens the layout.
	var hand_area: Control = Control.new()
	hand_area.name = "HandArea"
	hand_area.custom_minimum_size.y = roundi(350 * _ui_scale)
	hand_area.size_flags_vertical = Control.SIZE_SHRINK_END
	_main_layout.add_child(hand_area)
	_own_hand = HBoxContainer.new()
	_own_hand.alignment = BoxContainer.ALIGNMENT_CENTER
	_own_hand.add_theme_constant_override("separation", roundi(12 * _ui_scale))
	_own_hand.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand_area.resized.connect(_fit_hand)
	hand_area.add_child(_own_hand)


func _start_match() -> void:
	_results_shown = false
	_doom_explained = false
	_tutorial = TutorialGuide.new() if _setup.campaign_stage != null \
			and _setup.campaign_stage.kind == CampaignStageData.Kind.TUTORIAL else null
	_reward = 0
	_achievements_change = {}
	_clear_undo()
	_log_lines.clear()
	_pending_events.clear()
	_ai_profile = AIProfile.preset(_setup.difficulty, _setup.personality)
	_match = null
	var resumed: MatchRecord = _setup.resume
	_setup.resume = null
	if resumed != null:
		# Replayed without animations; the main menu has already checked that it replays.
		_match = resumed.replay(CardDatabase)
		_record = resumed
	if _match == null:
		var player_deck: DeckData = _setup.player_deck
		var opponent_deck: DeckData = _setup.opponent_deck
		var match_seed: int = int(Time.get_unix_time_from_system())
		var rules: MatchRules = _setup.campaign_stage.rules if _setup.campaign_stage != null else null
		_match = Match.new(player_deck, opponent_deck, match_seed, rules)
		_record = MatchRecord.create(player_deck, opponent_deck, match_seed)
		_record.difficulty = _setup.difficulty
		if _setup.campaign_stage != null:
			_record.campaign_stage = _setup.campaign_stage.id
	# A resumed match past the start of Götterdämmerung has already shown its explanation.
	for player: PlayerState in _match.get_state().players:
		if player.turns_taken >= Match.DOOM_START_TURN:
			_doom_explained = true
	_match.event_emitted.connect(_on_match_event)
	_save_progress()
	_refresh()
	_continue_ai()


## Saved after every change (and when the app goes to background), deleted once the match is over.
## See docs/technical/07-persistence.md#resume-an-interrupted-match.
func _save_progress() -> void:
	if _record == null or _match == null:
		return
	if _match.get_state().phase == GameState.Phase.GAME_OVER:
		SaveManager.delete_match()
	else:
		SaveManager.save_match(_record.to_dict())
	_settle_reward()
	_settle_achievements()


## A win pays once; undoing the winning play from the results takes it back.
func _settle_reward() -> void:
	# A campaign duel pays with its record (_settle_achievements()).
	if _setup.campaign_stage != null:
		return
	var state: GameState = _match.get_state()
	var won: bool = state.phase == GameState.Phase.GAME_OVER and state.winner == HUMAN_PLAYER
	if won and _reward == 0 and _setup.rewards:
		_reward = Progression.quick_match_reward(_setup.difficulty)
		SaveManager.add_rhinegold(_reward)
	elif not won and _reward > 0:
		SaveManager.add_rhinegold(-_reward)
		_reward = 0


## A finished Quick match counts once for the achievements; undoing its last play takes it back.
## A finished campaign duel gives its XP, and on the first win its Rhinegold (CampaignProgress).
func _settle_achievements() -> void:
	if _setup.campaign_stage != null and _record != null:
		_settle_campaign()
		return
	if not _setup.rewards or _record == null:
		return
	var over: bool = _match.get_state().phase == GameState.Phase.GAME_OVER
	if over and _achievements_change.is_empty():
		var stats := MatchStats.new()
		if _record.replay(CardDatabase, stats) == null:
			return
		_achievements_change = Achievements.record_match(Achievements.summarize(_match.get_state(), stats, _setup.difficulty))
	elif not over and not _achievements_change.is_empty():
		Achievements.revert(_achievements_change)
		_achievements_change = {}


func _settle_campaign() -> void:
	var state: GameState = _match.get_state()
	var over: bool = state.phase == GameState.Phase.GAME_OVER
	if over and _achievements_change.is_empty():
		_achievements_change = CampaignProgress.record_duel(_setup.campaign_stage, state.winner == HUMAN_PLAYER)
		_reward = int(_achievements_change.get("rhinegold", 0))
	elif not over and not _achievements_change.is_empty():
		CampaignProgress.revert(_achievements_change)
		_achievements_change = {}
		_reward = 0


func _record_action(action: Action) -> void:
	_record.add_action(action)
	_save_progress()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_progress()


func _refresh() -> void:
	if _match == null:
		return
	var state: GameState = _match.get_state()
	var human: PlayerState = state.player(HUMAN_PLAYER)
	var opponent: PlayerState = state.player(AI_PLAYER)
	_update_leader_panel(
		opponent, _enemy_leader_label, _enemy_life_label, _enemy_energy_label,
		_enemy_artwork, _enemy_portrait_initial, _enemy_ability_button,
		state.phase == GameState.Phase.MAIN and state.active_player == AI_PLAYER
	)
	_update_leader_panel(
		human, _own_leader_label, _own_life_label, _energy_label,
		_own_leader_artwork, _own_portrait_initial, _ability_button,
		state.phase == GameState.Phase.MAIN and state.active_player == HUMAN_PLAYER
	)
	_turn_label.text = _turn_text(state)
	# Greyed out when the ability cannot be used now (Energy, already used, no target): no message needed.
	_ability_button.disabled = true
	if state.phase == GameState.Phase.MAIN and state.active_player == HUMAN_PLAYER:
		for action: Action in _match.get_legal_actions(HUMAN_PLAYER):
			if action is UseLeaderAbilityAction:
				_ability_button.disabled = false
				break
	if _ability_button.disabled:
		_selected_ability = false
	# Selected ability (waiting for a target): gold like a primary button; unusable: dimmed.
	_ability_button.theme_type_variation = &"ButtonPrimary" if _selected_ability else &""
	_ability_button.modulate = Color(0.6, 0.6, 0.6) if _ability_button.disabled else Color.WHITE
	_style_ability_texts(_ability_button, _selected_ability)
	_end_turn_button.disabled = state.phase != GameState.Phase.MAIN or state.active_player != HUMAN_PLAYER
	_undo_play_button.visible = _undo_snapshot != null
	if _results_undo_button != null and is_instance_valid(_results_undo_button):
		_results_undo_button.visible = _undo_snapshot != null
	_status_label.text = _status_text(state)
	_fill_board(_enemy_board, opponent.board, false, &"board")
	_fill_board(_own_board, human.board, true, &"board")
	_fill_artifacts(_enemy_artifacts, opponent.artifacts, false)
	_fill_artifacts(_own_artifacts, human.artifacts, true)
	_show_ring(_enemy_artifacts, AI_PLAYER)
	_show_ring(_own_artifacts, HUMAN_PLAYER)
	_fill_hand(human.hand)
	_update_selection_feedback()
	_apply_highlights()
	_log_label.text = "\n".join(_log_lines.slice(maxi(0, _log_lines.size() - 3)))
	if state.phase == GameState.Phase.REDRAW and state.redraw_player == HUMAN_PLAYER:
		_show_redraw_overlay()
	elif _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
		_overlay = null
	if state.phase == GameState.Phase.GAME_OVER:
		_show_results_after_fx()


## Turn number of the active player (each player counts their own turns, like the Götterdämmerung rule).
## The countdown appears 3 turns before the Götterdämmerung, then the clock stays shown once it burns.
func _turn_text(state: GameState) -> String:
	var turn: int = maxi(state.player(state.active_player).turns_taken, 1)
	var text: String = "%s %d" % [tr("UI_TURN"), turn]
	var remaining: int = Match.DOOM_START_TURN - turn
	if remaining <= 0:
		text += "  ·  %s" % tr("UI_DOOM_TITLE")
	elif remaining <= 3:
		text += "  ·  %s %d" % [tr("UI_DOOM_IN"), remaining]
	return text


func _status_text(state: GameState) -> String:
	if state.phase == GameState.Phase.REDRAW:
		return tr("UI_CHOOSE_REDRAW") if state.redraw_player == HUMAN_PLAYER else tr("UI_OPPONENT_REDRAW")
	if state.phase == GameState.Phase.GAME_OVER:
		return tr("UI_VICTORY") if state.winner == HUMAN_PLAYER else (tr("UI_DRAW") if state.winner < 0 else tr("UI_DEFEAT"))
	# Turn state only: the borders (gold = can attack, red = target) show what to tap.
	return tr("UI_OPPONENT_TURN") if state.active_player != HUMAN_PLAYER else tr("UI_YOUR_TURN")


## Valid targets of the selected attacker, of the selected or dragged hand card, or of the Leader ability.
func _current_targets() -> Dictionary:
	var targets: Dictionary = {"units": {}, "enemy_leader": false, "own_leader": false}
	var attacker_uid: int = _selected_attacker_uid
	var hand_uid: int = _selected_hand_uid
	if not _drag_source.is_empty():
		attacker_uid = -1
		hand_uid = int(_drag_source["uid"])
	if attacker_uid < 0 and hand_uid < 0 and not _selected_ability:
		return targets
	for action: Action in _match.get_legal_actions(HUMAN_PLAYER):
		var target_uid: int = -1
		var target_player: int = -1
		if action is AttackAction and (action as AttackAction).attacker_uid == attacker_uid:
			target_uid = (action as AttackAction).target_uid
			target_player = (action as AttackAction).target_player
		elif action is PlayCardAction and (action as PlayCardAction).card_uid == hand_uid:
			target_uid = (action as PlayCardAction).target_uid
			target_player = (action as PlayCardAction).target_player
		elif action is UseLeaderAbilityAction and _selected_ability and _drag_source.is_empty():
			target_uid = (action as UseLeaderAbilityAction).target_uid
			target_player = (action as UseLeaderAbilityAction).target_player
		else:
			continue
		if target_uid >= 0:
			(targets["units"] as Dictionary)[target_uid] = true
		elif target_player == AI_PLAYER:
			targets["enemy_leader"] = true
		elif target_player == HUMAN_PLAYER:
			targets["own_leader"] = true
	return targets


## Gold border on units ready to attack, red on valid enemy targets, green on valid own targets (a buff
## on your units, your Leader to heal), dimmed units that cannot attack.
func _apply_highlights() -> void:
	var state: GameState = _match.get_state()
	var my_main_phase: bool = state.phase == GameState.Phase.MAIN and state.active_player == HUMAN_PLAYER
	var targets: Dictionary = _current_targets()
	var choosing: bool = _selected_attacker_uid >= 0 or _selected_hand_uid >= 0 or _selected_ability or not _drag_source.is_empty()
	for row: HFlowContainer in [_own_board, _enemy_board]:
		for child: Node in row.get_children():
			var view: CardView = child as CardView
			if view == null or view.card_instance == null:
				continue
			var uid: int = view.card_instance.uid
			var is_own: bool = row == _own_board
			var ready: bool = is_own and my_main_phase and _match.attack_block_reason(HUMAN_PLAYER, uid) == &""
			if (targets["units"] as Dictionary).has(uid):
				view.set_highlight(&"friendly_target" if is_own else &"target")
			elif ready and not choosing:
				view.set_highlight(&"ready")
			else:
				view.set_highlight(&"")
			if is_own:
				view.set_selected(uid == _selected_attacker_uid)
				view.modulate = Color.WHITE if ready or not my_main_phase else Color(0.68, 0.68, 0.68)
			else:
				view.modulate = Color.WHITE
			# Invisible (Tarnhelm) units are drawn see-through on both sides until they attack.
			if view.card_instance.is_hidden():
				view.modulate.a = HIDDEN_ALPHA
	_set_panel_border(_enemy_leader_panel, Palette.LIFE if targets["enemy_leader"] else Palette.BORDER, targets["enemy_leader"])
	_set_panel_border(_own_leader_panel, Palette.HEAL if targets["own_leader"] else Palette.ACCENT, targets["own_leader"])


func _set_panel_border(panel: PanelContainer, color: Color, emphasised: bool) -> void:
	var style: StyleBoxFlat = panel.get_theme_stylebox("panel") as StyleBoxFlat
	if style == null:
		return
	style.border_color = color
	style.set_border_width_all(maxi(1, roundi((5 if emphasised else 2) * _ui_scale)))


func _fill_board(row: HFlowContainer, zone: Zone, is_human: bool, zone_name: StringName) -> void:
	for child: Node in row.get_children():
		row.remove_child(child)
		child.queue_free()
	for instance: CardInstance in zone.cards:
		row.add_child(_board_card(instance, is_human, zone_name, Vector2(170, 200) * _board_card_scale))


## Artifacts in the column's slots, in play order; a slot is added beyond ARTIFACT_SLOTS when the Ring
## or a limit-exempt artifact makes more, and removed again when they leave.
func _fill_artifacts(column: VBoxContainer, zone: Zone, is_human: bool) -> void:
	var slots: Array[Panel] = []
	for child: Node in column.get_children():
		if child is Panel:
			slots.append(child as Panel)
	# The Ring, held by this side, takes the slot after the artifacts (_show_ring()).
	var holds_ring: bool = _match.get_state().ring_holder == (HUMAN_PLAYER if is_human else AI_PLAYER)
	var wanted: int = maxi(ARTIFACT_SLOTS, zone.size() + (1 if holds_ring else 0))
	while slots.size() < wanted:
		var slot: Panel = _artifact_slot(slots.size())
		column.add_child(slot)
		slots.append(slot)
	while slots.size() > wanted:
		var extra: Panel = slots.pop_back()
		column.remove_child(extra)
		extra.queue_free()
	for slot: Panel in slots:
		for child: Node in slot.get_children():
			slot.remove_child(child)
			child.queue_free()
	for index: int in zone.cards.size():
		var view: CardView = _board_card(zone.cards[index], is_human, &"artifact", _artifact_card_size())
		slots[index].add_child(view)


## The Ring in its holder's artifact column, in the slot after the artifacts: dark-gold frame, the ring,
## and the curse its holder will lose at the end of their turn. A tap explains it (bonus and curse).
func _show_ring(column: VBoxContainer, player_id: int) -> void:
	var state: GameState = _match.get_state()
	if state.ring_holder != player_id:
		return
	var slots: Array[Panel] = []
	for child: Node in column.get_children():
		if child is Panel:
			slots.append(child as Panel)
	var slot: Panel = slots[mini(state.player(player_id).artifacts.size(), slots.size() - 1)]
	var tile := Button.new()
	tile.name = "RingTile"
	tile.focus_mode = Control.FOCUS_NONE
	tile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.SURFACE
	style.border_color = CardPalette.RING["frame"]
	style.set_border_width_all(maxi(2, roundi(3 * _ui_scale)))
	style.set_corner_radius_all(roundi(8 * _ui_scale))
	for state_name: String in ["normal", "hover", "pressed", "focus"]:
		tile.add_theme_stylebox_override(state_name, style)
	slot.add_child(tile)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 0)
	tile.add_child(box)
	var icon := TextureRect.new()
	icon.texture = _icon("ring")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2.ONE * roundi(42 * _ui_scale)
	icon.modulate = CardPalette.RING["trim"]
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(icon)
	var name_label: Label = _label("UI_RING", 13, CardPalette.RING["trim"])
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(name_label)
	# At the start of the holder's turn: the Energy it gives (blue), the Life its curse takes (red).
	var effects := HBoxContainer.new()
	effects.alignment = BoxContainer.ALIGNMENT_CENTER
	effects.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effects.add_theme_constant_override("separation", roundi(3 * _ui_scale))
	box.add_child(effects)
	var bonus: Label = _label("", 14, Palette.ENERGY)
	bonus.name = "RingBonus"
	bonus.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	bonus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bonus.text = "+%d" % ring_bonus_energy()
	effects.add_child(bonus)
	var gap := Control.new()
	gap.custom_minimum_size.x = roundi(6 * _ui_scale)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effects.add_child(gap)
	var curse: Label = _label("", 14, Palette.LIFE)
	curse.name = "RingCurse"
	curse.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	curse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curse.text = "-%d" % next_ring_curse()
	effects.add_child(curse)
	tile.pressed.connect(show_ring_info)


## The Energy the Ring gives its holder at the start of their turn: 2 with Alberich in play, else 1.
func ring_bonus_energy() -> int:
	var state: GameState = _match.get_state()
	return 2 if state.ring_holder >= 0 and Match.controls_alberich(state.player(state.ring_holder)) else 1


## The Life the holder will lose at the start of their next turn: turns held + 1, at most 3.
func next_ring_curse() -> int:
	return mini(_match.get_state().ring_turns_held + 1, Match.RING_MAX_CURSE)


## What the Ring does now: its holder, the bonus at the start of their turn (full with Alberich), the
## curse at the end of it. Closed by a tap.
func show_ring_info() -> void:
	var state: GameState = _match.get_state()
	if state.ring_holder < 0:
		return
	var overlay := ColorRect.new()
	overlay.name = "RingInfo"
	overlay.color = Color(Palette.BG, 0.9)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.add_child(overlay)
	overlay.gui_input.connect(func(event: InputEvent) -> void:
		if (event is InputEventMouseButton or event is InputEventScreenTouch) and not event.is_pressed():
			overlay.queue_free())
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)
	var panel: PanelContainer = _framed_panel(Palette.SURFACE, CardPalette.RING["trim"])
	panel.custom_minimum_size.x = roundi(640 * _ui_scale)
	(panel.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(roundi(28 * _ui_scale))
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", roundi(14 * _ui_scale))
	panel.add_child(content)
	var icon := TextureRect.new()
	icon.texture = _icon("ring")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2.ONE * roundi(90 * _ui_scale)
	icon.modulate = CardPalette.RING["trim"]
	content.add_child(icon)
	var title: Label = _label("UI_RING", 28, CardPalette.RING["trim"])
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(title)
	var full: bool = Match.controls_alberich(state.player(state.ring_holder))
	var lines: Array[String] = [
		tr("UI_RING_HOLDER").format({"player": tr("LEADER_%s_NAME" % String(state.player(state.ring_holder).leader.id).to_upper())}),
		tr("UI_RING_BONUS_FULL" if full else "UI_RING_BONUS"),
		tr("UI_RING_CURSE").format({"amount": next_ring_curse()}),
	]
	for line: String in lines:
		var label: Label = _label("", 20, Palette.TEXT)
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = roundi(580 * _ui_scale)
		label.text = line
		content.add_child(label)


## A board or artifact card: never dragged (attacks are tap-tap only, unit then target); a tap selects it.
func _board_card(instance: CardInstance, is_human: bool, zone_name: StringName, card_size: Vector2) -> CardView:
	var view: CardView = _card_view(
		instance,
		false,
		HUMAN_PLAYER if is_human else AI_PLAYER,
		"board",
		_match.get_state().phase != GameState.Phase.GAME_OVER
	)
	view.custom_minimum_size = card_size
	view.pressed.connect(_on_board_card_pressed.bind(instance.uid, is_human, zone_name, view))
	return view


func _fill_hand(hand: Zone) -> void:
	# The dragged view is about to be freed and will never report its release: drop the drag.
	if _drag_source.get("kind", "") == "hand":
		_cancel_drag()
	# Detach old views right away: queue_free alone keeps them counted (and laid out) until the end of the frame.
	for child: Node in _own_hand.get_children():
		_own_hand.remove_child(child)
		child.queue_free()
	var state: GameState = _match.get_state()
	var my_main_phase: bool = state.phase == GameState.Phase.MAIN and state.active_player == HUMAN_PLAYER
	for instance: CardInstance in hand.cards:
		var zoom_allowed: bool = state.phase != GameState.Phase.REDRAW and state.phase != GameState.Phase.GAME_OVER
		# Unplayable cards are greyed out and cannot be dragged; the zoom popup tells why.
		# Outside the own turn nothing can be dragged (the AI turn rebuilds the hand mid-drag).
		var blocked: bool = my_main_phase and _match.play_block_reason(HUMAN_PLAYER, instance.uid) != &""
		var view: CardView = _card_view(instance, my_main_phase and not blocked, -1, "hand", zoom_allowed)
		view.set_selected(instance.uid == _selected_hand_uid)
		if blocked:
			view.modulate = Color(0.55, 0.55, 0.55)
		if instance.uid == _selected_hand_uid:
			view.z_index = 1
		view.pressed.connect(_on_hand_card_pressed.bind(instance.uid, view))
		_own_hand.add_child(view)
	if hand.cards.is_empty():
		_own_hand.add_child(_label("UI_NO_CARDS", 16, Palette.TEXT_MUTED))
	_fit_hand()


## Fits the whole hand in the available width: cards overlap instead of scrolling.
func _fit_hand() -> void:
	var count: int = _own_hand.get_child_count()
	var card_width: float = CardView.CARD_SIZE.x * _ui_scale
	# The hand area always spans the layout width; the hand row itself shrinks with its separation.
	var hand_area: Control = _own_hand.get_parent() as Control
	var available: float = hand_area.size.x if hand_area != null and hand_area.size.x > 0.0 else get_viewport().get_visible_rect().size.x - 48.0 * _ui_scale
	var separation: float = 12.0 * _ui_scale
	if count > 1 and count * card_width + (count - 1) * separation > available:
		separation = (available - count * card_width) / float(count - 1)
	_own_hand.add_theme_constant_override("separation", floori(separation))


func _card_view(
	instance: CardInstance,
	draggable: bool = false,
	drop_player: int = -1,
	drag_kind: String = "hand",
	zoom_allowed: bool = true
) -> CardView:
	var view: CardView = CARD_VIEW_SCRIPT.new()
	view.set_card(instance.data, instance, draggable, drop_player, drag_kind, zoom_allowed)
	view.set_view_scale(_ui_scale)
	view.zoom_requested.connect(_show_card_zoom.bind(view))
	view.drop_requested.connect(_on_card_drop)
	view.drag_started.connect(_on_card_drag_started)
	view.drag_moved.connect(_on_card_drag_moved)
	view.drag_released.connect(_on_card_drag_released)
	return view


func _show_card_zoom(data: CardData, instance: CardInstance, source: CardView) -> void:
	if _zoom_overlay != null and is_instance_valid(_zoom_overlay):
		return
	_zoom_source = source
	for node: Node in get_tree().get_nodes_in_group("duel_card_views"):
		if node is CardView:
			(node as CardView).set_zoom_blocked(true)
	_zoom_overlay = ColorRect.new()
	_zoom_overlay.name = "CardZoomOverlay"
	_zoom_overlay.color = Color(Palette.BG, 0.88)
	_zoom_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_zoom_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_zoom_overlay.gui_input.connect(_on_zoom_overlay_input)
	_modal_layer.add_child(_zoom_overlay)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_zoom_overlay.add_child(center)
	# The card drawn as on the board and in the hand (current stats, Relic badge), only larger, its rarity
	# at the top right above it; rules, the trait legend and the duel's lines (why it cannot be played or attack, the Relic carried) are below it.
	var view := CardView.new()
	view.name = "ZoomedCard"
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.set_view_scale(ZOOM_CARD_SCALE)
	view.set_card(data, instance, false, -1, "hand", false, false)
	var content: VBoxContainer = VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 18)
	content.custom_minimum_size.x = view.custom_minimum_size.x
	center.add_child(content)
	content.add_child(CardView.rarity_label(data, 20))
	content.add_child(view)
	var rules: String = CardView.rules_without_traits(data, instance)
	if not rules.is_empty():
		var rules_label: Label = _label(rules, 22, Palette.TEXT)
		rules_label.name = "RulesText"
		rules_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		rules_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rules_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(rules_label)
	# The legend: each trait's icon (its name under it) and what it does.
	content.add_child(CardView.trait_legend(data, instance, view.custom_minimum_size.x, 22))
	if instance != null and _match.get_state().player(HUMAN_PLAYER).hand.find(instance.uid) != null:
		var reason: StringName = _match.play_block_reason(HUMAN_PLAYER, instance.uid)
		if reason != &"" and reason != &"not_your_turn":
			var blocked_label: Label = _label(_block_reason_text(reason, instance.uid), 20, Palette.LIFE)
			blocked_label.name = "BlockedReason"
			blocked_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			blocked_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			content.add_child(blocked_label)
	var on_own_board: bool = instance != null and _match.get_state().player(HUMAN_PLAYER).board.find(instance.uid) != null
	if on_own_board and _match.get_state().active_player == HUMAN_PLAYER:
		var attack_reason: StringName = _match.attack_block_reason(HUMAN_PLAYER, instance.uid)
		if attack_reason != &"" and attack_reason != &"not_your_turn":
			var attack_label: Label = _label("UI_ATTACK_BLOCKED_%s" % String(attack_reason).to_upper(), 20, Palette.LIFE)
			attack_label.name = "BlockedReason"
			attack_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			attack_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			content.add_child(attack_label)
	if instance != null and instance.relic != null:
		content.add_child(_relic_info(instance.relic.data))
	var close: Button = _button("UI_CLOSE", 300)
	close.name = "CloseZoomButton"
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(_close_card_zoom)
	content.add_child(close)


## In a bearer's zoom: "Carries: Nothung (+3/+0)" with the Relic icon, then the Relic's rules text.
func _relic_info(relic: CardData) -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.name = "RelicInfo"
	box.add_theme_constant_override("separation", 6)
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	const RELIC_ICON: String = "res://ui/icons/type_relic.svg"
	if ResourceLoader.exists(RELIC_ICON):
		var icon: TextureRect = TextureRect.new()
		icon.texture = load(RELIC_ICON) as Texture2D
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(30, 30)
		icon.modulate = Palette.ACCENT
		row.add_child(icon)
	var bonus: String = "%+d/%+d" % [relic.relic_attack_bonus, relic.relic_health_bonus]
	var title: Label = _label(tr("UI_CARRIES_RELIC") % [tr("CARD_%s_NAME" % String(relic.id).to_upper()), bonus], 22, Palette.ACCENT)
	title.name = "RelicTitle"
	row.add_child(title)
	var rules: String = tr("CARD_%s_RULES" % String(relic.id).to_upper())
	if not rules.begins_with("CARD_"):
		var rules_label: Label = _label(rules, 18, Palette.TEXT_MUTED)
		rules_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rules_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(rules_label)
	return box


func _on_zoom_overlay_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_close_card_zoom()
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		_close_card_zoom()


func _close_card_zoom() -> void:
	if _zoom_overlay == null or not is_instance_valid(_zoom_overlay):
		return
	_zoom_overlay.queue_free()
	_zoom_overlay = null
	if is_instance_valid(_zoom_source):
		_zoom_source.consume_long_press()
	_zoom_source = null
	for node: Node in get_tree().get_nodes_in_group("duel_card_views"):
		if node is CardView:
			(node as CardView).set_zoom_blocked(false)


## Opening hand: the cards drawn, New hand (redraws the whole hand) and Keep this hand.
## `fade_in`: the cards of a new hand appear with a short fade.
func _show_redraw_overlay(fade_in: bool = false) -> void:
	if _overlay != null and is_instance_valid(_overlay):
		return
	_overlay = ColorRect.new()
	_overlay.name = "ModalOverlay"
	_overlay.color = Color(Palette.BG, 0.96)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.add_child(_overlay)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	# Near full-screen panel; cards in a grid sized to fit, so the popup never needs scrolling.
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var panel: PanelContainer = _framed_panel(Palette.SURFACE, Palette.ACCENT)
	panel.name = "RedrawPanel"
	panel.custom_minimum_size = Vector2(viewport_size.x - 60.0 * _ui_scale, 0.0)
	center.add_child(panel)
	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", roundi(18 * _ui_scale))
	panel.add_child(content)
	# Back (top left): the match has not started yet, leaving it costs nothing.
	var heading := HBoxContainer.new()
	content.add_child(heading)
	var back: Button = _button("UI_BACK", 150)
	back.name = "RedrawBackButton"
	back.pressed.connect(leave_before_start)
	heading.add_child(back)
	var title: Label = _label("UI_REDRAW_TITLE", 28, Palette.ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	# As wide as Back, so the title stays centred.
	var balance := Control.new()
	balance.custom_minimum_size.x = back.custom_minimum_size.x
	heading.add_child(balance)
	var prompt: Label = _label("UI_REDRAW_PROMPT", 18, Palette.TEXT_MUTED)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(prompt)

	# Same card size as in the hand, on two centred rows: 2 + 2 for four cards, 3 + 2 for five.
	var separation: float = 16.0 * _ui_scale
	var hand: Array[CardInstance] = _match.get_state().player(HUMAN_PLAYER).hand.cards
	var cards: VBoxContainer = VBoxContainer.new()
	cards.name = "RedrawCards"
	cards.add_theme_constant_override("separation", roundi(separation))
	content.add_child(cards)
	var first_row: int = ceili(hand.size() / 2.0)
	var row: HBoxContainer = null
	# The hand is only shown (long press still zooms): New hand redraws all of it, as often as wanted.
	for index: int in hand.size():
		if index == 0 or index == first_row:
			row = HBoxContainer.new()
			row.name = "RedrawRow%d" % cards.get_child_count()
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			row.add_theme_constant_override("separation", roundi(separation))
			cards.add_child(row)
		var view: CardView = _card_view(hand[index])
		row.add_child(view)
		if fade_in and Settings.animation_speed > 0.0:
			view.modulate.a = 0.0
			create_tween().tween_property(view, "modulate:a", 1.0, 0.3 / Settings.animation_speed)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", roundi(20 * _ui_scale))
	content.add_child(buttons)
	var refresh: Button = _button("UI_REDRAW_REFRESH", 320)
	refresh.name = "RefreshHandButton"
	_set_button_icon(refresh, "refresh", Palette.TEXT)
	refresh.pressed.connect(_refresh_hand)
	buttons.add_child(refresh)
	var keep: Button = _button("UI_REDRAW_CONFIRM", 360)
	keep.name = "KeepHandButton"
	keep.theme_type_variation = &"ButtonPrimary"
	keep.pressed.connect(_confirm_redraw)
	buttons.add_child(keep)


## New hand: the whole hand goes back and is drawn again (as many times as wanted), shown at once.
func _refresh_hand() -> void:
	var action := RefreshHandAction.new(HUMAN_PLAYER)
	_pending_events.clear()
	if not _match.apply(action):
		return
	_record_action(action)
	_pending_events.clear()
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
		_overlay = null
	_show_redraw_overlay(true)
	# The hand behind the overlay follows.
	_refresh()


## Keeps the hand shown: the player's redraw ends.
func _confirm_redraw() -> void:
	var empty: Array[int] = []
	var action: RedrawAction = RedrawAction.new(HUMAN_PLAYER, empty)
	_pending_events.clear()
	if _match.apply(action):
		_record_action(action)
		_play_fx(action)
		_continue_ai()


func _on_hand_card_pressed(uid: int, view: CardView) -> void:
	if view.consume_drag():
		return
	if view.consume_long_press():
		return
	if _match.get_state().phase != GameState.Phase.MAIN or _match.get_state().active_player != HUMAN_PLAYER:
		return
	# Unplayable (greyed) cards ignore taps; the zoom popup tells why.
	if _match.play_block_reason(HUMAN_PLAYER, uid) != &"":
		return
	# Tap-tap: the first tap only selects; tapping the same card again cancels.
	if _selected_hand_uid == uid:
		_clear_selection()
		_refresh()
		return
	_selected_hand_uid = uid
	_selected_attacker_uid = -1
	_selected_ability = false
	_refresh()


## Tap on the own play area: plays the selected untargeted card.
func _on_own_zone_input(event: InputEvent) -> void:
	var released: bool = (
		(event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and not event.is_pressed())
		or (event is InputEventScreenTouch and not event.is_pressed())
	)
	if not released or _selected_hand_uid < 0:
		return
	var play: PlayCardAction = _find_play_action(_selected_hand_uid, -1, -1)
	if play != null:
		_apply_action(play)


func _clear_selection() -> void:
	_selected_hand_uid = -1
	_selected_attacker_uid = -1
	_selected_ability = false


## Status text and play-zone highlight for the selected hand card.
func _update_selection_feedback() -> void:
	var state: GameState = _match.get_state()
	var zone_play: bool = false
	if _selected_hand_uid >= 0 and state.player(HUMAN_PLAYER).hand.find(_selected_hand_uid) != null:
		zone_play = _find_play_action(_selected_hand_uid, -1, -1) != null
	elif _selected_hand_uid >= 0:
		_selected_hand_uid = -1
	if _drag_preview != null:
		return
	_drop_hint.visible = zone_play
	if zone_play:
		var target_rect: Rect2 = _own_drop_rect()
		_drop_hint.position = target_rect.position
		_drop_hint.size = target_rect.size


func _block_reason_text(reason: StringName, uid: int) -> String:
	var player: PlayerState = _match.get_state().player(HUMAN_PLAYER)
	var card: CardInstance = player.hand.find(uid)
	return tr("UI_BLOCKED_%s" % String(reason).to_upper()).format({
		"cost": card.data.cost if card != null else 0,
		"energy": player.energy,
	})


func _on_board_card_pressed(uid: int, is_human: bool, zone_name: StringName, view: CardView) -> void:
	if view.consume_drag():
		return
	if view.consume_long_press():
		return
	if _match.get_state().phase != GameState.Phase.MAIN or _match.get_state().active_player != HUMAN_PLAYER:
		return
	if is_human and _selected_hand_uid >= 0 and _find_play_action(_selected_hand_uid, uid) == null:
		# The tap lands inside the own play area: an untargeted card is played there.
		var zone_play: PlayCardAction = _find_play_action(_selected_hand_uid, -1, -1)
		if zone_play != null:
			_apply_action(zone_play)
			return
	if zone_name == &"board":
		if _selected_hand_uid >= 0:
			var play: PlayCardAction = _find_play_action(_selected_hand_uid, uid)
			if play != null:
				_apply_action(play)
				return
		if _selected_ability:
			var ability: UseLeaderAbilityAction = _find_ability_action(uid)
			if ability != null:
				_apply_action(ability)
				return
		if not is_human and _selected_attacker_uid >= 0:
			var attack: AttackAction = _find_attack_action(_selected_attacker_uid, uid, -1)
			if attack != null:
				_apply_action(attack)
				return
		if is_human:
			if _selected_attacker_uid == uid:
				_clear_selection()
				_refresh()
				return
			var reason: StringName = _match.attack_block_reason(HUMAN_PLAYER, uid)
			if reason != &"":
				# Dimmed units cannot be selected; the zoom popup tells why.
				_clear_selection()
				_refresh()
				return
			_selected_attacker_uid = uid
			_selected_hand_uid = -1
			_selected_ability = false
			_refresh()


func _on_enemy_leader_pressed() -> void:
	if _selected_hand_uid >= 0:
		var play: PlayCardAction = _find_play_action(_selected_hand_uid, -1, AI_PLAYER)
		if play != null:
			_apply_action(play)
			return
	if _selected_ability:
		var ability: UseLeaderAbilityAction = _find_ability_action(-1, AI_PLAYER)
		if ability != null:
			_apply_action(ability)
			return
	if _selected_attacker_uid >= 0:
		var attack: AttackAction = _find_attack_action(_selected_attacker_uid, -1, AI_PLAYER)
		if attack != null:
			_apply_action(attack)


func _on_card_drop(data: Dictionary, target_uid: int, target_player: int) -> void:
	var action: Action = _find_drop_action(data, target_uid, target_player)
	if action != null:
			_apply_action(action)


func _on_card_drag_started(data: Dictionary) -> void:
	var source: CardView
	for node: Node in get_tree().get_nodes_in_group("duel_card_views"):
		if node is CardView:
			var view: CardView = node as CardView
			if view.card_instance != null and view.card_instance.uid == int(data.get("uid", -1)):
				source = view
				break
	if source == null:
		push_error("Cannot display a drag preview: the source card view was not found.")
		return
	_drag_source = data.duplicate()
	# The "drop here to play" zone only makes sense for a hand card played without a target;
	# targeted cards get their valid targets outlined in red instead.
	var zone_play: bool = (
		data.get("kind", "") == "hand"
		and _find_play_action(int(data.get("uid", -1)), -1, -1) != null
	)
	var target_rect: Rect2 = _own_drop_rect()
	_drop_hint.position = target_rect.position
	_drop_hint.size = target_rect.size
	_drop_hint.visible = zone_play
	_apply_highlights()
	_show_drag_preview(source, get_viewport().get_mouse_position())


func _on_card_drag_moved(_data: Dictionary, position: Vector2) -> void:
	if _drag_preview != null:
		_drag_preview.position = position - _drag_preview.size * 0.5


func _cancel_drag() -> void:
	_drop_hint.visible = false
	_hide_drag_preview()
	_drag_source = {}


func _on_card_drag_released(data: Dictionary, position: Vector2) -> void:
	_drop_hint.visible = false
	_hide_drag_preview()
	_drag_source = {}
	_apply_highlights()
	if _enemy_leader_button.get_global_rect().has_point(position) or _enemy_leader_figure.get_global_rect().has_point(position):
		_on_card_drop(data, -1, AI_PLAYER)
		return
	if _own_leader_button.get_global_rect().has_point(position) or _own_leader_figure.get_global_rect().has_point(position):
		_on_card_drop(data, -1, HUMAN_PLAYER)
		return
	for node: Node in get_tree().get_nodes_in_group("duel_card_views"):
		if not node is CardView:
			continue
		var target: CardView = node as CardView
		if (
			target.card_instance != null
			and target._drop_player >= 0
			and target.get_global_rect().has_point(position)
		):
			var action: Action = _find_drop_action(
				data,
				target.card_instance.uid,
				target._drop_player
			)
			if action != null:
				_apply_action(action)
				return
	if _own_drop_rect().has_point(position):
		var action: Action = _find_drop_action(data, -1, -1)
		if action != null:
			_apply_action(action)


func _can_drop_on_leader(_at_position: Vector2, data: Variant, player_id: int) -> bool:
	return data is Dictionary and _find_drop_action(data as Dictionary, -1, player_id) != null


func _drop_on_leader(_at_position: Vector2, data: Variant, player_id: int) -> void:
	if data is Dictionary:
			_on_card_drop(data as Dictionary, -1, player_id)


func _can_drop_on_own_board(_at_position: Vector2, data: Variant) -> bool:
	if not data is Dictionary or (data as Dictionary).get("kind", "") != "hand":
			return false
	return _find_drop_action(data as Dictionary, -1, -1) != null


func _drop_on_own_board(_at_position: Vector2, data: Variant) -> void:
	if _can_drop_on_own_board(_at_position, data):
			_on_card_drop(data as Dictionary, -1, -1)


func _find_drop_action(data: Dictionary, target_uid: int, target_player: int) -> Action:
	if _match == null or _match.get_state().phase != GameState.Phase.MAIN:
			return null
	if _match.get_state().active_player != HUMAN_PLAYER:
			return null
	# Only hand cards are dragged; attacks are tap-tap only.
	if String(data.get("kind", "")) != "hand":
		return null
	# A unit target is identified by its uid alone: the engine's actions then have no target player.
	if target_uid >= 0:
		target_player = -1
	return _find_play_action(int(data.get("uid", -1)), target_uid, target_player)


func _on_own_leader_pressed() -> void:
	if _selected_hand_uid >= 0:
		var play: PlayCardAction = _find_play_action(_selected_hand_uid, -1, HUMAN_PLAYER)
		if play != null:
			_apply_action(play)
			return
	if _selected_ability:
		var ability: UseLeaderAbilityAction = _find_ability_action(-1, HUMAN_PLAYER)
		if ability != null:
			_apply_action(ability)


func _on_ability_pressed() -> void:
	var selected: UseLeaderAbilityAction
	for action: Action in _match.get_legal_actions(HUMAN_PLAYER):
		if action is UseLeaderAbilityAction:
			selected = action as UseLeaderAbilityAction
			break
	if selected == null:
		return
	# Tap-tap like cards: a second tap on the selected ability cancels it.
	if _selected_ability:
		_clear_selection()
		_refresh()
		return
	if selected.target_uid >= 0:
		_selected_hand_uid = -1
		_selected_attacker_uid = -1
		_selected_ability = true
		_refresh()
	else:
		_apply_action(selected)


func _on_end_turn_pressed() -> void:
	_apply_action(EndTurnAction.new(HUMAN_PLAYER))
	_continue_ai()


func _on_undo_play_pressed() -> void:
	if _undo_snapshot == null:
		return
	if _match.state_hash() != _undo_state_hash:
		_clear_undo()
		_refresh()
		return
	_pending_events.clear()
	if not MatchRecord.undo_play(_match, _undo_snapshot, _undo_card_uid):
		_clear_undo()
		_refresh()
		return
	_record.add_undo_play(_undo_card_uid)
	_save_progress()
	_log_lines = _undo_log_lines.duplicate()
	_clear_undo()
	_results_shown = false
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
		_overlay = null
	_refresh()


func _clear_undo() -> void:
	_undo_snapshot = null
	_undo_card_uid = -1
	_undo_state_hash = ""
	_undo_log_lines.clear()
	if _undo_play_button != null:
		_undo_play_button.visible = false


func _on_pause_pressed() -> void:
	if _pause_overlay != null and is_instance_valid(_pause_overlay):
		_close_pause()
		return
	_pause_overlay = ColorRect.new()
	_pause_overlay.name = "PauseOverlay"
	_pause_overlay.color = Color(Palette.BG, 0.88)
	_pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.add_child(_pause_overlay)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)
	var panel: PanelContainer = _framed_panel(Palette.SURFACE, Palette.ACCENT)
	panel.name = "PausePanel"
	panel.custom_minimum_size.x = roundi(560 * _ui_scale)
	center.add_child(panel)
	_show_pause_menu(panel)


## Back button: opens or closes the pause panel instead of leaving the match.
func handle_back() -> bool:
	# Before the match starts (choosing the opening hand), Back leaves like the popup's Back button;
	# an open pause menu is closed first.
	var paused: bool = _pause_overlay != null and is_instance_valid(_pause_overlay)
	if _is_choosing_opening_hand() and not paused:
		leave_before_start()
		return true
	_on_pause_pressed()
	return true


func _is_choosing_opening_hand() -> bool:
	var state: GameState = _match.get_state()
	return state.phase == GameState.Phase.REDRAW and state.redraw_player == HUMAN_PLAYER


## Back from the opening hand: the match is dropped (nothing to resume, nothing counted) and the
## previous screen comes back (Quick match, or the main menu after a resume).
func leave_before_start() -> void:
	SaveManager.delete_match()
	left_before_start.emit()
	if not navigates_on_leave:
		return
	if _setup.campaign_stage != null:
		_go_to_main_menu()
	elif not SceneRouter.go_back():
		_go_to_main_menu()


## The pause panel is also the leave confirmation: one line says what leaving does, so **Leave** leaves
## at once (pause, then leave: two taps, never a third).
func _show_pause_menu(panel: PanelContainer) -> void:
	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", roundi(18 * _ui_scale))
	panel.add_child(content)
	var title: Label = _label("UI_PAUSE", 30, Palette.ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(title)
	var resume: Button = _button("UI_RESUME", 420)
	resume.name = "ResumeButton"
	resume.theme_type_variation = &"ButtonPrimary"
	resume.pressed.connect(_close_pause)
	content.add_child(resume)
	var leave: Button = _button("UI_LEAVE", 420)
	leave.name = "LeaveButton"
	leave.add_theme_color_override("font_color", Palette.LIFE)
	leave.pressed.connect(_go_to_main_menu)
	content.add_child(leave)
	var note: Label = _label("UI_LEAVE_NOTE", 18, Palette.TEXT_MUTED)
	note.name = "LeaveNote"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(note)


## Leaving the duel starts over from the main menu (a campaign duel: from the campaign screen, over the
## main menu): no way "back" into a finished or abandoned match.
func _go_to_main_menu() -> void:
	# Leaving abandons the match: nothing to resume.
	SaveManager.delete_match()
	SceneRouter.clear_history()
	if _setup.campaign_stage != null:
		SceneRouter.go_to_over(CAMPAIGN_SCENE, [MAIN_MENU_SCENE])
	else:
		SceneRouter.go_to(MAIN_MENU_SCENE, false)


func _close_pause() -> void:
	if _pause_overlay != null and is_instance_valid(_pause_overlay):
		_pause_overlay.queue_free()
	_pause_overlay = null


func _find_play_action(card_uid: int, target_uid: int, target_player: int = -1) -> PlayCardAction:
	for action: Action in _match.get_legal_actions(HUMAN_PLAYER):
		if action is PlayCardAction:
			var play: PlayCardAction = action as PlayCardAction
			if play.card_uid == card_uid and play.target_uid == target_uid and play.target_player == target_player:
				return play
	return null


func _find_ability_action(target_uid: int, target_player: int = -1) -> UseLeaderAbilityAction:
	for action: Action in _match.get_legal_actions(HUMAN_PLAYER):
		if action is UseLeaderAbilityAction:
			var ability: UseLeaderAbilityAction = action as UseLeaderAbilityAction
			if ability.target_uid == target_uid and ability.target_player == target_player:
				return ability
	return null


func _find_attack_action(attacker_uid: int, target_uid: int, target_player: int) -> AttackAction:
	for action: Action in _match.get_legal_actions(HUMAN_PLAYER):
		if action is AttackAction:
			var attack: AttackAction = action as AttackAction
			if attack.attacker_uid == attacker_uid and attack.target_uid == target_uid and attack.target_player == target_player:
				return attack
	return null


## The results come once the animations and the last floating text are over, then a pause: the
## damage that ended the match (a start-of-turn artifact, the Ring's curse…) is seen before them. A
## floating text may start a moment after the match ends, so the pause also comes first.
func _show_results_after_fx() -> void:
	if _results_shown or _results_waiting:
		return
	if Settings.animation_speed <= 0.0:
		_show_results()
		return
	_results_waiting = true
	var engine: Match = _match
	var pause: float = RESULTS_PAUSE / Settings.animation_speed
	await get_tree().create_timer(pause).timeout
	while is_instance_valid(_fx) and (_fx.is_busy() or _fx.floats_remaining() > 0.0):
		await get_tree().create_timer(maxf(_fx.floats_remaining(), 0.1)).timeout
	await get_tree().create_timer(pause).timeout
	_results_waiting = false
	if engine != _match or _match.get_state().phase != GameState.Phase.GAME_OVER:
		return
	_show_results()


func _apply_action(action: Action) -> void:
	# Taps are blocked by the FX layer, but drags are read in CardView._input: ignore them while animating.
	if _fx.is_busy():
		return
	var snapshot: GameState
	var previous_log_lines: Array[String] = _log_lines.duplicate()
	if action is PlayCardAction:
		snapshot = _match.get_state().duplicate_state()
	_pending_events.clear()
	var applied: bool = _match.apply(action)
	if not applied:
		_pending_events.clear()
		return
	_record_action(action)
	if action is PlayCardAction:
		_undo_snapshot = snapshot
		_undo_card_uid = (action as PlayCardAction).card_uid
		_undo_state_hash = _match.state_hash()
		_undo_log_lines = previous_log_lines
	else:
		_clear_undo()
	_selected_hand_uid = -1
	_selected_attacker_uid = -1
	_selected_ability = false
	_play_fx(action)


func _continue_ai() -> void:
	if _ai_busy or _match == null or _match.get_state().phase == GameState.Phase.GAME_OVER:
		return
	var state: GameState = _match.get_state()
	if state.phase == GameState.Phase.REDRAW and state.redraw_player == AI_PLAYER:
		_ai_busy = true
		_finish_ai_redraw.call_deferred()
	elif state.phase == GameState.Phase.MAIN and state.active_player == AI_PLAYER:
		_ai_busy = true
		_run_ai_turn.call_deferred()


func _finish_ai_redraw() -> void:
	await _fx_idle()
	var state: GameState = _match.get_state()
	if state.phase != GameState.Phase.REDRAW or state.redraw_player != AI_PLAYER:
		_ai_busy = false
		return
	var engine: Match = _match
	var selected: Dictionary = await _think()
	if engine != _match:
		_ai_busy = false
		_continue_ai()
		return
	var action: Action = Action.from_record(selected)
	_pending_events.clear()
	if action == null or not _match.apply(action):
		push_error("AI returned an invalid redraw action.")
		_ai_busy = false
		return
	_record_action(action)
	await _play_fx(action)
	_ai_busy = false
	_continue_ai()


func _run_ai_turn() -> void:
	await _fx_idle()
	var state: GameState = _match.get_state()
	if state.phase != GameState.Phase.MAIN or state.active_player != AI_PLAYER:
		_ai_busy = false
		return
	var engine: Match = _match
	var selected: Dictionary = await _think()
	# A rematch started meanwhile: that match has its own AI loop.
	if engine != _match:
		_ai_busy = false
		_continue_ai()
		return
	var action: Action = Action.from_record(selected)
	_pending_events.clear()
	if action == null or not _match.apply(action):
		_ai_busy = false
		push_error("AI returned an invalid action.")
		return
	_record_action(action)
	# Still busy while animating, so no second AI loop starts meanwhile.
	await _play_fx(action)
	_ai_busy = false
	if _match.get_state().phase == GameState.Phase.MAIN and _match.get_state().active_player == AI_PLAYER:
		_continue_ai()


## Runs the AI on a worker thread while the short AI pause plays, without blocking the main thread.
func _think() -> Dictionary:
	var job: Dictionary = AIPlayer.prepare(_match, AI_PLAYER, _ai_profile, randi())
	_ai_thread = Thread.new()
	var error: Error = _ai_thread.start(AIPlayer.choose.bind(job))
	if error != OK:
		push_error("Could not start the AI worker: %s" % error_string(error))
		_ai_thread = null
		return EasyAI.choose_action(job["records"])
	await get_tree().create_timer(AI_DELAY).timeout
	while _ai_thread.is_alive():
		await get_tree().process_frame
	var selected: Dictionary = _ai_thread.wait_to_finish()
	_ai_thread = null
	return selected


## Animates the events of the action just applied over the old board, then shows the new state.
## Turn-start heals and draws come after refresh so they appear on the new turn and board.
func _play_fx(action: Action) -> void:
	var events: Array[GameEvent] = _pending_events.duplicate()
	_pending_events.clear()
	if _fx.is_instant() or not is_inside_tree():
		_refresh()
		if _doom_popup_due(events):
			await _show_doom_popup()
		await _show_tutorial_tips()
		return
	_fx.begin()
	# The Leader's power has its own sound, the same for both Leaders.
	if action is UseLeaderAbilityAction:
		AudioManager.play_sfx(&"leader_power")
	for event: GameEvent in events:
		match event.type:
			&"card_played":
				AudioManager.play_sfx(_card_played_sfx(event, events))
				await _fx_spell(event, action)
			&"attack_declared":
				AudioManager.play_sfx(&"attack")
				await _fx_attack(event)
			&"damage_dealt":
				_fx.play_damage(_unit_or_leader_rect(event.target_uid, 1 - event.player), event.amount, _automatic_source_name(event, action))
			&"gotterdammerung_damage":
				# The first time, the explanation comes first; the damage shows once it is closed.
				if _doom_popup_due(events):
					await _show_doom_popup()
				_fx.play_damage(_unit_or_leader_rect(-1, event.player), event.amount, DuelFx.DOOM_CAPTION, true)
			# The Ring's bonus and curse come together: the loss on the left of the Leader, the gain in the middle.
			&"ring_bonus":
				_fx.play_gain(_unit_or_leader_rect(-1, event.player), "+%d" % event.amount, Palette.ENERGY, tr("UI_RING"))
			&"ring_cursed":
				var curse_rect: Rect2 = _unit_or_leader_rect(-1, event.player)
				curse_rect.position.x -= curse_rect.size.x * 0.25
				_fx.play_damage(curse_rect, event.amount, tr("UI_RING"))
			&"unit_destroyed":
				var dead: CardView = _find_view(event.card_uid)
				if dead != null:
					dead.modulate.a = 0.0
					await _fx.play_death(dead.card_data, dead.shown_instance(), dead.get_global_rect())
	_refresh()
	for event: GameEvent in events:
		if event.type == &"health_restored":
			_fx.play_heal(_unit_or_leader_rect(event.target_uid, event.player), event.amount, _automatic_source_name(event, action))
	var drawn: Array[GameEvent] = []
	for event: GameEvent in events:
		if event.type == &"card_drawn":
			drawn.append(event)
	if not drawn.is_empty():
		# Let the containers place the new hand cards first.
		await get_tree().process_frame
		for event: GameEvent in drawn:
			# Only the player's own draws are heard (2026-12-31).
			if event.player == HUMAN_PLAYER:
				AudioManager.play_sfx(&"card_draw")
			await _fx_draw(event)
	_fx.end()
	await _show_tutorial_tips()


## The name of the card whose automatic effect dealt a damage (an artifact at the start of a turn, a
## unit's death…), shown with the damage; "" for an attack, the card just played or the Leader ability.
func _automatic_source_name(event: GameEvent, action: Action) -> String:
	if event.card_uid < 0 or action is AttackAction:
		return ""
	if action is PlayCardAction and (action as PlayCardAction).card_uid == event.card_uid:
		return ""
	var source: CardInstance = _card_anywhere(event.card_uid)
	return tr("CARD_%s_NAME" % String(source.data.id).to_upper()) if source != null else ""


## A card of either player by its uid, wherever it is (board, artifacts, graveyard, a unit's relic…).
func _card_anywhere(uid: int) -> CardInstance:
	for player: PlayerState in _match.get_state().players:
		for zone: Zone in [player.board, player.artifacts, player.graveyard, player.banished, player.hand, player.deck]:
			var found: CardInstance = zone.find(uid)
			if found != null:
				return found
		for unit: CardInstance in player.board.cards:
			if unit.relic != null and unit.relic.uid == uid:
				return unit.relic
	return null


## The first Götterdämmerung damage of the match opens the explanation, unless that damage ended the match.
func _doom_popup_due(events: Array[GameEvent]) -> bool:
	if _doom_explained or _match.get_state().phase == GameState.Phase.GAME_OVER:
		return false
	for event: GameEvent in events:
		if event.type == &"gotterdammerung_damage":
			return true
	return false


## Explains the end-game clock; closed only with its button.
func _show_doom_popup() -> void:
	_doom_explained = true
	var overlay: ColorRect = ColorRect.new()
	overlay.name = "DoomOverlay"
	overlay.color = Color(Palette.BG, 0.88)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.add_child(overlay)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel: PanelContainer = _framed_panel(Palette.SURFACE, Palette.LIFE)
	panel.name = "DoomPanel"
	panel.custom_minimum_size.x = roundi(760 * _ui_scale)
	# More room inside than the board frames.
	(panel.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(roundi(32 * _ui_scale))
	center.add_child(panel)
	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", roundi(18 * _ui_scale))
	panel.add_child(content)
	var title: Label = _label("UI_DOOM_TITLE", 30, Palette.LIFE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(title)
	# Two paragraphs: what happens, then the rule.
	for key: String in ["UI_DOOM_TEXT", "UI_DOOM_RULE"]:
		var text: Label = _label(key, 20, Palette.TEXT)
		text.name = "DoomText" if key == "UI_DOOM_TEXT" else "DoomRule"
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size.x = roundi(696 * _ui_scale)
		content.add_child(text)
	var close: Button = _button("UI_DOOM_CLOSE", 420)
	close.name = "DoomCloseButton"
	close.theme_type_variation = &"ButtonPrimary"
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(close)
	# A tap outside the panel closes it too (taps on the panel itself stop there),
	# but not a tap that was already under way when it opened.
	var opened_at: int = Time.get_ticks_msec()
	overlay.gui_input.connect(func(event: InputEvent) -> void:
		if Time.get_ticks_msec() - opened_at < 400:
			return
		var released: bool = (
			(event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and not event.is_pressed())
			or (event is InputEventScreenTouch and not event.is_pressed())
		)
		if released:
			close.pressed.emit()
	)
	# Counts as a running animation, so the AI waits for it even at instant speed.
	_fx.begin()
	await close.pressed
	overlay.queue_free()
	_fx.end()


## Tutorial: shows every explanation now due, one after the other (TutorialGuide).
func _show_tutorial_tips() -> void:
	if _tutorial == null or not is_inside_tree():
		return
	while _match.get_state().phase != GameState.Phase.GAME_OVER:
		var tip: Dictionary = _tutorial.next_tip(_match.get_state(), HUMAN_PLAYER, _undo_snapshot != null)
		if tip.is_empty():
			return
		_tutorial.mark_seen(tip["id"])
		await _show_tutorial_tip(tip)


## Pauses the duel on one explanation: the rest dimmed, just the part concerned framed by a pulsing
## outline, the panel above or below it with Skip the explanations (small, on the left) and Got it.
## A tip on one part of a card (its cost, Attack… a trait) shows the card enlarged next to it
## (TutorialCard: above a hand card, below an enemy one), the part framed there, the panel beyond it.
## Counts as an animation, so the AI waits.
func _show_tutorial_tip(tip: Dictionary) -> void:
	_fx.begin()
	# Let the containers place new cards first.
	await get_tree().process_frame
	# A card partly under its neighbours (an overlapping hand) is brought to the front meanwhile.
	var raised: CardView = _find_view(int(tip["uid"])) if int(tip["anchor"]) == TutorialGuide.Anchor.CARD else null
	var raised_z: int = raised.z_index if raised != null else 0
	if raised != null:
		raised.z_index = 5
	var hole: Rect2 = _tutorial_anchor_rect(tip)
	var part_of: CardView = raised if raised != null and tip.has("part") and hole.size != Vector2.ZERO else null
	if part_of != null:
		# The card in place gets dimmed like the rest: only its enlarged copy is lit, the part framed there.
		hole = part_of.get_global_rect()
	if hole.size != Vector2.ZERO:
		hole = hole.grow(8.0 * _ui_scale)
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var overlay := Control.new()
	overlay.name = "TutorialOverlay"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.add_child(overlay)
	# Four dimmed bands around the hole (the whole screen without one, or for a card part: its copy
	# is drawn over the dimming).
	var lit: Rect2 = Rect2() if part_of != null else hole
	var bands: Array[Rect2] = [Rect2(Vector2.ZERO, viewport_size)]
	if lit.size != Vector2.ZERO:
		bands = [
			Rect2(0, 0, viewport_size.x, lit.position.y),
			Rect2(0, lit.end.y, viewport_size.x, viewport_size.y - lit.end.y),
			Rect2(0, lit.position.y, lit.position.x, lit.size.y),
			Rect2(lit.end.x, lit.position.y, viewport_size.x - lit.end.x, lit.size.y),
		]
	for band: Rect2 in bands:
		var dim := ColorRect.new()
		dim.color = Color(Palette.BG, 0.82)
		dim.position = band.position
		dim.size = band.size
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.add_child(dim)
	# What the pulsing frame outlines, and what the panel keeps clear of.
	var focus: Rect2 = hole
	var around: Rect2 = hole
	if part_of != null:
		var card := CardView.new()
		card.name = "TutorialCard"
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.set_view_scale(TUTORIAL_CARD_SCALE)
		card.set_card(part_of.card_data, part_of.card_instance, false, -1, "hand", false, false)
		overlay.add_child(card)
		card.size = card.custom_minimum_size
		var gap_card: float = 20.0 * _ui_scale
		var card_y: float = hole.position.y - gap_card - card.size.y
		if hole.get_center().y < viewport_size.y * 0.5:
			card_y = hole.end.y + gap_card
		card.position = Vector2((viewport_size.x - card.size.x) * 0.5, card_y)
		await get_tree().process_frame
		focus = _card_part_rect(card, tip["part"]).grow(6.0 * _ui_scale)
		around = hole.merge(card.get_global_rect())
	if focus.size != Vector2.ZERO:
		var frame := Panel.new()
		frame.name = "TutorialFrame"
		frame.position = focus.position
		frame.size = focus.size
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new()
		style.draw_center = false
		style.border_color = TUTORIAL_FRAME_COLOR
		style.set_border_width_all(maxi(3, roundi(4 * _ui_scale)))
		style.set_corner_radius_all(roundi(10 * _ui_scale))
		style.shadow_color = Color(TUTORIAL_FRAME_COLOR, 0.6)
		style.shadow_size = roundi(10 * _ui_scale)
		frame.add_theme_stylebox_override("panel", style)
		overlay.add_child(frame)
		# Pulses (grows a little and fades) until the tip is closed; the tween goes with the frame.
		frame.pivot_offset = focus.size * 0.5
		var pulse: Tween = frame.create_tween().set_loops()
		pulse.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		pulse.tween_property(frame, "scale", Vector2.ONE * 1.06, 0.55)
		pulse.parallel().tween_property(frame, "modulate:a", 0.45, 0.55)
		pulse.tween_property(frame, "scale", Vector2.ONE, 0.55)
		pulse.parallel().tween_property(frame, "modulate:a", 1.0, 0.55)
	# The panel goes on the side of the screen with more room.
	var below: bool = hole.size == Vector2.ZERO or hole.get_center().y < viewport_size.y * 0.5
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 0)
	overlay.add_child(column)
	var gap: float = 24.0 * _ui_scale
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if hole.size == Vector2.ZERO:
		column.alignment = BoxContainer.ALIGNMENT_CENTER
	elif below:
		spacer.custom_minimum_size.y = around.end.y + gap
		column.add_child(spacer)
	else:
		column.alignment = BoxContainer.ALIGNMENT_END
	var panel: PanelContainer = _framed_panel(Palette.SURFACE, Palette.ACCENT)
	panel.name = "TutorialPanel"
	panel.custom_minimum_size.x = viewport_size.x - 60.0 * _ui_scale
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	(panel.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(roundi(24 * _ui_scale))
	column.add_child(panel)
	if hole.size != Vector2.ZERO and not below:
		spacer.custom_minimum_size.y = viewport_size.y - around.position.y + gap
		column.add_child(spacer)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", roundi(14 * _ui_scale))
	panel.add_child(content)
	var title: Label = _label(TutorialGuide.title_key(tip["id"]), TUTORIAL_TITLE_SIZE, Palette.ACCENT)
	title.name = "TutorialTitle"
	content.add_child(title)
	var text: Label = _label(TutorialGuide.text_key(tip["id"]), TUTORIAL_TEXT_SIZE, Palette.TEXT)
	text.name = "TutorialText"
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = panel.custom_minimum_size.x - 48.0 * _ui_scale
	content.add_child(text)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", roundi(16 * _ui_scale))
	content.add_child(buttons)
	# Skip the explanations: small and plain, on the left; Got it is the main button, on the right.
	var skip: Button = Button.new()
	skip.name = "TutorialSkipButton"
	skip.text = tr("UI_TUTORIAL_SKIP")
	skip.flat = true
	skip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	skip.custom_minimum_size.y = roundi(48 * _ui_scale)
	skip.add_theme_font_size_override("font_size", roundi(14 * _ui_scale))
	for color_name: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		skip.add_theme_color_override(color_name, Palette.TEXT_MUTED)
	buttons.add_child(skip)
	var buttons_gap := Control.new()
	buttons_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buttons.add_child(buttons_gap)
	var next: Button = _button("UI_TUTORIAL_NEXT", 220)
	next.name = "TutorialNextButton"
	next.theme_type_variation = &"ButtonPrimary"
	buttons.add_child(next)
	skip.pressed.connect(func() -> void:
		_tutorial.enabled = false
		next.pressed.emit()
	)
	await next.pressed
	overlay.queue_free()
	if raised != null and is_instance_valid(raised):
		raised.z_index = raised_z
	_fx.end()


## Screen rect of just what a tutorial tip points at (a card or one of its parts, the enemy Leader's
## Life, your Life, your Energy…); empty when it is not shown.
func _tutorial_anchor_rect(tip: Dictionary) -> Rect2:
	var target: Control = null
	match int(tip["anchor"]):
		TutorialGuide.Anchor.CARD:
			var view: CardView = _find_view(int(tip["uid"]))
			if view != null and tip.has("part"):
				var part: Rect2 = _card_part_rect(view, tip["part"])
				if part.size != Vector2.ZERO:
					return part
			target = view
		TutorialGuide.Anchor.ENEMY_LIFE:
			target = _enemy_life_label.get_parent() as Control
		TutorialGuide.Anchor.OWN_LIFE:
			target = _own_life_label.get_parent() as Control
		TutorialGuide.Anchor.OWN_ENERGY:
			target = _energy_label.get_parent() as Control
		TutorialGuide.Anchor.ABILITY:
			target = _ability_button
		TutorialGuide.Anchor.END_TURN:
			target = _end_turn_button
		TutorialGuide.Anchor.UNDO:
			target = _undo_play_button
		TutorialGuide.Anchor.RING:
			target = _own_artifacts.find_child("RingTile", true, false) as Control
			if target == null:
				target = _enemy_artifacts.find_child("RingTile", true, false) as Control
	if target == null or not target.is_visible_in_tree():
		return Rect2()
	return target.get_global_rect()


## One part of a card: its cost, Attack, Health, type (name and icon) or a trait's icon (part = the
## trait id); empty when not shown, e.g. a trait given by a Relic has no icon on the card.
func _card_part_rect(view: CardView, part: StringName) -> Rect2:
	var names: Array[String] = ["KeywordIcon_%s" % part]
	match part:
		&"cost":
			names = ["CostStone"]
		&"attack":
			names = ["AttackStone"]
		&"health":
			names = ["HealthStone"]
		&"type":
			names = ["TypeLabel", "TypeIcon"]
	var rect: Rect2 = Rect2()
	for node_name: String in names:
		var node: Control = view.find_child(node_name, true, false) as Control
		if node == null or not node.is_visible_in_tree():
			continue
		rect = node.get_global_rect() if rect.size == Vector2.ZERO else rect.merge(node.get_global_rect())
	return rect


## The card just played is a spell (it is already in its owner's graveyard).
## A unit, artifact or relic laid down; a spell; a spell that deals damage, nastier.
func _card_played_sfx(event: GameEvent, events: Array[GameEvent]) -> StringName:
	if not _is_spell(event):
		return &"card_play"
	for other: GameEvent in events:
		if other.type == &"damage_dealt" and other.card_uid == event.card_uid:
			return &"spell_attack"
	return &"spell"


func _is_spell(event: GameEvent) -> bool:
	var card: CardInstance = _match.get_state().player(event.player).graveyard.find(event.card_uid)
	return card != null and card.data.type == CardData.Type.SPELL


func _fx_spell(event: GameEvent, action: Action) -> void:
	var play: PlayCardAction = action as PlayCardAction
	var card: CardInstance = _match.get_state().player(event.player).graveyard.find(event.card_uid)
	if play == null or card == null or card.data.type != CardData.Type.SPELL:
		return
	var from: Rect2
	var view: CardView = _find_view(event.card_uid)
	if view != null:
		from = view.get_global_rect()
		view.modulate.a = 0.0
	else:
		# Enemy spells come out of the enemy Leader panel (its hand is hidden).
		var card_size: Vector2 = CardView.CARD_SIZE * _ui_scale
		from = Rect2(_enemy_leader_panel.get_global_rect().get_center() - card_size * 0.5, card_size)
	var target: Rect2 = Rect2()
	if play.target_uid >= 0 or play.target_player >= 0:
		target = _unit_or_leader_rect(play.target_uid, play.target_player)
	await _fx.play_spell(card.data, card, from, target)


func _fx_attack(event: GameEvent) -> void:
	var attacker: CardView = _find_view(event.card_uid)
	if attacker == null:
		return
	var target: Rect2 = _unit_or_leader_rect(event.target_uid, 1 - event.player)
	attacker.modulate.a = 0.0
	await _fx.play_attack(attacker.card_data, attacker.shown_instance(), attacker.get_global_rect(), target)
	# The board may have been rebuilt meanwhile (the view freed): nothing to show again then.
	if is_instance_valid(attacker):
		attacker.modulate.a = 1.0


func _fx_draw(event: GameEvent) -> void:
	if event.player != HUMAN_PLAYER:
		await _fx.play_enemy_draw(_enemy_leader_panel.get_global_rect())
		return
	var view: CardView = _find_view(event.card_uid)
	if view == null:
		return
	var shown: Color = view.modulate
	view.modulate.a = 0.0
	await _fx.play_draw(view.card_data, view.card_instance, view.get_global_rect())
	if is_instance_valid(view):
		view.modulate = shown


func _fx_idle() -> void:
	if _fx.is_busy():
		await _fx.idle


## Card view showing this card uid (hand, boards, artifacts — those sit in the column's slots), or null.
func _find_view(uid: int) -> CardView:
	for row: Control in [_own_hand, _own_board, _enemy_board, _own_artifacts, _enemy_artifacts]:
		for child: Node in row.find_children("*", "CardView", true, false):
			var view: CardView = child as CardView
			if view.card_instance != null and view.card_instance.uid == uid:
				return view
	return null


## Screen rect of a unit (uid >= 0) or else of a Leader panel; empty when neither exists.
func _unit_or_leader_rect(uid: int, player: int) -> Rect2:
	if uid >= 0:
		var view: CardView = _find_view(uid)
		return view.get_global_rect() if view != null else Rect2()
	if player == AI_PLAYER:
		return _enemy_leader_panel.get_global_rect()
	if player == HUMAN_PLAYER:
		return _own_leader_panel.get_global_rect()
	return Rect2()


func _show_results() -> void:
	if _results_shown:
		return
	_results_shown = true
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = ColorRect.new()
	_overlay.name = "ModalOverlay"
	_overlay.color = Color(Palette.BG, 0.94)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.add_child(_overlay)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", 20)
	center.add_child(content)
	var status: Label = _label(_status_text(_match.get_state()), 42, Palette.ACCENT)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# The result, unframed: its icon, then win / lose.
	var heading := VBoxContainer.new()
	heading.name = "ResultHeading"
	heading.add_theme_constant_override("separation", roundi(8 * _ui_scale))
	heading.add_child(_result_icon(_match.get_state().winner))
	# The music fades out under the result; a won or lost duel has its sound, a draw stays silent.
	AudioManager.stop_music()
	if _match.get_state().winner == HUMAN_PLAYER:
		AudioManager.play_sfx(&"victory")
	elif _match.get_state().winner >= 0:
		AudioManager.play_sfx(&"defeat")
	heading.add_child(status)
	# The tutorial won: its frame first, centred above the result.
	if _setup.campaign_stage != null and _setup.campaign_stage.kind == CampaignStageData.Kind.TUTORIAL \
			and _match.get_state().winner == HUMAN_PLAYER:
		content.add_child(_tutorial_done_block())
		var gap := Control.new()
		gap.custom_minimum_size.y = roundi(40 * _ui_scale)
		content.add_child(gap)
	content.add_child(heading)
	# The XP right under it, then the Rhinegold, then the achievements reached.
	_settle_achievements()
	var level_change: Dictionary = _achievements_change.get("level", {})
	if int(level_change.get("xp", 0)) > 0:
		var xp_panel: Control = _result_xp_panel(level_change)
		content.add_child(xp_panel)
		_appear(xp_panel, 0.4)
		_animate_xp_gauge(xp_panel, level_change, 0.4)
	if _reward > 0:
		var reward: Label = _label("", 28, Palette.ACCENT)
		reward.name = "RewardLabel"
		reward.text = tr("UI_REWARD").format({"amount": _reward})
		reward.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(reward)
	var reached: Array = _achievements_change.get("reached", [])
	if not reached.is_empty():
		var achievements: PanelContainer = _result_achievements_panel(reached)
		content.add_child(achievements)
		_appear(achievements, 1.4)
	_results_undo_button = _button("UI_UNDO_PLAY", 250)
	_set_button_icon(_results_undo_button, "undo", Palette.TEXT)
	_results_undo_button.visible = false
	_results_undo_button.pressed.connect(_on_undo_play_pressed)
	content.add_child(_results_undo_button)
	if _setup.campaign_stage != null:
		_campaign_result_buttons(content)
		return
	# Rematch after a defeat; after a win or a draw it is simply Play again.
	var lost: bool = _match.get_state().winner == AI_PLAYER
	var rematch: Button = _button("UI_REMATCH" if lost else "UI_PLAY_AGAIN", 250)
	rematch.name = "RematchButton"
	rematch.pressed.connect(func() -> void:
		_overlay.queue_free()
		_overlay = null
		_start_match()
	)
	content.add_child(rematch)
	var home: Button = _button("UI_HOME", 250)
	home.pressed.connect(func() -> void:
		_go_to_main_menu()
	)
	content.add_child(home)


## The tutorial won: a frame, centred above the result, says it is over and how to play it again
## (its stage, named).
func _tutorial_done_block() -> PanelContainer:
	var frame: PanelContainer = _framed_panel(Palette.SURFACE, Palette.ACCENT)
	frame.name = "TutorialDone"
	(frame.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(roundi(16 * _ui_scale))
	var width: int = roundi(440 * _ui_scale)
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var block := VBoxContainer.new()
	block.add_theme_constant_override("separation", roundi(6 * _ui_scale))
	frame.add_child(block)
	var title: Label = _label("UI_TUTORIAL_DONE_TITLE", 26, Palette.ACCENT)
	title.name = "TutorialDoneTitle"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	block.add_child(title)
	var text: Label = _label("", 21, Palette.TEXT)
	text.name = "TutorialDoneText"
	text.text = tr("UI_TUTORIAL_DONE_TEXT").format({"stage": tr(_setup.campaign_stage.name_key())})
	text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = width - roundi(32 * _ui_scale)
	block.add_child(text)
	return frame


## A campaign duel: Continue (back to the campaign) after a win; Retry
## and Back to the campaign otherwise (no penalty).
func _campaign_result_buttons(content: VBoxContainer) -> void:
	var won: bool = _match.get_state().winner == HUMAN_PLAYER
	if won:
		var next: Button = _button("UI_CONTINUE", 250)
		next.name = "ContinueButton"
		next.theme_type_variation = &"ButtonPrimary"
		next.pressed.connect(_go_to_main_menu)
		content.add_child(next)
		return
	var retry: Button = _button("UI_RETRY", 250)
	retry.name = "RetryButton"
	retry.theme_type_variation = &"ButtonPrimary"
	retry.pressed.connect(func() -> void:
		_overlay.queue_free()
		_overlay = null
		_start_match()
	)
	content.add_child(retry)
	var back: Button = _button("UI_CAMPAIGN_BACK", 250)
	back.name = "BackToCampaignButton"
	back.pressed.connect(_go_to_main_menu)
	content.add_child(back)


## The achievements reached by the match, in one gold frame: the trophy, a counted heading, then a
## spaced bullet for each achievement.
func _result_achievements_panel(reached: Array) -> PanelContainer:
	var panel: PanelContainer = _result_frame("ResultAchievements", Palette.ACCENT)
	var row: HBoxContainer = panel.get_child(0) as HBoxContainer
	row.add_child(_result_frame_icon("achievements", Palette.ACCENT))
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", roundi(12 * _ui_scale))
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texts.custom_minimum_size.x = roundi(450 * _ui_scale)
	row.add_child(texts)
	var heading := Label.new()
	heading.name = "AchievementReadyTitle"
	heading.text = tr("UI_ACHIEVEMENT_READY_TITLE").format({"count": reached.size()})
	heading.add_theme_font_size_override("font_size", roundi(20 * _ui_scale))
	heading.add_theme_color_override("font_color", Palette.TEXT_MUTED)
	texts.add_child(heading)
	for achievement_id: Variant in reached:
		var achievement_row := HBoxContainer.new()
		achievement_row.name = "AchievementRow_%s" % achievement_id
		achievement_row.add_theme_constant_override("separation", roundi(8 * _ui_scale))
		achievement_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texts.add_child(achievement_row)
		var bullet: Label = _label("•", 24, Palette.ACCENT)
		bullet.name = "Bullet"
		achievement_row.add_child(bullet)
		var line: Label = _label("ACHIEVEMENT_%s_NAME" % str(achievement_id).to_upper(), 24, Palette.ACCENT)
		line.name = "Achievement_%s" % achievement_id
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		achievement_row.add_child(line)
	return panel


## The XP of the match, unframed: XP icon, "+30 XP" and the level bar (its gauge filled by
## _animate_xp_gauge()).
func _result_xp_panel(level_change: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "XpPanel"
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	row.add_theme_constant_override("separation", roundi(16 * _ui_scale))
	row.add_child(_result_frame_icon("xp", Palette.ENERGY))
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", roundi(6 * _ui_scale))
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(texts)
	var xp: Label = _label("", 26, Palette.ENERGY)
	xp.name = "XpLabel"
	xp.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	xp.text = tr("UI_XP_GAINED").format({"amount": level_change["xp"]})
	texts.add_child(xp)
	texts.add_child(MenuUI.level_bar(roundi(300 * _ui_scale)))
	return row


## The gauge fills from the XP before the match to the XP after it: up to full and over again at each
## level reached, the level and "xp / needed" following it, the level popping at each step.
func _animate_xp_gauge(panel: Control, level_change: Dictionary, delay: float) -> void:
	var speed: float = Settings.animation_speed
	if speed <= 0.0:
		return
	var bar: ProgressBar = panel.find_child("XpBar", true, false) as ProgressBar
	var level_label: Label = panel.find_child("LevelLabel", true, false) as Label
	var amount: Label = panel.find_child("XpAmount", true, false) as Label
	var before: int = int(level_change.get("before", PlayerLevel.total_xp() - int(level_change["xp"])))
	var after: int = before + int(level_change["xp"])
	var level: int = PlayerLevel.level_for(before)
	var start: Vector2i = PlayerLevel.progress_of(before)
	if start.y == 0:
		return
	bar.max_value = start.y
	bar.value = start.x
	level_label.text = tr("UI_LEVEL").format({"level": level})
	amount.text = tr("UI_XP_PROGRESS").format({"xp": start.x, "needed": start.y})
	var tween: Tween = bar.create_tween()
	tween.tween_interval((delay + 0.3) / speed)
	# One segment per level crossed, then the last one.
	var xp: int = before
	while xp < after:
		var step: Vector2i = PlayerLevel.progress_of(xp)
		if step.y == 0:
			break
		var level_end: int = xp - step.x + step.y
		var target: int = mini(after, level_end)
		var seconds: float = maxf(0.25, 0.8 * float(target - xp) / float(step.y)) / speed
		tween.tween_method(func(value: float) -> void:
			bar.value = value
			amount.text = tr("UI_XP_PROGRESS").format({"xp": roundi(value), "needed": step.y}), float(step.x), float(step.x + target - xp), seconds)
		if target == level_end:
			var reached: int = PlayerLevel.level_for(level_end)
			var next: Vector2i = PlayerLevel.progress_of(level_end)
			tween.tween_callback(func() -> void:
				level_label.text = tr("UI_LEVEL").format({"level": reached})
				bar.max_value = maxi(1, next.y)
				bar.value = 0 if next.y > 0 else bar.max_value
				amount.text = tr("UI_XP_PROGRESS").format({"xp": 0, "needed": next.y}) if next.y > 0 else tr("UI_LEVEL_MAX")
				level_label.pivot_offset = level_label.size / 2.0)
			tween.tween_property(level_label, "scale", Vector2.ONE * 1.35, 0.15 / speed)
			tween.tween_property(level_label, "scale", Vector2.ONE, 0.25 / speed)
		xp = target


## A results frame: dark surface, `color` border, an HBox inside for an icon and texts.
func _result_frame(frame_name: String, color: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = frame_name
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var style: StyleBoxFlat = MenuUI._tile_style(Palette.SURFACE, color, 3)
	style.set_content_margin_all(roundi(14 * _ui_scale))
	style.content_margin_left = roundi(18 * _ui_scale)
	style.content_margin_right = roundi(24 * _ui_scale)
	panel.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(16 * _ui_scale))
	panel.add_child(row)
	return panel


## A results frame's icon; once shown, it glows twice (like the victory crown).
func _result_frame_icon(icon_name: String, color: Color) -> TextureRect:
	var icon := TextureRect.new()
	icon.name = "FrameIcon"
	icon.texture = _icon(icon_name)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2.ONE * roundi(56 * _ui_scale)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.modulate = color
	return icon


## Fades and grows `control` in after `delay` seconds, then makes its frame icon glow; shown at once
## at animation speed 0. The tweens belong to the control, so they end with the results overlay.
func _appear(control: Control, delay: float) -> void:
	var speed: float = Settings.animation_speed
	if speed <= 0.0:
		return
	control.modulate.a = 0.0
	var tween: Tween = control.create_tween()
	tween.tween_interval(delay / speed)
	tween.tween_callback(func() -> void:
		control.pivot_offset = control.size / 2.0
		control.scale = Vector2.ONE * 0.8)
	tween.set_parallel()
	tween.tween_property(control, "modulate:a", 1.0, 0.25 / speed)
	tween.tween_property(control, "scale", Vector2.ONE, 0.35 / speed).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var icon: TextureRect = control.find_child("FrameIcon", true, false) as TextureRect
	if icon != null:
		var base: Color = icon.modulate
		tween.set_parallel(false)
		for play: int in RESULT_PLAYS:
			tween.tween_property(icon, "modulate", base.lightened(0.45), 0.25 / speed)
			tween.tween_property(icon, "modulate", base, 0.35 / speed)


## The result's icon, animated, then still: a laurel crown that pops up then glows twice (victory), a
## broken shield that falls once, wiggles and dims (defeat), crossed swords that pop up twice (draw). The tweens belong to the icon, so they end with the results overlay; at animation speed 0 the
## icon is simply shown.
func _result_icon(winner: int) -> Control:
	var won: bool = winner == HUMAN_PLAYER
	var drawn: bool = winner < 0
	var color: Color = Palette.ACCENT if won else (Palette.TEXT_MUTED if drawn else Palette.LIFE)
	var size: Vector2 = Vector2.ONE * roundf(190 * _ui_scale)
	var holder: Control = Control.new()
	holder.name = "ResultIcon"
	holder.custom_minimum_size = size
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var halo: TextureRect = null
	if won:
		halo = _result_picture("victory", color, size)
		halo.name = "Halo"
		halo.modulate.a = 0.0
		holder.add_child(halo)
	var icon: TextureRect = _result_picture("victory" if won else ("attack" if drawn else "defeat"), color, size)
	icon.name = "Icon"
	holder.add_child(icon)
	var speed: float = Settings.animation_speed
	if speed <= 0.0:
		return holder
	if won:
		icon.scale = Vector2.ONE * 0.2
		var pop: Tween = icon.create_tween()
		pop.tween_property(icon, "scale", Vector2.ONE, 0.5 / speed).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pop.tween_callback(func() -> void:
			var pulse: Tween = icon.create_tween().set_loops(RESULT_PLAYS)
			pulse.tween_property(icon, "scale", Vector2.ONE * 1.08, 0.8 / speed).set_trans(Tween.TRANS_SINE)
			pulse.tween_property(icon, "scale", Vector2.ONE, 0.8 / speed).set_trans(Tween.TRANS_SINE)
			var glow: Tween = halo.create_tween().set_loops(RESULT_PLAYS)
			glow.tween_property(halo, "modulate:a", 0.35, 0.8 / speed).set_trans(Tween.TRANS_SINE)
			glow.tween_property(halo, "modulate:a", 0.0, 0.8 / speed).set_trans(Tween.TRANS_SINE)
			halo.scale = Vector2.ONE * 1.25)
	elif drawn:
		var pops: Tween = icon.create_tween()
		for play: int in RESULT_PLAYS:
			pops.tween_property(icon, "scale", Vector2.ONE * 0.2, 0.0)
			pops.tween_property(icon, "scale", Vector2.ONE, 0.4 / speed).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		# One fall from the top, then a wiggle that dies down, then it dims.
		icon.position.y = -size.y
		var fall: Tween = icon.create_tween()
		fall.tween_property(icon, "position:y", 0.0, 0.7 / speed).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		for angle: float in [0.16, -0.14, 0.11, -0.08, 0.05, -0.02, 0.0]:
			fall.tween_property(icon, "rotation", angle, 0.08 / speed).set_trans(Tween.TRANS_SINE)
		fall.tween_property(icon, "modulate", Color(0.7, 0.7, 0.7), 1.2 / speed)
	return holder


func _result_picture(icon_name: String, color: Color, size: Vector2) -> TextureRect:
	var picture: TextureRect = TextureRect.new()
	picture.texture = _icon(icon_name)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size = size
	picture.pivot_offset = size / 2.0
	picture.self_modulate = color
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture


func _on_match_event(event: GameEvent) -> void:
	var message: String = _event_message(event)
	if not message.is_empty():
		_log_lines.append(message)
		_log_lines = _log_lines.slice(maxi(0, _log_lines.size() - 8))
	# No refresh here: the board keeps its old state until the action is animated (_play_fx).
	_pending_events.append(event)


func _event_message(event: GameEvent) -> String:
	match event.type:
		&"turn_started":
			return tr("UI_LOG_TURN_STARTED").format({
				"turn": event.turn,
				"player": _leader_name(event.player),
			})
		&"card_played":
			var card_name: String = tr("CARD_%s_NAME" % String(event.card_id).to_upper())
			return _player_message("UI_LOG_CARD_PLAYED", event.player, {"card": card_name})
		&"damage_dealt":
			return tr("UI_LOG_DAMAGE").format({
				"player": _leader_name(event.player),
				"amount": event.amount,
			})
		&"health_restored":
			return tr("UI_LOG_HEAL").format({
				"player": _leader_name(event.player),
				"amount": event.amount,
			})
		&"ring_taken":
			return _player_message("UI_LOG_RING", event.player)
		&"ring_bonus":
			return _amount_message("UI_LOG_RING_BONUS", event)
		&"ring_cursed":
			return _amount_message("UI_LOG_RING_CURSE", event)
		&"match_ended":
			return tr("UI_LOG_MATCH_ENDED")
		_:
			return ""


## The human player's line has its own key ("You played…"): the verb agrees differently in each language.
## Like _player_message(), with the event's amount.
func _amount_message(key: String, event: GameEvent) -> String:
	if event.player == HUMAN_PLAYER:
		return tr(key + "_YOU").format({"amount": event.amount})
	return tr(key).format({"player": _leader_name(event.player), "amount": event.amount})


## `values` fills the key's other placeholders (the card played…).
func _player_message(key: String, player: int, values: Dictionary = {}) -> String:
	if player == HUMAN_PLAYER:
		return tr(key + "_YOU").format(values)
	var all_values: Dictionary = values.duplicate()
	all_values["player"] = _leader_name(player)
	return tr(key).format(all_values)


## Units rows keep a card's height when empty so the layout never jumps.
## Flow rows wrap onto a second line instead of growing wider than the screen (which widened the whole layout).
func _board_row(is_units_row: bool) -> HFlowContainer:
	var row: HFlowContainer = HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("h_separation", roundi(8 * _board_card_scale))
	row.add_theme_constant_override("v_separation", roundi(8 * _board_card_scale))
	if is_units_row:
		row.custom_minimum_size.y = roundi(200 * _board_card_scale)
	return row


## Under the zone's title: the units on the left, a thin line, the artifact column on the right.
func _zone_body(frame: PanelContainer, units: HFlowContainer, artifacts: VBoxContainer) -> void:
	var body: HBoxContainer = HBoxContainer.new()
	body.name = "ZoneBody"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", roundi(8 * _ui_scale))
	frame.get_node("ZoneContent").add_child(body)
	body.add_child(units)
	var line: ColorRect = ColorRect.new()
	line.color = Color(Palette.BORDER, 0.8)
	line.custom_minimum_size.x = maxf(1.0, roundf(2 * _ui_scale))
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(line)
	body.add_child(artifacts)


## The artifact column: a small title, then ARTIFACT_SLOTS empty slots (filled by _fill_artifacts).
func _artifact_column() -> VBoxContainer:
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "ArtifactColumn"
	column.add_theme_constant_override("separation", roundi(6 * _board_card_scale))
	var title: Label = _section_label("UI_ARTIFACTS")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	for index: int in ARTIFACT_SLOTS:
		column.add_child(_artifact_slot(index))
	return column


func _artifact_slot(index: int) -> Panel:
	var slot: Panel = Panel.new()
	slot.name = "Slot%d" % index
	slot.custom_minimum_size = _artifact_card_size()
	slot.mouse_filter = Control.MOUSE_FILTER_PASS
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color.TRANSPARENT
	style.border_color = Color(Palette.BORDER, 0.6)
	style.set_border_width_all(maxi(1, roundi(2 * _ui_scale)))
	style.set_corner_radius_all(roundi(8 * _ui_scale))
	slot.add_theme_stylebox_override("panel", style)
	return slot


func _artifact_card_size() -> Vector2:
	return (Vector2(170, 200) * ARTIFACT_CARD_SCALE * _board_card_scale).round()


func _framed_panel(background_color: Color, border_color: Color) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = background_color
	style.border_color = border_color
	style.set_border_width_all(maxi(1, roundi(2 * _ui_scale)))
	style.set_corner_radius_all(roundi(12 * _ui_scale))
	style.set_content_margin_all(roundi(10 * _ui_scale))
	panel.add_theme_stylebox_override("panel", style)
	return panel


## A framed play area (units + artifacts) replacing separator lines between the two sides.
func _zone_frame(title: String) -> PanelContainer:
	# Grey with the gold theme; a bought theme colours the play areas' frames.
	var frame: PanelContainer = _framed_panel(Color(Palette.SURFACE, 0.55), Palette.DUEL_FRAME)
	frame.name = title.to_pascal_case() + "Zone"
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var box: VBoxContainer = VBoxContainer.new()
	box.name = "ZoneContent"
	box.add_theme_constant_override("separation", roundi(6 * _ui_scale))
	frame.add_child(box)
	box.add_child(_section_label(title))
	return frame


func _leader_figure(art: Texture2D) -> Texture2D:
	if art == null:
		return null
	if not _figures.has(art):
		var figure := AtlasTexture.new()
		figure.atlas = art
		var used: Rect2i = art.get_image().get_used_rect()
		figure.region = Rect2(used) if used.has_area() else Rect2(Vector2.ZERO, art.get_size())
		_figures[art] = figure
	return _figures[art]


## Same leader panel for both players: portrait, name, Life, Energy and the named ability.
func _leader_panel(player_id: int) -> Dictionary:
	var is_human: bool = player_id == HUMAN_PLAYER
	var panel: PanelContainer = _framed_panel(Palette.SURFACE, Palette.ACCENT if is_human else Palette.BORDER)
	panel.name = "OwnLeaderPanel" if is_human else "EnemyLeaderPanel"
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(10 * _ui_scale))
	panel.add_child(row)

	var button: Button = Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = roundi(90 * _ui_scale)
	button.set_drag_forwarding(Callable(), _can_drop_on_leader.bind(player_id), _drop_on_leader.bind(player_id))
	row.add_child(button)
	var content: HBoxContainer = HBoxContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", roundi(12 * _ui_scale))
	button.add_child(content)

	# The Leader's figure stands outside the framed panel, on its left, bigger: the cut-out painting in a
	# frame of the faction colour. A tap or a drop on it counts as on the Leader.
	var line: HBoxContainer = HBoxContainer.new()
	line.name = "OwnLeaderLine" if is_human else "EnemyLeaderLine"
	line.add_theme_constant_override("separation", roundi(8 * _ui_scale))
	var figure: Button = Button.new()
	figure.name = "OwnLeaderFigure" if is_human else "EnemyLeaderFigure"
	figure.flat = true
	figure.focus_mode = Control.FOCUS_NONE
	figure.custom_minimum_size.x = roundi(LEADER_FIGURE_WIDTH * _ui_scale)
	figure.set_drag_forwarding(Callable(), _can_drop_on_leader.bind(player_id), _drop_on_leader.bind(player_id))
	figure.pressed.connect(button.pressed.emit)
	line.add_child(figure)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(panel)
	var portrait_frame: Panel = Panel.new()
	portrait_frame.name = "OwnLeaderPortraitFrame" if is_human else "EnemyLeaderPortraitFrame"
	portrait_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var portrait_style: StyleBoxFlat = StyleBoxFlat.new()
	# In the faction colour as in the main menu, on the cards' background: set by _update_leader_panel().
	portrait_style.bg_color = CardPalette.BACKGROUND
	portrait_style.border_color = Palette.BORDER
	portrait_style.set_border_width_all(maxi(2, roundi(2 * _ui_scale)))
	portrait_style.set_corner_radius_all(maxi(8, roundi(8 * _ui_scale)))
	portrait_frame.add_theme_stylebox_override("panel", portrait_style)
	portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	figure.add_child(portrait_frame)
	var initial: Label = _label("", 34, Palette.ACCENT)
	initial.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	initial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_frame.add_child(initial)
	var artwork: TextureRect = TextureRect.new()
	artwork.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inset: int = roundi(LEADER_FIGURE_INSET * _ui_scale)
	artwork.offset_left = inset
	artwork.offset_top = inset
	artwork.offset_right = -inset
	artwork.offset_bottom = -inset
	artwork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	artwork.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_frame.add_child(artwork)

	var info: VBoxContainer = VBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(info)
	var name_label: Label = _label("", 20, Palette.TEXT)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(name_label)
	var stats: HBoxContainer = HBoxContainer.new()
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats.add_theme_constant_override("separation", roundi(16 * _ui_scale))
	info.add_child(stats)
	var life: Label = _icon_stat(stats, "life", Palette.LIFE, 20)
	var energy: Label = _icon_stat(stats, "energy", Palette.ENERGY, 20)

	var ability: Button = Button.new()
	ability.name = "OwnAbilityButton" if is_human else "EnemyAbilityButton"
	ability.custom_minimum_size = Vector2(roundi(250 * _ui_scale), roundi(90 * _ui_scale))
	var ability_content := HBoxContainer.new()
	ability_content.name = "AbilityContent"
	ability_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ability_content.offset_left = roundi(8 * _ui_scale)
	ability_content.offset_top = roundi(4 * _ui_scale)
	ability_content.offset_right = roundi(-8 * _ui_scale)
	ability_content.offset_bottom = roundi(-4 * _ui_scale)
	ability_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ability_content.add_theme_constant_override("separation", roundi(2 * _ui_scale))
	ability.add_child(ability_content)
	var ability_cost: Label = _label("", 15, Palette.ENERGY)
	ability_cost.name = "AbilityCost"
	ability_cost.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	ability_cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ability_content.add_child(ability_cost)
	var ability_icon := TextureRect.new()
	ability_icon.name = "EnergyIcon"
	ability_icon.texture = _icon("energy")
	ability_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ability_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ability_icon.custom_minimum_size = Vector2.ONE * roundi(22 * _ui_scale)
	ability_icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	ability_icon.modulate = Palette.ENERGY
	ability_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ability_content.add_child(ability_icon)
	var ability_lines := VBoxContainer.new()
	ability_lines.name = "AbilityLines"
	ability_lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Name and effect centred vertically; the cost and Energy icon stay at the top left.
	ability_lines.alignment = BoxContainer.ALIGNMENT_CENTER
	ability_lines.add_theme_constant_override("separation", roundi(2 * _ui_scale))
	ability_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ability_content.add_child(ability_lines)
	var ability_heading := HBoxContainer.new()
	ability_heading.add_theme_constant_override("separation", roundi(6 * _ui_scale))
	ability_heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ability_lines.add_child(ability_heading)
	var ability_title: Label = _label("", 15, Palette.TEXT)
	ability_title.name = "AbilityTitle"
	ability_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	ability_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ability_title.clip_text = true
	ability_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	ability_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ability_heading.add_child(ability_title)
	var ability_action: Label = _label("", 14, Palette.TEXT_MUTED)
	ability_action.name = "AbilityAction"
	ability_action.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	ability_action.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ability_action.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	ability_action.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ability_lines.add_child(ability_action)
	if not is_human:
		ability.disabled = true
		ability.focus_mode = Control.FOCUS_NONE
	row.add_child(ability)

	return {
		"line": line,
		"figure": figure,
		"panel": panel,
		"button": button,
		"portrait_frame": portrait_frame,
		"artwork": artwork,
		"initial": initial,
		"name": name_label,
		"life": life,
		"energy": energy,
		"ability": ability,
	}


## The ability button's own labels: dark on the gold of a selected ability (the theme's primary
## button text colour, which they do not inherit), light otherwise. The title's faction colour is set
## by _update_leader_panel() just before, and kept when not selected.
func _style_ability_texts(button: Button, selected: bool) -> void:
	var dark: Color = get_theme_color("font_color", &"ButtonPrimary")
	var title: Label = button.find_child("AbilityTitle", true, false) as Label
	if selected:
		title.add_theme_color_override("font_color", dark)
	(button.find_child("AbilityAction", true, false) as Label).add_theme_color_override(
			"font_color", dark if selected else Palette.TEXT_MUTED)
	(button.find_child("AbilityCost", true, false) as Label).add_theme_color_override(
			"font_color", dark if selected else Palette.ENERGY)
	(button.find_child("EnergyIcon", true, false) as TextureRect).modulate = dark if selected else Palette.ENERGY


## The second player's first turn, with the Energy token still unspent above the maximum ("3 / 2"):
## the Energy counter says it is the starting bonus.
func has_starting_bonus(player: PlayerState) -> bool:
	var opponent: PlayerState = _match.get_state().player(1 - player.player_id)
	return player.turns_taken == 1 and opponent.turns_taken == 1 and player.energy > player.max_energy


func _update_leader_panel(player: PlayerState, name_label: Label, life_label: Label, energy_label: Label, artwork: TextureRect, initial: Label, ability_button: Button, is_active_player: bool) -> void:
	var key: String = String(player.leader.id).to_upper()
	var leader_name: String = tr("LEADER_%s_NAME" % key)
	name_label.text = leader_name
	# A lethal hit can take Life below zero in the rules; the counter stops at 0.
	life_label.text = str(maxi(player.life, 0))
	energy_label.text = "%d / %d" % [player.energy, player.max_energy] if is_active_player else "- / %d" % player.max_energy
	if is_active_player and has_starting_bonus(player):
		energy_label.text += " " + tr("UI_STARTING_BONUS")
	artwork.texture = _leader_figure(player.leader.art)
	artwork.visible = player.leader.art != null
	var frame_style: StyleBoxFlat = (artwork.get_parent() as Panel).get_theme_stylebox("panel") as StyleBoxFlat
	frame_style.border_color = CardPalette.FACTIONS.get(player.leader.faction, CardPalette.FACTIONS[&"neutral"])["frame"]
	initial.text = leader_name.left(1)
	initial.visible = player.leader.art == null
	var ability_cost: Label = ability_button.find_child("AbilityCost", true, false) as Label
	var ability_title: Label = ability_button.find_child("AbilityTitle", true, false) as Label
	var ability_action: Label = ability_button.find_child("AbilityAction", true, false) as Label
	if player.leader.ability == null:
		ability_cost.visible = false
		ability_title.text = tr("UI_ABILITY")
		ability_action.visible = false
		return
	var ability_key: String = player.leader.ability_key()
	ability_cost.text = str(player.leader.ability.cost)
	ability_title.text = tr(ability_key + "_NAME")
	ability_title.add_theme_color_override(
		"font_color",
		(CardPalette.FACTIONS[player.leader.faction]["frame"] as Color).lightened(0.55)
	)
	ability_action.text = tr(ability_key + "_TEXT")


func _section_label(value: String) -> Label:
	return _label(tr(value), 13, Palette.TEXT_MUTED)


func _label(value: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = tr(value)
	label.add_theme_font_size_override("font_size", roundi(font_size * _ui_scale))
	label.add_theme_color_override("font_color", color)
	return label


func _button(value: String, width: float) -> Button:
	var button: Button = Button.new()
	button.text = tr(value)
	button.custom_minimum_size = Vector2(width * _ui_scale, 72 * _ui_scale)
	button.add_theme_font_size_override("font_size", roundi(17 * _ui_scale))
	return button


func _build_drop_hint() -> void:
	_drop_hint = PanelContainer.new()
	_drop_hint.name = "DropTargetHint"
	_drop_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drop_hint.visible = false
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(Palette.ACCENT, 0.22)
	style.border_color = Palette.ACCENT
	style.set_border_width_all(5)
	style.set_corner_radius_all(18)
	style.content_margin_left = 16
	style.content_margin_top = 16
	style.content_margin_right = 16
	style.content_margin_bottom = 16
	_drop_hint.add_theme_stylebox_override("panel", style)
	_drop_hint_label = _label("UI_DROP_TO_PLAY", 22, Palette.ACCENT)
	_drop_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_drop_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_drop_hint.add_child(_drop_hint_label)
	_modal_layer.add_child(_drop_hint)


## The whole framed play area (units + artifacts) accepts drops.
func _own_drop_rect() -> Rect2:
	return _own_zone_frame.get_global_rect()


func _show_drag_preview(source: CardView, position: Vector2) -> void:
	_hide_drag_preview()
	# A non-interactive copy of the dragged card: same face (cost, name, rules, stats) and size.
	var preview: CardView = CARD_VIEW_SCRIPT.new()
	preview.name = "CardDragPreview"
	preview.set_card(source.card_data, source.card_instance, false, -1, "hand", false)
	preview.set_view_scale(_ui_scale)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.modulate = Color(1, 1, 1, 0.9)
	preview.custom_minimum_size = source.custom_minimum_size
	preview.size = source.custom_minimum_size
	_drag_preview = preview
	_modal_layer.add_child(_drag_preview)
	preview.remove_from_group("duel_card_views")
	_drag_preview.position = position - _drag_preview.custom_minimum_size * 0.5


func _hide_drag_preview() -> void:
	if _drag_preview != null and is_instance_valid(_drag_preview):
		_drag_preview.queue_free()
	_drag_preview = null


func _leader_name(player_id: int) -> String:
	if _match == null or player_id < 0 or player_id > 1:
		return ""
	return tr("LEADER_%s_NAME" % String(_match.get_state().player(player_id).leader.id).to_upper())


## Standard UI icons: library SVGs (game-icons.net, CC BY 3.0 — see CREDITS.md), tinted with modulate.
func _icon(icon_name: String) -> Texture2D:
	return load("res://ui/icons/%s.svg" % icon_name) as Texture2D


## Icon + value label in a row; returns the label to update.
func _icon_stat(parent: Container, icon_name: String, color: Color, font_size: int) -> Label:
	var box: HBoxContainer = HBoxContainer.new()
	box.name = icon_name.to_pascal_case() + "Stat"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", roundi(5 * _ui_scale))
	box.tooltip_text = tr("UI_%s" % icon_name.to_upper())
	parent.add_child(box)
	var icon: TextureRect = TextureRect.new()
	icon.texture = _icon(icon_name)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2.ONE * roundi(font_size * 1.15 * _ui_scale)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.modulate = color
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(icon)
	var value: Label = _label("", font_size, color)
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(value)
	return value


func _set_button_icon(button: Button, icon_name: String, color: Color) -> void:
	button.icon = _icon(icon_name)
	button.add_theme_constant_override("icon_max_width", roundi(26 * _ui_scale))
	for state: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
		button.add_theme_color_override(state, color)
	button.add_theme_color_override("icon_disabled_color", Palette.TEXT_DISABLED)

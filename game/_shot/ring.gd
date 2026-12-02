extends Node

## Temporary test scene (not to commit): Alberich (Nibelungs) against the Gods, with a debug panel to
## test the Ring — create it, take it, destroy it — and the AI taking it with The Wanderer.

const OUT := "C:/Users/G3360~1.BAT/AppData/Local/Temp/claude/732220e1d47607c1/c74aa57d-5119-45f3-9c9b-30eee2c9d9f3/scratchpad/"
const CARDS: Array = [
	["renunciation_of_love", "+ Renoncement à l'amour"],
	["fafner", "+ Fafner (prend l'Anneau)"],
	["neidhoehle", "+ Neidhöhle (prend l'Anneau)"],
	["the_wanderer", "+ Le Voyageur (prend l'Anneau)"],
	["waltraute", "+ Waltraute (Anneau au Rhin)"],
]

var _duel: Control
var _engine: Match
var _next_uid: int = 9000
var _ai_wanderer: bool = false


func _ready() -> void:
	await get_tree().process_frame
	SaveManager.match_path = OUT + "ring_test_match.json"
	DuelSetup.next = DuelSetup.new(CardDatabase.get_deck(&"nibelungs_starter"), CardDatabase.get_deck(&"gods_starter"), AIProfile.Difficulty.NORMAL)
	_duel = load("res://scenes/screens/duel.tscn").instantiate()
	get_tree().root.add_child(_duel)
	_engine = _duel.get("_match") as Match
	# More Life on both sides: time to test everything.
	for player: PlayerState in _engine.get_state().players:
		player.life = 60
	_duel.call("_refresh")
	_build_panel()


func _process(_delta: float) -> void:
	if not _ai_wanderer or _engine == null:
		return
	var state: GameState = _engine.get_state()
	if state.phase == GameState.Phase.MAIN and state.active_player == 1:
		_ai_wanderer = false
		var ai: PlayerState = state.player(1)
		ai.hand.add(CardInstance.new(CardDatabase.get_card(&"the_wanderer"), 1, _uid()))
		ai.energy = maxi(ai.energy, 10)
		_duel.call("_refresh")


func _build_panel() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	get_tree().root.add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(8, 300)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.8)
	style.border_color = Color.ORANGE
	style.set_border_width_all(2)
	style.set_content_margin_all(6)
	panel.add_theme_stylebox_override("panel", style)
	layer.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var title := Label.new()
	title.text = "DEBUG Anneau"
	title.add_theme_color_override("font_color", Color.ORANGE)
	box.add_child(title)
	for entry: Array in CARDS:
		_add_button(box, entry[1], _give.bind(StringName(entry[0])))
	_add_button(box, "+10 Énergie", _energy)
	_add_button(box, "+20 Vie", func() -> void:
		_engine.get_state().player(0).life += 20
		_duel.call("_refresh"))
	_add_button(box, "IA : Le Voyageur au prochain tour", func() -> void: _ai_wanderer = true)
	_add_button(box, "Masquer ce panneau", func() -> void: panel.visible = false)


func _add_button(box: VBoxContainer, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", 22)
	button.custom_minimum_size = Vector2(0, 52)
	button.pressed.connect(action)
	box.add_child(button)


func _give(card_id: StringName) -> void:
	_engine.get_state().player(0).hand.add(CardInstance.new(CardDatabase.get_card(card_id), 0, _uid()))
	_duel.call("_refresh")


func _energy() -> void:
	var me: PlayerState = _engine.get_state().player(0)
	me.energy = mini(me.energy + 10, 10)
	_duel.call("_refresh")


func _uid() -> int:
	_next_uid += 1
	return _next_uid

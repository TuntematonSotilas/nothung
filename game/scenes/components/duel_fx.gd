class_name DuelFx
extends Control
## Duel animations: ghost copies of cards tweened above the board.
## The duel hides the real view while its ghost plays, then rebuilds the board with the new state.

## Emitted when the last running animation sequence ends.
signal idle

const CARD_VIEW_SCRIPT: Script = preload("res://scenes/components/card_view.gd")

## Shown under the Götterdämmerung damage at the start of a turn (the same name in every language).
const DOOM_CAPTION: String = "Götterdämmerung"
## Flames of Valhalla: the caption and the flash on the Leader.
const DOOM_COLOR: Color = Color(0.91, 0.52, 0.23) # #E8853A
## Extra time the Götterdämmerung damage stays readable before it rises away (at animation speed 1).
const DOOM_HOLD: float = 1.0
## Extra time a damage named after its source (an artifact's automatic effect…) stays readable.
const SOURCE_HOLD: float = 0.5
## Floating texts at the same place start this long apart (seconds at speed 1)…
const FLOAT_SPACING: float = 0.7
## …"the same place" being within this many pixels.
const FLOAT_PLACE: Vector2 = Vector2(80, 80)

var ui_scale: float = 1.0
var _running: int = 0
## When the last floating text started at each place (Vector2i of its centre, coarse): the next one
## there waits so that two texts at once (the Ring and Wotan's Spear on the same Leader) do not overlap.
var _float_starts: Dictionary = {}
## When the last floating text will have faded (seconds, Time.get_ticks_msec() / 1000): the results
## wait for it, so a Leader killed by a start-of-turn damage shows that damage first.
var _floats_end: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Settings "instant": no animation at all, the duel refreshes right away.
func is_instant() -> bool:
	return Settings.animation_speed <= 0.0


func is_busy() -> bool:
	return _running > 0


## Seconds until every floating text (damage, heal, gain) has faded; 0 when none is showing.
func floats_remaining() -> float:
	return maxf(0.0, _floats_end - Time.get_ticks_msec() / 1000.0)


## Starts a sequence: input is blocked until the matching end().
func begin() -> void:
	_running += 1
	mouse_filter = Control.MOUSE_FILTER_STOP


func end() -> void:
	_running = maxi(0, _running - 1)
	if _running == 0:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		idle.emit()


## Spell cast: the card rises to the centre, glows, then strikes its target (or fades when it has none).
func play_spell(data: CardData, instance: CardInstance, from: Rect2, target: Rect2) -> void:
	var ghost: CardView = _ghost_card(data, instance, from)
	var centre: Vector2 = get_viewport_rect().size * 0.5 - from.size * 0.5
	var tween: Tween = _tween()
	tween.tween_property(ghost, "position", centre, _d(0.25))
	tween.parallel().tween_property(ghost, "scale", Vector2.ONE * 1.3, _d(0.25))
	tween.tween_property(ghost, "modulate", Color(1.6, 1.45, 1.0), _d(0.1))
	tween.tween_property(ghost, "modulate", Color.WHITE, _d(0.1))
	if target.has_area():
		tween.tween_property(ghost, "position", target.get_center() - from.size * 0.5, _d(0.25)).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(ghost, "scale", Vector2.ONE * 0.2, _d(0.25)).set_ease(Tween.EASE_IN)
	else:
		tween.tween_property(ghost, "scale", Vector2.ONE * 1.6, _d(0.25))
		tween.parallel().tween_property(ghost, "modulate:a", 0.0, _d(0.25))
	await tween.finished
	ghost.queue_free()
	if target.has_area():
		_burst(target, Palette.ACCENT)


## Attack: the attacker lunges at the target and comes back; the target flashes red on impact.
func play_attack(data: CardData, instance: CardInstance, from: Rect2, target: Rect2) -> void:
	var ghost: CardView = _ghost_card(data, instance, from)
	ghost.z_index = 1
	var hit: Vector2 = from.position + (target.get_center() - from.get_center()) * 0.8
	var tween: Tween = _tween()
	# Wind-up (lift), strike, short hold on impact, then back to its place.
	tween.tween_property(ghost, "scale", Vector2.ONE * 1.12, _d(0.12))
	tween.tween_property(ghost, "position", hit, _d(0.2)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tween.finished
	_flash(target, Palette.LIFE)
	tween = _tween()
	tween.tween_interval(_d(0.08))
	tween.tween_property(ghost, "position", from.position, _d(0.25))
	tween.parallel().tween_property(ghost, "scale", Vector2.ONE, _d(0.25))
	await tween.finished
	ghost.queue_free()


## Floating "-N" over a damaged unit or Leader; not awaited, it fades on its own.
func play_damage(target: Rect2, amount: int, caption: String = "", doom: bool = false) -> void:
	_play_life_change(target, amount, caption, false, doom)


## "+2 Energy" (a gain, not Life) rising from the target, its source under it (the Ring…).
func play_gain(target: Rect2, text: String, color: Color, caption: String) -> void:
	if not target.has_area():
		return
	var box := VBoxContainer.new()
	box.name = "GainText"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 0)
	for line: Array in [[text, color, 40, "GainAmount"], [caption, color, 24, "GainCaption"]]:
		if str(line[0]).is_empty():
			continue
		var label: Label = Label.new()
		label.name = line[3]
		label.text = line[0]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_size_override("font_size", roundi(int(line[2]) * ui_scale))
		label.add_theme_color_override("font_color", line[1])
		label.add_theme_color_override("font_outline_color", Palette.BG)
		label.add_theme_constant_override("outline_size", roundi(8 * ui_scale))
		box.add_child(label)
	add_child(box)
	box.size = box.get_combined_minimum_size()
	box.position = target.get_center() - box.size * 0.5
	_rise(box, SOURCE_HOLD)


## Floating "+N" over a healed unit or Leader, captioned with the source card when applicable.
func play_heal(target: Rect2, amount: int, caption: String = "") -> void:
	_play_life_change(target, amount, caption, true)


## A caption identifies the card causing the automatic effect; Götterdämmerung also flashes its target.
func _play_life_change(target: Rect2, amount: int, caption: String, healing: bool, doom: bool = false) -> void:
	if amount <= 0 or not target.has_area():
		return
	var color: Color = Palette.HEAL if healing else Palette.LIFE
	var prefix: String = "Heal" if healing else "Damage"
	var box := VBoxContainer.new()
	box.name = "%sText" % prefix
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 0)
	var label: Label = Label.new()
	label.name = "%sAmount" % prefix
	label.text = "%s%d" % ["+" if healing else "-", amount]
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", roundi(48 * ui_scale))
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Palette.BG)
	label.add_theme_constant_override("outline_size", roundi(10 * ui_scale))
	box.add_child(label)
	if not caption.is_empty():
		var name_label: Label = Label.new()
		name_label.name = "%sCaption" % prefix
		name_label.text = caption
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_label.add_theme_font_size_override("font_size", roundi(24 * ui_scale))
		# The caption takes the number's colour; only the Götterdämmerung keeps its flame orange.
		name_label.add_theme_color_override("font_color", DOOM_COLOR if doom else color)
		name_label.add_theme_color_override("font_outline_color", Palette.BG)
		name_label.add_theme_constant_override("outline_size", roundi(8 * ui_scale))
		box.add_child(name_label)
		if doom:
			_flash(target, DOOM_COLOR)
	add_child(box)
	box.size = box.get_combined_minimum_size()
	box.position = target.get_center() - box.size * 0.5
	_rise(box, (DOOM_HOLD if doom else SOURCE_HOLD) if not caption.is_empty() else 0.0)


## A floating text rises and fades, `hold` seconds longer when it names its source. Texts at the same
## place follow each other (FLOAT_SPACING apart) instead of overlapping.
func _rise(box: Control, hold: float) -> void:
	var place := Vector2i(((box.position + box.size * 0.5) / FLOAT_PLACE).round())
	var now: float = Time.get_ticks_msec() / 1000.0
	var start: float = maxf(now, float(_float_starts.get(place, -INF)) + _d(FLOAT_SPACING))
	_float_starts[place] = start
	var delay: float = start - now
	_floats_end = maxf(_floats_end, start + _d(1.0 + hold))
	var tween: Tween = _tween()
	if delay > 0.0:
		box.modulate.a = 0.0
		tween.tween_interval(delay)
		tween.tween_property(box, "modulate:a", 1.0, _d(0.1))
	var rise: Tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	rise.tween_interval(delay)
	rise.tween_property(box, "position:y", box.position.y - 70.0 * ui_scale, _d(0.7 + hold))
	tween.tween_property(box, "modulate:a", 0.0, _d(0.7)).set_delay(_d(0.3 + hold))
	tween.finished.connect(box.queue_free)


## Destroyed unit: red tint and shake, then it shrinks, sinks and fades.
func play_death(data: CardData, instance: CardInstance, rect: Rect2) -> void:
	var ghost: CardView = _ghost_card(data, instance, rect)
	var shake: float = 8.0 * ui_scale
	var tween: Tween = _tween()
	tween.tween_property(ghost, "modulate", Color(1.5, 0.45, 0.4), _d(0.12))
	for offset: float in [shake, -shake, shake * 0.5, 0.0]:
		tween.tween_property(ghost, "position:x", rect.position.x + offset, _d(0.04))
	tween.tween_property(ghost, "scale", Vector2.ONE * 0.6, _d(0.35)).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(ghost, "position:y", rect.position.y + 30.0 * ui_scale, _d(0.35))
	tween.parallel().tween_property(ghost, "modulate:a", 0.0, _d(0.35))
	await tween.finished
	ghost.queue_free()


## Own draw: a card back flies in from the right edge and turns into the card at its hand slot.
func play_draw(data: CardData, instance: CardInstance, target: Rect2) -> void:
	var start: Rect2 = Rect2(Vector2(get_viewport_rect().size.x + 10.0, target.position.y), target.size)
	var middle: Vector2 = start.position.lerp(target.position, 0.5)
	var back: Control = _card_back(start)
	var tween: Tween = _tween()
	tween.tween_property(back, "position", middle, _d(0.16))
	tween.parallel().tween_property(back, "scale:x", 0.0, _d(0.16)).set_ease(Tween.EASE_IN)
	await tween.finished
	back.queue_free()
	var ghost: CardView = _ghost_card(data, instance, Rect2(middle, target.size))
	ghost.scale.x = 0.0
	tween = _tween()
	tween.tween_property(ghost, "position", target.position, _d(0.16))
	tween.parallel().tween_property(ghost, "scale:x", 1.0, _d(0.16))
	await tween.finished
	ghost.queue_free()


## Enemy draw: a small card back slides from the top-right corner into the enemy Leader panel.
func play_enemy_draw(target: Rect2) -> void:
	var card_size: Vector2 = CardView.CARD_SIZE * 0.45 * ui_scale
	var back: Control = _card_back(Rect2(Vector2(get_viewport_rect().size.x + 10.0, target.position.y), card_size))
	var tween: Tween = _tween()
	tween.tween_property(back, "position", target.get_center() - card_size * 0.5, _d(0.3))
	tween.tween_property(back, "modulate:a", 0.0, _d(0.12))
	await tween.finished
	back.queue_free()


func _ghost_card(data: CardData, instance: CardInstance, rect: Rect2) -> CardView:
	var ghost: CardView = CARD_VIEW_SCRIPT.new()
	ghost.name = "FxCard"
	ghost.set_card(data, instance, false, -1, "hand", false)
	ghost.set_view_scale(rect.size.x / CardView.CARD_SIZE.x)
	ghost.custom_minimum_size = rect.size
	ghost.size = rect.size
	ghost.position = rect.position
	ghost.pivot_offset = rect.size * 0.5
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ghost)
	ghost.remove_from_group("duel_card_views")
	return ghost


## Placeholder card back until the painted one exists.
func _card_back(rect: Rect2) -> Control:
	var back: Panel = Panel.new()
	back.name = "FxCardBack"
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Palette.SURFACE_RAISED
	style.border_color = Palette.ACCENT
	style.set_border_width_all(maxi(2, roundi(3 * ui_scale)))
	style.set_corner_radius_all(roundi(14 * ui_scale))
	back.add_theme_stylebox_override("panel", style)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.size = rect.size
	back.position = rect.position
	back.pivot_offset = rect.size * 0.5
	add_child(back)
	return back


## Translucent coloured card-shaped flash over a rect.
func _flash(rect: Rect2, color: Color) -> void:
	var flash: Panel = Panel.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(color, 0.55)
	style.set_corner_radius_all(roundi(14 * ui_scale))
	flash.add_theme_stylebox_override("panel", style)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.position = rect.position
	flash.size = rect.size
	add_child(flash)
	var tween: Tween = _tween()
	tween.tween_property(flash, "modulate:a", 0.0, _d(0.3))
	tween.finished.connect(flash.queue_free)


## Expanding ring where a spell lands.
func _burst(rect: Rect2, color: Color) -> void:
	var diameter: float = minf(rect.size.x, rect.size.y)
	var burst: Panel = Panel.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(color, 0.25)
	style.border_color = color
	style.set_border_width_all(maxi(2, roundi(6 * ui_scale)))
	style.set_corner_radius_all(roundi(diameter))
	burst.add_theme_stylebox_override("panel", style)
	burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	burst.size = Vector2.ONE * diameter
	burst.position = rect.get_center() - burst.size * 0.5
	burst.pivot_offset = burst.size * 0.5
	burst.scale = Vector2.ONE * 0.2
	add_child(burst)
	var tween: Tween = _tween()
	tween.tween_property(burst, "scale", Vector2.ONE * 1.3, _d(0.3))
	tween.parallel().tween_property(burst, "modulate:a", 0.0, _d(0.3))
	tween.finished.connect(burst.queue_free)


func _tween() -> Tween:
	return create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Duration scaled by the animation speed setting (1x, 2x).
func _d(seconds: float) -> float:
	return seconds / maxf(Settings.animation_speed, 0.01)

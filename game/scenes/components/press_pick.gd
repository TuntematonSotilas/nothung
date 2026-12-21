class_name PressPick
extends Node

## Tells a tap from a scroll on a button that sits in a ScrollContainer: `tapped` is emitted only when
## the press did not scroll the container (a finger swipe over a card scrolls the grid, it does not
## open or add the card).

signal tapped

const MOVE_TOLERANCE: int = 12

var _scroll: ScrollContainer
var _scroll_at_press: Vector2i = Vector2i.ZERO
## A press began with a finger (button_down); a press emitted by code is always a tap.
var _down: bool = false


static func attach(button: BaseButton, scroll: ScrollContainer) -> PressPick:
	var press := PressPick.new()
	press._scroll = scroll
	button.add_child(press)
	button.button_down.connect(press._on_down)
	button.pressed.connect(press._on_pressed)
	return press


func _on_down() -> void:
	_down = true
	_scroll_at_press = _offset()


func _on_pressed() -> void:
	var scrolled: Vector2i = (_offset() - _scroll_at_press).abs() if _down else Vector2i.ZERO
	_down = false
	if maxi(scrolled.x, scrolled.y) <= MOVE_TOLERANCE:
		tapped.emit()


## The container's scroll, both ways (the deck editor's card row scrolls sideways).
func _offset() -> Vector2i:
	return Vector2i(_scroll.scroll_horizontal, _scroll.scroll_vertical) if _scroll != null else Vector2i.ZERO

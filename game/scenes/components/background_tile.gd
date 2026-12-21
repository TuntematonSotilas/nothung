class_name BackgroundTile
extends RefCounted

## A selectable cosmetic (Cosmetics): a home background's picture, or a theme's swatch, filling a framed
## toggle button, its border in the accent when selected, its name (or Default / Gold) under it. Used in
## Settings (home background, theme) and Nibelheim.


## A home background's picture, the screen's own shape (Settings, Nibelheim).
const HOME_PICTURE_SIZE: Vector2 = Vector2(160, 284)


## `cosmetic_id` "" is the default (plain background, or gold for `kind` THEME). `caption_key` replaces
## the name when given.
static func create(cosmetic_id: String, picture_size: Vector2, caption_key: String = "", kind: String = Cosmetics.HOME) -> Button:
	var tile := Button.new()
	tile.toggle_mode = true
	tile.focus_mode = Control.FOCUS_NONE
	tile.custom_minimum_size = picture_size + Vector2(0, 44)
	for state: String in ["normal", "hover"]:
		tile.add_theme_stylebox_override(state, _frame(Palette.BORDER, 3))
	for state: String in ["pressed", "hover_pressed"]:
		tile.add_theme_stylebox_override(state, _frame(Palette.ACCENT, 6))
	tile.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 8
	box.offset_top = 8
	box.offset_right = -8
	box.offset_bottom = -6
	box.add_theme_constant_override("separation", 4)
	tile.add_child(box)
	var picture: Control
	var texture: Texture2D = Cosmetics.texture(cosmetic_id)
	if kind == Cosmetics.THEME:
		picture = swatch(Cosmetics.theme_color(cosmetic_id))
	elif texture != null:
		picture = Cosmetics.backdrop(texture)
	else:
		var plain := ColorRect.new()
		plain.color = Palette.BG
		plain.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture = plain
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(picture)
	var key: String = caption_key
	if key.is_empty() and cosmetic_id.is_empty():
		key = "UI_THEME_GOLD" if kind == Cosmetics.THEME else "UI_DEFAULT"
	elif key.is_empty():
		key = Cosmetics.name_key(cosmetic_id)
	var name_label: Label = MenuUI.label(key, 20, Palette.TEXT)
	name_label.name = "Caption"
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(name_label)
	return tile


## A theme's look in small: a dark panel framed in its accent, a title bar and a button in it.
static func swatch(accent: Color) -> Control:
	var panel := PanelContainer.new()
	panel.name = "Swatch"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.BG
	style.border_color = accent
	style.set_border_width_all(4)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	for part: Array in [[0.6, 10], [1.0, 34]]:
		var bar := ColorRect.new()
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.color = accent
		bar.custom_minimum_size.y = part[1]
		bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if part[0] < 1.0 else Control.SIZE_FILL
		if part[0] < 1.0:
			bar.custom_minimum_size.x = 60
		column.add_child(bar)
	return panel


static func _frame(color: Color, width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.SURFACE
	style.border_color = color
	style.set_border_width_all(width)
	style.set_corner_radius_all(12)
	return style

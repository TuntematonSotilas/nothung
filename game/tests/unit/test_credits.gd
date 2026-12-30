extends GdUnitTestSuite

## Credits: every icon and music file shipped is credited, the same as in CREDITS.md (repository root).

const ICONS_DIR: String = "res://ui/icons"
const MUSIC_DIR: String = "res://assets/audio/music"
const SFX_DIR: String = "res://assets/audio/sfx"


func _files(directory: String, extension: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for file: String in DirAccess.get_files_at(directory):
		if file.get_extension() == extension:
			found.append(file)
	found.sort()
	return found


func _credits_md() -> String:
	var path: String = ProjectSettings.globalize_path("res://").path_join("../CREDITS.md")
	return FileAccess.get_file_as_string(path)


func test_every_icon_is_credited_and_every_credited_icon_exists() -> void:
	var credited: PackedStringArray = []
	for icon: Dictionary in Credits.ICONS:
		credited.append(icon["file"])
	credited.sort()
	assert_array(Array(credited)).is_equal(Array(_files(ICONS_DIR, "svg")))


func test_every_music_file_is_credited_and_every_credited_one_exists() -> void:
	var credited: PackedStringArray = []
	for track: Dictionary in Credits.MUSIC:
		credited.append(track["file"])
		assert_str(tr(track["title"])).is_not_equal(track["title"])
	credited.sort()
	assert_array(Array(credited)).is_equal(Array(_files(MUSIC_DIR, "ogg")))


func test_every_sound_effect_is_credited_and_every_credited_one_exists() -> void:
	var credited: PackedStringArray = []
	for sound: Dictionary in Credits.SOUNDS:
		credited.append(sound["file"])
		assert_str(tr(sound["label"])).is_not_equal(sound["label"])
	credited.sort()
	var shipped: PackedStringArray = _files(SFX_DIR, "wav") + _files(SFX_DIR, "ogg")
	shipped.sort()
	assert_array(Array(credited)).is_equal(Array(shipped))


func test_the_game_and_credits_md_say_the_same() -> void:
	var text: String = _credits_md()
	assert_str(text).is_not_empty()
	for icon: Dictionary in Credits.ICONS:
		var row: String = "| `%s` | %s | %s |" % [icon["file"], icon["icon"], icon["author"]]
		assert_bool(text.contains(row)).override_failure_message("CREDITS.md lacks: " + row).is_true()
	for track: Dictionary in Credits.MUSIC:
		assert_bool(text.contains("game/assets/audio/music/" + String(track["file"]))).is_true()
	for sound: Dictionary in Credits.SOUNDS:
		var path: String = "game/assets/audio/sfx/" + String(sound["file"])
		assert_bool(text.contains(path)).override_failure_message("CREDITS.md lacks " + path).is_true()


func test_icons_are_grouped_by_author_in_alphabetical_order() -> void:
	var groups: Array = Credits.icons_by_author()
	var authors: Array = groups.map(func(pair: Array) -> String: return pair[0])
	var sorted: Array = authors.duplicate()
	sorted.sort()
	assert_array(authors).is_equal(sorted)
	var count: int = 0
	for pair: Array in groups:
		count += (pair[1] as PackedStringArray).size()
	assert_int(count).is_equal(Credits.ICONS.size())


func test_the_engine_components_are_listed_with_their_licences() -> void:
	var lines: PackedStringArray = Credits.engine_components()
	assert_int(lines.size()).is_greater(5)
	assert_str(lines[0]).contains("Godot Engine")
	assert_str(lines[0]).contains("Expat")

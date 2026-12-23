extends GdUnitTestSuite

## Cosmetics: catalogue, buying (level then Rhinegold, once), the home background and the theme.

var _saved_profile: Dictionary
var _saved_path: String


func before_test() -> void:
	_saved_profile = SaveManager.profile.duplicate(true)
	_saved_path = SaveManager.path
	SaveManager.path = create_temp_dir("cosmetics_%d" % Time.get_ticks_usec()) + "/profile.json"
	SaveManager.profile = SaveManager.default_profile()


func after_test() -> void:
	SaveManager.path = _saved_path
	SaveManager.profile = _saved_profile
	Palette.apply_theme("")


func test_three_home_backgrounds_and_three_themes_each_with_its_name() -> void:
	var previous_locale: String = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	var kinds: Dictionary = {Cosmetics.HOME: 0, Cosmetics.THEME: 0}
	var levels: Array[int] = []
	for cosmetic: Dictionary in Cosmetics.LIST:
		kinds[cosmetic["kind"]] += 1
		levels.append(int(cosmetic["level"]))
		# A home background has its picture; a theme its colour, not gold.
		if cosmetic["kind"] == Cosmetics.HOME:
			assert_object(Cosmetics.texture(cosmetic["id"])).is_not_null()
		else:
			assert_object(Cosmetics.texture(cosmetic["id"])).is_null()
			assert_bool(Cosmetics.theme_color(cosmetic["id"]).is_equal_approx(Palette.GOLD)).is_false()
		assert_str(tr(Cosmetics.name_key(cosmetic["id"]))).is_not_equal(Cosmetics.name_key(cosmetic["id"]))
	assert_dict(kinds).is_equal({Cosmetics.HOME: 3, Cosmetics.THEME: 3})
	assert_array(levels).contains_exactly([5, 10, 15, 20, 25, 30])
	assert_str(tr(Cosmetics.name_key("theme_silver"))).is_equal("Silver")
	assert_str(tr(Cosmetics.name_key("theme_emerald"))).is_equal("Emerald")
	assert_str(tr(Cosmetics.name_key("theme_ruby"))).is_equal("Ruby")
	assert_int(int(Cosmetics.find("theme_ruby")["level"])).is_equal(30)
	assert_int(int(Cosmetics.find("theme_silver")["level"])).is_equal(10)
	assert_int(int(Cosmetics.find("theme_emerald")["level"])).is_equal(20)
	assert_object(Cosmetics.texture("")).is_null()
	assert_bool(Cosmetics.theme_color("").is_equal_approx(Palette.GOLD)).is_true()
	TranslationServer.set_locale(previous_locale)


func test_each_playable_faction_has_a_painted_default_board() -> void:
	for faction: StringName in [&"gods", &"nibelungs", &"walsungs", &"valkyries"]:
		var texture: Texture2D = Cosmetics.default_board_texture(faction)
		assert_object(texture).is_not_null()
		assert_int(texture.get_width()).is_equal(1080)
		assert_int(texture.get_height()).is_equal(640)
	var neutral_board: Texture2D = Cosmetics.default_board_texture(&"neutral")
	assert_object(neutral_board).is_not_null()
	assert_str(neutral_board.resource_path).ends_with("board_neutral_default.png")
	assert_int(neutral_board.get_width()).is_equal(1080)
	assert_int(neutral_board.get_height()).is_equal(640)


func test_buying_needs_the_level_then_the_rhinegold_and_happens_once() -> void:
	SaveManager.add_rhinegold(1000)
	assert_dict(Cosmetics.missing("home_rhine_depths")).is_equal({"level": 5, "rhinegold": 0})
	assert_bool(Cosmetics.buy("home_rhine_depths")).is_false()
	# Level 5: 20 + 30 + 40 + 50 XP.
	SaveManager.profile["xp"] = 140
	assert_bool(Cosmetics.buy("home_rhine_depths")).is_true()
	assert_bool(Cosmetics.is_owned("home_rhine_depths")).is_true()
	assert_int(SaveManager.rhinegold()).is_equal(850)
	assert_bool(Cosmetics.buy("home_rhine_depths")).is_false()
	assert_array(Cosmetics.owned(Cosmetics.HOME)).contains_exactly(["home_rhine_depths"])
	assert_array(Cosmetics.owned(Cosmetics.THEME)).is_empty()
	SaveManager.profile["xp"] = 10000
	SaveManager.profile["rhinegold"] = 399
	assert_dict(Cosmetics.missing("theme_emerald")).is_equal({"level": 0, "rhinegold": 1})
	assert_bool(Cosmetics.buy("theme_emerald")).is_false()


func test_only_an_owned_cosmetic_of_the_right_kind_can_be_used() -> void:
	assert_bool(Cosmetics.set_home_background("home_nibelheim")).is_false()
	SaveManager.profile["cosmetics"] = ["home_nibelheim", "theme_silver"]
	assert_bool(Cosmetics.set_home_background("theme_silver")).is_false()
	assert_bool(Cosmetics.set_home_background("home_nibelheim")).is_true()
	assert_str(Cosmetics.home_background()).is_equal("home_nibelheim")
	assert_bool(Cosmetics.set_theme("home_nibelheim")).is_false()
	assert_bool(Cosmetics.set_theme("theme_emerald")).is_false()
	assert_bool(Cosmetics.set_theme("theme_silver")).is_true()
	assert_str(Cosmetics.theme()).is_equal("theme_silver")
	# A cosmetic no longer owned falls back to the default.
	SaveManager.profile["cosmetics"] = []
	assert_str(Cosmetics.home_background()).is_empty()
	assert_str(Cosmetics.theme()).is_empty()
	Palette.apply_theme("")


func test_a_theme_recolours_the_accent_the_project_theme_and_the_duel_frames() -> void:
	var primary: StyleBoxFlat = ThemeDB.get_project_theme().get_stylebox("normal", "ButtonPrimary") as StyleBoxFlat
	assert_bool(Palette.ACCENT.is_equal_approx(Palette.GOLD)).is_true()
	assert_bool(primary.bg_color.is_equal_approx(Palette.GOLD)).is_true()
	assert_bool(Palette.DUEL_FRAME.is_equal_approx(Palette.BORDER)).is_true()
	Palette.apply_theme("theme_emerald")
	var emerald: Color = Cosmetics.theme_color("theme_emerald")
	assert_bool(Palette.ACCENT.is_equal_approx(emerald)).is_true()
	assert_bool(primary.bg_color.is_equal_approx(emerald)).is_true()
	assert_bool(ThemeDB.get_project_theme().get_color("font_color", "LabelAccent").is_equal_approx(emerald)).is_true()
	assert_bool(Palette.DUEL_FRAME.is_equal_approx(Palette.BORDER)).is_false()
	# From one theme to another, then back to gold.
	Palette.apply_theme("theme_silver")
	assert_bool(primary.bg_color.is_equal_approx(Cosmetics.theme_color("theme_silver"))).is_true()
	Palette.apply_theme("")
	assert_bool(primary.bg_color.is_equal_approx(Palette.GOLD)).is_true()
	assert_bool(Palette.DUEL_FRAME.is_equal_approx(Palette.BORDER)).is_true()

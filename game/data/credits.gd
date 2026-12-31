class_name Credits
extends RefCounted

## What the Credits screen shows (docs/functional/07-ui-ux.md): the author, the music (score, sample
## banks), the game-icons.net icons (CC BY 3.0: each icon's author must be credited) and the engine.
## The same list as CREDITS.md at the repository root; tests/unit/test_credits.gd keeps them in step
## and checks that every icon and music file shipped is credited.

const AUTHOR: String = "TuntematonSotilas"
const ICONS_SOURCE: String = "game-icons.net"
const ICONS_LICENCE: String = "CC BY 3.0 — creativecommons.org/licenses/by/3.0"

## A music file of assets/audio/music/: its title (translated), the score it was arranged from and the
## sample banks it was played with (proper names, not translated).
const MUSIC: Array[Dictionary] = [
	{
		"file": "rhine_motif.ogg",
		"title": "MUSIC_RHINE_MOTIF",
		"score": "Das Rheingold, Vorspiel — Schott, Mainz 1873 (IMSLP #33405)",
		"samples": "Philharmonia Orchestra (philharmonia.co.uk) · VSCO 2 Community Edition (CC0)",
	},
	{
		"file": "rhinegold_motif.ogg",
		"title": "MUSIC_RHINEGOLD_MOTIF",
		"score": "Das Rheingold, Erste Scene — Schott, Mainz (IMSLP #731441)",
		"samples": "Philharmonia Orchestra (philharmonia.co.uk) · VSCO 2 Community Edition (CC0)",
	},
	{
		"file": "valhalla_motif.ogg",
		"title": "MUSIC_VALHALLA_MOTIF",
		"score": "Das Rheingold, Zweite Scene — Schott, Mainz (IMSLP #731441)",
		"samples": "Philharmonia Orchestra (philharmonia.co.uk) · VSCO 2 Community Edition (CC0)",
	},
]

## Every sound effect of assets/audio/sfx/: what it is (translated) and where it comes from (a "UI_"
## key is translated, anything else is a proper name).
const SOUNDS: Array[Dictionary] = [
	{"file": "card_draw.wav", "label": "UI_SFX_CARD_DRAW", "credit": "Kenney — Casino Audio (CC0)"},
	{"file": "card_play.wav", "label": "UI_SFX_CARD_PLAY", "credit": "Kenney — Casino Audio (CC0)"},
	{"file": "attack.wav", "label": "UI_SFX_ATTACK", "credit": "rubberduck — 80 CC0 RPG SFX (CC0)"},
	{"file": "spell.wav", "label": "UI_SFX_SPELL", "credit": "Universfield — Pixabay"},
	{"file": "spell_attack.wav", "label": "UI_SFX_SPELL_ATTACK", "credit": "DavidDumaisAudio — Pixabay"},
	{"file": "leader_power.wav", "label": "UI_SFX_LEADER_POWER", "credit": "TommasoMotteran — Pixabay"},
	{"file": "victory.ogg", "label": "UI_SFX_VICTORY", "credit": "UI_CREDITS_OWN_BRASS"},
	{"file": "defeat.ogg", "label": "UI_SFX_DEFEAT", "credit": "UI_CREDITS_OWN_BRASS"},
]

## Every icon of ui/icons/ (card-type icons are drawn by the author and live elsewhere).
const ICONS: Array[Dictionary] = [
	{"file": "energy.svg", "icon": "Electric", "author": "Sbed"},
	{"file": "life.svg", "icon": "Hearts", "author": "Skoll"},
	{"file": "attack.svg", "icon": "Crossed swords", "author": "Lorc"},
	{"file": "pause.svg", "icon": "Pause button", "author": "Guard13007"},
	{"file": "end_turn.svg", "icon": "Next button", "author": "Delapouite"},
	{"file": "undo.svg", "icon": "Anticlockwise rotation", "author": "Delapouite"},
	{"file": "close.svg", "icon": "Cross mark", "author": "Lorc"},
	{"file": "settings.svg", "icon": "Cog", "author": "Lorc"},
	{"file": "nibelheim.svg", "icon": "Anvil impact", "author": "Lorc"},
	{"file": "refresh.svg", "icon": "Cycle", "author": "Lorc"},
	{"file": "victory.svg", "icon": "Laurel crown", "author": "Lorc"},
	{"file": "achievements.svg", "icon": "Trophy", "author": "Lorc"},
	{"file": "xp.svg", "icon": "Rune stone", "author": "Lorc"},
	{"file": "remove.svg", "icon": "Cancel", "author": "Sbed"},
	{"file": "my_decks.svg", "icon": "Card exchange", "author": "Delapouite"},
	{"file": "ring.svg", "icon": "Ring", "author": "Delapouite"},
	{"file": "interlude.svg", "icon": "Scroll unfurled", "author": "Lorc"},
	{"file": "boss.svg", "icon": "Crowned skull", "author": "Lorc"},
	{"file": "defeat.svg", "icon": "Broken shield", "author": "Lorc"},
	{"file": "faction_gods.svg", "icon": "Barbed spear", "author": "Lorc"},
	{"file": "faction_nibelungs.svg", "icon": "Anvil", "author": "Lorc"},
	{"file": "faction_walsungs.svg", "icon": "Broadsword", "author": "Lorc"},
	{"file": "faction_valkyries.svg", "icon": "Winged emblem", "author": "Lorc"},
	{"file": "faction_neutral.svg", "icon": "Waves", "author": "Lorc"},
	{"file": "trait_guard.svg", "icon": "Shield", "author": "Sbed"},
	{"file": "trait_flying.svg", "icon": "Fluffy wing", "author": "Lorc"},
	{"file": "trait_charge.svg", "icon": "Fist", "author": "Lorc"},
	{"file": "trait_invisible.svg", "icon": "Ghost", "author": "Lorc"},
	{"file": "trait_valhalla.svg", "icon": "Greek temple", "author": "Delapouite"},
	{"file": "sound_on.svg", "icon": "Speaker", "author": "Delapouite"},
	{"file": "sound_off.svg", "icon": "Speaker off", "author": "Delapouite"},
]


## The title key of a music file (its path or name), from MUSIC; "" if not credited.
static func music_title(path: String) -> String:
	for music: Dictionary in MUSIC:
		if music["file"] == path.get_file():
			return music["title"]
	return ""


## Icon names by author, the authors in alphabetical order: ["Delapouite", ["Next button", …]], …
static func icons_by_author() -> Array:
	var names: Dictionary = {}
	for icon: Dictionary in ICONS:
		var author: String = icon["author"]
		# PackedStringArray is copied by value: append, then store it back.
		var icons: PackedStringArray = names.get(author, PackedStringArray())
		icons.append(icon["icon"])
		names[author] = icons
	var authors: Array = names.keys()
	authors.sort()
	var result: Array = []
	for author: String in authors:
		result.append([author, names[author]])
	return result


## The engine's third-party components and their licences, as Godot lists them ("FreeType — FTL").
static func engine_components() -> PackedStringArray:
	var lines: PackedStringArray = []
	for component: Dictionary in Engine.get_copyright_info():
		var licences: PackedStringArray = []
		for part: Dictionary in component["parts"]:
			var licence: String = part["license"]
			if not licence in licences:
				licences.append(licence)
		lines.append("%s — %s" % [component["name"], ", ".join(licences)])
	return lines

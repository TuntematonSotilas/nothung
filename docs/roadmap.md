# Roadmap

> Development milestones from the spec to the first Google Play release, with progress tracking.
> Status: Draft · Last updated: 2026-12-31

Principle: reach a **playable match on the phone** as early as possible (milestone 3), then measure match length to validate the rules (Götterdämmerung at turn 10, Ring curse) before building the meta and the campaign.

Tick items (`- [x]`) as they are done. A milestone is complete when its **Done when** criterion is met.

## Overview

| # | Milestone | Done when… | Status |
|---|-----------|------------|--------|
| 0 | [Foundations](#0--foundations) | Tests run headless from the command line | Done |
| 1 | [Rules engine](#1--rules-engine-headless) | A scripted match runs to the end in a test | Done |
| 2 | [Card pipeline](#2--card-pipeline) | The validator rejects an invalid card | Done |
| 3 | [**Playable match**](#3--playable-match) | A full match vs AI on the phone | Done |
| 4 | [AI & balancing](#4--ai--balancing) | Average match length 5–7 min | Done |
| 5 | [Menus & meta](#5--menus--meta) | Full loop without debug tools | Done |
| 6 | [Progression & rewards](#6--progression--rewards) | A player has goals beyond the next match: level, achievements and their rewards | Done (background artwork in milestone 9) |
| 7 | [Test matches](#7--test-matches) | Artifacts and the Ring checked in real matches on the phone | Done |
| 8 | [Campaign](#8--campaign) | The four chapters and the epilogue playable | Done (native review in milestone 11) |
| 9 | [Art](#9--art) | Every visual painted: no placeholder or stand-in left | In progress |
| 10 | [Audio](#10--audio) | Music and sound effects in the game | In progress |
| 11 | [Release](#11--release) | Internal build on Google Play | To do |

```mermaid
flowchart LR
    M0[0 Foundations] --> M1[1 Rules engine] --> M3[3 Playable match]
    M0 --> M2[2 Card pipeline] --> M3
    M3 --> M4[4 AI & balancing] --> M5[5 Menus & meta] --> M6[6 Progression] --> M7[7 Test matches] --> M8[8 Campaign] --> M9[9 Art] --> M10[10 Audio] --> M11[11 Release]
```

## 0 — Foundations

- [x] Godot project, portrait 1080×1920, GL Compatibility ([architecture](technical/01-architecture.md))
- [x] Splash screen; default Godot boot splash disabled ([UI implementation](technical/06-ui-implementation.md#splash))
- [x] UI theme + palette ([UI implementation](technical/06-ui-implementation.md#theme))
- [x] App icon and Android export preset, package `io.github.tuntematonsotilas.nothung` ([build & release](technical/10-build-and-release.md#export-presets))
- [x] Install gdUnit4 (v6.2.2, pinned) and headless test suite ([testing](technical/09-testing.md))
- [x] Folder skeleton (`core/`, `ai/`, `autoload/`, `data/`, `tests/`…) ([project structure](technical/02-project-structure.md))
- [x] Autoloads: `SceneRouter` (fade, history, back button), `SaveManager` (atomic JSON, backup, migrations), `Settings` (ConfigFile, language)
- [x] Localisation setup: CSV with EN source + DE / ES / FR columns, language setting; splash texts translated
- [x] Game translated into DE / ES / FR (menus, duel, all cards); a test fails on untranslated texts. Native-speaker review still to do
- [x] Split the export preset into `Android Debug` (`.apk`) and `Android Release` (`.aab`), as documented
- [x] APK build scripts: `tools/build_apk.sh` (Bash) and `tools/build_apk.ps1` (PowerShell), debug by default, `--release` / `-Release` with the release keystore ([README](../README.md#6-build-the-apk))

## 1 — Rules engine (headless)

No `Node` dependency; everything tested ([game engine](technical/04-game-engine.md), [data model](technical/03-data-model.md)).

- [x] `CardData`, `AbilityData`, `ConditionData`, `EffectData` resources; `LeaderData`, `DeckData`
- [x] `GameState`, `PlayerState`, `Zone`, `CardInstance`; seeded RNG; `duplicate_state()`
- [x] `Match` API: setup, opening hand + Redraw, turn phases, legal actions
- [x] Actions: play card, attack, Leader ability, end turn
- [x] Energy, combat, traits (Guard, Charge, Flying, Valhalla), triggers and data-driven effects
- [x] Relic bearer restrictions, conditional reforging and shattering when a bearer dies
- [x] The Ring (bonus, curse, stealing) and Götterdämmerung
- [x] Victory / defeat / draw
- [x] Integration test: full scripted match + recorded-action replay with state hash ([determinism helpers](technical/09-testing.md#determinism-helpers))

## 2 — Card pipeline

- [x] `cards/<faction>.md` format ([card authoring](technical/03-data-model.md#card-authoring-pipeline))
- [x] Converter `cards/*.md` → `game/data/cards/**/*.tres` + English localisation entries
- [x] Validator (unknown trait / effect / trigger = error) + check mode that fails on a diff (run before committing)
- [x] First ~20 cards: Gods vs Nibelungs (tutorial matchup) + 2 Leaders (Wotan, Alberich)
- [x] Two starter decks

## 3 — Playable match

- [x] Duel screen layout (portrait) ([UI / UX](functional/07-ui-ux.md#duel-screen-layout-portrait-draft))
- [x] `CardView` with placeholder art (frame colour by faction, rarity badge, generated rules text)
- [x] Hand, board, Leader, Energy and Life views driven by `Match` events
- [x] Input: drag-and-drop + tap-tap mode; long press → zoom
- [x] Opening hand screen with Redraw
- [x] Easy AI on a worker thread ([AI opponent](technical/05-ai-opponent.md))
- [x] Results screen
- [x] **Play a full match on the phone**
- [x] Animations: spell, attack (lunge + damage numbers), draw, unit destroyed; speed setting respected
- [x] Götterdämmerung explanation popup; per-player turn counter and countdown from turn 7

## 4 — AI & balancing

- [x] Improve Easy AI action selection: evaluate card value, lethal attacks and favorable trades; after playtest, Easy makes mistakes (35 %, never missing a win): Normal now beats it 36 / 40
- [x] Normal (greedy over simulated actions) and Hard (information-set MCTS) difficulties; AI profiles with personalities; AI never sees the opponent's hand; non-blocking AI thread in the duel ([AI opponent](technical/05-ai-opponent.md))
- [x] AI vs AI soak tests: no crash, no illegal move ([testing](technical/09-testing.md))
- [x] Match-length and win-rate stats per starter deck ([AI soak baseline](technical/09-testing.md#ai-soak))
- [x] Tune Götterdämmerung start from the stats: stays at turn 10 (fires in 45–58 % of matches, 8.7–9.6 turns per player) ([AI soak](technical/09-testing.md#ai-soak))
- [x] Remaining cards to ~80 (4 factions + Neutral) ([cards](functional/04-cards.md))
  - [x] Wälsungs: 15 cards, Leader Siegfried, starter deck
  - [x] One Legendary per faction: Wotan's Spear (Gods), Tarnhelm (Nibelungs), Nothung (Wälsungs); Invisible trait. Balance: Gods 59 % vs Nibelungs, Wälsungs 53 % vs Gods, Nibelungs 55 % vs Wälsungs
  - [x] Valkyries: 15 cards (one per sister, two unnamed heroes), Leader Brünnhilde, Legendary *Ride of the Valkyries*, starter deck. All 12 starter matchups within 40–60 % ([AI soak](technical/09-testing.md#ai-soak))
  - [x] Neutral: 20 cards (Rhinemaidens, Woodbird, Norns, Erda, Giants, Gibichungs, Hunding), Legendary *Hagen*; Fafner, Hagen and *The Giants' Wage* can take the Ring (since 2026-12-01 only Fafner among Neutral cards, plus *The Wanderer* and *Neidhöhle*). Covered by the AI soak with a test deck (Alberich + each Neutral card once)
  - [x] Gods and Nibelungs up to 15 cards each: Froh, Fricka's Rams, The Wanderer, Rainbow Bridge; Alberich the Toad, Mime's Cave, The Anvils of Nibelheim — 80 cards in all, every starter matchup within 43–57 %
  - [x] *Potion of Forgetfulness* (Neutral spell, Epic, 5): take control of an enemy unit costing 4 or less — new `take_control` effect; 81 cards
- [x] Match length checked on the phone: 5–7 min on average (2026-11-19)

## 5 — Menus & meta

- [x] Duel polish after playtest: opening hand with **New hand** (as often as wanted) and **Keep**, green targets on the player's side, animated victory / defeat icon (twice, then still), artifacts in their own column on the right of each play area
- [x] Title and main menu around the current deck (Leader portrait, tap to change, My decks under it); Campaign / Quick match; Nibelheim with the Rhinegold and Settings (cog) in the top corners; Collection small at the bottom; Campaign greyed out until it exists ([UI implementation](technical/06-ui-implementation.md#menus))
- [x] Quick match (your deck ready to play / opponent starter deck or Random / difficulty, last choices remembered)
- [x] Collection screen: every card with the copies owned, faction chips + filters (cost, type, rarity, trait, owned / missing), card shown large; new profile owns the four starter decks
- [x] Deck builder (one deck per faction — the starter copies, fixed name, no create / duplicate / delete —, tap to add / tap to remove (no drag and drop), count gauge, Auto-fill and Starter deck buttons, starter decks copied as editable decks, 12 slots), Quick match with the player's decks ([game modes](functional/05-game-modes.md#deck-builder))
- [x] Nibelheim (card crafting with Rhinegold) + Quick match rewards ([progression](functional/06-progression.md))
- [x] Profile save (atomic JSON, backup, migrations, removed cards → Rhinegold) ([persistence](technical/07-persistence.md)): collection, Leaders, decks, Rhinegold
- [x] Resume an interrupted match (Quick match; campaign duels will add their own fields) ([persistence](technical/07-persistence.md#resume-an-interrupted-match))
- [x] Settings: music / sound-effect volumes, language, reset progress ([UI implementation](technical/06-ui-implementation.md#menus))
- [x] Checked on the phone: scrolling the card grids with a finger (a scroll does not open a card), resuming after the app is force-stopped mid-duel, menu titles clear of the notch (2026-11-20)

## 6 — Progression & rewards

Achievements, the player level, Leader powers and cosmetics are done; the background artwork is in the [art & audio track](#art--audio-track-in-parallel). Later ideas: [progression ideas](functional/06-progression.md#ideas-to-refine-2026-11-20).

- [x] Decide the scope: achievements, a player level that locks nothing (Rhinegold, then cosmetics), campaign chapters story-gated (decided 2026-11-20); Leader powers decided the same day (upgrades, level + Rhinegold); cosmetics keep their open questions in their own item below
- [x] Achievements: 33 achievements paying Rhinegold and XP once claimed in their screen, with cumulative milestones for wins, match actions, crafting, Leader powers and backgrounds; Quick-match progress is taken back with an undone winning play. Achievements screen (trophy in the main menu), shown on the results and in Nibelheim ([achievements](functional/06-progression.md#achievements))
- [x] Player level: XP from every finished Quick match (10, or 20 / 30 / 40 for a win) and from achievements (25); 20 + 10 × (n − 1) XP a level, up to level 30; +40 Rhinegold a level, claimed in the main menu; shown in the main menu and on the results; chapters stay story-gated ([player level](functional/06-progression.md#player-level))
- [x] Cosmetics: 3 home backgrounds and 3 themes (Silver, Emerald, Ruby), from levels 5 to 30, bought with Rhinegold in Nibelheim (Cosmetics tab), both chosen in Settings; a theme recolours the UI accent and the duel frames; the deck boards were dropped ([cosmetics](functional/06-progression.md#cosmetics))
- [x] Leader powers: two upgraded versions of each Leader's ability, unlocked in Nibelheim (Leaders tab) with a level and Rhinegold (5 / 300, 10 / 600), chosen per deck in the deck editor (a power just bought is set on all the Leader's decks); the AI draws one at random; tuned with the soak to about +10 points ([Leader powers](functional/06-progression.md#leader-powers))
- [x] Profile v4 (achievements claimed by hand) and v5 (level rewards claimed by hand in the main menu); unlocked cosmetics will add their own keys

## 7 — Test matches

Real matches on the phone, once the deck choice of milestone 5 exists.

- [x] Test a match with artifacts on the phone:
  - [x] *Wotan's Spear*
  - [x] *The Valkyrie Rock*
  - [x] *Tarnhelm*: attach it and verify Invisible
  - [x] *Nothung*: shatters, then is reforged by Siegmund
- [x] Test a match with the Ring: forge it with *Renunciation of Love* (Nibelungs), check the holder's bonus (+2 Energy and 1 card with Alberich, +1 Energy otherwise), the curse at the start of each of the holder's turns (moved from the end on 2026-11-30) (1, 2, then 2 Life: capped at 2 on 2026-12-01), taking it with *The Wanderer*, *Neidhöhle* or *Fafner*, and *Waltraute* destroying it (checked 2026-12-03: kept as is)

## 8 — Campaign

Rules decided on 2026-12-03 ([campaign](functional/05-game-modes.md#campaign)).

- [x] Decide the rules: optional tutorial, four starter decks from the start, hero and deck set by the story, difficulty by chapter (Easy / Normal / Normal / Hard), special rules, defeat without penalty, dialogues with portraits, Rhinegold + XP + achievements
- [x] Campaign screen: every chapter in one list of acts, scenes and stages (the chapter map was dropped on 2026-12-08); dialogues with portraits (a silhouette in the faction's colour until painted; the speaker's name in that colour), full screen like a visual novel (the speaker half over a black band, left or right, the text centred beside them; cut-out Leader portraits; a duel's introduction, an Interlude; no dialogue after a duel since 2026-12-09); Campaign opens it from the main menu; chapters written in `campaign/*.md` and generated by the card pipeline ([campaign sources](technical/03-data-model.md#campaign-sources))
- [x] Campaign duels: hero and deck set by the story, fixed opponent, difficulty by chapter; Continue / Retry / Back to the campaign; resumed as campaign duels
- [x] Campaign duels: special rules (starting Life / Energy, cards or the Ring in play; the survive / destroy objectives were removed on 2026-12-22) and AI personalities, in a "Special rules" table of `campaign/*.md`; shown in the stage panel and the duel
- [x] ~~The AI weighs the player's campaign objective~~ — campaign objectives removed (2026-12-22): every duel is won at 0 Life
- [x] Interludes ([game modes](functional/05-game-modes.md#interludes-non-combat-stages)): one per scene (*Das Rheingold*) or act, opening it; a dialogue whose choices are the hero's replies, 2–3 endings (one canon) paying Rhinegold + XP once; ending screen; endings in the list and panel; written in `campaign/*.md`, checked by the pipeline
- [x] An illustration per Interlude step: `assets/art/interludes/<stage>/<step>.png`, found by name, behind the step's lines instead of the backdrop (fading in), misnamed files rejected by the pipeline; optional: one backdrop per stage is planned (2026-12-18), no step illustration
- [x] Rewards: Rhinegold on a duel's first win, XP for every finished duel; campaign progress in the profile
- [x] Campaign achievements (each chapter, each boss): the prologue's *The Toad Caught* (Alberich) and *Entry into Valhalla*; *Die Walküre*'s *Nothung!* (Hunding), *Wotan's Farewell* and *The Magic Fire*; *Siegfried*'s *Dragon Slayer*, *The Broken Spear* and *Brünnhilde Awakened*; *Götterdämmerung*'s *Siegfried's Funeral March*, *Zurück vom Ring!* and *The Ring Returned to the Rhine*
- [x] Tutorial offered once at the first launch (Play the tutorial opens the Campaign / Not now; 2026-12-28)
- [x] Tutorial in scene 1: the duel pauses the first time a card kind, an action, a trait or the Ring appears, the rest dimmed, and explains it (Got it / Skip the explanations); decided 2026-12-11 instead of scripted hands and AI moves; 2026-12-17: card parts on an enlarged card, traits after the basics, "Tutorial complete" in a frame centred above the result on the victory screen (2026-12-18), a Tutorial badge
- [x] Stages by the operas' acts and scenes (decided 2026-12-04); an Interlude per scene or act, about 9 stages a chapter (decided 2026-12-08)
- [x] Prologue (*Das Rheingold*, 9 stages: four Interludes — the Rhine's depths, the price of Valhalla, the Nibelheim hoard, the Giants' wage — and the tutorial against the Rhinemaidens, the Giants, Alberich, the ransom, Fafner against Fasolt; draft texts, native review to do), chapter 1 (*Die Walküre*, 9 stages in `campaign/walkure.md`: four Interludes — the storm-driven guest, flight through the forest, the annunciation of death (a duel until 2026-12-21: the libretto has no fight), the Valkyries' rock — and Hunding's challenge, the sword in the ash tree, the fight (Hunding), the ride of the Valkyries, Wotan's farewell; draft texts, native review to do), chapter 2 (*Siegfried*, 8 stages in `campaign/siegfried.md`: three Interludes — the Wanderer's wager, tracking Fafner, through the magic fire — and the forging of Nothung (Mime), the dragon (Fafner), before Neidhöhle (Alberich), Mime's betrayal, the broken spear (the Wanderer); draft texts, native review to do), chapter 3 (*Götterdämmerung*, 10 stages in `campaign/gotterdammerung.md`, decided 2026-12-17: four Interludes — dawn on the rock, the potion of forgetting, Hagen's watch, the Rhine journey — and the Gibichung hall (Gunther), the Ring torn away (Brünnhilde), Hagen's call, Siegfried's death (Hagen), the immolation (Hagen), then the epilogue, a dialogue; Siegfried, then Brünnhilde for Hagen's call and the immolation; draft texts, native review to do)

## 9 — Art

No code dependency: the game finds each picture by its name and shows a stand-in until then ([art & audio](functional/08-art-and-audio.md), [art tools](tools/art-tools.md), [artwork policy](tools/art-tools.md#artwork-policy)). Counts as of 2026-12-18.

Done:

- [x] Card colour system, faction palette, rarity colours (letter badge)
- [x] Art direction: Romantic painting
- [x] App icon: Nothung through the Ring
- [x] Card frames drawn by the game: rectangles, double border with a motif by type (spell / artifact / relic), faction colour on border + name banner, rarity letter badge ([card frames](functional/08-art-and-audio.md#card-frames))
- [x] Faction icons (game-icons.net)
- [x] Trait icons (game-icons.net: Shield, Fluffy wing, Fist, Ghost, Greek temple)

Logo and store graphics (0 / 3):

- [ ] Full logo with the title, built on the icon emblem (also the main menu's title and the boot splash)
- [ ] Store icon 512 × 512 (from the app icon)
- [ ] Feature graphic 1024 × 500 (with the logo)

Leaders — `game/assets/art/cards/<leader_id>_leader.png` (5 / 12):

- [x] Playable Leaders (4 / 4): Wotan, Alberich, Siegfried, Brünnhilde
- [ ] Campaign Leaders (1 / 8): Woglinde done (her head study, 2026-12-24); Fasolt, Fafner, Siegmund, Hunding, Mime, Gunther, Hagen

Card illustrations — `game/assets/art/cards/<card_id>.png` (4 / 81):

- [ ] Gods (1 / 15): *Wotan's Ravens* done
- [ ] Nibelungs (0 / 15)
- [ ] Wälsungs (0 / 15)
- [ ] Valkyries (0 / 15)
- [ ] Neutral (3 / 21): *Woglinde*, *Wellgunde*, *Flosshilde* done (the Rhinemaidens' head studies, 2026-12-24)

Backgrounds and boards (5 / 8):

- [ ] Home backgrounds, 1080 × 1920 (0 / 3; generated placeholders today):
  - [ ] *The Rhine Depths* — `backgrounds/home_rhine_depths.png`
  - [ ] *Nibelheim* — `backgrounds/home_nibelheim.png`
  - [ ] *Valhalla in Flames* — `backgrounds/home_valhalla_burning.png`
- [x] Default duel boards, 1080 × 640 (5 / 5): Gods, Nibelungs, Walsungs, Valkyries, Neutral campaign opponents — `boards/board_<faction>_default.png`

Campaign — speakers' portraits, `game/assets/art/portraits/<speaker>.png` (8 / 27; a silhouette in the faction's colour until then): each is cut out of the speaker's card illustration (same id; the Norn from *The Norns*) by `tools/cutout_portrait.py`, once that card is painted, or of a head study painted for the dialogues (the Rhinemaidens):

- [x] Done from the Leaders' art (5): Wotan, Alberich, Brünnhilde, Siegfried, the Wanderer (Wotan's)
- [x] The Rhinemaidens (3), painted heads: Woglinde, Wellgunde, Flosshilde
- [ ] *Das Rheingold* (0 / 8): Fricka, Freia, Donner, Loge, Fasolt, Fafner, Mime, Erda
- [ ] *Die Walküre* (0 / 6): Siegmund, Sieglinde, Hunding, Gerhilde, Helmwige, Waltraute
- [ ] *Siegfried* (0 / 1): the Woodbird
- [ ] *Götterdämmerung* (0 / 4): a Norn, Gunther, Gutrune, Hagen

Campaign — dialogue backdrops, `game/assets/art/dialogues/<id>.png`, 1080 × 1920, set per stage in `backdrop` (0 / 36; a plain background until then):

- [ ] *Das Rheingold* (0 / 9):
  - [ ] Duel introductions (0 / 5)
  - [ ] Interludes (0 / 4)
- [ ] *Die Walküre* (0 / 9):
  - [ ] Duel introductions (0 / 5)
  - [ ] Interludes (0 / 4)
- [ ] *Siegfried* (0 / 8):
  - [ ] Duel introductions (0 / 5)
  - [ ] Interludes (0 / 3)
- [ ] *Götterdämmerung* (0 / 10):
  - [ ] Duel introductions (0 / 5)
  - [ ] Interludes (0 / 4)
  - [ ] Epilogue (0 / 1)

## 10 — Audio

- [x] Music rendering tool `tools/music/`: a Python sampler from free recordings of real instruments (Philharmonia horns, VSCO contrabass and bassoon), sample download script, WAV / OGG / MIDI output ([rendering pipeline](tools/audio-tools.md#rendering-pipeline-toolsmusic))
- [x] First leitmotif validated by ear: the Rhine motif of the *Das Rheingold* prelude (`tools/music/rhine_motif.py`, score linked in [audio tools](tools/audio-tools.md#scores))
- [x] Audio playback: the `AudioManager` autoload on the `Music` bus (fades between screens, played again after a pause); the Rhine motif during the *Rhine's depths* Interlude (scene 1) ([UI implementation](technical/06-ui-implementation.md#audio))
- [x] Second leitmotif: the Valhalla motif of *Das Rheingold* scene 2, with the VSCO string sections (`tools/music/valhalla_motif.py`), during *The Price of Valhalla* Interlude (scene 2)
- [ ] Campaign duel music, one per duel (decided 2026-12-31): played by the duel until its result (`CampaignProgress.STAGE_MUSIC`); first the Rhinegold motif in the tutorial duel (`tools/music/rhinegold_motif.py`)
- [ ] Leitmotif stingers ([list](tools/audio-tools.md#leitmotifs-to-produce-first-from-08-art-and-audio)): Rhinegold when earning Rhinegold, Valhalla, Ride, Sword, Curse…
- [ ] Background music loops per board / chapter
- [x] Credits: the sample banks of the shipped music in `CREDITS.md` (Philharmonia, VSCO 2 CE); keep it up to date with each new render
- [x] In-game Credits screen (Settings → About → Credits): author, music, icons by author (required by CC BY 3.0), Godot's licence and its components (folded behind a button); `data/credits.gd` kept the same as `CREDITS.md` by a test ([UI/UX](functional/07-ui-ux.md))
- [x] Sound effects in the duel: card drawn, card played, attack, spell (CC0 recordings), victory and defeat (brass pieces composed with `tools/music/stingers.py`), credited on the Credits screen

## 11 — Release

- [ ] Every card illustrated (no placeholder left), see [milestone 9](#9--art)
- [ ] Store listing: screenshots, descriptions in EN / DE / ES / FR (the graphics in [milestone 9](#9--art))
- [ ] Privacy policy, data safety form, content rating ([store checklist](technical/10-build-and-release.md#store-requirements-checklist))
- [ ] Native-speaker review of the DE / ES / FR texts: menus, cards, tutorial and the campaign's dialogues, Interludes and endings (drafts today)
- [ ] Manual test checklist on reference + low-end + tall-aspect devices ([testing](technical/09-testing.md#manual-test-checklist-release))
- [ ] Signed `.aab` → Internal testing → Closed testing

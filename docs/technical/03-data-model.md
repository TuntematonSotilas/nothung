# Data model

> How cards, decks and effects are represented as data. Implements [functional/04-cards.md](../functional/04-cards.md).
> Status: Draft · Last updated: 2026-12-08

## Principles

- **Data-driven**: a new card should normally need *zero* new code — only a new row in `cards/<faction>.md` composed of existing effects.
- **Static vs runtime**: `CardData` (immutable definition, a `Resource`) is separate from `CardInstance` (runtime object in a match, `RefCounted`).
- **Stable IDs**: saves and decks reference cards by `id: StringName`, never by file path.

## Static definitions (Resources)

```gdscript
class_name CardData
extends Resource

enum Type { UNIT, SPELL, ARTIFACT }
enum Rarity { COMMON, RARE, EPIC, LEGENDARY }

@export var id: StringName
@export var faction: StringName          # &"gods", &"nibelungs", … , &"neutral"
@export var type: Type
@export var subtypes: Array[StringName]  # &"dwarf", &"weapon"…
@export var rarity: Rarity
@export var cost: int
@export var attack: int                  # units only
@export var health: int                  # units only
@export var keywords: Array[StringName]  # &"guard", &"charge"…
@export var bearer: Array[StringName]    # Relics only: allowed subtypes or card ids (&"walsung"); empty = any unit
@export var abilities: Array[AbilityData]
@export var leitmotifs: Array[StringName]
@export var art: Texture2D               # optional until the art track fills it
# name / rules text come from translation keys derived from `id`
```

```gdscript
class_name AbilityData
extends Resource

@export var trigger: StringName          # &"on_play", &"on_death", &"start_of_turn"…
@export var condition: ConditionData     # optional
@export var cost: int                    # used by a Leader ability
@export var effects: Array[EffectData]   # ordered, each effect carries its target
```

`EffectData` is a typed Resource with a `Kind`, `Target`, numeric values, an optional keyword, an optional `CardData` reference and an optional `bonus_faction` (damage doubled against that faction). Supported kinds are damage, draw, energy, summon, heal, buff, transform, resurrect, Ring create/steal/return, reforge, create artifact and take control. `ConditionData` supports `controls(card_id)` (a unit, artifact or Leader you control) and `holds_ring`.

Other resources: `LeaderData` (life, ability, `powers`: the two `LeaderPowerData` — ability, level, price — of [Leader powers](../functional/06-progression.md#leader-powers); `with_power(index)` returns a copy whose `ability` is that power's, so the engine only reads `ability`; `ability_key()` gives its translation keys), `DeckData` (leader + ordered card definitions), `CampaignChapterData` (`order`, AI `difficulty`, `stages` in story order), `CampaignStageData` (act and scene, kind — tutorial, duel, boss or Interlude —, the player's deck and the opponent's (each with its Leader: the hero set by the story), the Rhinegold of the first win, the `backdrop` of its dialogues (`backdrop_texture()`), `hero()` — the player's Leader or the Interlude's replier, as a speaker —, the duel's introduction `before`, its special `rules` — `MatchRules`: per player `life`, `energy`, `cards_0` / `cards_1` in play, `hand_0` / `hand_1` dealt in the opening hand, `ring_holder`, the player's `objective` (WIN, SURVIVE `turns`, DESTROY `target`) — and `ai_personality`), `DialogueLineData` (speaker, faction, text key), and for an Interlude ([Interludes](../functional/05-game-modes.md#interludes-non-combat-stages)) the stage's `nodes` (`InterludeNodeData`: id, lines, then 2–3 `InterludeChoiceData` — the hero's reply: speaker, faction, text key, next step or ending — or a `next` step or an `ending`; the first node starts) and `endings` (`InterludeEndingData`: id, canon, Rhinegold, XP) — see [campaign sources](#campaign-sources). An Interlude step's illustration is found by name, `assets/art/interludes/<stage>/<step>.png` (`CampaignStageData.illustration(step)`, null when not painted); the pipeline rejects a picture whose stage is not an Interlude or whose step does not exist. Campaign texts go in the localisation file, like card names.

The rules-engine Resources are implemented in `game/data/cards/` and `game/data/{leaders,decks}/`: `CardData`, `AbilityData`, `ConditionData`, `EffectData`, `LeaderData`, and `DeckData`. For the initial engine milestone, `DeckData.cards` contains `CardData` references (the Markdown card pipeline and ID-to-resource database are milestone 2); authored definitions are treated as immutable during a match. `CardData.is_ring`, `attachable`, `bearer`, relic bonuses, `bonus_damage_faction`, and `shatters_into` encode signature artifact and combat cases in data; the Ring's named Alberich bonus is a game-specific rule.

## Runtime model (RefCounted)

```mermaid
classDiagram
    class GameState {
      +int turn
      +int active_player
      +Phase phase
      +Array~PlayerState~ players
      +RandomNumberGenerator rng
      +int ring_holder
      +int ring_turns_held
      +duplicate_state() GameState
    }
    class PlayerState {
      +int life
      +int energy
      +int max_energy
      +int turns_taken
      +Zone deck
      +Zone hand
      +Zone board
      +Zone artifacts
      +Zone graveyard
      +Zone banished
    }
    class CardInstance {
      +int uid
      +CardData data
      +int owner
      +int attack
      +int health
      +Array~StringName~ statuses
      +bool exhausted
      +bool can_attack
      +CardInstance relic
    }
    GameState "1" --> "2" PlayerState
    PlayerState --> CardInstance
    CardInstance --> CardData
```

- `uid` is unique per match (cards with the same `CardData` are distinguishable).
- `duplicate_state()` performs a deep copy for AI simulation.
- `relic`: the Relic attached to this unit (`null` if none; max 1 — [Relic rules](../functional/03-game-rules.md#relics-equipment)). An attached Relic is not in any zone while attached.
- `ring_holder`: index of the player holding the Ring, `-1` if it is not in play; `ring_turns_held` drives the curse and resets when the Ring changes hands ([The Ring](../functional/03-game-rules.md#the-ring-signature-mechanic)).
- `duplicate_state()` copies zones, instances, statuses, attached Relics and RNG state; immutable definitions remain shared.

## Card authoring pipeline

> **Decision (2026-10-09):** Cards are authored as **Markdown tables** in `cards/<faction>.md` (source of truth) and converted to `.tres` by a script. See [ADR-0002](../adr/0002-cards-authored-in-markdown.md).

Why Markdown: readable on GitHub and in VS Code, easy to diff and review, the whole card set of a faction fits on one page for balancing.

### Source format

One file per faction (`cards/gods.md`, `cards/nibelungs.md`, `cards/walsungs.md`, `cards/valkyries.md`, `cards/neutral.md`), one table row per card. Leaders, Leader powers and starter deck lists use the same tabular format in `cards/leaders.md`, `cards/leader_powers.md` and `cards/starter_decks.md`.

```markdown
| id | name | type | subtypes | rarity | cost | atk | hp | keywords | bearer | abilities | leitmotifs |
|----|------|------|----------|--------|------|-----|----|----------|--------|-----------|------------|
| alberich_lord | Alberich, Lord of the Nibelungs | unit | dwarf | legendary | 4 | 3 | 4 | | | on_play: gain_energy(2); on_play[holds_ring]: draw(1) | energy, ring |
| loge | Loge | unit | god | rare | 4 | 2 | 3 | | | on_play: damage(all_enemy_units, 2) | fire |
| renunciation_of_love | Renunciation of Love | spell | | common | 2 | | | | | on_play: create_ring(); on_play: draw(1) | ring |
```

- `faction` comes from the file name.
- `bearer` is filled for Relics only (subtypes or card ids, comma-separated); empty = any unit.
- **Relics** (artifact with the `relic` subtype): `atk` / `hp` are the bearer bonus and `keywords` the traits the bearer gains. `shatters_into(card_id)` in `keywords` names the artifact the relic leaves in your artifacts when its bearer dies (e.g. `nothung`: `shatters_into(nothung_broken)`).
- Effect arguments worth knowing: `damage(target, amount, faction)` doubles the damage against that faction (Siegfried: `damage(selected_unit, 1, gods)`); `create_artifact(card_id)` puts an artifact into your artifacts; `take_control(selected_unit, max_cost)` moves an enemy unit costing `max_cost` or less (0 = any) to your board, with its relic — it cannot attack that turn, and there must be room on your board; `reforge(card_id)` turns an artifact into `card_id` at no extra cost — from the artifact itself, or from another card when the result's `shatters_into` form is among your artifacts (Siegmund reforges *Nothung (broken)*); `buff(target, atk, hp, charge)` lets the unit attack this turn.
- `name` is the **English** source text; the converter writes them into the `en` column of the localisation file. Until translated, new strings are copied to other locale columns (a test then fails until they are translated in the CSV); existing translations are preserved. Rules text is generated in English only: translate it in the CSV with the [glossary](06-ui-implementation.md#glossary).
- `abilities` uses a small syntax: `trigger[condition]: effect(args); …`. Each clause has one effect; multiple effects use multiple clauses. Every trigger, condition, effect, target and trait must be implemented by the engine; unknown names are errors.
- Rules text shown on the card is **generated from `keywords` + `abilities`**, so it can never disagree with the actual behaviour. Consecutive abilities with the same trigger share one line ("On play: Create the Ring and draw 1 card."); the same effect twice stays two lines merged into "(×2)". Hand translations of a merged line are updated in the CSV by hand.
- `leaders.md` defines each Leader's faction, Life, ability name (`ability_name`, required when the Leader has an ability, shown on the duel screen), activated effect and Energy cost. The converter also writes `LEADER_<ID>_ABILITY_NAME` and `LEADER_<ID>_ABILITY_TEXT` (effect only) to the localisation file. `leader_powers.md` lists powers 1 and 2 of each Leader with an ability (`leader | power | name | cost | ability | level | price`); the converter writes them into the Leader's `.tres` and `LEADER_<ID>_POWER<n>_NAME` (German name, every language) / `_TEXT` (effect, to translate). `starter_decks.md` lists the 20 card IDs in each starter deck.

### Campaign sources

One file per chapter, `campaign/<chapter>.md` (`campaign/rheingold.md`, `campaign/walkure.md`, `campaign/siegfried.md`), one table per `## Section`:

- **Chapter**: `id | order | name | difficulty` (easy / normal / hard, the AI difficulty of every duel).
- **Leaders** (optional): campaign-only Leaders (e.g. Woglinde leading the Rhinemaidens), same columns as `leaders.md`. `CardDatabase.get_leader()` finds them; `leader_ids()` does not list them, so Quick match, the collection, Nibelheim and the achievements never see them.
- **Decks** (optional): `id | leader | cards`, the same rules as starter decks (20 cards, the Leader's faction + Neutral, copy limits); `get_deck()` finds them, `deck_ids()` does not list them. A stage may also use a starter deck.
- **Speakers**: `id | name | faction` (the portrait is a stand-in silhouette in the faction's colour until character art exists); shared by every chapter, so a later chapter lists only its new speakers.
- **Stages**, in story order: `id | act | scene | kind | name | player_deck | opponent_deck | rhinegold | backdrop` — `act` 0 when the opera has none, or for an opera's prologue (*Götterdämmerung*: "Prologue" in the list, no scene heading); `kind` tutorial, duel, boss, interlude or epilogue (an Interlude and the epilogue have no decks; the epilogue is its Dialogues lines only, done once read); `rhinegold` paid on the first win (the epilogue: the first reading); `backdrop` the art behind its dialogues, `assets/art/dialogues/<backdrop>.png` (empty for none; checked).
- **Dialogues**: `stage | speaker | text`, a duel's introduction (or the whole epilogue), lines in order. Duels and the epilogue only; nothing is told after a duel.
- **Special rules**: `stage | rule | side | value` — duels only; `rule` life (1–99) / energy (1–5) for a `side` (player / opponent), card (a unit or a non-relic artifact in play at the start, one row per card), hand (a card of that side's deck always dealt in its opening hand: stacked on top after the shuffle; not listed on the stage panel), ring (held at the start), survive (2–20 turns, player) / destroy (an opponent's unit, player), ai (the opponent's personality: balanced / aggressive / defensive). Into `CampaignStageData.rules` (`MatchRules`) and `ai_personality`.
- **Interlude endings**: `stage | id | name | canon | rhinegold | xp` — 2–3 per Interlude; `canon` yes / no (no: it leaves the libretto; not shown).
- **Interlude lines**: `stage | node | speaker | text | next` — a step is the rows with the same `node`, in order; the first step starts the Interlude. `next`, on the step's last line: another step, `end:<ending>`, or empty when the step ends with choices.
- **Interlude choices**: `stage | node | speaker | text | next` — the hero's 2–3 replies after the step's last line; `next` is a step or `end:<ending>`.

The converter checks every Interlude: a step has either 2–3 replies or a `next`; every `next` exists; every step and every ending can be reached from the first step; every step leads to an ending.

The converter writes `data/campaign/chapters/<id>.tres`, `data/campaign/leaders/`, `data/campaign/decks/`, and the texts: `CAMPAIGN_<CHAPTER>_NAME`, `CAMPAIGN_<STAGE>_NAME`, `CAMPAIGN_SPEAKER_<ID>_NAME`, `CAMPAIGN_<STAGE>_BEFORE_<n>`, `CAMPAIGN_<STAGE>_<NODE>_<n>` (Interlude lines), `CAMPAIGN_<STAGE>_<NODE>_CHOICE_<n>` (replies), `CAMPAIGN_<STAGE>_ENDING_<ID>_NAME` (English, to translate in the CSV like card texts).

### Converter

- Written in GDScript (one language for the whole project), run with headless Godot: `godot --headless --path game --script ../tools/card_pipeline.gd` generates files; add `-- --check` to fail if generated outputs are missing or stale.
- Parses every `cards/*.md` and `campaign/*.md`, validates (see below), writes card, Leader, starter deck and campaign Resources, plus localisation entries.
- Generated `.tres` files are committed (the Godot project opens without running the tool) but **never edited by hand**: the next run overwrites them.
- **Artwork** is attached by naming convention, not by editing the `.tres`: `game/assets/art/cards/<card_id>.png` for a card, `<leader_id>_leader.png` for a Leader (e.g. `wotan_leader.png`). Add the image, then rerun the converter.
- Renaming or removing a card: the converter does not delete old `.tres` files; delete them by hand (the check mode reports them as stale). Translations of a removed id are dropped.
- A check mode re-runs the converter and fails if any generated output differs from the sources; run it before committing.

## Validation

The converter validates every generated definition, and the `CardDatabase` autoload indexes the generated Resources by ID:
- unique `id`, translation keys present,
- units have attack/health, spells have at least one ability,
- referenced cards, effects, targets, triggers and traits are valid,
- starter decks have 20 cards, matching faction and rarity copy limits.

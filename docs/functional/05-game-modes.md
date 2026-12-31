# Game modes

> Every way the player can play, and how modes connect.
> Status: Draft · Last updated: 2026-12-31

## Overview

| Mode | Purpose | Unlocked |
|------|---------|----------|
| Tutorial | Teach the rules | The first duel of the campaign, after its opening Interlude (optional) |
| Campaign | Story through the four operas | From the start |
| Quick match | Free play vs AI | From the start |
| Deck builder | Create / edit decks | From the start |

## Tutorial

- The **first duel of the *Rheingold* prologue** (scene 1, *The theft of the gold*, right after the Interlude *The Rhine's depths*), in Campaign: the player plays **Alberich against the Rhinemaidens** and steals the gold. The Rhinemaidens play a Neutral deck of their own cards (Woglinde, Wellgunde, Flosshilde, *Rhinemaidens' Lament*). Alberich plays a tutorial deck of his own: the Nibelung starter with two *Renunciation of Love* (he forges the Ring, as in the libretto), *The Rhinegold* and a second *Nibelung Miner* instead of the two *Giant Serpents*, one *Alberich's Curse* and one *Mime's Brew* (cheaper cards for a first duel) — so a unit, a spell, an artifact, a Relic and the Ring all come up.
- **Optional**: nothing waits for it — Quick match, the deck builder and Nibelheim are open from the start. At the first launch the main menu asks once whether to play the tutorial (**Play the tutorial** opens the Campaign, where it is the first scene; **Not now** closes the question), unless the campaign was already started (decided 2026-12-28). A player who knows the rules can **Skip** it: the stage counts as done and the next one opens.
- A normal duel against the Easy AI that **pauses to explain**: the first time something shows up, the duel stops on it — the rest of the screen dimmed, just the part concerned framed by a pulsing white outline (a card brought in front of its neighbours) — and a panel explains it, closed with **Got it**. In order: the Leaders first — the enemy Leader's Life (the goal), your Life, your Energy, your Leader's ability —; then one card of the opening hand part by part, one panel each, one after the other ("Cards: Energy", "Cards: Attack", "Cards: Health", "Cards: type"), the card shown **enlarged** above the hand (the card in the hand dimmed with the rest) with the part framed on it and the panel above it — its cost, Attack, Health, type, then each of its traits (the stage always deals the *Hoard Bearers*, Guard) —; then how to play a unit, a spell, an artifact and a Relic in your hand (an affordable one first), **Undo play** once a card is played, a unit that just arrived (it attacks next turn), a unit ready to attack, **End turn**; and, once the Leaders and the card have been explained (on the player's first turn, even if the enemy starts), even during the enemy's turn, each trait as a unit carrying it appears on either board (Guard, Charge, Flying, Invisible, Valhalla; its icon on the card framed) and the Ring once someone holds it. Each explanation shows once per duel; **Skip the explanations** (a small button on the left of the panel) stops them for the rest of the duel. Attacks are taught by tapping (the unit, then its target), not by dragging.
- Won, a frame centred above the result on the victory screen says **Tutorial complete** (nothing to close) and that it can be played again at any time by replaying the scene *The theft of the gold*.
- Replayable from the Campaign screen, like every stage; its row wears a gold **Tutorial** badge.

> **Decision (2026-12-03):** the tutorial is **optional**: the first stage of the campaign, not a first-launch step. **Decision (2026-12-04):** it follows the libretto's scene 1 — Alberich against the Rhinemaidens — instead of Wotan against Alberich (Wotan is not in that scene). **Decision (2026-12-11):** instead of scripted hands and AI moves, the tutorial **pauses the game to explain** each card kind, action and trait the first time it appears. **Update (2026-12-15):** larger text; the frame fits just the part concerned (the Life, Life + Energy, the card's icons, a trait's icon), pulses in white instead of gold; a card's icons get their own explanation; dragging a unit onto an enemy is no longer taught. **Update (2026-12-16):** the Leaders (enemy Life, your Life, your Energy, your ability) come first, one panel each; then a card of the opening hand is explained part by part (cost, Attack, Health, type, traits), on a real card the stage deals (special rule `hand`). **Update (2026-12-17):** the card-part titles read "Cards: Energy"…, the card kinds "Play a unit"…; a card part is shown on the card enlarged, the panel above it; the traits wait for the Leaders and the card (an enemy that starts with a Guard unit no longer gets Guard explained first); a "Tutorial complete" panel after the win; a Tutorial badge on the stage.

## Campaign

A prologue and three chapters following the operas, then an epilogue. Stages are mostly **duels**, plus **[Interludes](#interludes-non-combat-stages)** (non-combat stages).

**Acts and scenes** follow the libretto: a chapter is split into its acts (*Das Rheingold* into its four scenes), and each stage is named after its scene ("Act II, scene 5 — The fight"). An **Interlude opens each scene** of *Das Rheingold* and **each act** of the three other operas; a rich scene can hold two duels; a scene without a conflict is told in a dialogue. About **9 stages a chapter**, 36 in all (the epilogue included):

| Chapter | Act, scene | Stage | Kind |
|---------|-----------|-------|------|
| ***Das Rheingold*** (prologue) | Scene 1 | *The Rhine's depths*: Alberich courts the Rhinemaidens | Interlude |
| | Scene 1 | *The theft of the gold* (Alberich against the Rhinemaidens) | [Tutorial](#tutorial) duel |
| | Scene 2 | *The price of Valhalla*: Fricka, the Giants, Loge's report | Interlude |
| | Scene 2 | *On the heights*: the Giants claim Freia | Duel |
| | Scene 3 | *The Nibelheim hoard*: Mime, the Tarnhelm, the toad | Interlude |
| | Scene 3 | *The lord of the Ring*: Alberich | Boss |
| | Scene 4 | *The Giants' wage*: the curse, the hoard piled up | Interlude |
| | Scene 4 | *The ransom*: Fafner claims the Ring | Duel |
| | Scene 4 | *Fafner against Fasolt* | Duel |
| ***Die Walküre*** | Act I | *The storm-driven guest*: Siegmund in Hunding's house | Interlude |
| | Act I, scene 2 | *Hunding's challenge* | Duel |
| | Act I, scene 3 | *The sword in the ash tree* | Duel |
| | Act II | *Flight through the forest* | Interlude |
| | Act II, scene 4 | *The annunciation of death*: Brünnhilde foretells Siegmund's death | Interlude |
| | Act II, scene 5 | *The fight*: Hunding | Boss |
| | Act III | *The Valkyries' rock*: Brünnhilde begs her sisters to save Sieglinde | Interlude |
| | Act III, scene 1 | *The ride of the Valkyries* | Duel |
| | Act III, scene 3 | *Wotan's farewell* | Boss |
| ***Siegfried*** | Act I | *The Wanderer's wager* | Interlude |
| | Act I, scene 3 | *The forging of Nothung* (Mime) | Duel |
| | Act II | *Tracking Fafner* | Interlude |
| | Act II, scene 2 | *The dragon*: Fafner | Boss |
| | Act II, scene 3 | *Before Neidhöhle* (Alberich) | Duel |
| | Act II, scene 3 | *Mime's betrayal* | Duel |
| | Act III | *Through the magic fire*: the Woodbird leads Siegfried to the rock | Interlude |
| | Act III, scene 2 | *The broken spear*: the Wanderer | Boss |
| ***Götterdämmerung*** | Prologue | *Dawn on the rock*: the Norns' rope breaks, Siegfried sets out | Interlude |
| | Act I | *The potion of forgetting*: Hagen's plan at the Gibichung hall | Interlude |
| | Act I, scene 2 | *The Gibichung hall* (Gunther) | Duel |
| | Act I, scene 3 | *The Ring torn away* (Brünnhilde) | Duel |
| | Act II | *Hagen's watch*: Alberich visits his sleeping son | Interlude |
| | Act II, scene 3 | *Hagen's call* (the vassals) | Duel |
| | Act III | *The Rhine journey* | Interlude |
| | Act III, scene 2 | *Siegfried's death*: Hagen | Boss |
| | Act III, scene 3 | *The immolation*: Hagen, "Zurück vom Ring!" | Final boss |
| **Epilogue** | — | *The Ring returns to the Rhine*: Brünnhilde's immolation, the Rhinemaidens take back the Ring, Valhalla burns | Epilogue (a dialogue) |

The **epilogue** is the last stage of *Götterdämmerung*, under its own "Epilogue" heading: a full-screen dialogue (Brünnhilde, Hagen, the Rhinemaidens), done once read to its end (Back closes it unread), paying 50 Rhinegold the first time ("First reading: +50 Rhinegold") and finishing the chapter — and with it the campaign's last achievement. *Götterdämmerung*'s prologue (the Norns, the dawn) is listed under a "Prologue" heading, before act I.

Stage names and opponents are a draft, written with the chapters. The chapters are written in `campaign/<chapter>.md` ([data model](../technical/03-data-model.md#campaign-sources)).

The **Campaign screen** lists every chapter in one scroll: the opera's title, its acts (or, for *Das Rheingold*, its scenes) and one row per stage (duel, Interlude, boss). Stages open in order: the finished ones can be replayed, the next one is open, the later ones are locked. A chapter opens when the previous one is finished (never with the [level](06-progression.md#player-level)).

**Music** (2026-12-29): an Interlude may have its music, played from its first line to its end (Continue on its ending screen) or Back, then faded out; the Campaign list itself is silent. *The Rhine's depths* (scene 1) plays the Rhine motif of the prelude (horns over the low E-flat pedal, about one minute), again after a few seconds of silence. *The Price of Valhalla* (scene 2) plays the Valhalla motif of scene 2's opening (horns standing in for the Wagner tubas, held cellos and contrabasses, about 55 s, 2026-12-31). A **campaign duel** may have its music too (decided 2026-12-31: one per duel, each in turn), from its start to its result, where it fades out under the victory or defeat sound, or leaving the duel; no music frame over the board, and Quick match stays silent. The tutorial duel (scene 1) plays the Rhinegold motif: the gold awakening, horns then the trumpet over held strings, and the Rhinemaidens' "Heiajaheia!" (about 50 s). The other stages have no music yet. While it plays, a small **music frame** at the top right shows its spectrum, its title and a button to mute it ([UI](07-ui-ux.md), 2026-12-30).

**Duels**

- **The player's side is set by the story**: each duel gives the player a hero (a Leader: Alberich, Wotan, Siegmund, Brünnhilde, Siegfried…) and a preconstructed deck. The player's own decks are for Quick match.
- **Fixed opponent**: a character, a preconstructed deck and an AI personality (balanced, aggressive or defensive — [AI](../technical/05-ai-opponent.md#personalities)).
- **Difficulty fixed by chapter**: *Das Rheingold* Easy, *Die Walküre* Normal, *Siegfried* Normal, *Götterdämmerung* Hard.
- **Special rules**, optional per duel:
  - starting **Life or Energy** for either side (e.g. "Fafner's lair: the enemy Leader starts with 35 Life"; Energy: more maximum Energy from the first turn);
  - **cards already in play** (units on the board, artifacts — not relics), or **the Ring already held** (e.g. Alberich holds the Ring, Hunding starts with two guards);
  - a **card always in the opening hand** (the tutorial's Hoard Bearers), not listed on the panel;
  - the stage panel lists them. A duel is always won by bringing the enemy Leader to 0 Life ([game rules](03-game-rules.md#victory-and-defeat)).

> **Decision (2026-12-22):** no alternative objective in campaign duels: *survive n turns* (used by *On the Heights*, *Hunding's Challenge*, *The Ride of the Valkyries*, *Hagen's Call*) and *destroy a unit* (unused) are removed, story or not — winning before the enemy Leader is at 0 felt wrong. Rebalanced with Normal AI as the player (12 matches each): *On the Heights* unchanged (12 / 12 against the Easy prologue opponent), *Hunding's Challenge* without its starting Kinsmen (9 / 12), *The Ride of the Valkyries* and *Hagen's Call* with 1 more Energy for Brünnhilde (9 / 12 and 5 / 12).
  - Prologue (draft): *On the Heights* a plain duel; *The Lord of the Ring* Alberich holds the Ring, Wotan has 1 more Energy (Loge's help; 2026-12-18, Alberich's 25 Life dropped: the boss was too hard — measured with a Normal AI as the player against the Easy opponent, 15 wins out of 16 instead of 5); *The Ransom* Fafner starts with 30 Life; *Fafner against Fasolt* Fasolt holds the Ring. Opponents: the Giants aggressive, Fafner defensive in *The Ransom*, Alberich aggressive.
  - *Die Walküre* (draft): *Hunding's Challenge* a plain duel; *The Sword in the Ash Tree* Hunding (drugged) starts with 15 Life, Sieglinde at Siegmund's side, a Kinsmen and a Gibichung Vassal against him; *The Fight* Hunding starts with 25 Life (30 and 1 more Energy until 2026-12-29: too hard; measured 5 then 8 wins out of 12); *The Ride of the Valkyries* Brünnhilde has 1 more Energy against Wotan; *Wotan's Farewell* Wotan starts with 30 Life. *The Annunciation of Death* is an Interlude, not a duel (2026-12-21: in the libretto Brünnhilde and Siegmund do not fight). Opponents: Hunding aggressive, Wotan aggressive then balanced. Heroes: Siegmund (a campaign Leader: *Wälse's Son*, summon a Wölfing; his Wälsung deck) in acts I–II, Brünnhilde (Valkyrie starter) in act III; Hunding is a campaign Leader too (*Hunding's Horn*, summon Hunding's Kinsmen; a Neutral deck). Measured with Normal AI on both sides (12 matches each): the duels 6–10 wins out of 12 for the player, the bosses 3–4.
  - *Siegfried* (draft): *The Forging of Nothung* Siegfried starts with *Nothung (broken)*, against Mime (a campaign Leader: *Mime's Cunning*, deal 1 damage to a unit; a Nibelung deck); *The Dragon* Fafner holds the Ring and starts with 40 Life; *Before Neidhöhle* Siegfried holds the Ring, against Alberich; *Mime's Betrayal* Siegfried has 1 more Energy (the dragon's blood); *The Broken Spear* the Wanderer (Wotan) starts with 35 Life. Opponents: Mime defensive then aggressive, Fafner defensive, Alberich aggressive, the Wanderer balanced. Siegfried plays the Wälsung starter; the Wanderer's wager is told by the Wanderer, with Wotan's portrait. Measured as above: the duels 8–10 wins out of 12, the bosses 5–6.
  - *Götterdämmerung* (draft, 2026-12-17): *The Gibichung Hall* against Gunther (a campaign Leader: *Lord of the Gibichungs*, summon a Gibichung Vassal; a Gibichung deck); *The Ring Torn Away* Brünnhilde holds the Ring and starts with 25 Life; *Hagen's Call* Brünnhilde has 1 more Energy against Hagen (a campaign Leader, 25 Life: *Hagen's Spear*, deal 2 damage to a unit; a Gibichung deck with Hagen); *Siegfried's Death* Siegfried holds the Ring, Hagen starts with 28 Life; *The Immolation* Brünnhilde holds the Ring and has 1 more Energy. Opponents: Gunther and Brünnhilde defensive, Hagen aggressive. Siegfried (Wälsung starter) in act I and *Siegfried's Death*, Brünnhilde (Valkyrie starter) in *Hagen's Call* and *The Immolation*; Hagen replies in *The potion of forgetting* and *Hagen's watch*. Measured as above: the duels 7–8 wins out of 12, the bosses 4–5.
- **Defeat**: Retry or back to the campaign, no penalty; the loss gives its XP as in Quick match.

**Story**: dialogues with portraits: a duel's introduction, and an Interlude; nothing is told after a duel (the next Interlude or introduction goes on with the story). Told full screen like a visual novel: the stage's backdrop (painted per stage; a plain background until then), a black band across the bottom, starting about two thirds down the screen, and the speaker alone, half over the band — against the left edge for the hero (the player's Leader, or the Interlude's replier), the right edge for the others: their cut-out portrait (the Leaders' art for Wotan, Alberich, Brünnhilde and Siegfried; Wotan's for the Wanderer), else a stand-in silhouette in their faction's colour (their name too), fading in and rising slightly when they take the floor (not when they go on speaking; the hero only the first time); their name and line, or the hero's replies, centred in the band beside them; a tap shows the next line; **Back** (top left, or the device's back) closes the dialogue and returns to the campaign list (a duel's introduction then does not start the duel). No voice acting in v1.0.

**Rewards** ([progression](06-progression.md#rewards)): Rhinegold for a duel's first win (set per stage: 20–50 in the prologue, 40–80 in *Die Walküre*, 50–90 in *Siegfried*, 60–100 in *Götterdämmerung*), and the XP of a Quick match at the chapter's difficulty for every finished duel (a loss too); Rhinegold and XP for each Interlude ending found the first time; [achievements](06-progression.md#achievements) for each chapter finished and each boss defeated. No cards, Leaders or decks: the four starter decks are owned from the start.

> **Decision (2026-12-03):** campaign rules decided: optional tutorial, the four starter decks owned from the start (the campaign unlocks no faction), a fixed illustrated map per chapter, the player's deck and Leader set by the story, difficulty fixed by chapter (Easy / Normal / Normal / Hard), special rules (starting Life / Energy, cards in play, alternative objectives — dropped on 2026-12-22), defeat without penalty, dialogues with portraits, rewards Rhinegold + XP + achievements. **Decision (2026-12-04):** stages follow the operas' acts and scenes, about 6–7 a chapter (the prologue's four scenes give 6 stages; one stage per scene, about 40, was too many). Replaces "the player can switch to their own deck" and the card / Leader / deck rewards. **Decision (2026-12-08):** the chapter map is dropped for a list of the chapters, acts and scenes; stage introductions (duels and Interludes) are told full screen; **(2026-12-09)** the dialogues after a won duel are dropped; an Interlude opens each scene (each act in the operas with acts), about 9 stages a chapter. **Decision (2026-12-17):** *Götterdämmerung* is written: Siegfried, then Brünnhilde for *Hagen's Call* and *The Immolation*; the epilogue is its 10th stage, a dialogue done once read. **Decision (2026-12-21):** *Die Walküre*'s *The Annunciation of Death* becomes an Interlude (Siegmund's replies to Brünnhilde; canon: she promises to shield him), the only scene with an Interlude of its own besides the one opening its act: the libretto has no fight there.

```mermaid
flowchart LR
    P[Prologue / Tutorial<br/>Das Rheingold] --> W[Ch.1<br/>Die Walküre]
    W --> S[Ch.2<br/>Siegfried]
    S --> G[Ch.3<br/>Götterdämmerung]
    G --> E[Epilogue<br/>Ring returns to the Rhine]
```

> **Decision (2026-10-09):** Linear campaign in v1.0 — stages (duels and Interludes) follow the story order. A node map with optional side duels is a post-launch idea.

### Interludes (non-combat stages)

> **Decision (2026-10-14, confirmed 2026-10-15):** The v1.0 campaign includes **Interludes**: narrative stages with choices, no duel. They give **rewards only** and have no effect on later duels, so duel balancing stays independent. Mime's riddle game, previously a post-launch idea, becomes an Interlude. Renamed from "Quest" to **Interlude** (FR *Intermède*) on 2026-12-03, an opera term.

An Interlude is a short gamebook-style sequence told in **dialogue**, that opens its scene (or act) before its duels.

- **Steps**: each step is a few lines of dialogue (told like a duel's introduction), then either the next step, or the **hero's replies**: **2–3 choices** shown as buttons in the band under the hero's name, the hero standing on the left (the hero of the scene: Alberich, Wotan, Loge…). The chosen reply is said by the hero, and the other characters answer. About 4–6 steps, 2 choice points, 15–25 lines a path.
- Choices branch toward **2–3 endings**. Each ending found the first time gives **Rhinegold and XP** (prologue: 20 + 20 for the canon ending, 15 + 15 for the others; see [06-progression](06-progression.md#rewards)).
- **Ending screen** (full screen): "Ending found", its name, the reward (or "Already found"), "Endings: 2 / 3", **Continue**.
- **Back** leaves the Interlude without an ending: it starts over next time.
- **No failure:** every ending completes the Interlude and the campaign moves on.
- **Replayable** from the Campaign screen, which shows the endings found and the ones still missing. Each ending's reward is granted once.
- **Canon:** one ending follows the libretto. The others leave it — nothing marks them on screen (decision 2026-12-09: no "What if…") — and never change the story that follows ([canon notes](02-lore-and-setting.md#canon-notes-libretto)).
- An illustration per step: each step can have its own painting, shown behind its lines (and the reply chosen there) instead of the stage's backdrop, fading in; a step not painted shows the stage's backdrop. Optional: the art plans one backdrop per stage, covering its Interlude, and no step illustration (2026-12-18); the code is ready if one is added.

> **Decision (2026-12-08):** one Interlude **per scene** in *Das Rheingold* (no acts) and **per act** in the other operas, **opening** it; its choices are the **hero's replies** in a dialogue, with endings that give rewards only.

| Chapter | Interlude | Hero | Theme |
|---------|-------|------|-------|
| *Das Rheingold* | **The Rhine's depths** | Alberich | Courting the Rhinemaidens, learning the gold's secret (canon: love forsworn) |
| *Das Rheingold* | **The price of Valhalla** | Wotan | Fricka's reproach, the Giants claim Freia, Loge's report (canon: the gold offered for Freia) |
| *Das Rheingold* | **The Nibelheim hoard** | Loge | Mime tells of the Tarnhelm and the Ring; Alberich is tricked into a toad (canon: the toad caught) |
| *Das Rheingold* | **The Giants' wage** | Wotan | Alberich's curse, the hoard piled over Freia, the Giants want the Ring (canon: the Ring withheld) |
| *Die Walküre* | **The storm-driven guest** | Siegmund | Sieglinde shelters a stranger in Hunding's house |
| *Die Walküre* | **Flight through the forest** | Siegmund | Sieglinde escapes Hunding's hunt, choosing paths and hiding places |
| *Die Walküre* | **The annunciation of death** | Siegmund | Brünnhilde calls Siegmund to Valhalla, without Sieglinde (canon: moved, she promises to shield him in the fight) |
| *Die Walküre* | **The Valkyries' rock** | Brünnhilde | Brünnhilde begs her sisters to help save Sieglinde |
| *Siegfried* | **The Wanderer's wager** | the Wanderer | Riddle game: Mime and the Wanderer stake their heads on three questions |
| *Siegfried* | **Tracking Fafner** | Siegfried | Monster hunt: following the Woodbird's song to Neidhöhle, the dragon's cave |
| *Siegfried* | **Through the magic fire** | Siegfried | The Woodbird leads Siegfried to the rock; the Wanderer bars the way |
| *Götterdämmerung* | **Dawn on the rock** | Siegfried | The Norns' rope of fate breaks; Siegfried leaves Brünnhilde the Ring and sets out |
| *Götterdämmerung* | **The potion of forgetting** | Hagen | Hagen's plan at the Gibichung hall |
| *Götterdämmerung* | **Hagen's watch** | Hagen | Alberich visits his sleeping son |
| *Götterdämmerung* | **The Rhine journey** | Siegfried | The Rhinemaidens ask Siegfried for the Ring (canon ending: he refuses) |

## Quick match

- Choose your deck, choose opponent deck (or random), choose difficulty (Easy / Normal / Hard).
- Random draws a deck of another faction. The last choices are remembered for the next Quick match.
- Your deck is one of **your decks that are ready to play** (deck builder); the opponent plays a starter deck. With no deck ready, Play is greyed out and the screen says where to complete one.
- Gives small rewards (see [06-progression](06-progression.md)).

## Deck builder

- Browse collection with filters (faction, cost, type, rarity, trait, owned/not owned).
- **One deck per faction**: the copies of the starter decks, edited in place; their name is the faction's and cannot be changed. Decks are not created, duplicated or deleted (decks made before 2026-11-13 are kept).
- Live validation of deck rules; a gauge for the number of cards (n / 20) and the card-type breakdown.
- Only cards of the Leader's faction and Neutral cards can be added, up to the copy limit and the copies owned. A deck can be saved unfinished; only decks **ready to play** (20 cards, every rule met) are offered in Quick match.
- The four starter decks are copied into the player's decks once; those are the decks the player edits.
- Every change is saved at once; there is no Save button.
- Cards are added by **tapping** them in the grid and taken out with the **X** under them in the deck zone, which shows the deck's cards whole in one row that scrolls sideways, the copies of a card grouped (the second sticks out behind it, "× 2" under it); a long press on a deck card shows it large, a tap does nothing — no drag and drop. A vertical swipe scrolls the grid and never adds a card. Cards whose available copies are all in the deck are not offered in the grid.
- **Auto-fill** empties the deck, then builds one from the cards owned: the rarest first (then the strongest units, then the cheapest), 13 units and 7 spells / artifacts, and an Energy curve peaking at 2–3 (1: 3 · 2: 5 · 3: 4 · 4: 3 · 5: 2 · 6+: 3); with too few cards for that, it relaxes the curve, then the ratio. Cards that do nothing alone (*Nothung (broken)*) come only after every other card: a full collection leaves them out, the Wälsung starter cards need it as the 20th (Siegmund reforges it).
- **Change the Leader's power** (under the deck name, with the power in use): the base ability or a power unlocked in Nibelheim ([Leader powers](06-progression.md#leader-powers)); locked powers are shown greyed with the level that unlocks them.
- **Starter deck** puts back the starter deck of the deck's Leader (the copies owned) — the way to start a new deck from it, or to get the starter deck back.

> **Decision (2026-10-30):** the deck editor is **one screen** (deck zone above the cards), not two tabs.

> **Decision (2026-11-12, playtest):** **no drag and drop** in the deck editor: a tap adds a card, a tap on its chip takes it out (2026-11-23: an X button on the chip instead — a swipe was tried first and dropped the same day; a long press shows the card); the Energy chart is replaced by a count gauge; Auto-fill and Starter deck buttons are added. **Update (2026-12-16):** the deck zone shows the cards whole (a sideways row, copies grouped) instead of name chips.

> **Decision (2026-11-20, playtest):** an **Empty the deck** button (asks first), and leaving a deck that cannot be played asks first in a popup (Keep editing / Leave).

> **Decision (2026-10-30):** the starter decks are **editable copies** in the player's 12 slots (not fixed decks next to them). A deck without a name shows its faction's name.

> **Decision (2026-11-13, playtest):** **one deck per faction**, with the faction's name: no New deck, no rename, no Duplicate, no Delete. The current deck is chosen with **Change deck** (main menu and Quick match), which only shows the current one.

## Optional / post-launch ideas

- **Challenges**: puzzles ("win this turn").
- **Gauntlet**: chain of AI duels with escalating difficulty, roguelike-lite.
- **Daily duel**: offline seed-based daily challenge.

## Multiplayer (planned for v2)

Not part of v1.0 (single player vs AI only). Mentioned here so v1.0 choices don't block it later.

> **Decision (2026-10-12):** v2 multiplayer = **online duel** against another player (friend invite and/or matchmaking). No local pass-and-play on a single device.

Points to define when v2 is designed:
- Accounts, collection and anti-cheat (the v1.0 collection is stored only on the device).
- Fairness: whether online duels use the player's collection or pre-built / fully unlocked decks.
- Turn timer (none in v1.0) and disconnection handling.

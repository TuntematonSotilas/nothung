# Game modes

> Every way the player can play, and how modes connect.
> Status: Draft · Last updated: 2026-12-03

## Overview

| Mode | Purpose | Unlocked |
|------|---------|----------|
| Tutorial | Teach the rules | The first stage of the campaign (optional) |
| Campaign | Story through the four operas | From the start |
| Quick match | Free play vs AI | From the start |
| Deck builder | Create / edit decks | From the start |

## Tutorial

- The **first stage of the *Rheingold* prologue**, in Campaign: the player plays Wotan against Alberich.
- **Optional**: nothing opens at the first launch, and nothing waits for it — Quick match, the deck builder and Nibelheim are open from the start. A player who knows the rules can **Skip** it: the stage counts as done and the next one opens.
- Teaches step by step: playing a unit, Energy, attacking, Leader ability, traits, the Ring.
- Scripted hands and AI moves (deterministic).
- Replayable from the prologue's map, like every stage.

> **Decision (2026-12-03):** the tutorial is **optional**: the first stage of the campaign, not a first-launch step.

## Campaign

A prologue and three chapters following the operas, then an epilogue. Stages are mostly **duels**, plus **[Quests](#quests-non-combat-stages)** (non-combat stages):

- **Prologue** (*Das Rheingold*): 4 stages — the [tutorial](#tutorial) duel, a duel, the Quest *The Nibelheim hoard*, the boss duel against Alberich.
- **Chapters 1–3**: 5–8 stages each, 1–2 of them Quests.

Each chapter has its **chapter map**: one fixed illustration of the opera's world, the stages placed on it as nodes (duel, Quest, boss). Stages open in order: the finished ones can be replayed, the next one is open, the later ones are locked. A chapter opens when the previous one is finished (never with the [level](06-progression.md#player-level)).

**Duels**

- **The player's side is set by the story**: each duel gives the player a hero (a Leader: Wotan, Siegmund, Brünnhilde, Siegfried…) and a preconstructed deck. The player's own decks are for Quick match.
- **Fixed opponent**: a character, a preconstructed deck and an AI personality ([AI](../technical/05-ai-opponent.md)).
- **Difficulty fixed by chapter**: *Das Rheingold* Easy, *Die Walküre* Normal, *Siegfried* Normal, *Götterdämmerung* Hard.
- **Special rules**, optional per duel:
  - starting **Life or Energy** (e.g. "Fafner's lair: the enemy Leader starts with 35 Life");
  - **cards already in play** (e.g. Alberich already holds the Ring, Hunding starts with two guards);
  - an **objective other than winning** (e.g. survive 8 turns, destroy a given card — [game rules](03-game-rules.md#victory-and-defeat)).
- **Defeat**: Retry or back to the map, no penalty; the loss gives its XP as in Quick match.

**Story**: dialogues with portraits, before (and sometimes after) a duel or a Quest. Each line shows the speaker's portrait — the faction icon framed in the faction colour, until character art exists —, the name and the text in a box over the chapter map; a tap shows the next line, **Skip** jumps to the end. No voice acting in v1.0.

**Rewards** ([progression](06-progression.md#rewards)): Rhinegold and XP for a duel's first win and for each Quest ending found the first time; [achievements](06-progression.md#achievements) for each chapter finished and each boss defeated. No cards, Leaders or decks: the four starter decks are owned from the start.

> **Decision (2026-12-03):** campaign rules decided: optional tutorial, the four starter decks owned from the start (the campaign unlocks no faction), a fixed illustrated map per chapter, the player's deck and Leader set by the story, difficulty fixed by chapter (Easy / Normal / Normal / Hard), special rules (starting Life / Energy, cards in play, alternative objectives), defeat without penalty, dialogues with portraits, rewards Rhinegold + XP + achievements, a 4-stage prologue. Replaces "the player can switch to their own deck" and the card / Leader / deck rewards.

```mermaid
flowchart LR
    P[Prologue / Tutorial<br/>Das Rheingold] --> W[Ch.1<br/>Die Walküre]
    W --> S[Ch.2<br/>Siegfried]
    S --> G[Ch.3<br/>Götterdämmerung]
    G --> E[Epilogue<br/>Ring returns to the Rhine]
```

> **Decision (2026-10-09):** Linear campaign in v1.0 — stages (duels and Quests) follow the story order. A node map with optional side duels is a post-launch idea.

### Quests (non-combat stages)

> **Decision (2026-10-14, confirmed 2026-10-15):** The v1.0 campaign includes **Quests**: narrative stages with choices, no duel. They give **rewards only** and have no effect on later duels, so duel balancing stays independent. Mime's riddle game, previously a post-launch idea, becomes a Quest.

A Quest is a short gamebook-style sequence that breaks the rhythm between duels (monster hunt, treasure hunt, journey, riddles).

- **3–6 steps**; each step = one illustration + a short text + **2–3 choices**.
- Choices branch toward **2–3 endings**. Each ending found the first time gives **Rhinegold and XP** (see [06-progression](06-progression.md#rewards)).
- **No failure:** every ending completes the Quest and the campaign moves on.
- **Replayable** from the chapter map, which shows the endings found and the ones still missing. Each ending's reward is granted once.
- **Canon:** the main path follows the libretto. A branch that departs from it is presented as a "what if" and never changes the story that follows ([canon notes](02-lore-and-setting.md#canon-notes-libretto)).

| Chapter | Quest | Theme |
|---------|-------|-------|
| *Das Rheingold* | **The Nibelheim hoard** | Treasure hunt: Wotan and Loge search Alberich's forges for the gold and the Tarnhelm |
| *Die Walküre* | **Flight through the forest** | Sieglinde escapes Hunding's hunt, choosing paths and hiding places |
| *Siegfried* | **The Wanderer's wager** | Riddle game: Mime and the Wanderer stake their heads on three questions |
| *Siegfried* | **Tracking Fafner** | Monster hunt: following the Woodbird's song to Neidhöhle, the dragon's cave |
| *Götterdämmerung* | **The Rhine journey** | The Rhinemaidens ask Siegfried for the Ring (canon ending: he refuses) |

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
- Cards are added by **tapping** them in the grid and taken out with the **X** of their chip in the deck zone (a long press on the chip shows the card; a tap does nothing) — no drag and drop. A vertical swipe scrolls the grid and never adds a card. Cards whose available copies are all in the deck are not offered in the grid.
- **Auto-fill** empties the deck, then builds one from the cards owned: the rarest first (then the strongest units, then the cheapest), 13 units and 7 spells / artifacts, and an Energy curve peaking at 2–3 (1: 3 · 2: 5 · 3: 4 · 4: 3 · 5: 2 · 6+: 3); with too few cards for that, it relaxes the curve, then the ratio. Cards that do nothing alone (*Nothung (broken)*) come only after every other card: a full collection leaves them out, the Wälsung starter cards need it as the 20th (Siegmund reforges it).
- **Change the Leader's power** (under the deck name, with the power in use): the base ability or a power unlocked in Nibelheim ([Leader powers](06-progression.md#leader-powers)); locked powers are shown greyed with the level that unlocks them.
- **Change the board**: the background of the player's play area in a match, among the boards bought in Nibelheim ([cosmetics](06-progression.md#cosmetics)).
- **Starter deck** puts back the starter deck of the deck's Leader (the copies owned) — the way to start a new deck from it, or to get the starter deck back.

> **Decision (2026-10-30):** the deck editor is **one screen** (deck zone above the cards), not two tabs.

> **Decision (2026-11-12, playtest):** **no drag and drop** in the deck editor: a tap adds a card, a tap on its chip takes it out (2026-11-23: an X button on the chip instead — a swipe was tried first and dropped the same day; a long press shows the card); the Energy chart is replaced by a count gauge; Auto-fill and Starter deck buttons are added.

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

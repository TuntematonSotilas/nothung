# Cards

> Card anatomy, types, traits, rarities and deckbuilding rules. Card list lives in data files (see [technical/03-data-model.md](../technical/03-data-model.md)).
> Status: Draft · Last updated: 2026-12-15

## Card anatomy

```
┌─────────────────────────┐  frame in the faction colour: thin border (unit) or double border whose motif gives the type
│ ⚡3                 [R]  │  cost · rarity badge (the frame colour gives the faction)
│█ Wotan █████████████████│  name on a full-width banner in the faction colour
│                         │
│        [ artwork ]      │  illustration (when drawn)
│                         │
│ ⚔ 3  ♥ 5   Unit ▣ ◈ ↗ │  stats · type · standard-trait icons
└─────────────────────────┘
```

> **Updated (2026-12-16):** in the enlarged card's legend the trait name sits under its icon, its effect to the right; the rarity is a line at the top right above the card ("Rarity: Common"). Flavour texts were removed from the game and its data. A little less margin above the cost than on the other sides. Two abilities with the same trigger share one line: "On play: Create the Ring and draw 1 card." (the same effect twice stays "(×2)"). Charge icon: a fist. **Updated (2026-12-15):** no faction icon on the card any more: the frame and banner colour already tell the faction (the icons stay on deck tiles and filters). The enlarged card (menus and duel) lists the card's traits under it, one row each: icon, name and what it does ("Flying — Ignores Guard: can attack any unit or the Leader."); a rules line that only names a trait ("Flying.") is left out of the rules there. **Updated (2026-12-12):** standard traits are shown as icons to the right of the card type in the bottom row. On cards without artwork, the rules text is shown above the bottom row, which holds the attack, health, type and trait icons. On illustrated cards, the rules remain in the enlarged card view. The current icon traits are Guard, Flying, Charge, Invisible and Valhalla; icons have localized tooltips. **Updated (2026-10-23):** layout as built in the game ([card frames](08-art-and-audio.md#card-frames)). Frames are drawn by the game, not painted: the faction colour is on the border and the name banner, the background stays dark, behind the cut-out illustration (2026-12-24). The **frame** encodes the type: every frame is a rectangle; units have a thin border, spells / artifacts / relics a **double border** whose motif tells the type (zigzag · diagonal hatching · beads). **Update (2026-10-28 / 2026-10-30):** the octagon, the rounded spell frame and the Bearer ribbon were dropped; the Bearer requirement is shown in the enlarged rules details.

| Field | Required | Notes |
|-------|----------|-------|
| Name | ✔ | Unique per card |
| Cost | ✔ | 0–10 Energy |
| Type | ✔ | See below |
| Subtype | – | God, Dwarf, Giant, Wälsung, Hero, Valkyrie, Relic, Weapon… (used by synergies and Bearer requirements) |
| Faction | ✔ | Or Neutral |
| Rarity | ✔ | See below |
| Attack / Health | units only | |
| Traits | – | See below |
| Rules text | – | Must be generated / validated from the card's effects; shown on cards without artwork and in the enlarged view |
| Artwork | – | Optional; cards without artwork show their rules above the bottom row |

## Card types

| Type | Behaviour |
|------|-----------|
| **Unit** | Stays on the board, can attack and be attacked |
| **Spell** | One-shot effect, then goes to the graveyard |
| **Artifact** | Stays in the artifact zone with an ongoing effect; can't be attacked, can be destroyed by effects |
| **Artifact — Relic** | Equipment: attached to one of your units instead of the artifact zone ([Relic rules](03-game-rules.md#relics-equipment)) |
| **Leader** | Not in the deck; chosen at deck creation; provides Life and Leader ability (its base ability or a [power](06-progression.md#leader-powers) chosen in the deck editor) |

## Traits

| Trait | Icon | Effect |
|-------|------|--------|
| **Guard** | Shield | Enemies must attack this unit first |
| **Charge** | Fist | Can attack the turn it is played |
| **Flying** | Wing | Ignores Guard: can attack any target even when the enemy has Guard units (Valkyries, the dragon…) |
| **Valhalla** | Temple | When destroyed, can be resurrected by Valkyrie effects (marks heroic units) |
| **Invisible** | Ghost | Cannot be attacked or targeted by the opponent until it attacks (Tarnhelm). Effects that hit all units still hit it; a hidden Guard does not force attacks |

> **Decision (2026-10-15):** With a single board row ([03-game-rules](03-game-rules.md)), there is no blocking: **Flying = ignores Guard**.

> **Decision (2026-10-09):** At most **10 traits** in v1.0, so rules text stays short on a phone screen. *Forge X* (never used by a card) was dropped on 2026-10-28; *reforge* is an effect, not a trait.

> **Decision (2026-12-15):** the list matches the game: **5 traits**, each with an icon on the card. Not traits: **Bearer (X)** is a Relic rule written in its rules text ([Relics](03-game-rules.md#relics-equipment)); the **curse** belongs to the Ring ([The Ring](03-game-rules.md#the-ring-signature-mechanic)); **leitmotifs** are a data tag on cards (`leitmotifs`) with no game effect yet. *Leitmotif (Y)*, *Cursed* and *Fated* were dropped as traits (no card used them).

## Rarities

| Rarity | Copies per deck | Share of collection |
|--------|-----------------|---------------------|
| Common | 2 | ~45 % |
| Rare | 2 | ~30 % |
| Epic | 1 | ~15 % |
| Legendary | 1 | ~10 % (major characters, the Ring, Nothung…) |

On the card, rarity is a **letter in a coloured badge** in the top-right corner: **C** Common · **R** Rare · **E** Epic · **L** Legendary ([rarity colours](08-art-and-audio.md#rarity-colours)).

> **Decision (2026-10-19):** Rarity of **named characters** depends on their weight in the story, not on having a name.
> - **Legendary** (1 copy): the major characters and objects — Wotan, Brünnhilde, Siegfried, Siegmund, Alberich, Hagen, the Ring, Nothung, the Tarnhelm… (Wotan, Alberich and Siegfried are Leaders, not cards)
>
> **Decision (2026-10-26):** **one Legendary card per faction**, so every faction has its signature piece: Gods — *Wotan's Spear*, Nibelungs — *Tarnhelm*, Wälsungs — *Nothung* (*Nothung (broken)* and its reforged form count as one sword), Valkyries — *Ride of the Valkyries* (Brünnhilde is the Leader), Neutral — *Hagen*. Characters of the list above that are not the faction's Legendary are Epic (Siegmund).
> - **Common / Rare / Epic** (by power): the secondary named characters — Fricka, Freia, Donner, Froh, Loge, the eight sister Valkyries, Mime, Sieglinde, the Rhinemaidens…
>
> A card named after a character must come from the libretto: no figure from Norse mythology that Wagner does not use ([canon notes](02-lore-and-setting.md#canon-notes-libretto)).

## Deckbuilding rules

> **Decision (2026-10-12):** Decks have **20 cards** (not 30). With matches of 8–10 turns a player sees ~14 cards, i.e. ~70 % of the deck → consistent games where the deck's strategy shows. Copy limits lowered accordingly so a deck always has at least 10 different cards.

- Exactly **20 cards**.
- One **Leader**; cards must be from the Leader's faction or Neutral.
- Copy limits per rarity as above (max 2, Epic and Legendary 1).
- Starter decks provided for each faction (see [06-progression](06-progression.md)).

> **Decision (2026-10-09):** No dual-faction decks in v1.0 — one faction + Neutral only.

## Card set for v1.0 (target)

| Faction | Units | Spells | Artifacts | Total |
|---------|-------|--------|-----------|-------|
| Gods | 10 | 4 | 1 | 15 (done: [`cards/gods.md`](../../cards/gods.md)) |
| Nibelungs | 9 | 3 | 3 | 15 (done: [`cards/nibelungs.md`](../../cards/nibelungs.md)) |
| Wälsungs & Heroes | 8 | 5 | 2 | 15 (done: [`cards/walsungs.md`](../../cards/walsungs.md)) |
| Valkyries | 10 | 4 | 1 | 15 (done: [`cards/valkyries.md`](../../cards/valkyries.md)) |
| Neutral | 13 | 6 | 2 | 21 (done: [`cards/neutral.md`](../../cards/neutral.md)) |
| **Total** | | | | **81** |

Each faction has 36 eligible cards (15 faction + 21 Neutral) to build a 20-card deck — enough for several distinct decks per faction. More cards can come with post-launch expansions (e.g. Giants and Gibichungs as factions).

## Example cards (to validate the format)

| Name | Cost | Type | Faction | Stats | Text |
|------|------|------|---------|-------|------|
| Alberich, Lord of the Nibelungs | 4 | Unit — Dwarf | Nibelungs | 3/4 | On play: gain 2 Energy. If you hold the Ring, draw a card. |
| Fafner | 8 | Unit — Giant | Neutral | 8/8 | Guard. Cannot attack the turn after it attacks. |
| Ride of the Valkyries | 5 | Spell — Legendary | Valkyries | – | Return up to 2 Valhalla units from your graveyard to the board. |
| Loge | 4 | Unit — God | Gods | 2/3 | On play: deal 2 damage to all enemy units. |

## Signature cards (libretto rules)

These cards follow the [canon notes](02-lore-and-setting.md#canon-notes-libretto). Numbers are drafts to balance in playtests.

> **Decision (2026-10-13, updated 2026-10-26):** **Nothung** is carried by a Wälsung unit (Siegmund, Sieglinde). It is reforged in a Wälsungs deck — led by Siegfried — by playing Siegmund (*Notung! Notung!* was dropped on 2026-11-19, replaced by *Neidhöhle*).

> **Decision (2026-10-13, updated 2026-10-26):** **Tarnhelm** is the **Nibelungs' Legendary** (Mime forged it for Alberich). Any unit can wear it. The bonuses for Alberich and Siegfried were dropped: both became Leaders, so they cannot wear it.

> **Decision (2026-10-13, updated 2026-10-26):** **Siegfried** is the **Wälsungs Leader**, not a card. His ability **Spear-breaker** (2 Energy) deals 1 damage to a unit, double against Gods. At 2 damage (4 against Gods) the Wälsungs won 94 % of their matches against the Gods in the AI soak, so the base damage is 1. He does not trigger the Götterdämmerung.

| Name | Cost | Type | Faction | Stats | Text |
|------|------|------|---------|-------|------|
| Nothung (broken) | 1 | Artifact — Weapon | Wälsungs | – | Stays in your artifacts; reforged into *Nothung* by Siegmund. Also brought by *Brünnhilde, Protector*. **Unique**: one Nothung at a time (broken or carried). |
| Nothung | – | Artifact — Relic, Weapon | Wälsungs | – | Created by reforging only. **Bearer (Wälsung).** Bearer gets +3/+0. When its bearer dies, it shatters into *Nothung (broken)* in your artifacts (as with Siegmund). |
| Tarnhelm | 2 | Artifact — Relic | Nibelungs | – | Bearer gets +2/+2 and **Invisible** (cannot be attacked or targeted by the opponent until it attacks). |
| Wotan's Spear | 5 | Artifact — Weapon | Gods | – | At the start of your turn: deal 1 damage to the enemy Leader (the treaties carved on it bind his foes). |
| Siegmund | 4 | Unit — Wälsung, Hero | Wälsungs | 5/4 | **Valhalla.** On play: if you control *Nothung (broken)*, reforge *Nothung* — he carries it. |
| Neidhöhle | 3 | Spell | Wälsungs | – | On play: deal 4 damage to a unit and take the Ring (Siegfried slays Fafner in his cave and wins the Ring). |
| The Ring | 0 | Artifact | Neutral | – | Created by Nibelung cards only. Held by a player. Start of your turn: +1 Energy — or, if you control **Alberich**, +2 Energy and draw 1. **Cursed** (see [The Ring](03-game-rules.md#the-ring-signature-mechanic)). Taken by *The Wanderer* (Gods), *Neidhöhle* (Wälsungs) and *Fafner* (Neutral); destroyed by *Waltraute* (Valkyries). |


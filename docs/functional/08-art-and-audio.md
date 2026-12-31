# Art & audio

> Visual and sound direction, and rights constraints on assets.
> Status: Draft · Last updated: 2026-12-31

## Art direction

Tools and export specs: [tools/art-tools.md](../tools/art-tools.md).

> **Decision (2026-10-15):** **Romantic painting** — inspired by Arthur Rackham's *Ring* illustrations (1910–11) and 19th-century German Romanticism: ink line art, muted palette, gold highlights. **Decision (2026-12-18):** no mood board — the [faction palette](#faction-palette), used in the game since October and adjusted twice, and the four Leaders' paintings set the direction.

Directions considered and set aside: stylised stained glass / woodcut (strong outlines, cheap to produce) and Art nouveau (ornate frames, flat colours).

Readability at phone size is the priority: one clear subject per illustration, high contrast silhouettes.

### Card colour system

> **Decision (2026-10-13):** Card colour encodes the **faction**, not the type. Type is shown by the **frame shape**, rarity by the **rarity badge** (a gem until 2026-10-23). Each visual cue carries one piece of information.

| Visual cue | Encodes | Values |
|------------|---------|--------|
| **Frame colour** | Faction | See faction palette below |
| **Frame** | Type | Rectangular for every type. **Unit**: thin border, Attack ⚔ and Health ♥ stones · **Spell** / **Artifact** / **Relic**: double border with a motif between the two lines — zigzag (spell), diagonal hatching (artifact), beads (relic) |
| **Rarity badge** (top right) | Rarity | A letter on the rarity colour: **C** Common grey · **R** Rare blue · **E** Epic purple · **L** Legendary gold (see [rarity colours](#rarity-colours)) |

Why faction rather than type: decks are one faction + Neutral, so colour tells at a glance which side a card belongs to (collection, deck builder, enemy board). With only 3 types, shape is enough to tell them apart.

**Thematic exception:** the Ring and **Cursed** cards use a **dark-gold** frame whatever their faction. Dark gold is reserved for them and used by no faction.

**Accessibility:** every faction also has an **icon**, shown in the top-right corner of the card, so cards can be identified without relying on colour (colour-blind players).

### Faction palette

Muted, slightly desaturated tones to match the Romantic direction (aged pigments, not saturated UI colours). Each faction has a **frame** colour (main fill) and a **trim** colour (borders, ornaments, type line). Hues are spread around the colour wheel, and the two light frames (Valkyries, Neutral) are told apart by hue (pink vs parchment).

| Faction | Colour | Frame | Trim | Card text | Symbol |
|---------|--------|-------|------|-----------|--------|
| Gods | Blue / silver | `#2E4A7D` | `#B8C4D6` | Light | Spear |
| Nibelungs | Purple / charcoal (Tarnhelm sorcery, Nibelheim) | `#4E3366` | `#2B2930` | Light | Anvil |
| Wälsungs & Heroes | Forest green (the Wölfings' forest, the ash tree) | `#3B6E3E` | `#B07D4F` (bronze) | Light | Sword |
| Valkyries | Light pink | `#E0A0B8` | `#9C4A6E` | Dark | Winged helm |
| Neutral | Grey / parchment | `#A39A86` | `#DCCFAE` | Dark | Rhine wave |
| **Ring / Cursed** (any faction) | Dark gold | `#7A5A14` | `#C9A33A` | Light | — |
| *Reserved — Giants (expansion)* | *Brown / stone* | *`#6B5A4C`* | *`#9C9286`* | *Light* | *Club* |
| *Reserved — Gibichungs (expansion)* | *Rust* | *`#8A4A24`* | *`#D8B07A`* | *Light* | *Goblet* |

Shared text colours: **Light** = `#F4EFE4` (warm off-white), **Dark** = `#1C1A17` (ink). Every frame meets a WCAG contrast ratio of at least **5:1** with its text colour (target ≥ 4.5:1).

*Nibelungs moved from "dark gold / black" to purple so they don't clash with the dark-gold Ring / Cursed frame. Valkyries moved from white / steel to light pink (2026-10-28): the white frame looked unfinished on the dark card background. Wälsungs moved from red to forest green the same day; Gibichungs, which had the green, take rust. Values are a starting point: adjust them on the mood board, keeping the contrast target and the hue spacing.*

### Rarity colours

| Rarity | Letter | Badge colour |
|--------|--------|--------------|
| Common | C | `#9A9A9A` |
| Rare | R | `#3A7BD5` |
| Epic | E | `#8E44AD` |
| Legendary | L | `#E0B33A` |

> **Decision (2026-10-23):** rarity is a **letter in a small badge** (C / R / E / L, the same in every language, not translated) instead of a coloured gem: it reads at board size and does not rely on colour alone (colour-blind players). The badge keeps the former gem colours; the letter is dark or light, whichever reads best on it.

Badge colours are brighter than frames so they stand out. Legendary gold is bright and saturated, unlike the dark-gold Ring / Cursed frame.

### UI palette

> **Decision (2026-10-16):** Dark UI built on the splash colours: near-black background, warm off-white text, **gold of Nothung** as the single accent (the Silver, Emerald and Ruby themes, bought in Nibelheim, swap it: [cosmetics](06-progression.md#cosmetics)). Implemented in `game/ui/theme/` ([06-ui-implementation](../technical/06-ui-implementation.md#theme)).

| Token | Hex | Use | Contrast on `bg` / `surface_raised` |
|-------|-----|-----|-------------------------------------|
| `bg` | `#0E0F12` | Screen background, boot splash | — |
| `surface` | `#181A20` | Panels, board, popup menus | — |
| `surface_raised` | `#22252D` | Buttons | — |
| `border` | `#343844` | Borders, separators | — |
| `text` | `#E8E0CC` | Main text | 14.6 / 11.6 |
| `text_muted` | `#A1A3A8` | Secondary text | 7.6 / 6.1 |
| `text_disabled` | `#7E8190` | Disabled elements only | 5.0 / 4.0 |
| `accent` | `#C7A863` | Primary buttons, selection, focus, emblem (hover `#D4B97A`, pressed `#B0914E`) | 8.4 / 6.7 |
| `ink` | `#1C1A17` | Text on `accent` | 7.6 on accent |
| `life` | `#E46A5E` | Life, damage, destructive actions | 6.0 / 4.8 |
| `energy` | `#5BA8CC` | Energy (Rhine blue) | 7.2 / 5.8 |
| `heal` | `#5FA873` | Healing, buffs, success | 6.7 / 5.4 |

- The UI gold is paler and duller than the Ring / Cursed frame gold and the Legendary rarity badge: it is for the interface, never for a card frame.
- Life, Energy and heal are always paired with an icon or a number (colour-blind players).
- Menus, dropdowns and popups use the theme too (`surface` panel, `text`), never the engine defaults.

### App icon

> **Decision (2026-10-16):** **Nothung through the Ring** — a vertical sword whose blade passes through the Ring (behind at the top, in front at the bottom). It carries the whole title and stays readable at 48 px. Geometric vector drawing, original to the project. Files: `game/assets/app_icon/` ([10-build-and-release](../technical/10-build-and-release.md#export-presets)).

Android adaptive icon, built from the [logo](#logo) (sword alone, no text):

| Layer | Colour |
|-------|--------|
| Background | `bg` `#0E0F12` → `surface` `#181A20` (subtle vertical gradient) — same as the boot screen, so launch looks seamless |
| Foreground | Sword in `accent` gold `#C7A863`, highlights in `text` `#E8E0CC`; keep it inside the 66 dp safe zone (of 108 dp) |
| Monochrome (Android 13+ themed icons) | Sword silhouette, single colour — Android tints it |

### Logo

Game logo for *Nothung: The Ring Card Game* built around the sword Nothung (e.g. the sword, broken or reforged, forming or crossing the title), so the name reads at a glance. Must also work as the adaptive Android app icon (sword alone, without text).

### Card frames

> **Decision (2026-10-23):** Frames are **drawn by the game** (Godot `StyleBox` shapes and colours, no image), not painted. They stay sharp at any size and need no art. Only the illustrations are drawn by hand (no card-type icons since 2026-12-18). **Update (2026-10-23):** the faction colour is on the frame (thin border) and on the name banner only; the card background stays dark until the illustrations, which include their own background. **Update (2026-12-24):** the illustrations are cut out, so the dark background stays behind them.

Frames follow the [card colour system](#card-colour-system): 4 frames (thin border, 3 double-border motifs) × the faction colours + the dark-gold Ring / Cursed variant. Colours: `game/ui/theme/card_palette.gd` (checked against the tables above by a test).

| Type | Frame |
|------|-------|
| Unit | Rectangle with small corners; Attack and Health (icon + number) at the bottom left (still visible when hand cards overlap) |
| Spell | Rectangle with a **double border** (16 px band at hand size: outer and inner lines of 3 px in the faction colour) and a **zigzag** between the two lines |
| Artifact | Same double border, with **diagonal hatching** |
| Relic | Same double border, with **beads** |

> **Decision (2026-10-28):** the octagon (cut corners) for artifacts and relics is dropped: it did not look good. The relic **Bearer** ribbon is dropped too: the type already says *Relic*, and the Bearer requirement is in the rules text.

> **Decision (2026-10-30):** every frame is a **rectangle** (no more rounded spells). Spells, artifacts and relics get a **double border** whose motif tells the type: zigzag (spell), diagonal hatching (artifact), beads (relic); small diamonds fill the corners. The card face and the name banner sit inside the inner line. This replaces the rounded frame and the artifact type tab.

- Every frame: a thin border in the **faction frame colour** (dark gold for the Ring) and the card **name on a banner** in that colour (full-width band), on a **dark background** (`#16181D`), seen around the cut-out illustration. Top row: cost (left) and the **rarity badge** (letter C / R / E / L on the rarity colour) on the right; no faction icon, the frame colour tells the faction (2026-12-15). Bottom row: attack and health (units, left) and the **card type** (its name) on the right. Cost, attack and health are bare icon + number, without a pill.
- The illustration (`assets/art/cards/<id>.png`) is shown between the name and the bottom row when it exists. Without one, the rules text sits above the bottom row. Card illustrations are **cut out** (decided 2026-12-24): the painting alone on a transparent background, **540 × 570**, centred on the card's dark background — `wotans_ravens.png` (cut out of the author's photo of the original painting, the paper left between the legs and under the branch removed too) and the three Rhinemaidens (`woglinde`, `wellgunde`, `flosshilde`: their dialogue cut-outs, without the dialogue margin). The Leaders' paintings (`<leader_id>_leader.png`, about 760 × 990, portrait) are cut out too (2026-12-24): their dialogue cut-out put back in place on a transparent canvas the size of the painting, so the main menu and the duel's Leader panel frame them as before, on the cards' dark background (`#16181D`) in the main menu (no faction colour behind them, 2026-12-24); in the duel the figure, cropped to the painting and framed in the faction colour, stands left of the Leader's panel, outside it (2026-12-28); Woglinde's is her head study's cut-out, centred. The card pipeline attaches it by card ID.
- Selection, "ready to attack" and "target" are an outer **glow** (gold / red), so the faction frame stays visible.
- Rules text is always light (`#F4EFE4`) on the dark background; the name uses the "Card text" colour of the [faction palette](#faction-palette) on its banner (dark ink on Valkyries and Neutral).

### Icons

> **Decision (2026-10-21):** **Standard UI icons** (Life, Energy, attack, pause, end turn, undo, close, settings cog, Nibelheim forge, refresh, victory laurel crown, defeat broken shield, achievements trophy, XP rune stone, speaker on / off…) come from the [game-icons.net](https://game-icons.net) library (CC BY 3.0, credited in [CREDITS.md](../../CREDITS.md)). Card-type icons are hand-drawn by the author, like the rest of the artwork.

> **Decision (2026-10-23):** **Faction icons** come from game-icons.net too (the author no longer draws them), all by Lorc: Gods — *Barbed spear*, Nibelungs — *Anvil*, Wälsungs — *Broadsword*, Valkyries — *Winged emblem*, Neutral — *Waves*. Shown on deck tiles, the deck editor, Quick match and the faction filters, tinted with the faction frame colour; no longer on the cards (2026-12-15: the frame colour is enough).

> **Update (2026-12-12):** Standard trait icons (Guard, Flying, Charge, Invisible, Valhalla) also come from game-icons.net and are credited in [CREDITS.md](../../CREDITS.md). **Update (2026-12-15):** replaced, so that Flying no longer repeats the Valkyries' *Winged emblem*: Guard — *Shield* (Sbed), Flying — *Fluffy wing* (Lorc), Charge — *Fist* (Lorc, 2026-12-16; *Sprint* before), Invisible — *Ghost* (Lorc), Valhalla — *Greek temple* (Delapouite). Files `game/ui/icons/trait_<trait>.svg`.

- Format: **SVG** rather than an icon font. Godot imports SVG as a crisp texture at any size and tints it in game; icon fonts need codepoints and rich-text labels.
- In-game icons are single-colour on a transparent background (white or black, any shade): the game tints them (`modulate`).
- Faction icons: `game/ui/icons/faction_<faction id>.svg` (`faction_gods.svg`, `faction_nibelungs.svg`, `faction_walsungs.svg`, `faction_valkyries.svg`, `faction_neutral.svg`); a new faction only needs its file.
- No card-type icons (decided 2026-12-18): the card type is told by its name and its frame's motif. The code would still show `game/ui/icons/type_<type>.svg` if one were added.

### Decorated buttons

Buttons can get a painted frame instead of the flat theme colours:

- One PNG per state: `button_normal.png`, `button_pressed.png` (and optionally `button_primary.png` for gold buttons), in `game/ui/theme/`.
- **9-slice**: e.g. 192 × 96 px with a **32 px** decorated border on each side; the middle must be plain (it gets stretched). Ornaments only in the corners and edges.
- Keep the centre dark and calm enough for the text (`#E8E0CC` on normal, ink `#1C1A17` on primary).
- Wired as `StyleBoxTexture` in `main_theme.tres`, so every button changes at once.

### Duel backgrounds

> **Decision (2026-10-21):** Duel backgrounds are **visual** boards (Valhalla, Nibelheim, Rhine depths, Gibichung hall…). Bonuses or penalties tied to a place exist only as [campaign duel special rules](05-game-modes.md#campaign).

- File: `game/assets/art/boards/<artwork_name>.png`, **1080 × 640** (landscape), shown dimmed behind each player's play area: each player gets their faction's default board (no cosmetic boards since 2026-12-21; the cosmetics are home backgrounds and UI themes, [cosmetics](06-progression.md#cosmetics)). Home backgrounds: `game/assets/art/backgrounds/<id>.png`, **1080 × 1920**, behind the main menu. Campaign dialogue portraits: `game/assets/art/portraits/<speaker>.png`, the character cut out on a transparent background (any size; shown 640 px high), cut out by `tools/cutout_portrait.py` (Pillow, NumPy, SciPy) from existing paintings (decided 2026-12-18): the Leaders' art for Wotan, Alberich, Brünnhilde and Siegfried (Wotan's for the Wanderer), the speaker's card illustration for the others (same id; the Norn from *The Norns*), once painted — or a head study painted for the dialogues (2026-12-24: the three Rhinemaidens, heads only, with a transparent margin — 35 % of the height above and below, 5 % of the width on each side — so a head is not shown bigger than a full figure; Wellgunde's mirrored to face the text). Campaign dialogue backdrops: `game/assets/art/dialogues/<id>.png`, **1080 × 1920**, one per stage (`backdrop` in `campaign/<chapter>.md`; to paint — a plain background until then). Interlude step illustrations: none planned — one backdrop per stage covers its Interlude (2026-12-18); the game would still show `game/assets/art/interludes/<stage>/<step>.png` (**1080 × 1920**, the step ids in the Interlude lines of `campaign/<chapter>.md`) behind that step's lines.
- The default Gods, Nibelungs, Walsungs and Valkyries boards are cropped from the author's paintings; campaign-only Neutral opponents use their own painted default. Home backgrounds are generated placeholders (gradients and shapes made by a script — not drawn, not AI) and must be replaced before release.

> **Decision (2026-11-26):** a board covers only the player's play area (not the whole duel); boards and home backgrounds are cosmetics bought in Nibelheim. *(2026-12-21: the cosmetic boards were replaced by UI themes.)*
- Composition: interest at the **top and bottom edges**; keep the two play areas (roughly the middle 60 % of the height) **calm and low in contrast**, since cards sit on them.
- Muted tones from the Romantic palette; no text.
- Board themes: the Gibichung hall (the Burgundian court of the *Nibelungenlied*) and Fáfnir's forest (inspired by the dragon episode in the *Völsunga saga*).

## Audio

### Music

- Wagner's scores are public domain, **but recordings are not**: performances are protected by performers' and producers' rights. Use only:
  - our own arrangements of the public-domain scores, rendered to audio from free recordings of real instruments by `tools/music/` (decided 2026-12-29, see [audio tools](../tools/audio-tools.md#rendering-pipeline-toolsmusic)), or
  - recordings explicitly licensed for reuse (e.g. CC0 / public-domain recordings, to be verified individually).
- Use **leitmotifs** as short stingers: Rhinegold motif when earning Rhinegold, Valhalla motif for Gods, Ride motif for Valkyries, Sword motif for Nothung, curse motif when the Ring hurts its holder.
- Background loops per board / chapter. First one (2026-12-29): the Rhine motif of the *Das Rheingold* prelude, during the *Rhine's depths* Interlude (scene 1) ([campaign](05-game-modes.md#campaign)); then (2026-12-31) the Valhalla motif of scene 2, during *The Price of Valhalla* (scene 2), with strings, and the Rhinegold motif during the tutorial duel (scene 1) — campaign duels get their music one by one; played again after a pause rather than looped seamlessly, since each render has its own swell and fade-out.

### Sound effects

- Card draw, play, spell, attack, victory, defeat.
- **In the game (2026-12-30):** card drawn (the player's draws only, discreet: revised 2026-12-31), card played (a unit, artifact or relic), spell (short), a spell dealing damage (nastier), the Leader power (the same for both Leaders), attack (an iron sword), victory and defeat (none for a draw). The card and attack sounds are real recordings from CC0 banks (Kenney *Casino Audio*, rubberduck *80 CC0 RPG SFX*), the spells and the Leader power from Pixabay (Pixabay Content License: free, commercial use allowed, chosen by the author 2026-12-31); victory and defeat are short brass pieces composed for the game — a B-flat major trumpet fanfare, horns sinking to B-flat minor — rendered by `tools/music/stingers.py` ([audio tools](../tools/audio-tools.md)). No sound for damage, a death or the end of a turn (decided 2026-12-30).
- Faction-specific play sounds (anvil hammering for Nibelungs, thunder for Donner…).

## Asset rights checklist

- [ ] All artwork hand-drawn for the project by the author — no AI-generated images, no public-domain placeholders left ([artwork policy](../tools/art-tools.md#artwork-policy)).
- [ ] Standard UI, faction and trait icons from game-icons.net credited in `CREDITS.md` and on the in-game Credits screen (CC BY 3.0; `data/credits.gd`, checked by `tests/unit/test_credits.gd`) — the only third-party images allowed ([icons](#icons)).
- [ ] Every audio file has a documented source + licence (`CREDITS.md` and the in-game Credits screen).
- [ ] Fonts licensed for embedding in apps (e.g. SIL OFL).
- [ ] Libretto quotes: German original is public domain; translations must be public domain or our own.

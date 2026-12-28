# Art tools

> Recommended software and workflow for card artwork, icons and UI mockups. Direction: [functional/08-art-and-audio.md](../functional/08-art-and-audio.md).
> Status: Draft · Last updated: 2026-11-15

Prices and licences change — check them before buying.

## Key principle: artists draw illustrations, Godot assembles the card

A final card is **not** a single image. It is composed at runtime by the `CardView` scene ([technical/06-ui-implementation.md](../technical/06-ui-implementation.md)):

```
CardView = frame + rarity badge drawn by Godot (border motif by type, colour by faction, letter by rarity)
         + artwork + trait icons
         + text rendered by Godot (name, cost, rules, stats)
```

Why: the text must be translated into 4 languages and must reflect runtime stats (a buffed unit shows 5/6, not 3/4). So artists deliver:
- **Illustrations** without text (one per card),
- **Icons** for card types and traits (Energy, Life, faction icons… come from game-icons.net).

Frames are not drawn: the game draws them ([card frames](../functional/08-art-and-audio.md#card-frames)).

## Recommended tools

| Need | Recommended | Free alternative | Notes |
|------|-------------|------------------|-------|
| **Painting the illustrations** | **Krita** | — (Krita is free) | Open source, excellent brushes, PSD export. Best default choice |
| Painting (paid option) | Clip Studio Paint | Krita | Very good for line art + colouring |
| Painting on tablet | Procreate (iPad) | Krita on Android tablet | Cheap one-time purchase, natural feel |
| **Icons (vector)** | **Inkscape** | — (free) | SVG → exported to PNG at the needed sizes |
| Photo editing (all-in-one) | Affinity (by Canva) | GIMP | Affinity was relaunched as a free app in late 2025 — check its current licence terms |
| **UI mockups, screen flows** | **Figma** (free tier) | Penpot (open source) | Mock up the duel screen and the card layout before building in Godot |
| Paper prototype cards (playtest) | nanDECK (Windows, free) | Spreadsheet + mail merge | Generates printable cards from a CSV — useful before any art exists |

**Hardware:** a graphics tablet (Wacom, XP-Pen, Huion — entry models are fine) or an iPad with a stylus. Drawing with a mouse is not realistic for ~80 illustrations.

## Hand-drawn art-to-digital workflow

**Draw and paint by hand → import the original → crop the photo only → review and export.**
The artist creates every character and illustration by hand, on paper or digitally. AI is a
post-processing assistant for framing that authored work, not an image generator or co-artist.

### Draw and paint by hand

- Keep the silhouette and key features readable at phone size; check a small thumbnail before
  finishing the painting.
- For paper work, leave enough margin for portrait/card crops and capture the whole painting
  with even lighting and minimal perspective distortion.
- Preserve the original scan, photo, or layered digital file unchanged as the master.

### Import and crop (no AI-assisted cleanup)

1. Import a high-resolution scan, photo, or flattened export into the image-editing workflow.
2. Crop the photo to frame the artwork. Cropping is the only permitted image processing for
   hand-made illustrations; keep the source scan or photo unchanged as the master.
3. Do not clean the image: retain paper texture, pencil marks, specks, capture artefacts, and any
   background inside the crop. Do not adjust perspective or colour balance.
4. Do not generate, extend, or repaint the subject. Keep the hand-painted strokes, shapes, and
   colour choices authored by the artist.
5. Review the crop at full size and at phone size; the artist approves the final framing.
6. Export the approved crop as PNG for Godot and retain both the untouched master and the crop.

**Consistency across the set:** use a Krita template and a fixed palette: muted tones plus the
[faction colours](../functional/08-art-and-audio.md#faction-palette) as accents.

## Public-domain reference & material

- **Arthur Rackham's *Ring* illustrations (1910–1911)** are in the public domain (Rackham died in 1939). They are an ideal reference for the "Romantic painting" direction, and can even serve as **placeholder art** during prototyping.
- 19th-century stage designs and paintings of the *Ring* (e.g. Hermann Hendrich, Ferdinand Leeke) — check each artist's death date (public domain = 70 years after death in the EU).
- In the EU, faithful photo reproductions of public-domain 2D artworks are not protected (EU Directive 2019/790, art. 14), but check the source site's terms.

## Artwork policy

**Decision (2026-10-09, updated 2026-11-15): all final subject artwork is drawn and painted by
the project author; only photo cropping is allowed as image processing, with no AI-assisted cleanup.**

**Decision (2026-12-18):** no separate workflow test (ink + digital colour against watercolour):
*Wotan's Ravens* and the four Leaders, painted on paper then photographed and cropped, set the
technique.

- No AI-generated or AI-extended subject artwork in the game.
- Do not use AI to clean or otherwise alter imported hand-made artwork; crop the photo only, and
  have the artist review and approve every final export.
- Public-domain works (Rackham, etc.) are used only as **reference** and **temporary placeholders**
  during prototyping; every placeholder is replaced before release.
- **Card frames** are not artwork: Godot draws them (shapes and colours, no image) — [card frames](../functional/08-art-and-audio.md#card-frames).
- **Exception — standard UI icons and faction icons** (Life, Energy, pause…, faction symbols): taken from game-icons.net (CC BY 3.0, see `CREDITS.md`). No card-type icons ([icons](../functional/08-art-and-audio.md#icons)).

## Export specs for Godot

| Asset | Format | Size (draft) |
|-------|--------|--------------|
| Card illustration | PNG (source kept as `.kra` / `.psd` outside `res://`) | 1024 × 768, displayed smaller |
| Leader portrait | PNG (master kept outside `res://`) | Portrait crop, displayed with aspect ratio preserved |
| Dialogue portrait | PNG with transparency, cut out of the painting by `tools/cutout_portrait.py` | Cropped to the figure, shown 640 px high |
| Icons | SVG (Godot imports SVG) or PNG @2x | 64–128 px |

- Source files (`.kra`, `.psd`, `.svg` masters) live in a separate folder or repository (large files → consider Git LFS).
- Godot compresses textures on import (ETC2/ASTC for Android).
- Dialogue portraits: `python tools/cutout_portrait.py <painting.png> game/assets/art/portraits/<speaker>.png [max_saturation]` makes the grey paper transparent, including the paper smudged along the figure's edges (a grey halo on the dark dialogue backdrop; thin parts such as a whip or a spear keep their edge), softens the edge and removes its paper tint (2026-12-17). Raise `max_saturation` (0.13) for a bluish paper (Brünnhilde 0.17, 2026-12-21: at 0.19 her dull purple shield was cut away with the paper); too high a value takes dull paint with the paper. Saturated heads on a shadowed sheet (the Rhinemaidens, 2026-12-24) were cut by colour instead: the pixels clearly more saturated than the paper (saturation > 0.17–0.25), closed, holes filled, the largest part kept; for dull grey-brown hair (Flosshilde), the paper touching the border removed as by the script, the contour closed (12 px, so grey strands are not notched), then the smooth grey rim (paper smudge) along the edge removed. A head study then gets a transparent margin (35 % of the height above and below, 5 % of the width on each side) so it is not shown bigger than a full figure, mirrored if it looks away from the text (Wellgunde). Card illustrations are cut out the same way (2026-12-24), then scaled to fit 540 × 570 with a small transparent margin; paper enclosed by the painting (between a raven's legs), which the script keeps since it does not touch the border, is removed as large low-saturation patches (saturation < 0.13, over 150 px), only where such paper is (the legs and the branch: a whole-picture pass took the grey-blue lower beak and the white crown too). A Leader's painting gets its dialogue cut-out back at the same place (found by matching its opaque pixels in the painting) on a transparent canvas of the painting's size.

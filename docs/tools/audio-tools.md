# Audio tools

> Recommended software and workflow for music (Wagner leitmotifs) and sound effects. Direction and rights: [functional/08-art-and-audio.md](../functional/08-art-and-audio.md).
> Status: Draft · Last updated: 2026-12-31

Prices and licences change — check them before buying.

## Key principle: MIDI is a working format, not a shipped format

Godot does not play MIDI files natively. The workflow is:

```mermaid
flowchart LR
    A[Public-domain score<br/>IMSLP] --> B[Arrange / transcribe<br/>MuseScore Studio]
    B -->|MIDI or direct render| C[Orchestrate & mix<br/>DAW + sample libraries]
    C --> D[Export audio<br/>OGG music · WAV sfx]
    D --> E[Godot<br/>AudioStream]
```

The game ships **rendered audio** (OGG / WAV). MIDI files stay in the source folder.

> **Decision (2026-12-29):** the leitmotifs are rendered by the project's own script sampler, `tools/music/` (Python), from free recordings of real instruments: see [Rendering pipeline](#rendering-pipeline-toolsmusic). MuseScore + Muse Sounds stays the fallback if a motif needs a sound the free banks lack.

## Music

### Sources

| Source | Use | Rights |
|--------|-----|--------|
| **IMSLP** (imslp.org) | Full scores and vocal scores of the four operas | Wagner's scores are public domain; check each scan's edition notes. The scores used are listed under [Scores](#scores) (links only: the PDFs are not stored in the repository) |
| MIDI files found online | Avoid, or verify the licence | A third-party sequencing can carry its own rights |
| Commercial recordings | **Not usable** | Performers' / producers' rights |

### Recommended tools

| Need | Recommended | Alternatives | Notes |
|------|-------------|--------------|-------|
| **Write / arrange the leitmotifs** | **MuseScore Studio** (free) | Dorico SE (free, limited), Sibelius | Enter notes from the score, play back, export MIDI. With **Muse Sounds** (free orchestral library via Muse Hub) it renders a convincing orchestra directly |
| **DAW (orchestration, mix, export)** | **Reaper** | LMMS (free), Ardour (open source), FL Studio, Cubase | Reaper: cheap licence, long evaluation period, lightweight |
| **Orchestral samples** | **Philharmonia Orchestra samples** (horns, trombone, tuba), **VSCO 2 CE** (strings, bassoon) — used by `tools/music/` | Spitfire LABS, BBC Symphony Orchestra Discover (plug-ins, need a DAW), paid libraries later | Wagner needs brass (horns, Wagner tubas) and strings — test brass quality first ([what was tried](#sample-banks)) |

Typical work for one leitmotif stinger (2–8 s): find the motif in the score → transcribe it in a `tools/music/<motif>.py` script (concert pitch) → render → listen, compare stems and excerpts → export OGG. The script also writes a MIDI file, to open the arrangement in MuseScore.

### Rendering pipeline (`tools/music/`)

| File | Role |
|------|------|
| `fetch_samples.py` | Downloads the sample banks into `tools/music/samples/` (not versioned: the Philharmonia licence forbids sharing the raw samples) |
| `sampler.py` | The sampler: picks the recording for each note, places notes, holds long notes, adds a concert hall, writes WAV, OGG Vorbis and MIDI |
| `rhine_motif.py` | The Rhine motif (validated 2026-12-29), one script per motif |
| `valhalla_motif.py` | The Valhalla motif (validated 2026-12-31): four horns for the Wagner tubas (no free samples of them), trombone and tuba, held cellos and contrabasses (`--stem brass\|strings`, `--strings LEVEL`, `--horns piano\|mezzo-forte`) |
| `rhinegold_motif.py` | The Rhinegold motif (2026-12-31), the tutorial duel's music: held strings (violins, violas, cellos, contrabasses), horns, then the trumpet, all legato with variations, and the Rhinemaidens' call on the horns (`--stem brass\|strings`, `--strings LEVEL`) |
| `stingers.py` | The duel's victory and defeat sounds (2026-12-30): a B-flat major trumpet fanfare, a horn cadence sinking to B-flat minor — our own short pieces, Philharmonia brass (`--only victory\|defeat`) |
| `requirements.txt` | NumPy, SciPy, soundfile (libsndfile ≥ 1.1: mp3 reading, OGG writing) |

```bash
pip install -r tools/music/requirements.txt
python tools/music/fetch_samples.py          # once, Philharmonia brass, VSCO strings, bassoon
python tools/music/rhine_motif.py            # → tools/music/out/rhine_motif.wav / .ogg / .mid
python tools/music/rhine_motif.py --stem horns --clip 6,16   # one section, one excerpt
python tools/music/rhine_motif.py --pedal 0.5                # pedal level against the horns
python tools/music/valhalla_motif.py --stem strings          # the strings alone
```

Renders go to `tools/music/out/` (not versioned); a validated `.ogg` is copied into `game/assets/audio/music/` (in the game: `rhine_motif.ogg`, during the *Rhine's depths* Interlude, `valhalla_motif.ogg`, during *The Price of Valhalla*, and `rhinegold_motif.ogg`, during the tutorial duel, [UI implementation](../technical/06-ui-implementation.md#audio)). Credit it in `CREDITS.md` and in `game/data/credits.gd` (`MUSIC`, shown on the Credits screen; a test fails if a music file is not credited).

How the sampler keeps it natural (each rule fixes something heard as "synthetic" during the Rhine motif test, 2026-12-29):

- **One recording per note, moved at most 2 semitones**, brought down rather than up (pitching up turns nasal). Long takes first, at the dynamic of the score (piano for the prelude).
- **Recorded levels kept** for the horns (one session, one dynamic): normalising each note made the high notes stick out.
- **Long notes** (the pedal) are strokes alternating between two different recordings, joined by a 0.5 s equal-power crossfade. Never overlap a recording with a shifted copy of itself, nor several detuned copies: that comb-filters (a flanger or chorus swirl).
- **No synthesis, no fixed low-pass**: a fixed low-pass on a high note leaves a near sine wave.
- **Strings** (Valhalla motif, 2026-12-31): held notes, not tremolo (too busy under the brass); strokes of two bars at most, from the steadier v3 recordings, levelled after the attack — the VSCO recordings swell by 5–7 dB a few seconds in and die at their end, which was heard as "a piano or an organ".
- **Brass held notes no longer than their recordings** (about 1.5 s; 2026-12-31): a longer note took a louder take from a semitone away, which ran out — heard as "synthetic". The strings and the hall carry a held chord; held strings are strokes cross-faded between two recordings (`VscoInstrument.held()`), so no new attack is heard.
- **Exposed brass lines: legato, from long takes, like a player** (2026-12-31, Rhinegold motif): each note from a long take, running 0.15 s into the next (its attack hides the cut); a repeated note takes another recording of the same pitch (`note(…, variant=n)`), with small changes of level (~8 %) and timing (~15 ms). The short detached takes and identical repeats sounded "electronic" on a solo horn, the trumpet and the Rhinemaidens' call.
- **Hall**: early reflections, then a tail whose highs die faster than its lows (2.3 s low, 0.9 s high).

**Testing a render:** the author listens and gives the timestamps that sound wrong. Locate the culprit with `--stem horns` / `--stem pedal` and short `--clip` excerpts, check which note plays at that time (`start × eighth length`), then compare variants of that passage only.

### Sample banks

| Bank | Licence | Verdict (2026-12-29) |
|------|---------|----------------------|
| **Philharmonia Orchestra** sound samples ([page](https://philharmonia.co.uk/resources/sound-samples/)) | Free, including in commercial works; must not be sold or shared "as is" as samples or a sampler instrument | **Used for the horns**: every note at pp / p / mf / ff, long piano takes on most of the horn's range (mp3) |
| **VSCO 2 Community Edition** ([GitHub](https://github.com/sgossner/VSCO-2-CE)) | CC0 | **Used for the contrabass and bassoon pedal**, and (2026-12-31) the string sections: violins, violas, cellos, held and tremolo. Its horns were rejected: a gap between C4 and D5, so the motif's top notes were stretched from far away |
| University of Iowa MIS ([page](https://theremin.music.uiowa.edu/MIS.html)) | Free, no restrictions | Rejected for horns: no pp / mf recordings for C3–B3, and its mf high notes, recorded in an anechoic room, sound like a sine wave |
| Own additive synthesis | — | Rejected: "too synthetic" |

### Scores

Links only; the PDFs are not stored in the repository.

| Motif | Score | Where |
|-------|-------|-------|
| Rhine (nature) motif — `rhine_motif.py` | *Das Rheingold*, Scene 1, Schott full score (Mainz, 1873) — [IMSLP #33405](https://imslp.org/wiki/Special:ImagefromIndex/33405) on the [*Das Rheingold* page](https://imslp.org/wiki/Das_Rheingold,_WWV_86A_(Wagner,_Richard)) | Vorspiel, from page 1: horns in E-flat (sound a major sixth lower; the bass-clef notes an octave lower still), contrabasses with the low string tuned to E-flat |
| Rhinegold motif — `rhinegold_motif.py` | *Das Rheingold*, Scenes 1–2, Schott full score vol. 1 — [IMSLP #731441](https://imslp.org/wiki/Special:ImagefromIndex/731441) | Erste Scene, score pages 107–111 (PDF 115–119): the horns in G (a fourth lower) announce it p, then the 1st trumpet in C (concert pitch) f: G.G \| C~ GG CE \| G held; the Rhinemaidens' "Hei-a ja-hei-a!" (page 111). The order of the sections and the ending are ours |
| Valhalla motif — `valhalla_motif.py` | *Das Rheingold*, Scenes 1–2, Schott full score vol. 1 — [IMSLP #731441](https://imslp.org/wiki/Special:ImagefromIndex/731441) | Zweite Scene, score pages 184–186 (PDF 192–194): tenor tubas in B-flat (a major second lower), bass tubas in F (a fifth lower), contrabass trombone and tuba in concert pitch, "p (sehr weich)". Bars 1–12 transcribed (the last two from the trumpets' F major climax); the pp return and the last chord are ours |

### Leitmotifs to produce first (from [08-art-and-audio](../functional/08-art-and-audio.md#music))

Rhinegold · Ring · Valhalla · Curse · Sword (Nothung) · Ride of the Valkyries · Magic Fire · Twilight (Götterdämmerung). Done: the Rhine (nature) motif of the prelude, as a first test of the pipeline (2026-12-29), played during the *Rhine's depths* Interlude (scene 1); the Valhalla motif (2026-12-31), during *The Price of Valhalla* (scene 2); the Rhinegold motif (2026-12-31), during the tutorial duel.

## Sound effects

| Need | Recommended | Notes |
|------|-------------|-------|
| **Edit / cut / normalise** | **Audacity** (free) | Trim, fade, loudness, export WAV/OGG |
| **Free libraries** | **Freesound.org**, **Sonniss GDC Game Audio Bundle**, **Kenney** (UI sounds) | Freesound: check each file's licence (prefer CC0; CC-BY requires credit). Sonniss: royalty-free, commercial use allowed. Kenney: CC0 |
| Record your own | Audacity + any decent USB mic or phone | Card shuffles, paper, metal (anvil for Nibelungs) — cheap and unique |

Avoid retro generators (sfxr / jsfxr): their 8-bit sound doesn't fit the tone.

**In the game (2026-12-30, revised 2026-12-31)** — chosen by ear among CC0 candidates from OpenGameArt, then Pixabay sounds the author downloaded (Pixabay Content License; Pixabay refuses automated downloads); files in `game/assets/audio/sfx/`, trimmed and levelled to −3 dBFS, WAV 16-bit:

| Sound | File | Source |
|-------|------|--------------|
| Card drawn | `card_draw.wav` | Kenney, *Casino Audio* — card-shove-1, −10 dB (2026-12-31); the player's draws only |
| Card played | `card_play.wav` | Kenney, *Casino Audio* — card-place-3 |
| Attack | `attack.wav` | rubberduck, *80 CC0 RPG SFX* — blade_02 (an iron sword, 2026-12-31) |
| Spell | `spell.wav` | Universfield, *Spell Casting* (Pixabay), cut to 0.8 s (2026-12-31) |
| Spell dealing damage | `spell_attack.wav` | DavidDumaisAudio, *Magical Spell Cast* (Pixabay), cut to 1 s (2026-12-31) |
| Leader power (both Leaders) | `leader_power.wav` | TommasoMotteran, *Colossal Bell Stinger – Dark Fantasy Rune Lock* (Pixabay), cut to 1.5 s (2026-12-31) |
| Victory / defeat | `victory.ogg` / `defeat.ogg` | Composed for the game, `tools/music/stingers.py` (Philharmonia brass) |

A new sound goes into `AudioManager.SFX`, `CREDITS.md` and `game/data/credits.gd` (`SOUNDS`); a test fails if a file is not credited.

## AI music / sound generators

Possible for prototyping. For the final game, check the tool's commercial terms and the copyright status of the output — this area is under active legal dispute. For Wagner-based music, arranging the public-domain score is safer and closer to the source.

## Export specs for Godot

| Asset | Format | Notes |
|-------|--------|-------|
| Background music loops | OGG Vorbis, 44.1 kHz, stereo | Enable *loop* on import; set the loop point |
| Leitmotif stingers | OGG Vorbis | Short, no loop |
| SFX | WAV 16-bit (short), OGG (long) | WAV = lowest latency |
| Loudness | Music ~ −16 LUFS, SFX balanced against music | Keep consistent across files |

- Godot audio buses (`game/default_bus_layout.tres`): `Master` → `Music`, `SFX`, with their volumes set from Settings (0 mutes the bus). A `Stingers` bus will be added with the first stingers. Music is played by the `AudioManager` autoload ([UI implementation](../technical/06-ui-implementation.md#audio)).
- For layered / adaptive music (e.g. add the Curse motif over the board music while the Ring is held), look at Godot's `AudioStreamInteractive` / `AudioStreamSynchronized` (Godot 4.3+).
- Keep a `CREDITS.md` entry for every third-party sound (source URL + licence), and the same in `game/data/credits.gd` for the in-game Credits screen.

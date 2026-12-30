# Audio tools

> Recommended software and workflow for music (Wagner leitmotifs) and sound effects. Direction and rights: [functional/08-art-and-audio.md](../functional/08-art-and-audio.md).
> Status: Draft · Last updated: 2026-12-30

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
| **Orchestral samples** | **Philharmonia Orchestra samples** (horns), **VSCO 2 CE** (contrabass, bassoon) — used by `tools/music/` | Spitfire LABS, BBC Symphony Orchestra Discover (plug-ins, need a DAW), paid libraries later | Wagner needs brass (horns, Wagner tubas) and strings — test brass quality first ([what was tried](#sample-banks)) |

Typical work for one leitmotif stinger (2–8 s): find the motif in the score → transcribe it in a `tools/music/<motif>.py` script (concert pitch) → render → listen, compare stems and excerpts → export OGG. The script also writes a MIDI file, to open the arrangement in MuseScore.

### Rendering pipeline (`tools/music/`)

| File | Role |
|------|------|
| `fetch_samples.py` | Downloads the sample banks into `tools/music/samples/` (not versioned: the Philharmonia licence forbids sharing the raw samples) |
| `sampler.py` | The sampler: picks the recording for each note, places notes, holds long notes, adds a concert hall, writes WAV, OGG Vorbis and MIDI |
| `rhine_motif.py` | The Rhine motif (validated 2026-12-29), one script per motif |
| `stingers.py` | The duel's victory and defeat sounds (2026-12-30): a B-flat major trumpet fanfare, a horn cadence sinking to B-flat minor — our own short pieces, Philharmonia brass (`--only victory\|defeat`) |
| `requirements.txt` | NumPy, SciPy, soundfile (libsndfile ≥ 1.1: mp3 reading, OGG writing) |

```bash
pip install -r tools/music/requirements.txt
python tools/music/fetch_samples.py          # once, ~130 MB (Philharmonia brass, VSCO pedal)
python tools/music/rhine_motif.py            # → tools/music/out/rhine_motif.wav / .ogg / .mid
python tools/music/rhine_motif.py --stem horns --clip 6,16   # one section, one excerpt
python tools/music/rhine_motif.py --pedal 0.5                # pedal level against the horns
```

Renders go to `tools/music/out/` (not versioned); a validated `.ogg` is copied into `game/assets/audio/music/` (in the game: `rhine_motif.ogg`, during the *Rhine's depths* Interlude, [UI implementation](../technical/06-ui-implementation.md#audio)). Credit it in `CREDITS.md` and in `game/data/credits.gd` (`MUSIC`, shown on the Credits screen; a test fails if a music file is not credited).

How the sampler keeps it natural (each rule fixes something heard as "synthetic" during the Rhine motif test, 2026-12-29):

- **One recording per note, moved at most 2 semitones**, brought down rather than up (pitching up turns nasal). Long takes first, at the dynamic of the score (piano for the prelude).
- **Recorded levels kept** for the horns (one session, one dynamic): normalising each note made the high notes stick out.
- **Long notes** (the pedal) are strokes alternating between two different recordings, joined by a 0.5 s equal-power crossfade. Never overlap a recording with a shifted copy of itself, nor several detuned copies: that comb-filters (a flanger or chorus swirl).
- **No synthesis, no fixed low-pass**: a fixed low-pass on a high note leaves a near sine wave.
- **Hall**: early reflections, then a tail whose highs die faster than its lows (2.3 s low, 0.9 s high).

**Testing a render:** the author listens and gives the timestamps that sound wrong. Locate the culprit with `--stem horns` / `--stem pedal` and short `--clip` excerpts, check which note plays at that time (`start × eighth length`), then compare variants of that passage only.

### Sample banks

| Bank | Licence | Verdict (2026-12-29) |
|------|---------|----------------------|
| **Philharmonia Orchestra** sound samples ([page](https://philharmonia.co.uk/resources/sound-samples/)) | Free, including in commercial works; must not be sold or shared "as is" as samples or a sampler instrument | **Used for the horns**: every note at pp / p / mf / ff, long piano takes on most of the horn's range (mp3) |
| **VSCO 2 Community Edition** ([GitHub](https://github.com/sgossner/VSCO-2-CE)) | CC0 | **Used for the contrabass and bassoon pedal**. Its horns were rejected: a gap between C4 and D5, so the motif's top notes were stretched from far away |
| University of Iowa MIS ([page](https://theremin.music.uiowa.edu/MIS.html)) | Free, no restrictions | Rejected for horns: no pp / mf recordings for C3–B3, and its mf high notes, recorded in an anechoic room, sound like a sine wave |
| Own additive synthesis | — | Rejected: "too synthetic" |

### Scores

Links only; the PDFs are not stored in the repository.

| Motif | Score | Where |
|-------|-------|-------|
| Rhine (nature) motif — `rhine_motif.py` | *Das Rheingold*, Scene 1, Schott full score (Mainz, 1873) — [IMSLP #33405](https://imslp.org/wiki/Special:ImagefromIndex/33405) on the [*Das Rheingold* page](https://imslp.org/wiki/Das_Rheingold,_WWV_86A_(Wagner,_Richard)) | Vorspiel, from page 1: horns in E-flat (sound a major sixth lower; the bass-clef notes an octave lower still), contrabasses with the low string tuned to E-flat |

### Leitmotifs to produce first (from [08-art-and-audio](../functional/08-art-and-audio.md#music))

Rhinegold · Ring · Valhalla · Curse · Sword (Nothung) · Ride of the Valkyries · Magic Fire · Twilight (Götterdämmerung). Done: the Rhine (nature) motif of the prelude, as a first test of the pipeline (2026-12-29), played during the *Rhine's depths* Interlude (scene 1).

## Sound effects

| Need | Recommended | Notes |
|------|-------------|-------|
| **Edit / cut / normalise** | **Audacity** (free) | Trim, fade, loudness, export WAV/OGG |
| **Free libraries** | **Freesound.org**, **Sonniss GDC Game Audio Bundle**, **Kenney** (UI sounds) | Freesound: check each file's licence (prefer CC0; CC-BY requires credit). Sonniss: royalty-free, commercial use allowed. Kenney: CC0 |
| Record your own | Audacity + any decent USB mic or phone | Card shuffles, paper, metal (anvil for Nibelungs) — cheap and unique |

Avoid retro generators (sfxr / jsfxr): their 8-bit sound doesn't fit the tone.

**In the game (2026-12-30)** — chosen by ear among CC0 candidates from OpenGameArt; files in `game/assets/audio/sfx/`, trimmed and levelled to −3 dBFS, WAV 16-bit:

| Sound | File | Source (CC0) |
|-------|------|--------------|
| Card drawn | `card_draw.wav` | Kenney, *Casino Audio* — card-shove-1 |
| Card played | `card_play.wav` | Kenney, *Casino Audio* — card-place-3 |
| Attack | `attack.wav` | artisticdude, *RPG Sound Pack* — swing2 |
| Spell | `spell.wav` | JaggedStone, *Magic Spell SFX* — magical_1 |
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

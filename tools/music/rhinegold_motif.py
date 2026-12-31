"""Rhinegold motif: the gold awakening in Das Rheingold, scene 1, condensed (validated 2026-12-31).

Music for the tutorial duel (Alberich against the Rhinemaidens). C major, 6/8. In the score the sun
reaches the gold: the horns announce its motif softly over shimmering violins, then the trumpet
blazes it out, and the Rhinemaidens greet it, "Heiajaheia!". Here: held VSCO strings (violins,
violas, cellos, contrabasses), Philharmonia horns, then the trumpet (all the brass legato, from
long takes, varied like players: 2026-12-31); the Rhinemaidens' call is given to the horns. Writes rhinegold_motif.wav / .ogg / .mid.

Usage: python tools/music/rhinegold_motif.py [--out DIR] [--stem brass|strings] [--clip START,END] [--strings LEVEL] [--transpose SEMITONES]
Score: IMSLP #731441, Schott full score vol. 1, scene 1, pages 107-111 (link in docs/tools/audio-tools.md).
"""
import argparse
from pathlib import Path

import numpy as np

from sampler import (SAMPLES, SR, PhilharmoniaInstrument, VscoInstrument, clip, hall, midi, place, steady,
                     write_midi, write_ogg, write_wav)

BPM_DOTTED_QUARTER = 56
SIXTEENTH = 60.0 / BPM_DOTTED_QUARTER / 6  # seconds
BAR = 12  # sixteenths (6/8)

# Transcribed in concert pitch from the trumpet in C (page 110): G.G | C~ GG CE | G held. The horns in
# G (page 107) play it a fourth lower; here, an octave below the trumpet, in C. The Rhinemaidens'
# "Hei-a ja-hei-a!" (page 111): Woglinde, Wellgunde and Flosshilde an octave lower, on three horns.
# Each voice: "note:sixteenths …" (a note may run over a bar line), "r" a rest, "|" a bar line.
# The brass never holds a note longer than its recordings (about 1.5 s, 8 sixteenths): a longer note
# took a louder take from a semitone away, which ran out — heard as "synthetic". The hall and the
# strings carry the held chord.
MOTIF_LOW = "r:8 G3:3 G3:1 | C4:6 G3:1 G3:1 C4:2 E4:2"
CALL = {
    "horn 1": "E4:3 C4:1 D4:2 G4:3 E4:2 r:1",
    "horn 2": "E4:3 C4:1 D4:2 E4:3 C4:2 r:1",
    "horn 3": "C4:3 G3:1 G3:2 C4:3 G3:2 r:1",
}
VOICES = {
    # Bars 1-2 the strings alone; 3-6 the motif, one horn, p; 7-10 three horns; 11-14 the trumpet, the
    # horns under it; 15-18 the Rhinemaidens' call, four times; 19-22 the trumpet again, the last chord.
    "trumpet": "r:120 | r:8 G4:3 G4:1 | C5:6 G4:1 G4:1 C5:2 E5:2 | G5:9 r:15 | r:48"
               " | r:8 G4:3 G4:1 | C5:6 G4:1 G4:1 C5:2 E5:2 | G5:9 r:15",
    "horn 1": f"r:24 | {MOTIF_LOW} | G4:8 r:16 | {MOTIF_LOW} | G4:8 r:16 | {MOTIF_LOW} | G4:8 r:16"
              f" | {' | '.join([CALL['horn 1']] * 4)} | {MOTIF_LOW} | G4:8 r:16",
    "horn 2": "r:72 | r:8 E3:3 E3:1 | G3:6 E3:1 E3:1 G3:2 C4:2 | E4:8 r:16 | r:8 E3:3 E3:1 | G3:6 E3:1 E3:1 G3:2 C4:2"
              f" | E4:8 r:16 | {' | '.join([CALL['horn 2']] * 4)} | r:8 E3:3 E3:1 | G3:6 E3:1 E3:1 G3:2 C4:2 | E4:8 r:16",
    "horn 3": "r:72 | r:8 C3:3 C3:1 | E3:6 C3:1 C3:1 E3:2 G3:2 | C4:8 r:16 | r:8 C3:3 C3:1 | E3:6 C3:1 C3:1 E3:2 G3:2"
              f" | C4:8 r:16 | {' | '.join([CALL['horn 3']] * 4)} | r:8 C3:3 C3:1 | E3:6 C3:1 C3:1 E3:2 G3:2 | C4:8 r:16",
    "trombone": "r:144 | G2:9 r:15 | r:72 | G2:9 r:15",
    "tuba": "r:144 | C2:9 r:15 | r:72 | C2:9 r:15",
}
TOTAL = BAR * 22
# Velocity per bar: the strings come in pp, the horns p, the trumpet f, the call mf, f to the end.
DYNAMICS = [0.3, 0.35, 0.45, 0.45, 0.48, 0.48, 0.5, 0.52, 0.55, 0.6, 0.75, 0.78, 0.8, 0.75,
            0.62, 0.62, 0.65, 0.68, 0.75, 0.8, 0.82, 0.78]
INSTRUMENTS = {  # voice: (folder, file prefix, dynamic, pan)
    "trumpet": ("trumpet", "trumpet", "forte", 0.1),
    "horn 1": ("french horn", "french-horn", "piano", -0.45),
    "horn 2": ("french horn", "french-horn", "piano", -0.25),
    "horn 3": ("french horn", "french-horn", "piano", -0.05),
    "trombone": ("trombone", "trombone", "piano", 0.35),
    "tuba": ("tuba", "tuba", "piano", 0.5),
}

# The strings hold the C major chord all through: strokes of two bars (the VSCO recordings swell past
# 6 s) alternating two recordings, cross-faded so that no new attack is heard, levelled, then shaped
# by the dynamics. (section folder, note, pan)
STRINGS = [("violins", "E5", -0.6), ("violins", "G4", -0.35), ("violas", "C4", 0.2),
           ("cellos", "C3", 0.4), ("contrabass", "C2", 0.5)]
STRINGS_LEVEL = 0.35
LEGATO = 0.15  # seconds each brass note runs into the next: the next attack hides the cut
TRANSPOSE = 0  # semitones, the whole piece (-5: G major, the horns' key in the score)
PATTERNS = {"contrabass": r"_SusNV_([A-G]#?)(\d)_v(\d)"}


def notes(voice: str) -> list:
    """(name, start, length, velocity) in sixteenths."""
    out, at = [], 0
    for token in VOICES[voice].split():
        if token == "|":
            continue
        name, size = token.split(":")
        if name != "r":
            out.append((name, at, int(size), DYNAMICS[min(at // BAR, len(DYNAMICS) - 1)]))
        at += int(size)
    return out


def dynamics_envelope(samples: int) -> np.ndarray:
    """DYNAMICS bar by bar, joined smoothly (each value at the middle of its bar), the end faded."""
    centres = (np.arange(len(DYNAMICS)) + 0.5) * BAR * SIXTEENTH * SR
    curve = np.interp(np.arange(samples), centres, DYNAMICS) ** 2
    tail = int(1.0 * SR)
    curve[-tail:] *= np.linspace(1, 0, tail)
    return curve


def render(stem: str = "", strings_level: float = STRINGS_LEVEL, transpose: int = TRANSPOSE) -> np.ndarray:
    seconds = TOTAL * SIXTEENTH + 5.0
    length = int(seconds * SR)
    left, right = np.zeros(length), np.zeros(length)
    rng = np.random.default_rng(1869)

    if stem != "strings":
        loaded: dict[tuple, PhilharmoniaInstrument] = {}
        for voice in VOICES:
            folder, prefix, dynamic, pan = INSTRUMENTS[voice]
            key = (folder, prefix, dynamic)
            if key not in loaded:
                # Long takes for every note, not the short detached ones (validated by ear 2026-12-31).
                loaded[key] = PhilharmoniaInstrument(SAMPLES / "philharmonia" / folder, prefix, dynamic)
            track = np.zeros(length)
            last, repeat = "", 0
            for name, start, size, velocity in notes(voice):
                # Like a player: a repeated note takes another recording, the level and the timing vary.
                repeat = repeat + 1 if name == last else 0
                last = name
                sound = loaded[key].note(midi(name) + transpose, size * SIXTEENTH + LEGATO, velocity * (1 + rng.normal(0, 0.08)),
                                         release=0.3, variant=repeat)
                place(track, sound, max(0.0, start * SIXTEENTH + rng.normal(0, 0.015)))
            left += track * (1 - pan) / 2
            right += track * (1 + pan) / 2

    if stem != "brass":
        sections: dict[str, VscoInstrument] = {}
        stroke = 2 * BAR
        for folder, name, pan in STRINGS:
            if folder not in sections:
                pattern = PATTERNS.get(folder, r"_([A-G]#?)(\d)_v(\d)")
                sections[folder] = VscoInstrument(SAMPLES / "vsco" / folder, pattern)
            track = np.zeros(length)
            hold = TOTAL * SIXTEENTH + 1.0
            sound = steady(sections[folder].held(midi(name) + transpose, hold, stroke * SIXTEENTH))
            place(track, sound * dynamics_envelope(len(sound)), 0.0)
            left += track * (1 - pan) / 2 * strings_level
            right += track * (1 + pan) / 2 * strings_level
        swell = 3 * SR  # the strings come in from nothing
        for channel in (left, right):
            channel[:swell] *= np.linspace(0, 1, swell) ** 1.5

    mix = hall(left, right)
    fade = 4 * SR
    mix[-fade:] *= np.linspace(1, 0, fade)[:, None] ** 1.5
    return mix / np.max(np.abs(mix)) * 0.89  # -1 dBFS


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--out", type=Path, default=Path(__file__).parent / "out")
    parser.add_argument("--stem", choices=["brass", "strings"], help="render one section alone, to locate a problem")
    parser.add_argument("--clip", help="START,END in seconds: write only that excerpt")
    parser.add_argument("--strings", type=float, default=STRINGS_LEVEL, help="strings level against the brass")
    parser.add_argument("--transpose", type=int, default=TRANSPOSE, help="semitones, the whole piece")
    args = parser.parse_args()

    args.out.mkdir(parents=True, exist_ok=True)
    mix = render(args.stem or "", args.strings, args.transpose)
    name = "rhinegold_motif" + (f"_{args.stem}" if args.stem else "")
    if args.clip:
        start, end = (float(v) for v in args.clip.split(","))
        mix = clip(mix, start, end)
        name += f"_{start:g}-{end:g}s"
    write_wav(args.out / f"{name}.wav", mix)
    write_ogg(args.out / f"{name}.ogg", mix)
    # write_midi counts in eighths, three to a dotted quarter: our sixteenths, at twice the tempo.
    voices = [(v.capitalize(), 56 if v == "trumpet" else 60 if "horn" in v else 57, notes(v)) for v in VOICES]
    write_midi(args.out / "rhinegold_motif.mid", voices, BPM_DOTTED_QUARTER * 2)
    print("written", args.out / f"{name}.wav", "(+ .ogg, rhinegold_motif.mid)")


if __name__ == "__main__":
    main()

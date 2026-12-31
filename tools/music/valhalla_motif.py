"""Valhalla motif: the opening of Das Rheingold, scene 2, condensed (validated 2026-12-31).

Wotan's fortress at dawn, 3/4, "Ruhiges Zeitmaass", D-flat major. In the score four Wagner tubas,
the contrabass trombone and the contrabass tuba play it "p (sehr weich)" over tremolo cellos and
contrabasses: here four horns stand in for the Wagner tubas, a trombone and a tuba take the bass,
VSCO cellos (held, not tremolo: too busy against the brass) and contrabasses keep the bed, softly. Writes valhalla_motif.wav / .ogg / .mid.

Usage: python tools/music/valhalla_motif.py [--out DIR] [--stem brass|strings] [--clip START,END] [--strings LEVEL] [--horns DYNAMIC]
Score: IMSLP #731441, Schott full score vol. 1, scene 2, pages 184-186 (link in docs/tools/audio-tools.md).
"""
import argparse
from pathlib import Path

import numpy as np

from sampler import (SAMPLES, SR, PhilharmoniaInstrument, VscoInstrument, clip, hall, midi, place, steady,
                     write_midi, write_ogg, write_wav)

BPM_QUARTER = 58
SIXTEENTH = 60.0 / BPM_QUARTER / 4  # seconds
BAR = 12  # sixteenths

# Transcribed in concert pitch: tenor tubas in B-flat sound a major second below the written notes,
# bass tubas in F a fifth below. Bars 1-10 as in the score; bars 11-12 the F major climax (mf, the
# motif a major third higher, as in the trumpets); bars 13-14 the motif again, pp; bar 15 the last
# chord, held. Each bar: "note:sixteenths …", "r" for a rest.
A = {  # the motif's two bars, shared by the first phrase and its return
    "horn 1": ["Ab4:4 F4:6 Db4:2", "Bb3:3 Db4:1 Db4:2 Eb4:2 F4:4"],
    "horn 2": ["F4:4 Db4:6 Ab3:2", "Bb3:3 Ab3:1 Ab3:2 Bb3:2 Ab3:4"],
    "horn 3": ["Db4:4 Ab3:6 F3:2", "Gb3:3 F3:1 F3:2 Ab3:2 Db4:4"],
    "horn 4": ["Ab3:8 r:4", "Db3:4 F3:2 Eb3:2 Db3:4"],
    "trombone": ["Db3:8 Db3:2 Db3:2", "Gb2:3 Db3:1 Db3:2 Ab2:2 Db3:4"],
    "tuba": ["Db2:8 Db2:2 Db2:2", "Gb2:3 Db2:1 Db2:2 Ab1:2 Db2:4"],
}
B = {  # bars 5-6: the answer, on the dominant
    "horn 1": "Db4:3 Eb4:1 Eb4:2 F4:2 F4:4",
    "horn 2": "Ab3:3 Db4:1 Db4:2 Ab3:2 Ab3:4",
    "horn 3": "F3:3 Ab3:1 Ab3:2 Db4:2 Db4:4",
    "horn 4": "F3:3 Eb3:1 Eb3:2 Db3:2 Db3:4",
    "trombone": "Db3:3 Ab2:1 Ab2:2 Db3:2 Db3:4",  # the score's Db2 is below the trombone samples
    "tuba": "r:12",
}
C = {  # bars 7-8: towards G-flat
    "horn 1": "Db4:3 F4:1 F4:2 Db4:2 Gb4:4",
    "horn 2": "Bb3:3 Db4:1 Db4:2 Gb4:2 Db4:4",
    "horn 3": "Bb3:3 Ab3:1 Ab3:2 Gb3:2 Bb3:4",
    "horn 4": "Gb3:3 Db3:1 Db3:2 Gb3:2 Gb3:4",
    "trombone": "Db3:6 Gb2:2 Gb2:4",
    "tuba": "Db2:6 Gb1:2 Gb1:4",
}
D = {  # bars 9-10: B-flat, crescendo
    "horn 1": "D4:3 F4:1 F4:2 Bb4:2 F4:4",
    "horn 2": "Bb3:3 A3:1 Ab3:2 Bb3:2 Bb3:4",
    "horn 3": "D4:3 C4:1 C4:2 Bb3:2 F3:4",
    "horn 4": "F3:6 E3:2 F3:4",
    "trombone": "F2:6 Bb2:2 Bb2:4",
    "tuba": "F2:6 Bb1:2 Bb1:4",
}
E = {  # bars 11-12: F major, mf, then diminuendo
    "horn 1": ["C5:4 A4:6 F4:2", "D4:3 F4:1 F4:2 G4:2 A4:4"],
    "horn 2": ["A4:4 F4:6 C4:2", "D4:3 C4:1 C4:2 D4:2 C4:4"],
    "horn 3": ["F4:4 C4:6 A3:2", "Bb3:3 A3:1 A3:2 C4:2 F4:4"],
    "horn 4": ["C4:8 r:4", "F3:4 A3:2 G3:2 F3:4"],
    "trombone": ["F2:8 F2:2 F2:2", "Bb2:3 F2:1 F2:2 C3:2 F2:4"],
    "tuba": ["F1:12", "Bb1:3 F1:1 F1:2 C2:2 F2:4"],
}
LAST = {"horn 1": "F4:24", "horn 2": "Db4:24", "horn 3": "Ab3:24", "horn 4": "Db3:24", "trombone": "Db3:24", "tuba": "Db2:24"}
VOICES = list(A)
BARS = {v: A[v] * 2 + [B[v]] * 2 + [C[v]] * 2 + [D[v]] * 2 + E[v] + A[v] + [LAST[v]] for v in VOICES}
# Velocity per bar: p, crescendo on 9-10, mf on 11, diminuendo, pp for the return.
DYNAMICS = [0.5, 0.5, 0.5, 0.5, 0.5, 0.52, 0.52, 0.55, 0.6, 0.68, 0.8, 0.65, 0.42, 0.4, 0.36]
TOTAL = BAR * 16  # the last chord lasts two bars

# The strings: held cellos (root and fifth) and contrabasses (root), one stroke per harmony.
# At most two bars a stroke (6 s): the recordings last 7-9 s and swell, then die, at their end.
# (first bar, bars, cello notes, bass note)
STRINGS = [(0, 2, ["Db3", "Ab3"], "Db2"), (2, 2, ["Db3", "Ab3"], "Db2"), (4, 2, ["Db3", "Ab3"], "Db2"),
           (6, 2, ["Db3", "Bb3"], "Db2"),
           (8, 2, ["Bb2", "F3"], "Bb1"), (10, 2, ["F2", "C3"], "F1"), (12, 2, ["Db3", "Ab3"], "Db2"),
           (14, 2, ["Db3", "Ab3"], "Db2")]
STRINGS_LEVEL = 0.3  # the Wagner tubas in front
HORNS = "piano"

INSTRUMENTS = {  # voice: (folder, file prefix, dynamic, pan)
    "horn 1": ("french horn", "french-horn", "piano", -0.5),
    "horn 2": ("french horn", "french-horn", "piano", -0.25),
    "horn 3": ("french horn", "french-horn", "piano", 0.0),
    "horn 4": ("french horn", "french-horn", "piano", 0.2),
    "trombone": ("trombone", "trombone", "piano", 0.4),
    "tuba": ("tuba", "tuba", "piano", 0.55),
}


def notes(voice: str) -> list:
    """(name, start, length, velocity) in sixteenths."""
    out, at = [], 0
    for bar, text in enumerate(BARS[voice]):
        for token in text.split():
            name, size = token.split(":")
            if name != "r":
                out.append((name, at, int(size), DYNAMICS[min(bar, len(DYNAMICS) - 1)]))
            at += int(size)
    return out


def render(stem: str = "", strings_level: float = STRINGS_LEVEL, horns: str = HORNS) -> np.ndarray:
    seconds = TOTAL * SIXTEENTH + 5.0
    length = int(seconds * SR)
    left, right = np.zeros(length), np.zeros(length)
    rng = np.random.default_rng(1876)

    if stem != "strings":
        loaded: dict[tuple, PhilharmoniaInstrument] = {}
        for voice in VOICES:
            folder, prefix, dynamic, pan = INSTRUMENTS[voice]
            if folder == "french horn":
                dynamic = horns
            key = (folder, prefix, dynamic)
            if key not in loaded:
                loaded[key] = PhilharmoniaInstrument(SAMPLES / "philharmonia" / folder, prefix, dynamic, fit_length=True)
            track = np.zeros(length)
            for name, start, size, velocity in notes(voice):
                # Legato, "sehr weich": each note overlaps the next a little.
                sound = loaded[key].note(midi(name), size * SIXTEENTH + 0.08, velocity, release=0.5)
                place(track, sound, start * SIXTEENTH + rng.normal(0, 0.01))
            left += track * (1 - pan) / 2
            right += track * (1 + pan) / 2

    if stem != "brass":
        vsco = SAMPLES / "vsco"
        cellos = VscoInstrument(vsco / "cellos", r"_([A-G]#?)(\d)_v(\d)")
        bass = VscoInstrument(vsco / "contrabass", r"_SusNV_([A-G]#?)(\d)_v(\d)")
        bed_l, bed_r = np.zeros(length), np.zeros(length)
        for first, bars, cello_notes, bass_note in STRINGS:
            hold = bars * BAR * SIXTEENTH + 0.2
            velocity = DYNAMICS[min(first, len(DYNAMICS) - 1)]
            for name, pan in zip(cello_notes, (0.3, 0.45)):
                track = np.zeros(length)
                place(track, steady(cellos.note(midi(name), hold, velocity, release=0.9, layer=1)), first * BAR * SIXTEENTH)
                bed_l += track * (1 - pan) / 2
                bed_r += track * (1 + pan) / 2
            track = np.zeros(length)
            place(track, steady(bass.note(midi(bass_note), hold, velocity, release=0.9, layer=1)) * 0.8, first * BAR * SIXTEENTH)
            bed_l += track * 0.3
            bed_r += track * 0.7
        left += bed_l * strings_level
        right += bed_r * strings_level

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
    parser.add_argument("--horns", choices=["piano", "mezzo-forte"], default=HORNS, help="horn samples dynamic")
    args = parser.parse_args()

    args.out.mkdir(parents=True, exist_ok=True)
    mix = render(args.stem or "", args.strings, args.horns)
    name = "valhalla_motif" + (f"_{args.stem}" if args.stem else "")
    if args.clip:
        start, end = (float(v) for v in args.clip.split(","))
        mix = clip(mix, start, end)
        name += f"_{start:g}-{end:g}s"
    write_wav(args.out / f"{name}.wav", mix)
    write_ogg(args.out / f"{name}.ogg", mix)
    # write_midi counts in eighths, three to a beat: our sixteenths, at 4/3 of the quarter tempo.
    voices = [(v.capitalize(), 60 if "horn" in v else 57, notes(v)) for v in VOICES]
    write_midi(args.out / "valhalla_motif.mid", voices, BPM_QUARTER * 4 / 3)
    print("written", args.out / f"{name}.wav", "(+ .ogg, valhalla_motif.mid)")


if __name__ == "__main__":
    main()

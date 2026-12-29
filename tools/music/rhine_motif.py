"""Rhine (nature) motif: the opening of the Das Rheingold prelude, condensed (validated 2026-12-29).

Eight horns take up the E-flat major arpeggio in canon over the low E-flat pedal (contrabasses,
bassoons), 6/8, "Ruhig heitere Bewegung". Writes rhine_motif.wav / .ogg / .mid.

Usage: python tools/music/rhine_motif.py [--out DIR] [--stem horns|pedal] [--clip START,END] [--pedal LEVEL]
Score: IMSLP #33405, Schott full score (1873), Vorspiel page 1 (link in docs/tools/audio-tools.md).
"""
import argparse
from pathlib import Path

import numpy as np

from sampler import (SAMPLES, PhilharmoniaInstrument, VscoInstrument, clip, hall, midi, place,
                     write_midi, write_ogg, write_wav)

BPM_DOTTED_QUARTER = 50  # one beat = a dotted quarter (6/8 in two)
EIGHTH = 60.0 / BPM_DOTTED_QUARTER / 3  # seconds
BAR = 6  # eighths

# Transcribed from the score: horns in E-flat sound a major sixth below the written notes (the old
# bass-clef notation an octave lower still), so the written C-G | c-e | g-c' | e' is, in concert
# pitch, Eb2-Bb2 | Eb3-G3 | Bb3-Eb4 | G4. Each pair is "long (5 eighths) + one eighth leading on",
# then the top G is held. (name, start, length) in eighths.
MOTIF = [("Eb2", 0, 5), ("Bb2", 5, 1), ("Eb3", 6, 5), ("G3", 11, 1), ("Bb3", 12, 5), ("Eb4", 17, 1), ("G4", 18, 6)]
CYCLE = 24  # the horns take the motif up again at once, in a loop
TOTAL_EIGHTHS = 24 * BAR
END = TOTAL_EIGHTHS - 2 * BAR


def motif_from(start: int, until: int, velocity: float) -> list:
    notes, at = [], start
    while at + CYCLE <= until:
        notes += [(name, at + offset, size, velocity) for name, offset, size in MOTIF]
        at += CYCLE
    return notes


# The score's order of entry, condensed: the pedal alone, the 8th horn alone, the 7th four bars
# later, then the 8th again in a loop, the 6th and the 5th, and the 4th to the 1st half a bar apart.
HORNS = [  # horn 1 … horn 8
    motif_from(17 * BAR + 3, END, 0.4), motif_from(16 * BAR + 3, END, 0.4),
    motif_from(15 * BAR + 3, END, 0.42), motif_from(14 * BAR + 3, END, 0.42),
    motif_from(13 * BAR, END, 0.45), motif_from(11 * BAR, END, 0.45),
    motif_from(6 * BAR, END - 2 * BAR, 0.5),
    motif_from(2 * BAR, 6 * BAR, 0.55) + motif_from(10 * BAR, END, 0.5),
]
# The pedal: 2nd contrabasses Eb1 (low string tuned down to E-flat), 3rd bassoon Eb2, 1st and 2nd Bb2.
# (instrument, note, level, stroke length in bars, first stroke offset in bars)
PEDAL = [("bass", "Eb1", 0.55, 4, 0), ("bassoon", "Eb2", 0.35, 2, 0), ("bassoon", "Bb2", 0.3, 2, 1)]
PEDAL_LEVEL = 0.6  # against the horns: -4 dB from the first render, validated by ear


def render(stem: str = "", pedal_level: float = PEDAL_LEVEL) -> np.ndarray:
    horn = PhilharmoniaInstrument(SAMPLES / "philharmonia" / "french horn", "french-horn", "piano")
    instruments = {
        "bass": VscoInstrument(SAMPLES / "vsco" / "contrabass", r"_SusNV_([A-G]#?)(\d)_v(\d)"),
        "bassoon": VscoInstrument(SAMPLES / "vsco" / "bassoon", r"_([A-G]#?)(\d)_v(\d)"),
    }
    seconds = TOTAL_EIGHTHS * EIGHTH + 4.0
    length = int(seconds * 44100)
    left, right = np.zeros(length), np.zeros(length)
    rng = np.random.default_rng(1869)

    if stem != "pedal":
        # Each horn has its own place in the stereo field, slightly loose in time like real players.
        for index, notes in enumerate(HORNS):
            pan = -0.55 + 1.1 * index / 7
            track = np.zeros(length)
            for name, start, size, velocity in notes:
                place(track, horn.note(midi(name), size * EIGHTH + 0.06, velocity), start * EIGHTH + rng.normal(0, 0.012))
            left += track * (1 - pan) / 2
            right += track * (1 + pan) / 2

    if stem != "horns":
        pedal = np.zeros(length)
        for instrument, name, level, bars, offset in PEDAL:
            pedal += instruments[instrument].held(midi(name), seconds, bars * BAR * EIGHTH, offset * BAR * EIGHTH) * level
        swell = 6 * 44100  # the pedal comes in from nothing, as in the prelude
        pedal[:swell] *= np.linspace(0, 1, swell) ** 1.5
        left += pedal * pedal_level
        right += pedal * pedal_level

    mix = hall(left, right)
    fade = 7 * 44100
    mix[-fade:] *= np.linspace(1, 0, fade)[:, None] ** 1.5
    return mix / np.max(np.abs(mix)) * 0.89  # -1 dBFS


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--out", type=Path, default=Path(__file__).parent / "out")
    parser.add_argument("--stem", choices=["horns", "pedal"], help="render one section alone, to locate a problem")
    parser.add_argument("--clip", help="START,END in seconds: write only that excerpt")
    parser.add_argument("--pedal", type=float, default=PEDAL_LEVEL, help="pedal level against the horns")
    args = parser.parse_args()

    args.out.mkdir(parents=True, exist_ok=True)
    mix = render(args.stem or "", args.pedal)
    name = "rhine_motif" + (f"_{args.stem}" if args.stem else "")
    if args.clip:
        start, end = (float(v) for v in args.clip.split(","))
        mix = clip(mix, start, end)
        name += f"_{start:g}-{end:g}s"
    write_wav(args.out / f"{name}.wav", mix)
    write_ogg(args.out / f"{name}.ogg", mix)
    voices = [(f"Horn {i + 1}", 60, notes) for i, notes in enumerate(HORNS)]
    voices.append(("Pedal", 43, [(n, 0, TOTAL_EIGHTHS, 0.5) for _, n, _, _, _ in PEDAL]))
    write_midi(args.out / "rhine_motif.mid", voices, BPM_DOTTED_QUARTER)
    print("written", args.out / f"{name}.wav", "(+ .ogg, rhine_motif.mid)")


if __name__ == "__main__":
    main()

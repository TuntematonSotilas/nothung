"""Duel result stingers: a short brass fanfare for a victory, a dark horn cadence for a defeat.

Our own composition (not a Wagner motif), played with the Philharmonia brass samples.
Writes victory.wav / .ogg and defeat.wav / .ogg.

Usage: python tools/music/stingers.py [--out DIR] [--only victory|defeat]
"""
import argparse
from pathlib import Path

import numpy as np

from sampler import SAMPLES, SR, PhilharmoniaInstrument, hall, midi, place, write_ogg, write_wav

PHIL = SAMPLES / "philharmonia"

# (instrument folder, file prefix, dynamic) → notes: (name, start s, length s, velocity), pan (-1 … 1)
VICTORY = {
    "length": 3.6,
    "voices": [
        # Trumpets: "ta-ta-taa" up the B-flat major chord, then the top held.
        (("trumpet", "trumpet", "forte"), -0.25, [
            ("F4", 0.00, 0.14, 0.8), ("F4", 0.16, 0.14, 0.8), ("Bb4", 0.32, 0.28, 0.85),
            ("D5", 0.64, 0.28, 0.9), ("F5", 0.96, 1.9, 1.0)]),
        (("trumpet", "trumpet", "forte"), 0.25, [
            ("D4", 0.00, 0.14, 0.7), ("D4", 0.16, 0.14, 0.7), ("F4", 0.32, 0.28, 0.75),
            ("Bb4", 0.64, 0.28, 0.8), ("D5", 0.96, 1.9, 0.9)]),
        # Horns and the low brass take the chord under the top note.
        (("french horn", "french-horn", "forte"), -0.45, [("Bb3", 0.32, 0.6, 0.7), ("F4", 0.96, 1.9, 0.8)]),
        (("french horn", "french-horn", "forte"), 0.45, [("F3", 0.32, 0.6, 0.7), ("Bb3", 0.96, 1.9, 0.8)]),
        (("trombone", "trombone", "mezzo-forte"), 0.1, [("Bb2", 0.96, 1.9, 0.8), ]),
        (("trombone", "trombone", "mezzo-forte"), -0.1, [("F3", 0.96, 1.9, 0.75), ]),
        (("tuba", "tuba", "mezzo-forte"), 0.0, [("Bb1", 0.96, 1.9, 0.8)]),
    ],
}
DEFEAT = {
    "length": 4.2,
    "voices": [
        # Horns sink from G-flat major through A-flat to B-flat minor, ending on its minor third.
        (("french horn", "french-horn", "mezzo-forte"), -0.35, [("F4", 0.0, 0.55, 0.7), ("Eb4", 0.6, 0.55, 0.65), ("Db4", 1.2, 1.9, 0.6)]),
        (("french horn", "french-horn", "mezzo-forte"), 0.35, [("Db4", 0.0, 0.55, 0.65), ("C4", 0.6, 0.55, 0.6), ("Bb3", 1.2, 1.9, 0.55)]),
        (("trombone", "trombone", "piano"), -0.15, [("Bb2", 0.0, 0.55, 0.6), ("C3", 0.6, 0.55, 0.55), ("F2", 1.2, 1.9, 0.55)]),
        (("trombone", "trombone", "piano"), 0.15, [("Gb2", 0.0, 0.55, 0.6), ("Ab2", 0.6, 0.55, 0.55), ("Bb2", 1.2, 1.9, 0.55)]),
        (("tuba", "tuba", "piano"), 0.0, [("Gb1", 0.0, 0.55, 0.6), ("Ab1", 0.6, 0.55, 0.55), ("Bb1", 1.2, 1.9, 0.6)]),
    ],
}
STINGERS = {"victory": VICTORY, "defeat": DEFEAT}


def render(stinger: dict) -> np.ndarray:
    instruments: dict[tuple, PhilharmoniaInstrument] = {}
    length = int(stinger["length"] * SR)
    left, right = np.zeros(length), np.zeros(length)
    rng = np.random.default_rng(1876)
    for key, pan, notes in stinger["voices"]:
        if key not in instruments:
            folder, prefix, dynamic = key
            instruments[key] = PhilharmoniaInstrument(PHIL / folder, prefix, dynamic, fit_length=True)
        track = np.zeros(length)
        for name, start, seconds, velocity in notes:
            sound = instruments[key].note(midi(name), seconds, velocity, release=0.5)
            place(track, sound, start + rng.normal(0, 0.006))
        left += track * (1 - pan) / 2
        right += track * (1 + pan) / 2
    mix = hall(left, right, wet_share=0.35)
    fade = int(0.4 * SR)
    mix[-fade:] *= np.linspace(1, 0, fade)[:, None]
    return mix / np.max(np.abs(mix)) * 0.89  # -1 dBFS


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--out", type=Path, default=Path(__file__).parent / "out")
    parser.add_argument("--only", choices=list(STINGERS))
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    for name, stinger in STINGERS.items():
        if args.only and name != args.only:
            continue
        mix = render(stinger)
        write_wav(args.out / f"{name}.wav", mix)
        write_ogg(args.out / f"{name}.ogg", mix)
        print("written", args.out / f"{name}.wav", "(+ .ogg)")


if __name__ == "__main__":
    main()

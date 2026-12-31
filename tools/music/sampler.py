"""A small orchestral sampler for the Wagner leitmotifs: real recordings, placed note by note.

Shared by the motif scripts (rhine_motif.py…). Samples come from tools/music/fetch_samples.py:
- horns: Philharmonia Orchestra sound samples (free, incl. commercial works; not to be resold as samples);
- contrabass, bassoon, violin / viola / cello sections: VSCO 2 Community Edition (CC0).
What was tried and why, and how to test a render: docs/tools/audio-tools.md.
"""
import re
import struct
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, fftconvolve, resample_poly, sosfilt

SR = 44100
SAMPLES = Path(__file__).parent / "samples"
NAMES = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}


def midi(name: str) -> int:
    """Scientific pitch name (C4 = middle C, flats as "b": "Eb2") to a MIDI note number."""
    base = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}[name[0]]
    rest = name[1:]
    if rest.startswith("#"):
        base, rest = base + 1, rest[1:]
    elif rest.startswith("b"):
        base, rest = base - 1, rest[1:]
    return 12 * (int(rest) + 1) + base


def _resample(sample: np.ndarray, ratio: float) -> np.ndarray:
    # Linear interpolation: fine for the 1-3 semitones a note is ever moved.
    return np.interp(np.arange(0, len(sample) - 1, ratio), np.arange(len(sample)), sample)


def _release(out: np.ndarray, seconds: float, release: float) -> np.ndarray:
    hold = int(seconds * SR)
    env = np.ones(len(out))
    if len(out) > hold:
        env[hold:] = np.exp(-np.arange(len(out) - hold) / (release * SR / 4))
    return out * env


class VscoInstrument:
    """VSCO notes by pitch and dynamic layer. VSCO names are an octave below scientific pitch
    (file "C3" sounds C4). Each recording is normalised."""

    def __init__(self, folder: Path, pattern: str):
        self.notes: dict[int, dict[int, Path]] = {}
        for path in folder.glob("*.wav"):
            match = re.search(pattern, path.name)
            if match:
                key = 12 * (int(match.group(2)) + 2) + NAMES[match.group(1)]
                self.notes.setdefault(key, {})[int(match.group(3))] = path
        if not self.notes:
            raise SystemExit(f"No samples in {folder}: run tools/music/fetch_samples.py first.")
        self.cache: dict[Path, np.ndarray] = {}

    def load(self, path: Path) -> np.ndarray:
        if path not in self.cache:
            rate, data = wavfile.read(path)
            data = data.astype(np.float64)
            if data.ndim > 1:
                data = data.mean(axis=1)
            data /= np.abs(data).max() + 1e-9
            if rate != SR:
                data = resample_poly(data, SR, rate)
            start = int(np.argmax(np.abs(data) > 0.02))  # skip the silence before the attack
            self.cache[path] = data[max(0, start - 200):]
        return self.cache[path]

    def held(self, key: int, seconds: float, stroke_bars_s: float, offset_s: float = 0.0) -> np.ndarray:
        """A note held for `seconds`, as strokes of `stroke_bars_s` seconds that alternate between two
        different recordings, joined by a 0.5 s equal-power crossfade. Never overlap a recording with
        a shifted copy of itself: that comb-filters (a flanger, heard as "synthetic")."""
        nearest = min(self.notes, key=lambda k: (abs(k - key), k < key))
        layers = sorted(self.notes[nearest])[:2]
        ratio = 2 ** ((key - nearest) / 12)
        length, joint, stroke = int(seconds * SR), int(0.5 * SR), int(stroke_bars_s * SR)
        out = np.zeros(length)
        fade = np.linspace(0, np.pi / 2, joint)
        at, index = -int(offset_s * SR), 0
        while at < length:
            sound = _resample(self.load(self.notes[nearest][layers[index % len(layers)]]), ratio)
            sound = sound[: stroke + joint].copy()
            if index > 0:
                sound[:joint] *= np.sin(fade)
            sound[-joint:] *= np.cos(fade)
            begin = at
            if begin < 0:
                sound, begin = sound[-begin:], 0
            place(out, sound, begin / SR)
            at += stroke
            index += 1
        return out


    def note(self, key: int, seconds: float, velocity: float, release: float = 0.6, layer: int = 0) -> np.ndarray:
        """One recording (the long string sections' takes last ~10 s), at most 2 semitones away,
        brought down rather than up; `layer`: index among the note's dynamic layers (0 = softest)."""
        candidates = [k for k in self.notes if abs(k - key) <= 2]
        if not candidates:
            raise ValueError(f"No recording within 2 semitones of MIDI note {key}")
        nearest = min(candidates, key=lambda k: (abs(k - key) + (0.4 if k < key else 0)))
        layers = sorted(self.notes[nearest])
        ratio = 2 ** ((key - nearest) / 12)
        sample = self.load(self.notes[nearest][layers[min(layer, len(layers) - 1)]])
        sample = sample[: int((seconds + release) * SR * ratio) + 16]
        return _release(_resample(sample, ratio), seconds, release) * (0.5 + 0.5 * velocity)


class PhilharmoniaInstrument:
    """Philharmonia notes at one dynamic ("piano"…). For each note: a recording at most 2 semitones
    away, long enough for the note when possible ("long" takes first), brought down rather than up.
    Levels stay as recorded (one session, one dynamic), so the balance between notes stays natural."""

    RANK = {"long": 0, "15": 1, "1": 2, "05": 3, "025": 4}
    SHARPS = {"A": "Bb", "C": "Db", "D": "Eb", "F": "Gb", "G": "Ab"}

    def __init__(self, folder: Path, instrument: str, dynamic: str = "piano", fit_length: bool = False):
        """fit_length: prefer the take whose length is closest to the note (short takes for short
        notes: a crisp attack), instead of the longest one."""
        import soundfile  # mp3 decoding (libsndfile >= 1.1)
        self._sf = soundfile
        self.fit_length = fit_length
        self.cache: dict[Path, np.ndarray] = {}
        self.held: dict[Path, float] = {}
        self.takes: list[tuple[int, str, Path]] = []
        for path in folder.glob(f"{instrument}_*_{dynamic}_normal.mp3"):
            name, length = path.stem.split("_")[1:3]
            if length in self.RANK:
                self.takes.append((midi(self._name(name)), length, path))
        if not self.takes:
            raise SystemExit(f"No samples in {folder}: run tools/music/fetch_samples.py first.")

    @classmethod
    def _name(cls, name: str) -> str:
        # Philharmonia writes sharps as "s": As3 = A#3 = Bb3.
        if len(name) > 2 and name[1] == "s":
            return cls.SHARPS[name[0]] + name[2:]
        return name

    def load(self, path: Path) -> np.ndarray:
        if path not in self.cache:
            data, rate = self._sf.read(path)
            if data.ndim > 1:
                data = data.mean(axis=1)
            if rate != SR:
                data = resample_poly(data, SR, rate)
            start = int(np.argmax(np.abs(data) > 0.01))
            self.cache[path] = data[max(0, start - 200):] * 2.0
        return self.cache[path]

    def _held_for(self, path: Path) -> float:
        # Computed once per take: a running mean over 0.1 s (cumulative sum, fast on long takes).
        if path not in self.held:
            window = SR // 10
            total = np.cumsum(np.concatenate(([0.0], np.abs(self.load(path)))))
            loud = (total[window:] - total[:-window]) / window
            self.held[path] = (loud > loud.max() * 0.2).sum() / SR
        return self.held[path]

    def choose(self, key: int, seconds: float, variant: int = 0) -> tuple[int, Path]:
        """The best take for the note; `variant` > 0: the next best of the same recorded pitch, so that
        a repeated note is not the very same recording each time (heard as "electronic")."""
        ranked = []
        for take_key, length, path in self.takes:
            shift = key - take_key
            if abs(shift) > 2:
                continue
            short = max(0.0, seconds - self._held_for(path))
            if self.fit_length:
                fit = 0.3 * abs(self._held_for(path) - seconds)
            else:
                fit = 0.2 * self.RANK[length]
            ranked.append((abs(shift) + (0.4 if shift > 0 else 0) + 3 * short + fit, take_key, path))
        if not ranked:
            raise ValueError(f"No recording within 2 semitones of MIDI note {key}")
        ranked.sort(key=lambda item: item[0])
        same = [item for item in ranked if item[1] == ranked[0][1]]
        _, take_key, path = same[variant % len(same)]
        return take_key, path

    def note(self, key: int, seconds: float, velocity: float, release: float = 0.45, variant: int = 0) -> np.ndarray:
        nearest, path = self.choose(key, seconds, variant)
        ratio = 2 ** ((key - nearest) / 12)
        sample = self.load(path)[: int((seconds + release) * SR * ratio) + 16]
        return _release(_resample(sample, ratio), seconds, release) * (0.5 + 0.5 * velocity)


def steady(sound: np.ndarray, attack_s: float = 0.4) -> np.ndarray:
    """Even out a held string note: the recordings swell and ebb by several dB. Past the attack, the
    level is brought to the attack's, through an envelope smoothed over half a second."""
    window = SR // 2
    total = np.cumsum(np.concatenate(([0.0], sound ** 2)))
    rms = np.sqrt(np.maximum((total[window:] - total[:-window]) / window, 1e-12))
    rms = np.concatenate((np.full(window // 2, rms[0]), rms, np.full(len(sound) - len(rms) - window // 2, rms[-1])))
    start = int(attack_s * SR)
    target = rms[start]
    gain = np.ones(len(sound))
    gain[start:] = np.clip(target / rms[start:], 0.25, 2.0)
    return sound * gain


def place(track: np.ndarray, sound: np.ndarray, start_s: float) -> None:
    begin = max(0, int(start_s * SR))
    end = min(len(track), begin + len(sound))
    if end > begin:
        track[begin:end] += sound[: end - begin]


def hall(left: np.ndarray, right: np.ndarray, wet_share: float = 0.45) -> np.ndarray:
    """A concert hall: early reflections, then a diffuse tail whose highs die faster than its lows."""
    n = int(3.5 * SR)
    t = np.arange(n) / SR
    bands = [(None, 400, 2.3), (400, 2000, 1.8), (2000, 6000, 0.9)]  # (low Hz, high Hz, RT60 s)
    stereo = []
    for channel, seed in ((left, 7), (right, 8)):
        rng = np.random.default_rng(seed)
        ir = np.zeros(n)
        for low, high, rt60 in bands:
            if low is None:
                sos = butter(2, high, "low", fs=SR, output="sos")
            else:
                sos = butter(2, [low, high], "band", fs=SR, output="sos")
            ir += sosfilt(sos, rng.standard_normal(n)) * np.exp(-6.9 * t / rt60)
        onset, rise = int(0.03 * SR), int(0.05 * SR)
        ir[:onset] = 0
        ir[onset:onset + rise] *= np.linspace(0, 1, rise)
        for _ in range(10):
            ir[int(rng.uniform(0.008, 0.07) * SR)] += rng.uniform(0.3, 0.8) * np.max(np.abs(ir)) * rng.choice([-1, 1])
        wet = fftconvolve(channel, ir)[: len(channel)]
        wet /= np.max(np.abs(wet)) + 1e-9
        dry = channel / (np.max(np.abs(channel)) + 1e-9)
        stereo.append((1 - wet_share) * dry + wet_share * wet)
    return np.stack(stereo, axis=1)


def clip(mix: np.ndarray, start_s: float, end_s: float) -> np.ndarray:
    """A short excerpt with soft edges, to compare one passage across variants."""
    part = mix[int(start_s * SR): int(end_s * SR)].copy()
    edge = int(0.3 * SR)
    part[:edge] *= np.linspace(0, 1, edge)[:, None]
    part[-edge:] *= np.linspace(1, 0, edge)[:, None]
    return part


def write_wav(path: Path, data: np.ndarray) -> None:
    pcm = (np.clip(data, -1, 1) * 32767).astype("<i2")
    with open(path, "wb") as f:
        f.write(b"RIFF" + struct.pack("<I", 36 + pcm.nbytes) + b"WAVE")
        f.write(b"fmt " + struct.pack("<IHHIIHH", 16, 1, 2, SR, SR * 4, 4, 16))
        f.write(b"data" + struct.pack("<I", pcm.nbytes) + pcm.tobytes())


def write_ogg(path: Path, data: np.ndarray) -> None:
    """OGG Vorbis, the format the game ships for music."""
    import soundfile
    data = np.clip(data, -1, 1)
    # Written in small blocks: one big write overflows libsndfile's stack on Windows (Vorbis encoder).
    with soundfile.SoundFile(path, "w", SR, data.shape[1], format="OGG", subtype="VORBIS") as f:
        for start in range(0, len(data), 4096):
            f.write(data[start:start + 4096])


def write_midi(path: Path, voices: list[tuple[str, int, list]], bpm_dotted_quarter: float, eighth_ticks: int = 120) -> None:
    """Type 1 MIDI in 6/8, one track per voice: (title, GM program, [(name, start, length, velocity)])
    with start and length in eighths. To open the arrangement in MuseScore."""

    def var_len(value: int) -> bytes:
        out = [value & 0x7F]
        value >>= 7
        while value:
            out.insert(0, (value & 0x7F) | 0x80)
            value >>= 7
        return bytes(out)

    def track(events: list[tuple[int, bytes]]) -> bytes:
        data, now = b"", 0
        for when, message in sorted(events, key=lambda e: (e[0], e[1][0] & 0xF0 != 0x80)):
            data += var_len(when - now) + message
            now = when
        data += b"\x00\xff\x2f\x00"
        return b"MTrk" + struct.pack(">I", len(data)) + data

    tempo = int(60_000_000 / (bpm_dotted_quarter * 1.5))  # microseconds per quarter
    tracks = [track([(0, b"\xff\x51\x03" + tempo.to_bytes(3, "big")), (0, b"\xff\x58\x04\x06\x03\x18\x08")])]
    for channel, (title, program, notes) in enumerate(voices):
        events = [(0, b"\xff\x03" + var_len(len(title)) + title.encode()), (0, bytes([0xC0 | channel, program]))]
        for name, start, size, velocity in notes:
            key, vel = midi(name), int(40 + 80 * velocity)
            events.append((start * eighth_ticks, bytes([0x90 | channel, key, vel])))
            events.append(((start + size) * eighth_ticks, bytes([0x80 | channel, key, 0])))
        tracks.append(track(events))
    with open(path, "wb") as f:
        f.write(b"MThd" + struct.pack(">IHHH", 6, 1, len(tracks), eighth_ticks * 2) + b"".join(tracks))

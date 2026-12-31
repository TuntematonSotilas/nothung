"""Download the sample banks used by the music scripts into tools/music/samples/ (not versioned).

- Philharmonia Orchestra sound samples, brass (~100 MB archive: horn, trumpet, trombone, tuba):
  free to use, including in commercial works; must not be sold or shared "as is" as samples.
- VSCO 2 Community Edition, CC0: solo contrabass (SusNV), bassoon (sus), and the violin, viola and
  cello sections (sustained with vibrato, tremolo).

Usage: python tools/music/fetch_samples.py
"""
import io
import json
import urllib.parse
import urllib.request
import zipfile
from pathlib import Path

SAMPLES = Path(__file__).parent / "samples"
PHILHARMONIA_PAGE = "https://philharmonia.co.uk/resources/sound-samples/"
PHILHARMONIA_BRASS = "https://philharmonia-assets.s3-eu-west-1.amazonaws.com/uploads/2020/02/12112005/Brass.zip"
VSCO_API = "https://api.github.com/repos/sgossner/VSCO-2-CE/contents/"
VSCO_RAW = "https://raw.githubusercontent.com/sgossner/VSCO-2-CE/master/"
VSCO_FOLDERS = {
    "contrabass": "Strings/Solo Contrabass/SusNV",
    "bassoon": "Woodwinds/Bassoon/sus",
    "violins": "Strings/Violin Section/susVib",
    "violins_trem": "Strings/Violin Section/Trem",
    "violas": "Strings/Viola Section/susvib",
    "violas_trem": "Strings/Viola Section/trem",
    "cellos": "Strings/Cello Section/susvib",
    "cellos_trem": "Strings/Cello Section/trem",
}
HEADERS = {"User-Agent": "Mozilla/5.0", "Referer": PHILHARMONIA_PAGE}  # the archive needs the page as referer


def get(url: str) -> bytes:
    with urllib.request.urlopen(urllib.request.Request(url, headers=HEADERS), timeout=600) as response:
        return response.read()


PHILHARMONIA_BRASS_FOLDERS = ["french horn", "trumpet", "trombone", "tuba"]


def fetch_philharmonia() -> None:
    root = SAMPLES / "philharmonia"
    if all(any((root / folder).glob("*.mp3")) for folder in PHILHARMONIA_BRASS_FOLDERS):
        print("Philharmonia brass: already there")
        return
    print("Philharmonia brass archive (~100 MB)…")
    archive = zipfile.ZipFile(io.BytesIO(get(PHILHARMONIA_BRASS)))
    counts = dict.fromkeys(PHILHARMONIA_BRASS_FOLDERS, 0)
    for entry in archive.namelist():
        parts = entry.split("/")
        name = parts[-1]
        if len(parts) == 3 and parts[0] == "Brass" and parts[1] in counts and name.endswith(".mp3") and ".." not in name:
            (root / parts[1]).mkdir(parents=True, exist_ok=True)
            (root / parts[1] / name).write_bytes(archive.read(entry))
            counts[parts[1]] += 1
    print("Philharmonia brass:", ", ".join(f"{folder} {count}" for folder, count in counts.items()))


def fetch_vsco() -> None:
    for local, folder in VSCO_FOLDERS.items():
        target = SAMPLES / "vsco" / local
        if any(target.glob("*.wav")):
            print(f"VSCO {local}: already there")
            continue
        target.mkdir(parents=True, exist_ok=True)
        listing = json.loads(get(VSCO_API + urllib.parse.quote(folder)))
        files = [item["name"] for item in listing if item["name"].endswith(".wav") and "/" not in item["name"]]
        for name in files:
            (target / name).write_bytes(get(VSCO_RAW + urllib.parse.quote(f"{folder}/{name}")))
        print(f"VSCO {local}: {len(files)} files")


if __name__ == "__main__":
    fetch_philharmonia()
    fetch_vsco()
    print("Samples in", SAMPLES)

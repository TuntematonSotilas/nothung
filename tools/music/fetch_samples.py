"""Download the sample banks used by the music scripts into tools/music/samples/ (not versioned).

- Philharmonia Orchestra sound samples, French horn (~100 MB Brass archive, horn files kept):
  free to use, including in commercial works; must not be sold or shared "as is" as samples.
- VSCO 2 Community Edition, solo contrabass (SusNV) and bassoon (sus): CC0.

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
VSCO_FOLDERS = {"contrabass": "Strings/Solo Contrabass/SusNV", "bassoon": "Woodwinds/Bassoon/sus"}
HEADERS = {"User-Agent": "Mozilla/5.0", "Referer": PHILHARMONIA_PAGE}  # the archive needs the page as referer


def get(url: str) -> bytes:
    with urllib.request.urlopen(urllib.request.Request(url, headers=HEADERS), timeout=600) as response:
        return response.read()


def fetch_philharmonia() -> None:
    target = SAMPLES / "philharmonia" / "french horn"
    if any(target.glob("*.mp3")):
        print("Philharmonia horn: already there")
        return
    target.mkdir(parents=True, exist_ok=True)
    print("Philharmonia brass archive (~100 MB)…")
    archive = zipfile.ZipFile(io.BytesIO(get(PHILHARMONIA_BRASS)))
    count = 0
    for entry in archive.namelist():
        name = entry.split("/")[-1]
        if entry.startswith("Brass/french horn/") and name.endswith(".mp3") and ".." not in name:
            (target / name).write_bytes(archive.read(entry))
            count += 1
    print(f"Philharmonia horn: {count} files")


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

#!/usr/bin/env python3
"""Build the offline reader from pinned publisher files. Requires rsvg-convert and cwebp."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
from pathlib import Path
import re
import subprocess
import tarfile
import tempfile
from urllib.request import Request, urlopen
import xml.etree.ElementTree as ET
import zipfile

ASSETS = Path(__file__).resolve().parents[1] / "app/assets/quran"
RELEASE = "https://github.com/quran-ws/quran-svg-elements/releases/download/v2.0.0/"
ART = RELEASE + "quran-svg-elements-hafs-kfgqpc-words.tar.gz"
ENGLISH = "https://d.clearquran.com/text/clearquran-txt-allah-edition.zip"
PINS = {
    ART: "afb6429981e41d843b4c3ab24f2074e95f9b658135e931488872ef6613c3c655",
    ENGLISH: "3ca939fee6186ce06db165df29dfa2b8e66179c198f41c4924bc2e15be725876",
}
PREFIX = "quran-svg-elements-hafs-kfgqpc/"


def digest(data):
    return hashlib.sha256(data).hexdigest()


def fetch(url, cache):
    path = cache / url.rsplit("/", 1)[1]
    if path.exists() and digest(path.read_bytes()) == PINS[url]:
        return path
    with urlopen(Request(url, headers={"User-Agent": "Mozilla/5.0"}), timeout=120) as response:
        data = response.read()
    if digest(data) != PINS[url]:
        raise ValueError(f"Source hash changed: {url}")
    path.write_bytes(data)
    return path


def write_json(path, value):
    path.write_text(json.dumps(value, ensure_ascii=False, separators=(",", ":")) + "\n", encoding="utf-8")


def render(svg):
    png = subprocess.run(["rsvg-convert", "-w", "1380", "-b", "white"],
                         input=svg, capture_output=True, check=True).stdout
    return subprocess.run(["cwebp", "-quiet", "-lossless", "-m", "2", "-o", "-", "--", "-"],
                          input=png, capture_output=True, check=True).stdout


def render_page(directory, page, svg):
    (directory / f"{page}.webp").write_bytes(render(svg))


def build(cache, target, full):
    pages_dir, licenses = target / "pages", target / "licenses"
    pages_dir.mkdir(parents=True)
    licenses.mkdir()
    selected = set(range(1, 605)) if full else {1, *range(582, 605)}
    with zipfile.ZipFile(fetch(ENGLISH, cache)) as archive:
        source = archive.read("clearquran-allah-edition.txt").decode("utf-8-sig")
        verses = {}
        for line in source.splitlines():
            if line.startswith("#") or not line:
                continue
            surah, ayah, text = line.split("|", 2)
            key = f"{int(surah)}:{int(ayah)}"
            if key in verses or not text:
                raise ValueError(f"Invalid translation entry {key}")
            verses[key] = text
        (licenses / "clearquran.txt").write_bytes(archive.read("_readme.txt"))
    write_json(target / "verses.json", verses)
    index = {}
    expected_ids = {}
    rendered = set()
    by_ayah = {}
    pending = []
    with ThreadPoolExecutor(max_workers=4) as workers, tarfile.open(fetch(ART, cache), "r|gz") as archive:
        for entry in archive:
            if not entry.isfile() or not entry.name.startswith(PREFIX):
                continue
            name = entry.name.removeprefix(PREFIX)
            if name in ("LICENSE", "NOTICE.md", "VERSION.json"):
                (licenses / name).write_bytes(archive.extractfile(entry).read())
            if name == "index/surahs.json":
                original = json.load(archive.extractfile(entry))["surahs"]
                index["surahs"] = [[s["number"], s["name_latin"], s["pages"][0]] for s in original]
            index_match = re.fullmatch(r"index/by-page/(\d{3})\.json", name)
            if index_match:
                meta = json.load(archive.extractfile(entry))
                page = int(index_match[1])
                if page != meta["page"] or meta["count"] != len(meta["words"]):
                    raise ValueError(f"Mismatching page index {page}")
                words = []
                for word in meta["words"]:
                    key = word["word_key"]
                    surah, ayah, position = map(int, key.split(":"))
                    verse = f"{surah}:{ayah}"
                    if verse not in verses:
                        raise ValueError(f"Missing verse {verse}")
                    segment = by_ayah.setdefault(verse, [])
                    previous = segment[-1][1] if segment else 0
                    if position != previous + 1:
                        raise ValueError(f"Word sequence mismatch {key}")
                    if segment and segment[-1][0] == page:
                        segment[-1][1] = position
                    else:
                        segment.append([page, position])
                    words.append([key, word["qpc"], word["line"], *word["box"]])
                if page in selected:
                    expected_ids[page] = [row[0] for row in words]
                    write_json(pages_dir / f"{page}.json", {"viewBox": meta["view_box"], "words": words})
            svg_match = re.fullmatch(r"pages/(\d{3})\.svg", name)
            if svg_match and int(svg_match[1]) in selected:
                page = int(svg_match[1])
                svg = archive.extractfile(entry).read()
                ids = [group.attrib["data-word-key"] for group in ET.fromstring(svg).iter()
                       if group.get("class") == "word"]
                if ids != expected_ids[page]:
                    raise ValueError(f"Visible artwork differs from index on page {page}")
                pending.append(workers.submit(render_page, pages_dir, page, svg))
                if len(pending) == 8:
                    pending.pop(0).result()
                rendered.add(page)
    for work in pending:
        work.result()
    total = sum(segments[-1][1] for segments in by_ayah.values())
    if rendered != selected or set(by_ayah) != set(verses) or len(verses) != 6236 or total != 77432:
        raise ValueError("Coverage does not match the published edition")
    index.update(availablePages=sorted(rendered), ayahs=by_ayah)
    write_json(target / "index.json", index)
    files = {str(p.relative_to(target)): digest(p.read_bytes()) for p in sorted(target.rglob("*")) if p.is_file()}
    write_json(target / "manifest.json", {
        "edition": "KFGQPC Madani Hafs 1441H (V4)", "sourceSha256": PINS, "files": files,
        "verseTranslation": "Translation by Talal Itani, ClearQuran.com (Allah Edition, 2026-10-09)",
        "artworkRights": "https://qurancomplex.gov.sa/mushaf-printing",
        "translationRights": "https://clearquran.com/download/",
        "conversion": "Unmodified page drawn on white at width 1380; lossless WebP. Word coordinates in the source viewBox.",
        "wordMeanings": None, "availablePages": sorted(rendered), "wordsInEdition": total,
        "tools": [subprocess.check_output(["rsvg-convert", "--version"], text=True).strip(),
                  "cwebp " + subprocess.check_output(["cwebp", "-version"], text=True).strip()],
    })


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    selection = parser.add_mutually_exclusive_group()
    selection.add_argument("--full", dest="full", action="store_true", help="render all 604 pages (default)")
    selection.add_argument("--demo", dest="full", action="store_false", help="only Al-Fatiha and Juz 30")
    parser.set_defaults(full=True)
    parser.add_argument("--output", type=Path, default=ASSETS)
    parser.add_argument("--cache", type=Path, default=Path(tempfile.gettempdir()) / "madrasa-quran-source")
    args = parser.parse_args()
    args.cache.mkdir(parents=True, exist_ok=True)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=args.output.parent) as scratch:
        stage = Path(scratch) / "output"
        build(args.cache, stage, args.full)
        # Replace only this generator's known outputs, preserving unrelated assets.
        args.output.mkdir(exist_ok=True)
        for path in list(stage.rglob("*")):
            destination = args.output / path.relative_to(stage)
            if path.is_dir():
                destination.mkdir(exist_ok=True, parents=True)
            else:
                path.replace(destination)
        keep = set(json.loads((args.output / "index.json").read_text())["availablePages"])
        for path in (args.output / "pages").iterdir():
            if path.stem.isdecimal() and path.suffix in (".json", ".webp") and int(path.stem) not in keep:
                path.unlink()


if __name__ == "__main__":
    main()

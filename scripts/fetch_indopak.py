"""Rebuild the DigitalKhatt 15-line edition. Run with uv run --with fonttools --with brotli python scripts/fetch_indopak.py."""

import ast
import hashlib
import io
import json
from pathlib import Path
import re
import urllib.request

from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "app/assets/quran"
SRC = "https://raw.githubusercontent.com/DigitalKhatt/digitalkhatt-js/0232484c63f16ad49d896b5be1215b77c998b0a4/"
FONT_SRC = "https://raw.githubusercontent.com/DigitalKhatt/indopakfont/23a0f34ed24e85fcf45e070616433d005ffca962/"


def download(url, digest=None):
    with urllib.request.urlopen(url, timeout=35) as response:
        data = response.read()
    if digest and hashlib.sha256(data).hexdigest() != digest:
        raise ValueError("Unexpected source edition")
    return data


def dump(path, obj):
    path.write_text(json.dumps(obj, ensure_ascii=False, separators=(",", ":")) + "\n")


def main():
    raw = download(
        SRC + "apps/site-angular/src/app/services/quran_text_indopak_15.ts",
        "35310a914f08379e370592d5d28ecae6224bba570cda1e97bab093d23f4cd3df",
    ).decode()
    pages = ast.literal_eval(raw[raw.index("[") : raw.rindex("]") + 1])
    assert len(pages) == 610
    canonical = [[] for _ in range(115)]
    for page in range(1, 605):
        for word_id, *_ in json.loads((DATA / f"pages/{page}.json").read_text())[
            "words"
        ]:
            canonical[int(word_id.split(":")[0])].append(word_id)
    layout = download(
        SRC + "apps/site-angular/src/app/services/qurantext.service.ts"
    ).decode()
    ratios_source = layout.split("private indoPak15LineWidths = new Map([", 1)[1].split(
        "]);", 1
    )[0]
    widths = {
        (int(page), int(line)): float(width)
        for page, line, width in re.findall(
            r"\[(\d+) \* 15 \+ (\d+), ([.\d]+)\]", ratios_source
        )
    }
    assert len(widths) > 30
    for page in (1, 2):
        for line in range(2, 9):
            widths[page, line] = 0.56 if line == 2 else 0.7
    out = DATA / "indopak"
    out.mkdir(exist_ok=True)
    chapter = cursor = verse_ends = 0
    index, surah_pages, grouped = {}, [], []
    heading = pages[0][0].split()[0] + " "
    basmala = pages[0][1]
    for page_number, lines in enumerate(pages, 1):
        content = []
        for line_number, line in enumerate(lines, 1):
            # Offsets below are Dart UTF-16 indices. This pinned edition is BMP.
            assert all(ord(c) < 65536 for c in line)
            spans = []
            content.append([line, spans, widths.get((page_number, line_number), 1)])
            if line.startswith(heading):
                assert cursor == len(canonical[chapter])
                chapter += 1
                cursor = 0
                surah_pages.append(page_number)
                continue
            if chapter != 1 and line == basmala:
                continue
            tokens = list(re.finditer(r"\S+", line))
            i = 0
            while i < len(tokens):
                token = tokens[i]
                start, end = token.span()
                # Some source tokens include an inline decorative verse number.
                # Keep their text intact in the painted line, but exclude the
                # numeric part from the word's highlight and accessibility label.
                first_digit = re.search(r"\d", token[0])
                hit_end = start + first_digit.start() if first_digit else end
                if any(
                    c.isalpha()
                    for c in line[start:hit_end]
                    if ord(c) != 0x640 and not 0x6D6 <= ord(c) <= 0x6ED
                ):
                    word_id = canonical[chapter][cursor]
                    if word_id in {"15:7:1", "72:16:1"}:
                        # Two separately spaced parts in this printing form one canonical word.
                        i += 1
                        hit_end = tokens[i].end()
                    if word_id == "37:130:3":
                        # One connected printed token covers two canonical words.
                        # Boundary is immediately before its third base letter.
                        letters = [n for n, c in enumerate(token[0]) if c.isalpha()]
                        assert len(letters) == 7
                        boundary = start + letters[2]
                        spans.append([word_id, start, boundary])
                        cursor += 1
                        word_id = canonical[chapter][cursor]
                        start = boundary
                    spans.append([word_id, start, hit_end])
                    cursor += 1
                for digits in re.findall(r"\d+", token[0]):
                    verse_ends += 1
                    # Al-Fatiha includes the numbered basmala in the app's reference
                    # system. The source's seven printed verse numbers are preserved.
                    if chapter == 1:
                        reference_ends = (
                            "1:2:4",
                            "1:3:2",
                            "1:4:3",
                            "1:5:4",
                            "1:6:3",
                            "1:7:4",
                            "1:7:9",
                        )
                        assert (
                            canonical[1][cursor - 1] == reference_ends[int(digits) - 1]
                        )
                    else:
                        current = int(canonical[chapter][cursor - 1].split(":")[1])
                        assert int(digits) == current
                        assert (
                            cursor == len(canonical[chapter])
                            or int(canonical[chapter][cursor].split(":")[1]) != current
                        )
                i += 1
            for word_id, start, end in spans:
                assert start < end
                verse, word = word_id.rsplit(":", 1)
                segments = index.setdefault(verse, [])
                if not segments or segments[-1][0] != page_number:
                    segments.append([page_number, int(word)])
                else:
                    segments[-1][1] = int(word)
        grouped.append(content)
        if len(grouped) == 20 or page_number == len(pages):
            dump(out / f"{(page_number - 1) // 20 + 1}.json", grouped)
            grouped = []
    assert cursor == len(canonical[chapter]) and chapter == 114
    assert verse_ends == len(index) == 6236
    assert sum(int(v[-1][1]) for v in index.values()) == 77432
    dump(
        DATA / "indopak-index.json",
        {"ayahs": index, "surahPages": surah_pages, "pages": len(pages)},
    )
    compressed = download(
        SRC
        + "apps/site-angular/src/assets/fonts/opentype/DigitalKhattIndoPak-VF.woff2",
        "ecab9f9b2d336c87468643ad7e7ff53507cbd0e68a494b8d43dfcf1c58e1170f",
    )
    # Inspect a separate font so the unwrapped asset retains its original cmap bytes.
    available = TTFont(io.BytesIO(compressed)).getBestCmap()
    assert all(
        ord(char) in available
        for char in set("".join(line for page in pages for line in page))
    )
    font = TTFont(io.BytesIO(compressed), recalcTimestamp=False)
    font.flavor = None  # Unwrap the same OpenType outlines, shaping tables and names.
    font.save(ROOT / "app/assets/fonts/DigitalKhattIndoPak.ttf")
    (DATA / "licenses/DigitalKhatt-text-MIT.txt").write_bytes(download(SRC + "LICENSE"))
    (DATA / "licenses/DigitalKhatt-IndoPak-font-OFL.txt").write_bytes(
        download(FONT_SRC + "LICENSE")
    )


if __name__ == "__main__":
    main()

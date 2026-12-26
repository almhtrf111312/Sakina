#!/usr/bin/env python3
"""Compare every Mushaf letter and tashkeel mark with the bundled Tanzil text.

GitHub Actions runs this on every push. A missing fatha, kasra, damma, or any
other source character fails the build.
"""
from __future__ import annotations

import base64
import gzip
import hashlib
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
EXPECTED_SHA256 = "4b91f9e6e8ac645d039e4ed85b3be492e795232a31cd22d668ac58238722e26f"
EXPECTED_MARKS = {
    "fatha": ("\u064E", 123396),
    "damma": ("\u064F", 37320),
    "kasra": ("\u0650", 46642),
    "fathatan": ("\u064B", 3741),
    "dammatan": ("\u064C", 2519),
    "kasratan": ("\u064D", 2633),
    "shadda": ("\u0651", 23016),
    "sukun": ("\u0652", 37372),
    "maddah": ("\u0653", 5376),
    "hamza_above": ("\u0654", 773),
    "dagger_alif": ("\u0670", 9838),
}
BISMILLAH_FORMS = (
    "بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ",
    "بِّسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ",
)


def fail(message: str) -> None:
    print(f"Mushaf verification failed: {message}", file=sys.stderr)
    raise SystemExit(1)


def load_tanzil() -> str:
    parts = []
    for index in range(16):
        path = ROOT / f"assets/data/mushaf/part_{index:02d}.txt"
        if not path.is_file():
            fail(f"missing {path.relative_to(ROOT)}")
        parts.append(path.read_text(encoding="utf-8"))
    raw = gzip.decompress(base64.b64decode("".join(parts)))
    digest = hashlib.sha256(raw).hexdigest()
    if digest != EXPECTED_SHA256:
        fail(f"Tanzil SHA-256 {digest} does not match {EXPECTED_SHA256}")
    text = raw.decode("utf-8")
    if "Tanzil Quran Text (Uthmani, Version 1.1)" not in text:
        fail("bundled text is not Tanzil Uthmani 1.1")
    return text


def parse_verses(text: str) -> dict[str, str]:
    verses: dict[str, str] = {}
    for line in text.splitlines():
        if not line or line.startswith("#"):
            continue
        chapter, ayah, body = line.split("|", 2)
        key = f"{int(chapter)}:{int(ayah)}"
        if key in verses:
            fail(f"duplicate ayah {key}")
        if not body:
            fail(f"empty ayah {key}")
        verses[key] = body
    if len(verses) != 6236:
        fail(f"expected 6236 ayahs, found {len(verses)}")
    return verses


def displayed_scripture(chapter: int, ayah: int, source: str) -> str:
    if chapter not in (1, 9) and ayah == 1:
        for form in BISMILLAH_FORMS:
            if source == form:
                return form
            prefix = form + " "
            if source.startswith(prefix):
                rest = source[len(form):].lstrip()
                return form if not rest else f"{form} {rest}"
    return source


def compare_text(key: str, expected: str, actual: str, label: str) -> None:
    if expected == actual:
        return
    limit = min(len(expected), len(actual))
    for index in range(limit):
        if expected[index] != actual[index]:
            fail(
                f"{label} {key} differs at character {index + 1}: "
                f"U+{ord(expected[index]):04X} != U+{ord(actual[index]):04X}"
            )
    fail(
        f"{label} {key} length {len(actual)} does not match source length {len(expected)}"
    )


def main() -> None:
    verses = parse_verses(load_tanzil())
    index = json.loads((ROOT / "assets/data/mushaf_pages.json").read_text(encoding="utf-8"))
    pages = index["pages"]
    surahs = index["surahs"]
    if len(pages) != 604 or len(surahs) != 114:
        fail("page index is not 604 pages and 114 surahs")

    seen: list[str] = []
    displayed_bodies: list[str] = []
    for page in pages:
        for chapter, ayah in page:
            key = f"{chapter}:{ayah}"
            source = verses.get(key)
            if source is None:
                fail(f"index ayah {key} is missing from Tanzil")
            shown = displayed_scripture(chapter, ayah, source)
            compare_text(key, source, shown, "displayed")
            seen.append(key)
            displayed_bodies.append(shown)

    expected_keys = [
        f"{chapter}:{ayah}"
        for chapter, surah in enumerate(surahs, 1)
        for ayah in range(1, surah["count"] + 1)
    ]
    if seen != expected_keys or list(verses) != expected_keys:
        fail("ayah order does not match the 114 surahs")

    source_text = "".join(verses[key] for key in expected_keys)
    shown_text = "".join(displayed_bodies)
    compare_text("all", source_text, shown_text, "displayed corpus")

    print("Compared 6236 ayahs, letter by letter, including tashkeel.")
    for name, (mark, expected_count) in EXPECTED_MARKS.items():
        source_count = source_text.count(mark)
        shown_count = shown_text.count(mark)
        if source_count != expected_count or shown_count != expected_count:
            fail(
                f"{name} count source={source_count} displayed={shown_count} "
                f"expected={expected_count}"
            )
        print(f"  {name}: {shown_count}")
    print(f"Tanzil SHA-256: {EXPECTED_SHA256}")


if __name__ == "__main__":
    main()

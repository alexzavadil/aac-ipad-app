#!/usr/bin/env python3
"""Generate the bundled vocabulary JSON from the Clinical Advisor's CSV.

Source of truth:
  docs/clinical/fringe-starter-list.csv   words, folders, Fitzgerald colour per word
  scripts/core-layout.json                exact 8x8 seats of the 64 core words (visibleFrom is derived)
  scripts/symbol-choices.json             symbol (Mulberry / OpenMoji / text) chosen for each word
  scripts/symbol-sources.json             set names, versions, licences, credits
  Resources/Vocabulary/fitzgerald-colours.json  hand-maintained colours (hex)

Generated (do not edit by hand):
  Resources/Vocabulary/core-board.json
  Resources/Vocabulary/fringe-words.json
  Resources/Vocabulary/symbol-map.json
  docs/symbol-gaps.md

Usage:
  python3 scripts/generate_vocabulary.py           # rewrite the generated files
  python3 scripts/generate_vocabulary.py --check   # exit 1 if any generated file is out of date (CI)

Standard library only.
"""
import collections
import csv
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CSV_PATH = ROOT / "docs/clinical/fringe-starter-list.csv"
LAYOUT_PATH = ROOT / "scripts/core-layout.json"
CHOICES_PATH = ROOT / "scripts/symbol-choices.json"
SOURCES_PATH = ROOT / "scripts/symbol-sources.json"
COLOURS_PATH = ROOT / "Resources/Vocabulary/fitzgerald-colours.json"
OUT = {
    "board": ROOT / "Resources/Vocabulary/core-board.json",
    "fringe": ROOT / "Resources/Vocabulary/fringe-words.json",
    "map": ROOT / "Resources/Vocabulary/symbol-map.json",
    "gaps": ROOT / "docs/symbol-gaps.md",
}

# Fringe folders: CSV folder name -> (id, label)
FRINGE_FOLDERS = [
    ("people", "people", "People"),
    ("places", "places", "Places"),
    ("food and drink", "food-and-drink", "Food and drink"),
    ("feelings", "feelings", "Feelings"),
    ("activities", "activities", "Activities"),
    ("school", "school", "School"),
    ("home", "home", "Home"),
    ("body and health", "body-and-health", "Body and health"),
]
CORE_FOLDERS = ("core", "core-growth")
PRESET_SIZES = [("4x4", 4), ("6x6", 6), ("8x8", 8)]


def slug(word):
    return re.sub(r"[^a-z0-9]+", "-", word.lower()).strip("-")


def smallest_preset(row, col):
    need = max(row, col) + 1
    for name, size in PRESET_SIZES:
        if need <= size:
            return name
    raise ValueError("seat outside 8x8")


def dumps(obj):
    return json.dumps(obj, indent=2, ensure_ascii=False) + "\n"


def load():
    rows = list(csv.DictReader(open(CSV_PATH, encoding="utf-8")))
    layout = json.load(open(LAYOUT_PATH, encoding="utf-8"))
    choices = json.load(open(CHOICES_PATH, encoding="utf-8"))
    sources = json.load(open(SOURCES_PATH, encoding="utf-8"))
    colours = json.load(open(COLOURS_PATH, encoding="utf-8"))
    return rows, layout, choices, sources, colours


def asset_for(word, choice):
    if choice["source"] == "text":
        return None
    return "%s/%s" % (choice["source"], slug(word))


def build():
    rows, layout, choices, sources, colours = load()
    by_word = {r["word"]: r for r in rows}
    problems = []

    for r in rows:
        if r["word"] not in choices:
            problems.append("no symbol choice for %s" % r["word"])
        if r["fitzgerald_colour"] not in colours["categories"]:
            problems.append("%s has unknown colour %s" % (r["word"], r["fitzgerald_colour"]))
    slugs = collections.Counter(slug(r["word"]) for r in rows)
    problems += ["duplicate id %s" % s for s, n in slugs.items() if n > 1]

    # Core board from the exact layout
    grid = layout["grid"]
    assert len(grid) == 8 and all(len(r) == 8 for r in grid), "layout must be 8x8"
    seated = [w for row in grid for w in row]
    core_words = [r["word"] for r in rows if r["folder"] in CORE_FOLDERS]
    if sorted(seated) != sorted(core_words):
        problems.append("layout words differ from CSV core + core-growth words: %s"
                        % sorted(set(seated) ^ set(core_words)))
    if problems:
        sys.exit("\n".join(problems))

    items = []
    for ri, row in enumerate(grid):
        for ci, word in enumerate(row):
            c = choices[word]
            items.append({
                "id": slug(word),
                "label": word,
                "spoken": word,
                "symbol": asset_for(word, c),
                "source": c["source"],
                "colour": by_word[word]["fitzgerald_colour"],
                "row": ri,
                "column": ci,
                "visibleFrom": smallest_preset(ri, ci),
                "folder": "home",
            })
    board = {
        "schemaVersion": 1,
        "status": "clinical-advisor-layout-v1",
        "id": "core-home",
        "defaultPreset": "4x4",
        "items": items,
    }

    # Fringe
    folders = []
    for csv_name, fid, label in FRINGE_FOLDERS:
        words = []
        for r in rows:
            if r["folder"] != csv_name:
                continue
            c = choices[r["word"]]
            words.append({
                "id": slug(r["word"]),
                "label": r["word"],
                "spoken": r["word"],
                "symbol": asset_for(r["word"], c),
                "source": c["source"],
                "colour": r["fitzgerald_colour"],
            })
        common = collections.Counter(w["colour"] for w in words).most_common(1)[0][0]
        folders.append({"id": fid, "label": label, "colour": common, "words": words})
    known = {n for n, _, _ in FRINGE_FOLDERS} | set(CORE_FOLDERS)
    extra = {r["folder"] for r in rows} - known
    if extra:
        sys.exit("unknown CSV folders: %s" % sorted(extra))
    fringe = {"schemaVersion": 1, "status": "clinical-advisor-starter-list-v1", "folders": folders}

    # Symbol map
    mappings = {}
    for r in rows:
        c = choices[r["word"]]
        mappings[slug(r["word"])] = {
            "label": r["word"],
            "folder": "core" if r["folder"] in CORE_FOLDERS else r["folder"],
            "source": c["source"],
            "file": c["file"] if c["source"] != "text" else None,
            "asset": asset_for(r["word"], c),
            "quality": c["quality"],
            "note": c["note"],
        }
    smap = {
        "schemaVersion": 2,
        "status": "draft-pending-clinical-review",
        "sources": sources["sources"],
        "qualityLevels": sources["qualityLevels"],
        "mappings": mappings,
    }
    return {
        "board": dumps(board),
        "fringe": dumps(fringe),
        "map": dumps(smap),
        "gaps": gaps_doc(rows, choices, grid, by_word),
    }


def tally(words, choices):
    t = collections.Counter()
    for w in words:
        c = choices[w]
        t["total"] += 1
        t[c["source"]] += 1
        t[c["quality"]] += 1
    return t


def gaps_doc(rows, choices, grid, by_word):
    core36 = [grid[r][c] for r in range(6) for c in range(6)]
    extras = [w for row in grid for w in row if w not in core36]
    fringe_by_folder = collections.OrderedDict()
    for csv_name, _, label in FRINGE_FOLDERS:
        fringe_by_folder[label] = [r["word"] for r in rows if r["folder"] == csv_name]
    all_fringe = [w for ws in fringe_by_folder.values() for w in ws]

    def line(label, words):
        t = tally(words, choices)
        pictured = t["mulberry"] + t["openmoji"]
        return "| %s | %d | %d | %d | %d | %d | %d | %d | %d |" % (
            label, t["total"], t["mulberry"], t["openmoji"], t["text"],
            t["exact"], t["good"], t["weak"], pictured)

    L = []
    a = L.append
    a("# Symbol coverage and gaps")
    a("")
    a("Generated by `scripts/generate_vocabulary.py` from `scripts/symbol-choices.json` (do not edit by hand).")
    a("For the Clinical Advisor to review.")
    a("")
    a("**Sets used**")
    a("- Mulberry Symbols 3.6.1 ([https://mulberrysymbols.org](https://mulberrysymbols.org)), CC BY-SA 4.0. Licence in `Resources/Symbols/LICENSE-Mulberry.txt`.")
    a("- OpenMoji 17.0.0 ([https://openmoji.org](https://openmoji.org)), CC BY-SA 4.0, only for fringe words and the 28 extra 8x8 words, **never for the 36-word home board**. Official attribution (from [https://openmoji.org/faq/](https://openmoji.org/faq/)): “All emojis designed by OpenMoji – the open-source emoji and icon project. License: CC BY-SA 4.0.” Licence in `Resources/Symbols/LICENSE-OpenMoji.txt`.")
    a("")
    a("The per-word mapping is `Resources/Vocabulary/symbol-map.json`. Symbols are vector PDFs in `Resources/Assets.xcassets/mulberry/` and `.../openmoji/`, built by `scripts/build_symbol_assets.py`. Words with source **text** use a large bold label on their Fitzgerald colour in a fixed position with a VoiceOver word; that is deliberate and clinically accepted for core words, not missing art.")
    a("")
    a("## Coverage")
    a("")
    a("Quality: **exact** = same word or concept; **good** = right concept in a different form; **weak** = approximation, please review.")
    a("")
    a("| Set | Words | Mulberry | OpenMoji | Text only | Exact | Good | Weak | Has a symbol |")
    a("|---|---|---|---|---|---|---|---|---|")
    a(line("Home board (core 36)", core36))
    a(line("8x8 extras (28)", extras))
    for label, words in fringe_by_folder.items():
        a(line("Fringe: " + label, words))
    a(line("Fringe total", all_fringe))
    a(line("All 285", core36 + extras + all_fringe))
    a("")

    a("## Core 36 audit (home board, no OpenMoji)")
    a("")
    a("Mulberry is used only for a good or exact match. A plain word in a fixed place with colour and a VoiceOver label is preferred to a misleading picture. Dropped on purpose: Mulberry `I` (the letter), `can` (can opener / tin can), `every` for “all”, and the earlier OpenMoji stop sign and chequered flag for stop and finished.")
    a("")
    a("| Seat (row, col) | Word | Colour | Source | Quality | Note |")
    a("|---|---|---|---|---|---|")
    for r in range(6):
        for c in range(6):
            w = grid[r][c]
            ch = choices[w]
            src = "text" if not ch["file"] else "%s `%s`" % (ch["source"], ch["file"])
            a("| %d,%d | %s | %s | %s | %s | %s |" % (r + 1, c + 1, w, by_word[w]["fitzgerald_colour"],
                                                   src, ch["quality"], ch["note"]))
    a("")
    mul = [w for w in core36 if choices[w]["source"] == "mulberry"]
    txt = [w for w in core36 if choices[w]["source"] == "text"]
    a("Mulberry (%d): %s." % (len(mul), ", ".join(mul)))
    a("")
    a("Styled text (%d): %s." % (len(txt), ", ".join(txt)))
    a("")

    a("## 8x8 extras (28 words)")
    a("")
    a("| Word | Source | Quality | Note |")
    a("|---|---|---|---|")
    for w in extras:
        ch = choices[w]
        a("| %s | %s%s | %s | %s |" % (w, ch["source"], "" if not ch["file"] else " `%s`" % ch["file"], ch["quality"], ch["note"]))
    a("")

    a("## Fringe: weak matches and words left as text")
    a("")
    a("| Word | Folder | Source | Quality | Note |")
    a("|---|---|---|---|---|")
    for label, words in fringe_by_folder.items():
        for w in words:
            ch = choices[w]
            if ch["quality"] in ("weak", "none") or (ch["source"] == "mulberry" and ch["quality"] == "good" and ch["note"]):
                a("| %s | %s | %s | %s | %s |" % (w, label, ch["source"], ch["quality"], ch["note"]))
    a("")
    a("Words with a picture that were not listed above are exact matches.")
    a("")
    a("## Notes for the Clinical Advisor")
    a("")
    a("- Feelings use one consistent OpenMoji face set because Mulberry's feeling faces are gendered (`_lady` / `_man`).")
    a("- Australian words mapped to the nearest Mulberry symbol: lolly (sweet), ice-block (ice lolly), nanna/grandma (grandmother), pop/grandpa (grandfather), recess (break time), sofa (settee), stove (cooker).")
    a("- Text-only fringe words are v1.x candidates for custom symbols; the 8x8 function words (and, because, to, for, with, this, they, we, then, is, have, need, see, me, my, please, thank you, maybe) have no suitable open symbol.")
    a("- The brief lists “church” under Places; the separate Church folder from the earlier placeholder list has been removed.")
    a("")
    return "\n".join(L)


def main():
    check = "--check" in sys.argv
    outputs = build()
    stale = []
    for key, text in outputs.items():
        path = OUT[key]
        current = path.read_text(encoding="utf-8") if path.exists() else None
        if current != text:
            stale.append(str(path.relative_to(ROOT)))
            if not check:
                path.write_text(text, encoding="utf-8")
    if check:
        if stale:
            print("Out of date (run python3 scripts/generate_vocabulary.py): " + ", ".join(stale))
            return 1
        print("Generated vocabulary files are up to date.")
        return 0
    print("Wrote: " + (", ".join(stale) if stale else "nothing changed"))
    return 0


if __name__ == "__main__":
    sys.exit(main())

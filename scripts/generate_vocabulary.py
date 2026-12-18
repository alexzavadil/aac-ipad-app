#!/usr/bin/env python3
"""Generate the bundled vocabulary JSON from the Clinical Advisor's CSV.

Source of truth:
  docs/clinical/fringe-starter-list.csv   words, folders, Fitzgerald colour per word
  scripts/core-layout.json                exact 8x8 seats of the 64 core words (visibleFrom is derived)
  scripts/symbol-choices.json             symbol (Mulberry / OpenMoji / combined / original / text) per word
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

# Fringe folders: CSV folder name -> (id, label, symbol_source, symbol_asset, symbol_note)
FRINGE_FOLDERS = [
    ("people", "people", "People", "mulberry", "mulberry/family",
     "Single Mulberry family symbol (family.svg)"),
    ("places", "places", "Places", "combined", "combined/folder-places",
     "Combined from Mulberry home (home.svg) + school (school.svg) + shops (shops.svg); modified by combining, CC BY-SA 4.0"),
    ("food and drink", "food-and-drink", "Food and drink", "combined", "combined/folder-food-and-drink",
     "Combined from Mulberry apple (apple.svg) + sandwich (sandwich.svg) + water (water.svg); modified by combining, CC BY-SA 4.0"),
    ("feelings", "feelings", "Feelings", "combined", "combined/folder-feelings",
     "Combined from OpenMoji happy (1F642.svg) + sad (1F641.svg) + angry (1F620.svg); modified by combining, CC BY-SA 4.0"),
    ("activities", "activities", "Activities", "combined", "combined/folder-activities",
     "Combined from Mulberry ball (ball.svg) + draw (draw_,_to.svg) + swim (swim_,_to.svg); modified by combining, CC BY-SA 4.0"),
    ("school", "school", "School", "mulberry", "mulberry/school",
     "Single Mulberry school symbol (school.svg)"),
    ("home", "home", "Home", "mulberry", "mulberry/house",
     "Single Mulberry house symbol (house.svg)"),
    ("body and health", "body-and-health", "Body and health", "combined", "combined/folder-body-and-health",
     "Combined from Mulberry body (body.svg) + medicine (medicine.svg); modified by combining, CC BY-SA 4.0"),
    ("church", "church", "Church", "mulberry", "mulberry/church",
     "Single Mulberry church symbol (church.svg)"),
    ("describe", "describe", "Describe", "combined", "combined/folder-describe",
     "Combined from Mulberry large (large.svg) + Mulberry star (star.svg) + original red swatch (original/red.pdf); modified by combining, CC BY-SA 4.0"),
]
CORE_FOLDERS = ("core", "core-growth")
OPTIONAL_CORE_FOLDER = "core-optional"
PRESET_SIZES = [("4x4", 4), ("6x6", 6), ("8x8", 8)]


def slug(word):
    return re.sub(r"[^a-z0-9]+", "-", word.lower()).strip("-")


def row_id(row):
    explicit = (row.get("id") or "").strip()
    return explicit if explicit else slug(row["word"])


def is_optional(row):
    return (row.get("optional") or "").strip().lower() in ("true", "1", "yes")


def choice_for(row, choices):
    wid = row_id(row)
    if wid in choices:
        return choices[wid]
    return choices.get(row["word"])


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


def asset_for(wid, choice):
    if choice["source"] == "text":
        return None
    return "%s/%s" % (choice["source"], wid)


def build():
    rows, layout, choices, sources, colours = load()
    problems = []

    for r in rows:
        wid = row_id(r)
        if choice_for(r, choices) is None:
            problems.append("no symbol choice for %s (%s)" % (r["word"], wid))
        if r["fitzgerald_colour"] not in colours["categories"]:
            problems.append("%s has unknown colour %s" % (r["word"], r["fitzgerald_colour"]))
    ids = collections.Counter(row_id(r) for r in rows)
    problems += ["duplicate id %s" % s for s, n in ids.items() if n > 1]

    # Core board from the exact layout
    grid = layout["grid"]
    assert len(grid) == 8 and all(len(r) == 8 for r in grid), "layout must be 8x8"
    seated = [w for row in grid for w in row]
    core_rows = [r for r in rows if r["folder"] in CORE_FOLDERS]
    core_by_word = {r["word"]: r for r in core_rows}
    core_words = [r["word"] for r in core_rows]
    if sorted(seated) != sorted(core_words):
        problems.append("layout words differ from CSV core + core-growth words: %s"
                        % sorted(set(seated) ^ set(core_words)))
    if problems:
        sys.exit("\n".join(problems))

    items = []
    for ri, row in enumerate(grid):
        for ci, word in enumerate(row):
            r = core_by_word[word]
            wid = row_id(r)
            c = choice_for(r, choices)
            items.append({
                "id": wid,
                "label": word,
                "spoken": word,
                "symbol": asset_for(wid, c),
                "source": c["source"],
                "colour": r["fitzgerald_colour"],
                "row": ri,
                "column": ci,
                "visibleFrom": smallest_preset(ri, ci),
                "folder": "home",
            })

    optional_core = []
    for r in rows:
        if r["folder"] != OPTIONAL_CORE_FOLDER:
            continue
        wid = row_id(r)
        c = choice_for(r, choices)
        optional_core.append({
            "id": wid,
            "label": r["word"],
            "spoken": r["word"],
            "symbol": asset_for(wid, c),
            "source": c["source"],
            "colour": r["fitzgerald_colour"],
            "optional": True,
        })

    board = {
        "schemaVersion": 1,
        "status": "clinical-advisor-layout-v1",
        "id": "core-home",
        "defaultPreset": "4x4",
        "items": items,
        "optionalWords": optional_core,
    }

    # Fringe
    folders = []
    folder_mappings = {}
    for csv_name, fid, label, f_src, f_asset, f_note in FRINGE_FOLDERS:
        words = []
        for r in rows:
            if r["folder"] != csv_name:
                continue
            wid = row_id(r)
            c = choice_for(r, choices)
            entry = {
                "id": wid,
                "label": r["word"],
                "spoken": r["word"],
                "symbol": asset_for(wid, c),
                "source": c["source"],
                "colour": r["fitzgerald_colour"],
            }
            if is_optional(r):
                entry["optional"] = True
            words.append(entry)
        common = collections.Counter(w["colour"] for w in words).most_common(1)[0][0]
        folders.append({
            "id": fid,
            "label": label,
            "colour": common,
            "symbol": f_asset,
            "source": f_src,
            "words": words,
        })
        folder_mappings[fid] = {
            "label": label,
            "source": f_src,
            "asset": f_asset,
            "note": f_note,
        }
    known = {n for n, _, _, _, _, _ in FRINGE_FOLDERS} | set(CORE_FOLDERS) | {OPTIONAL_CORE_FOLDER}
    extra = {r["folder"] for r in rows} - known
    if extra:
        sys.exit("unknown CSV folders: %s" % sorted(extra))
    fringe = {"schemaVersion": 1, "status": "clinical-advisor-starter-list-v1", "folders": folders}

    # Symbol map
    mappings = {}
    for r in rows:
        wid = row_id(r)
        c = choice_for(r, choices)
        if r["folder"] in CORE_FOLDERS:
            folder_tag = "core"
        elif r["folder"] == OPTIONAL_CORE_FOLDER:
            folder_tag = "core-optional"
        else:
            folder_tag = r["folder"]
        mappings[wid] = {
            "label": r["word"],
            "folder": folder_tag,
            "source": c["source"],
            "file": c["file"] if c["source"] != "text" else None,
            "asset": asset_for(wid, c),
            "quality": c["quality"],
            "note": c["note"],
        }
    smap = {
        "schemaVersion": 2,
        "status": "draft-pending-clinical-review",
        "sources": sources["sources"],
        "qualityLevels": sources["qualityLevels"],
        "folders": folder_mappings,
        "mappings": mappings,
    }
    return {
        "board": dumps(board),
        "fringe": dumps(fringe),
        "map": dumps(smap),
        "gaps": gaps_doc(rows, choices, grid, core_by_word),
    }


def tally(row_list, choices):
    t = collections.Counter()
    for r in row_list:
        c = choice_for(r, choices)
        t["total"] += 1
        t[c["source"]] += 1
        t[c["quality"]] += 1
    return t


def gaps_doc(rows, choices, grid, core_by_word):
    core36_words = [grid[r][c] for r in range(6) for c in range(6)]
    core36_rows = [core_by_word[w] for w in core36_words]
    extras_words = [w for row in grid for w in row if w not in core36_words]
    extras_rows = [core_by_word[w] for w in extras_words]
    opt_core_rows = [r for r in rows if r["folder"] == OPTIONAL_CORE_FOLDER]

    fringe_by_folder = collections.OrderedDict()
    for csv_name, _, label, _, _, _ in FRINGE_FOLDERS:
        fringe_by_folder[label] = [r for r in rows if r["folder"] == csv_name]
    all_fringe = [r for rs in fringe_by_folder.values() for r in rs]

    def line(label, row_list):
        t = tally(row_list, choices)
        pictured = t["mulberry"] + t["openmoji"] + t["combined"] + t["original"]
        return "| %s | %d | %d | %d | %d | %d | %d | %d | %d | %d | %d |" % (
            label, t["total"], t["mulberry"], t["openmoji"], t["combined"], t["original"],
            t["text"], t["exact"], t["good"], t["weak"], pictured)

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
    a("- Combined images (`combined/`): derived from Mulberry Symbols 3.6.1 and/or OpenMoji 17.0.0, modified by combining 2–3 symbols into one group image, released under CC BY-SA 4.0.")
    a("- Original symbols (`original/`): SC Talk core pictograms, Church Christmas star-and-stable, and Describe colour swatches created by Southern Cross Community Church, released under CC BY-SA 4.0.")
    a("")
    a("The per-word mapping is `Resources/Vocabulary/symbol-map.json`. Symbols are vector PDFs in `Resources/Assets.xcassets/{mulberry,openmoji,combined,original}/`, built by `scripts/build_symbol_assets.py`. Words with source **text** use a large bold label on their Fitzgerald colour in a fixed position with a VoiceOver word.")
    a("")
    a("## Coverage")
    a("")
    a("Quality: **exact** = same word or concept; **good** = right concept in a different form; **weak** = approximation, please review.")
    a("")
    a("| Set | Words | Mulberry | OpenMoji | Combined | Original | Text only | Exact | Good | Weak | Has a symbol |")
    a("|---|---|---|---|---|---|---|---|---|---|---|")
    a(line("Home board (core 36)", core36_rows))
    a(line("8x8 extras (28)", extras_rows))
    if opt_core_rows:
        a(line("Optional core words", opt_core_rows))
    for label, rs in fringe_by_folder.items():
        a(line("Fringe: " + label, rs))
    a(line("Fringe total", all_fringe))
    all_rows = core36_rows + extras_rows + opt_core_rows + all_fringe
    a(line("All %d" % len(all_rows), all_rows))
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
            row = core_by_word[w]
            ch = choice_for(row, choices)
            src = "text" if not ch["file"] else "%s `%s`" % (ch["source"], ch["file"])
            a("| %d,%d | %s | %s | %s | %s | %s |" % (r + 1, c + 1, w, row["fitzgerald_colour"],
                                                   src, ch["quality"], ch["note"]))
    a("")
    mul = [w for w in core36_words if choice_for(core_by_word[w], choices)["source"] == "mulberry"]
    orig = [w for w in core36_words if choice_for(core_by_word[w], choices)["source"] == "original"]
    txt = [w for w in core36_words if choice_for(core_by_word[w], choices)["source"] == "text"]
    a("Mulberry (%d): %s." % (len(mul), ", ".join(mul)))
    a("")
    a("Original CC BY-SA 4.0 (%d): %s." % (len(orig), ", ".join(orig)))
    a("")
    a("Styled text (%d): %s." % (len(txt), ", ".join(txt)))
    a("")

    a("## 8x8 extras (28 words)")
    a("")
    a("| Word | Source | Quality | Note |")
    a("|---|---|---|---|")
    for w in extras_words:
        ch = choice_for(core_by_word[w], choices)
        a("| %s | %s%s | %s | %s |" % (w, ch["source"], "" if not ch["file"] else " `%s`" % ch["file"], ch["quality"], ch["note"]))
    a("")

    a("## Folder button symbols")
    a("")
    a("| Folder | Source | Asset | Note |")
    a("|---|---|---|---|")
    for _, _, label, f_src, f_asset, f_note in FRINGE_FOLDERS:
        a("| %s | %s | `%s` | %s |" % (label, f_src, f_asset, f_note))
    a("")

    a("## Fringe: weak matches, combined/original art, and words left as text")
    a("")
    a("| Word | Folder | Source | Quality | Note |")
    a("|---|---|---|---|---|")
    for label, rs in fringe_by_folder.items():
        for r in rs:
            ch = choice_for(r, choices)
            if ch["quality"] in ("weak", "none") or ch["source"] in ("combined", "original") or (ch["source"] == "mulberry" and ch["quality"] == "good" and ch["note"]):
                a("| %s | %s | %s | %s | %s |" % (r["word"], label, ch["source"], ch["quality"], ch["note"]))
    a("")
    a("Words with a picture that were not listed above are exact matches.")
    a("")
    a("## Notes for the Clinical Advisor")
    a("")
    a("- Feelings use one consistent OpenMoji face set because Mulberry's feeling faces are gendered (`_lady` / `_man`). Preference phrases “I like” and “I don't like” sit at the top of Feelings in blue, followed by optional “favourite”.")
    a("- Australian words mapped to the nearest Mulberry symbol: lolly (sweet), ice-block (ice lolly), nanna/grandma (grandmother), pop/grandpa (grandfather), recess (break time), sofa (settee), stove (cooker).")
    a("- Church is a default 21-word fringe folder; “church” also stays in Places with a separate id (`church` vs `church-folder-church`), and “singing” has its own id separate from “sing” in Activities. “please” and “thank you” stay text-only and do not reuse folded/praying hands. “Easter” stays text-only (Mulberry `Easter_egg` is an egg, not the festival).")
    a("- Describe is a 38-word blue fringe folder (Size, Shape, Colour swatches, plus 14 optional descriptors at the end). Colour words use original CC BY-SA 4.0 vector swatches.")
    a("- Combined group images (toy button and 6 folder buttons) are modified from Mulberry 3.6.1 and/or OpenMoji 17.0.0 and released under CC BY-SA 4.0.")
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

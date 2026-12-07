#!/usr/bin/env python3
"""Rebuild the symbol imagesets from the chosen Mulberry / OpenMoji SVGs.

Reads scripts/symbol-choices.json (via the generated core-board.json and fringe-words.json for the asset
names) and writes one vector PDF imageset per picture word into:
  Resources/Assets.xcassets/mulberry/<id>.imageset
  Resources/Assets.xcassets/openmoji/<id>.imageset

Needs the upstream SVGs (not stored in this repo) and `pip install cairosvg`:
  Mulberry Symbols 3.6.1 (CC BY-SA 4.0): https://github.com/mulberrysymbols/mulberry-symbols/releases  (EN-symbols/)
  OpenMoji 17.0.0 (CC BY-SA 4.0):        https://github.com/hfg-gmuend/openmoji/releases  (color/svg/)

Usage:
  python3 scripts/build_symbol_assets.py --mulberry path/to/EN-symbols --openmoji path/to/openmoji/color/svg
"""
import argparse
import json
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "Resources/Assets.xcassets"
NAMESPACE_CONTENTS = {"info": {"author": "xcode", "version": 1}, "properties": {"provides-namespace": True}}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--mulberry", required=True, type=Path)
    ap.add_argument("--openmoji", required=True, type=Path)
    args = ap.parse_args()
    try:
        import cairosvg
    except ImportError:
        sys.exit("pip install cairosvg first")

    smap = json.load(open(ROOT / "Resources/Vocabulary/symbol-map.json", encoding="utf-8"))
    dirs = {"mulberry": args.mulberry, "openmoji": args.openmoji}
    for source in dirs:
        target = ASSETS / source
        if target.exists():
            shutil.rmtree(target)
        target.mkdir(parents=True)
        json.dump(NAMESPACE_CONTENTS, open(target / "Contents.json", "w"), indent=2)

    count = 0
    for word_id, m in sorted(smap["mappings"].items()):
        if m["source"] == "text":
            continue
        svg = dirs[m["source"]] / m["file"]
        if not svg.exists():
            sys.exit("missing %s for %s" % (svg, word_id))
        folder = ASSETS / m["source"] / ("%s.imageset" % word_id)
        folder.mkdir()
        cairosvg.svg2pdf(url=str(svg), write_to=str(folder / ("%s.pdf" % word_id)))
        json.dump({
            "images": [{"filename": "%s.pdf" % word_id, "idiom": "universal"}],
            "info": {"author": "xcode", "version": 1},
            "properties": {"preserves-vector-representation": True},
        }, open(folder / "Contents.json", "w"), indent=2)
        count += 1
    print("Built %d imagesets" % count)


if __name__ == "__main__":
    main()

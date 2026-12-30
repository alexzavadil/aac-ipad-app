#!/usr/bin/env python3
"""Generate SC Talk's original CC BY-SA 4.0 vector symbols (core words + Church Christmas).

Style matches Mulberry Symbols: clean #231F20 dark rounded strokes (8-10px on 300x300 viewBox)
and flat, high-contrast fills. Outputs vector PDF imagesets into:
  Resources/Assets.xcassets/original/<id>.imageset/<id>.pdf
and a review contact sheet PNG at:
  /workspace/original-symbols-preview/sheet.png
"""
import json
from pathlib import Path
import pymupdf
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "Resources/Assets.xcassets/original"
PREVIEW = Path("/workspace/original-symbols-preview/sheet.png")

INK = "#231F20"
SKIN = "#F7DEC9"
SHIRT_BLUE = "#8FC1E8"
SHIRT_CORAL = "#F2A0A0"
SHIRT_GREEN = "#9ED5A3"
LAVENDER = "#E6D2EA"
YELLOW = "#F6D55C"
RED = "#D94336"
GREEN = "#2E9E47"
BROWN = "#B57B4C"
GOLD = "#F5C542"
BLUE_ACCENT = "#4E6BA6"

def svg_wrap(body: str) -> str:
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 300 300" width="300" height="300">'
        + body
        + "</svg>"
    )

def person(cx, cy, scale=1.0, shirt=SHIRT_BLUE, hair="short"):
    """Draw a simple friendly Mulberry-style bust centered around (cx, cy)."""
    parts = []
    # Hair back for longer hair
    if hair == "long":
        parts.append(
            f'<path d="M {cx-34*scale},{cy-28*scale} '
            f'Q {cx-44*scale},{cy+10*scale} {cx-32*scale},{cy+30*scale} '
            f'L {cx+32*scale},{cy+30*scale} '
            f'Q {cx+44*scale},{cy+10*scale} {cx+34*scale},{cy-28*scale} Z" '
            f'fill="{BROWN}" stroke="{INK}" stroke-width="{7*scale}" stroke-linejoin="round"/>'
        )
    # Shoulders / torso
    parts.append(
        f'<path d="M {cx-48*scale},{cy+82*scale} '
        f'Q {cx-46*scale},{cy+26*scale} {cx},{cy+24*scale} '
        f'Q {cx+46*scale},{cy+26*scale} {cx+48*scale},{cy+82*scale} Z" '
        f'fill="{shirt}" stroke="{INK}" stroke-width="{8*scale}" stroke-linejoin="round"/>'
    )
    # Head
    parts.append(
        f'<circle cx="{cx}" cy="{cy-16*scale}" r="{30*scale}" '
        f'fill="{SKIN}" stroke="{INK}" stroke-width="{8*scale}"/>'
    )
    # Hair top
    if hair == "short":
        parts.append(
            f'<path d="M {cx-28*scale},{cy-22*scale} '
            f'A {30*scale},{28*scale} 0 0 1 {cx+28*scale},{cy-22*scale} '
            f'Q {cx},{cy-34*scale} {cx-28*scale},{cy-22*scale} Z" '
            f'fill="{BROWN}" stroke="{INK}" stroke-width="{6*scale}" stroke-linejoin="round"/>'
        )
    elif hair == "long":
        parts.append(
            f'<path d="M {cx-30*scale},{cy-20*scale} '
            f'A {31*scale},{30*scale} 0 0 1 {cx+30*scale},{cy-20*scale} '
            f'Q {cx},{cy-32*scale} {cx-30*scale},{cy-20*scale} Z" '
            f'fill="{BROWN}" stroke="{INK}" stroke-width="{6*scale}" stroke-linejoin="round"/>'
        )
    # Simple eyes + gentle smile
    parts.append(f'<circle cx="{cx-10*scale}" cy="{cy-16*scale}" r="{3.2*scale}" fill="{INK}"/>')
    parts.append(f'<circle cx="{cx+10*scale}" cy="{cy-16*scale}" r="{3.2*scale}" fill="{INK}"/>')
    parts.append(
        f'<path d="M {cx-10*scale},{cy-4*scale} Q {cx},{cy+4*scale} {cx+10*scale},{cy-4*scale}" '
        f'fill="none" stroke="{INK}" stroke-width="{4.5*scale}" stroke-linecap="round"/>'
    )
    return "".join(parts)

def arrow(x1, y1, x2, y2, color=INK, width=10, head=22):
    import math
    ang = math.atan2(y2 - y1, x2 - x1)
    # Shorten shaft slightly so it meets arrowhead cleanly
    sx2 = x2 - (head * 0.55) * math.cos(ang)
    sy2 = y2 - (head * 0.55) * math.sin(ang)
    p1x = x2 - head * math.cos(ang - 0.52)
    p1y = y2 - head * math.sin(ang - 0.52)
    p2x = x2 - head * math.cos(ang + 0.52)
    p2y = y2 - head * math.sin(ang + 0.52)
    return (
        f'<line x1="{x1}" y1="{y1}" x2="{sx2:.1f}" y2="{sy2:.1f}" '
        f'stroke="{color}" stroke-width="{width}" stroke-linecap="round"/>'
        f'<polygon points="{x2:.1f},{y2:.1f} {p1x:.1f},{p1y:.1f} {p2x:.1f},{p2y:.1f}" '
        f'fill="{color}" stroke="{color}" stroke-width="3" stroke-linejoin="round"/>'
    )

SYMBOLS = {}

# 1. I — centered person with inward arrow pointing directly to their own chest heart-center
SYMBOLS["i"] = ("I", svg_wrap(
    person(150, 128, scale=1.25, shirt=YELLOW, hair="short")
    + arrow(150, 278, 150, 186, color=INK, width=14, head=32)
))

# 2. you — small speaker silhouette on left pointing directly to the listener on right
SYMBOLS["you"] = ("you", svg_wrap(
    person(52, 178, scale=0.62, shirt="#D8D8D8", hair="short")
    + arrow(92, 172, 148, 172, color=INK, width=12, head=26)
    + person(214, 148, scale=1.12, shirt=SHIRT_GREEN, hair="short")
))

# 3. he — short-haired figure with subtle pointer arrow
SYMBOLS["he"] = ("he", svg_wrap(
    person(168, 152, scale=1.25, shirt=SHIRT_BLUE, hair="short")
    + arrow(32, 128, 112, 128, color=BLUE_ACCENT, width=10, head=24)
))

# 4. she — longer-haired figure with subtle pointer arrow
SYMBOLS["she"] = ("she", svg_wrap(
    person(168, 152, scale=1.25, shirt=SHIRT_CORAL, hair="long")
    + arrow(32, 128, 112, 128, color=BLUE_ACCENT, width=10, head=24)
))

# 5. it — bold arrow pointing to a neutral object cube
SYMBOLS["it"] = ("it", svg_wrap(
    arrow(28, 155, 126, 155, color=INK, width=12, head=28)
    + f'<rect x="144" y="96" width="116" height="116" rx="14" fill="{LAVENDER}" stroke="{INK}" stroke-width="10"/>'
    + f'<path d="M 144,124 L 180,96 M 224,96 L 260,124" stroke="none"/>'
))

# 6. that — small person on left pointing far across to a distant box on the far right (distinct from "to")
SYMBOLS["that"] = ("that", svg_wrap(
    person(54, 168, scale=0.65, shirt=SHIRT_BLUE, hair="short")
    + arrow(96, 150, 198, 128, color=INK, width=10, head=24)
    + f'<rect x="212" y="84" width="66" height="66" rx="10" fill="{YELLOW}" stroke="{INK}" stroke-width="9"/>'
))

# 7. this — arrow pointing closely down at a near highlighted box
SYMBOLS["this"] = ("this", svg_wrap(
    arrow(90, 52, 134, 128, color=INK, width=12, head=28)
    + f'<rect x="100" y="146" width="108" height="108" rx="12" fill="{YELLOW}" stroke="{INK}" stroke-width="10"/>'
))

# 8. stop — upright open palm hand facing forward
SYMBOLS["stop"] = ("stop", svg_wrap(
    # Palm + 5 clear fingers
    f'<path d="M 98,258 L 98,178 '
    f'C 80,174 66,158 66,138 L 66,120 C 66,108 82,108 86,120 L 94,144 '
    f'L 94,76 C 94,62 114,62 114,76 L 114,132 '
    f'L 124,54 C 124,40 146,40 146,54 L 146,128 '
    f'L 158,58 C 158,44 178,44 178,58 L 178,132 '
    f'L 190,82 C 190,68 210,68 210,82 L 210,174 '
    f'C 210,214 192,238 178,258 Z" '
    f'fill="{SKIN}" stroke="{INK}" stroke-width="10" stroke-linejoin="round" stroke-linecap="round"/>'
    # Red wrist band for clear stop cue
    + f'<rect x="92" y="246" width="92" height="24" rx="8" fill="{RED}" stroke="{INK}" stroke-width="8"/>'
))

# 9. not — bold red prohibition circle with diagonal slash
SYMBOLS["not"] = ("not", svg_wrap(
    f'<circle cx="150" cy="150" r="106" fill="none" stroke="{RED}" stroke-width="26"/>'
    + f'<line x1="76" y1="76" x2="224" y2="224" stroke="{RED}" stroke-width="26" stroke-linecap="round"/>'
    + f'<circle cx="150" cy="150" r="118" fill="none" stroke="{INK}" stroke-width="6"/>'
    + f'<circle cx="150" cy="150" r="93" fill="none" stroke="{INK}" stroke-width="6"/>'
))

# 10. like — friendly smiling face next to a warm heart
SYMBOLS["like"] = ("like", svg_wrap(
    # Face on left
    f'<circle cx="104" cy="158" r="64" fill="{YELLOW}" stroke="{INK}" stroke-width="9"/>'
    + f'<circle cx="84" cy="144" r="7" fill="{INK}"/>'
    + f'<circle cx="124" cy="144" r="7" fill="{INK}"/>'
    + f'<path d="M 76,172 Q 104,200 132,172" fill="none" stroke="{INK}" stroke-width="8" stroke-linecap="round"/>'
    # Heart on top-right
    + f'<path d="M 222,154 C 222,154 172,122 172,92 C 172,72 188,60 204,60 C 214,60 220,66 222,74 '
    f'C 224,66 230,60 240,60 C 256,60 272,72 272,92 C 272,122 222,154 222,154 Z" '
    f'fill="{RED}" stroke="{INK}" stroke-width="8" stroke-linejoin="round"/>'
))

# 11. here — bold downward arrow pointing straight to a spot directly below
SYMBOLS["here"] = ("here", svg_wrap(
    arrow(150, 38, 150, 198, color=INK, width=14, head=34)
    + f'<ellipse cx="150" cy="232" rx="68" ry="22" fill="{YELLOW}" stroke="{INK}" stroke-width="9"/>'
    + f'<circle cx="150" cy="232" r="10" fill="{INK}"/>'
))

# 12. different — square and triangle with bold != between them (pairs with Mulberry same)
SYMBOLS["different"] = ("different", svg_wrap(
    f'<rect x="24" y="106" width="84" height="84" rx="8" fill="{LAVENDER}" stroke="{INK}" stroke-width="9"/>'
    + f'<polygon points="234,104 278,190 190,190" fill="{YELLOW}" stroke="{INK}" stroke-width="9" stroke-linejoin="round"/>'
    + f'<line x1="126" y1="136" x2="174" y2="136" stroke="{INK}" stroke-width="10" stroke-linecap="round"/>'
    + f'<line x1="126" y1="164" x2="174" y2="164" stroke="{INK}" stroke-width="10" stroke-linecap="round"/>'
    + f'<line x1="166" y1="112" x2="134" y2="188" stroke="{RED}" stroke-width="10" stroke-linecap="round"/>'
))

# 13. finished — bold green checkmark inside a clean circle
SYMBOLS["finished"] = ("finished", svg_wrap(
    f'<circle cx="150" cy="150" r="108" fill="{GREEN}" stroke="{INK}" stroke-width="10"/>'
    + f'<polyline points="94,154 134,194 210,110" fill="none" stroke="#FFFFFF" stroke-width="24" stroke-linecap="round" stroke-linejoin="round"/>'
))

# 14. all — encompassing ring gathering all 4 squares together (pairs with Mulberry some/more)
SYMBOLS["all"] = ("all", svg_wrap(
    f'<circle cx="150" cy="150" r="118" fill="#FFFFFF" stroke="{INK}" stroke-width="11"/>'
    + f'<rect x="82" y="82" width="56" height="56" rx="8" fill="{LAVENDER}" stroke="{INK}" stroke-width="8"/>'
    + f'<rect x="162" y="82" width="56" height="56" rx="8" fill="{LAVENDER}" stroke="{INK}" stroke-width="8"/>'
    + f'<rect x="82" y="162" width="56" height="56" rx="8" fill="{LAVENDER}" stroke="{INK}" stroke-width="8"/>'
    + f'<rect x="162" y="162" width="56" height="56" rx="8" fill="{LAVENDER}" stroke="{INK}" stroke-width="8"/>'
))

# 15. something else — faded box with curved arrow swinging to a bright ? box
SYMBOLS["something-else"] = ("something else", svg_wrap(
    # First box (crossed lightly)
    f'<rect x="28" y="148" width="84" height="84" rx="10" fill="#E0E0E0" stroke="{INK}" stroke-width="8"/>'
    + f'<line x1="42" y1="162" x2="98" y2="218" stroke="{INK}" stroke-width="6" stroke-linecap="round"/>'
    + f'<line x1="98" y1="162" x2="42" y2="218" stroke="{INK}" stroke-width="6" stroke-linecap="round"/>'
    # Curved arrow over top
    + f'<path d="M 74,132 Q 150,40 218,118" fill="none" stroke="{INK}" stroke-width="10" stroke-linecap="round"/>'
    + f'<polygon points="228,132 198,120 222,102" fill="{INK}" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>'
    # Bright ? box
    + f'<rect x="172" y="138" width="100" height="100" rx="12" fill="{YELLOW}" stroke="{INK}" stroke-width="9"/>'
    + f'<path d="M 206,174 C 206,158 238,158 238,174 C 238,186 222,188 222,200" fill="none" stroke="{INK}" stroke-width="10" stroke-linecap="round"/>'
    + f'<circle cx="222" cy="218" r="6" fill="{INK}"/>'
))

# 16. my — person holding a small box close to their chest (possession)
SYMBOLS["my"] = ("my", svg_wrap(
    person(150, 134, scale=1.2, shirt=SHIRT_BLUE, hair="short")
    + f'<rect x="114" y="176" width="72" height="62" rx="10" fill="{YELLOW}" stroke="{INK}" stroke-width="9"/>'
    # Two hands hugging the box
    + f'<circle cx="110" cy="206" r="14" fill="{SKIN}" stroke="{INK}" stroke-width="7"/>'
    + f'<circle cx="190" cy="206" r="14" fill="{SKIN}" stroke="{INK}" stroke-width="7"/>'
))

# 17. we — two people inside a shared embracing arc with inward self-arrow
SYMBOLS["we"] = ("we", svg_wrap(
    f'<circle cx="150" cy="150" r="118" fill="#FFFFFF" stroke="{BLUE_ACCENT}" stroke-width="10"/>'
    + person(112, 148, scale=0.82, shirt=SHIRT_BLUE, hair="short")
    + person(188, 148, scale=0.82, shirt=SHIRT_CORAL, hair="long")
))

# 18. they — two people on the right with an outward pointer arrow from left
SYMBOLS["they"] = ("they", svg_wrap(
    arrow(20, 155, 92, 155, color=INK, width=11, head=24)
    + person(148, 154, scale=0.80, shirt=SHIRT_GREEN, hair="short")
    + person(222, 154, scale=0.80, shirt=SHIRT_BLUE, hair="long")
))

# 19. have — two cupped hands holding a lavender box securely
SYMBOLS["have"] = ("have", svg_wrap(
    f'<rect x="104" y="88" width="92" height="92" rx="12" fill="{LAVENDER}" stroke="{INK}" stroke-width="9"/>'
    # Left & right cupped hands underneath
    + f'<path d="M 46,166 Q 56,226 116,226 L 146,226 Q 146,196 118,196 L 86,196 Q 76,184 74,162 Z" '
    f'fill="{SKIN}" stroke="{INK}" stroke-width="8" stroke-linejoin="round"/>'
    + f'<path d="M 254,166 Q 244,226 184,226 L 154,226 Q 154,196 182,196 L 214,196 Q 224,184 226,162 Z" '
    f'fill="{SKIN}" stroke="{INK}" stroke-width="8" stroke-linejoin="round"/>'
))

# 20. and — two circles joined by a bold plus sign
SYMBOLS["and"] = ("and", svg_wrap(
    f'<circle cx="66" cy="150" r="36" fill="{LAVENDER}" stroke="{INK}" stroke-width="9"/>'
    + f'<circle cx="234" cy="150" r="36" fill="{LAVENDER}" stroke="{INK}" stroke-width="9"/>'
    + f'<line x1="150" y1="116" x2="150" y2="184" stroke="{INK}" stroke-width="14" stroke-linecap="round"/>'
    + f'<line x1="116" y1="150" x2="184" y2="150" stroke="{INK}" stroke-width="14" stroke-linecap="round"/>'
))

# 21. to — start dot with crisp arrow pointing directly to a target square
SYMBOLS["to"] = ("to", svg_wrap(
    f'<circle cx="48" cy="150" r="20" fill="{LAVENDER}" stroke="{INK}" stroke-width="8"/>'
    + arrow(78, 150, 178, 150, color=INK, width=12, head=28)
    + f'<rect x="194" y="106" width="84" height="84" rx="10" fill="{YELLOW}" stroke="{INK}" stroke-width="9"/>'
))

# 22. with — two simple figures standing side-by-side holding hands
SYMBOLS["with"] = ("with", svg_wrap(
    person(94, 152, scale=0.88, shirt=SHIRT_BLUE, hair="short")
    + person(206, 152, scale=0.88, shirt=SHIRT_GREEN, hair="long")
    # Joined hands bridge in the middle
    + f'<line x1="126" y1="198" x2="174" y2="198" stroke="{INK}" stroke-width="10" stroke-linecap="round"/>'
    + f'<circle cx="150" cy="198" r="14" fill="{SKIN}" stroke="{INK}" stroke-width="7"/>'
))

# 23. do — person actively building/stacking blocks (concrete action verb)
SYMBOLS["do"] = ("do", svg_wrap(
    person(96, 140, scale=0.92, shirt=SHIRT_GREEN, hair="short")
    + f'<rect x="176" y="196" width="68" height="48" rx="8" fill="{SHIRT_BLUE}" stroke="{INK}" stroke-width="8"/>'
    + f'<rect x="192" y="138" width="56" height="46" rx="8" fill="{YELLOW}" stroke="{INK}" stroke-width="8"/>'
    + arrow(136, 176, 180, 162, color=INK, width=10, head=22)
))

# 24. me — person on right with horizontal inward arrow pointing directly to them (distinct from I)
SYMBOLS["me"] = ("me", svg_wrap(
    arrow(40, 164, 118, 164, color=INK, width=14, head=30)
    + person(192, 134, scale=1.18, shirt=YELLOW, hair="short")
))

# 25. need — person reaching both hands toward an important highlighted star-box
SYMBOLS["need"] = ("need", svg_wrap(
    person(92, 154, scale=0.92, shirt=SHIRT_GREEN, hair="short")
    + f'<line x1="128" y1="186" x2="174" y2="162" stroke="{INK}" stroke-width="10" stroke-linecap="round"/>'
    + f'<line x1="132" y1="204" x2="176" y2="196" stroke="{INK}" stroke-width="10" stroke-linecap="round"/>'
    + f'<rect x="184" y="116" width="84" height="84" rx="14" fill="{YELLOW}" stroke="{INK}" stroke-width="9"/>'
    + f'<polygon points="226,132 233,150 252,150 237,161 243,180 226,169 209,180 215,161 200,150 219,150" '
      f'fill="{RED}" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>'
))

# 26. see — clear open eye looking toward a yellow target square with gaze lines
SYMBOLS["see"] = ("see", svg_wrap(
    f'<path d="M 30,150 Q 98,84 166,150 Q 98,216 30,150 Z" fill="#FFFFFF" stroke="{INK}" stroke-width="9" stroke-linejoin="round"/>'
    + f'<circle cx="102" cy="150" r="28" fill="{SHIRT_BLUE}" stroke="{INK}" stroke-width="7"/>'
    + f'<circle cx="108" cy="150" r="13" fill="{INK}"/>'
    + f'<circle cx="114" cy="142" r="5" fill="#FFFFFF"/>'
    + f'<line x1="176" y1="132" x2="210" y2="122" stroke="{INK}" stroke-width="7" stroke-linecap="round"/>'
    + f'<line x1="178" y1="150" x2="212" y2="150" stroke="{INK}" stroke-width="7" stroke-linecap="round"/>'
    + f'<line x1="176" y1="168" x2="210" y2="178" stroke="{INK}" stroke-width="7" stroke-linecap="round"/>'
    + f'<rect x="220" y="114" width="56" height="72" rx="10" fill="{YELLOW}" stroke="{INK}" stroke-width="8"/>'
))

# 27. maybe — simple choice between green check and red cross with a question mark above
SYMBOLS["maybe"] = ("maybe", svg_wrap(
    f'<circle cx="82" cy="198" r="46" fill="{GREEN}" stroke="{INK}" stroke-width="8"/>'
    + f'<path d="M 62,198 L 77,213 L 105,181" fill="none" stroke="#FFFFFF" stroke-width="11" stroke-linecap="round" stroke-linejoin="round"/>'
    + f'<circle cx="218" cy="198" r="46" fill="{RED}" stroke="{INK}" stroke-width="8"/>'
    + f'<line x1="198" y1="178" x2="238" y2="218" stroke="#FFFFFF" stroke-width="11" stroke-linecap="round"/>'
    + f'<line x1="238" y1="178" x2="198" y2="218" stroke="#FFFFFF" stroke-width="11" stroke-linecap="round"/>'
    + f'<path d="M 130,86 C 130,58 172,58 172,82 C 172,98 150,100 150,118" fill="none" stroke="{INK}" stroke-width="12" stroke-linecap="round"/>'
    + f'<circle cx="150" cy="138" r="8" fill="{INK}"/>'
))

# 23. Christmas (Church folder) — Star of Bethlehem shining over a stable and manger
SYMBOLS["christmas"] = ("Christmas", svg_wrap(
    # Star of Bethlehem rays
    f'<line x1="150" y1="16" x2="150" y2="108" stroke="{GOLD}" stroke-width="8" stroke-linecap="round"/>'
    + f'<line x1="104" y1="62" x2="196" y2="62" stroke="{GOLD}" stroke-width="8" stroke-linecap="round"/>'
    + f'<line x1="118" y1="30" x2="182" y2="94" stroke="{GOLD}" stroke-width="6" stroke-linecap="round"/>'
    + f'<line x1="182" y1="30" x2="118" y2="94" stroke="{GOLD}" stroke-width="6" stroke-linecap="round"/>'
    + f'<polygon points="150,24 160,52 188,62 160,72 150,100 140,72 112,62 140,52" '
    f'fill="{GOLD}" stroke="{INK}" stroke-width="6" stroke-linejoin="round"/>'
    # Stable roof & walls
    + f'<polygon points="36,174 150,104 264,174" fill="{BROWN}" stroke="{INK}" stroke-width="9" stroke-linejoin="round"/>'
    + f'<rect x="64" y="174" width="172" height="96" fill="#FDF2DC" stroke="{INK}" stroke-width="9" stroke-linejoin="round"/>'
    # Manger (wooden crib with golden straw and halo)
    + f'<polygon points="104,224 196,224 182,256 118,256" fill="{BROWN}" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/>'
    + f'<line x1="116" y1="270" x2="136" y2="246" stroke="{INK}" stroke-width="7" stroke-linecap="round"/>'
    + f'<line x1="184" y1="270" x2="164" y2="246" stroke="{INK}" stroke-width="7" stroke-linecap="round"/>'
    + f'<ellipse cx="150" cy="220" rx="34" ry="12" fill="{GOLD}" stroke="{INK}" stroke-width="6"/>'
    + f'<circle cx="150" cy="204" r="14" fill="{SKIN}" stroke="{INK}" stroke-width="6"/>'
    + f'<circle cx="150" cy="204" r="22" fill="none" stroke="{GOLD}" stroke-width="5"/>'
))

def main():
    ASSETS.mkdir(parents=True, exist_ok=True)
    PREVIEW.parent.mkdir(parents=True, exist_ok=True)

    ordered = list(SYMBOLS.items())
    for sym_id, (label, svg_str) in ordered:
        doc = pymupdf.open("svg", svg_str.encode("utf-8"))
        pdf_bytes = doc.convert_to_pdf()
        folder = ASSETS / f"{sym_id}.imageset"
        folder.mkdir(parents=True, exist_ok=True)
        (folder / f"{sym_id}.pdf").write_bytes(pdf_bytes)
        (folder / "Contents.json").write_text(json.dumps({
            "images": [{"filename": f"{sym_id}.pdf", "idiom": "universal"}],
            "info": {"author": "xcode", "version": 1},
            "properties": {"preserves-vector-representation": True},
        }, indent=2) + "\n", encoding="utf-8")

    # Build contact sheet PNG at /workspace/original-symbols-preview/sheet.png
    cols = 6
    cw, ch = 160, 190
    rows = (len(ordered) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * cw, rows * ch), "#FFFFFF")
    draw = ImageDraw.Draw(sheet)
    for idx, (sym_id, (label, _)) in enumerate(ordered):
        r, c = divmod(idx, cols)
        x0, y0 = c * cw, r * ch
        pdf_path = ASSETS / f"{sym_id}.imageset" / f"{sym_id}.pdf"
        pdoc = pymupdf.open(pdf_path)
        pg = pdoc[0]
        sc = min(136 / pg.rect.width, 136 / pg.rect.height)
        pix = pg.get_pixmap(matrix=pymupdf.Matrix(sc, sc), alpha=True)
        im = Image.frombytes("RGBA", (pix.width, pix.height), pix.samples)
        sheet.paste(im, (x0 + (cw - pix.width) // 2, y0 + (152 - pix.height) // 2), im)
        draw.rectangle([x0, y0, x0 + cw - 1, y0 + ch - 1], outline="#CCCCCC")
        draw.text((x0 + 8, y0 + 158), label, fill="#1A1A1A")
        draw.text((x0 + 8, y0 + 173), f"original/{sym_id}", fill="#666666")

    sheet.save(PREVIEW)
    print(f"Built {len(ordered)} original symbols and saved {PREVIEW}")

if __name__ == "__main__":
    main()

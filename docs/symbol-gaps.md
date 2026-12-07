# Symbol coverage and gaps

For the Clinical Advisor to review.

**Sets used**
- Mulberry Symbols 3.6.1 ([https://mulberrysymbols.org](https://mulberrysymbols.org)), CC BY-SA 4.0. Mapping and files as before; licence in `Resources/Symbols/LICENSE-Mulberry.txt`.
- OpenMoji 17.0.0 ([https://openmoji.org](https://openmoji.org)), CC BY-SA 4.0. Official attribution (from [https://openmoji.org/faq/](https://openmoji.org/faq/)): “All emojis designed by OpenMoji – the open-source emoji and icon project. License: CC BY-SA 4.0.” Licence in `Resources/Symbols/LICENSE-OpenMoji.txt`. Graphics are converted from SVG to PDF unchanged in appearance.

The mapping lives in `Resources/Vocabulary/symbol-map.json` (each word has a `source` of `mulberry`, `openmoji` or `text`). Symbols are bundled as vector PDFs in `Resources/Assets.xcassets/mulberry/` and `Resources/Assets.xcassets/openmoji/`. Text-only words use a styled large-bold label on their Fitzgerald colour; they are deliberate, not missing art.

## Coverage, before and after OpenMoji

Before (Mulberry only):

| Set | Words | Exact | Good | Weak | None (text only) | Has a symbol |
|---|---|---|---|---|---|---|
| Core 36 | 36 | 21 | 0 | 2 | 13 | 23 |
| Fringe (starter list) | 51 | 26 | 9 | 7 | 9 | 42 |
| All | 87 | 47 | 9 | 9 | 22 | 65 |

After (Mulberry + OpenMoji):

| Set | Words | Exact | Good | Weak | None (styled text) | Has a symbol |
|---|---|---|---|---|---|---|
| Core 36 | 36 | 23 | 0 | 1 | 12 | 24 |
| Fringe (starter list) | 51 | 36 | 11 | 2 | 2 | 49 |
| All | 87 | 59 | 11 | 3 | 14 | 73 |

Of the 73 pictured words, 59 use Mulberry and 14 use OpenMoji. Quality levels: **exact** = same word or concept; **good** = right concept in a different form; **weak** = approximation, please review; **none** = styled text-only button.

## OpenMoji additions

Filled from the agreed gap list, judged visually against a contact sheet. Folded hands was not used for please or thank you, because it reads as prayer. Thumbs up/down were not used for yes/no, because thumbs up already means “good” on the core board.

| Word | OpenMoji file | Quality | Why |
|---|---|---|---|
| stop | `1F6D1.svg` (stop sign) | exact | Unambiguous stop sign. |
| yes | `2705.svg` (check mark button) | exact | Green tick. |
| no | `274C.svg` (cross mark) | exact | Red cross. |
| goodbye | `1F44B.svg` (waving hand) | exact | Wave / bye. |
| hurts | `1F915.svg` (face with head-bandage) | exact | Injury, hurt. |
| sorry | `1F647.svg` (person bowing) | exact | Apology / sorry gesture. |
| tired | `1F62B.svg` (tired face) | exact | Replaces weak Mulberry `yawn_,_to`. |
| sick | `1F912.svg` (face with thermometer) | exact | Replaces a thermometer object. |
| iPad | `E1CC.svg` (tablet, OpenMoji extras) | exact | A tablet computer. |
| friend | `1FAC2.svg` (people hugging) | good | Friendship / a hug; a little broader than “friend”. |
| finished | `1F3C1.svg` (chequered flag) | exact | Replaces a weak Mulberry doorway/arrow. |
| book | `1F4D6.svg` (open book) | exact | Replaces Mulberry “person reading”. |
| toy | `1F9F8.svg` (teddy bear) | good | A generic toy; replaces `toy_car`, which clashes with the word “car”. |
| hand | `270B.svg` (raised hand) | exact | Replaces Mulberry `right_hand` (two hands and an arrow). |

## Remaining styled text-only words

These have no clearly unambiguous picture in Mulberry or OpenMoji. The button shows the word in large bold type on its Fitzgerald colour, so the seat and the colour still carry the motor plan.

They are **v1.x Should-have** candidates for original symbols, drawn in a consistent style and released under CC BY-SA 4.0 (so they can be contributed back to Mulberry or OpenMoji if the authors want them).

**Core (12):** I, you, like, he, she, not, it, that, do, can, here, different.

- Pronouns (I, you, he, she, it, that): Mulberry has no pronoun set. OpenMoji “index pointing at the viewer” reads as a fist in this set, so it is not unambiguous for “you”. A “man” or “woman” glyph would mean a person, not the pronoun.
- like: no verb-of-liking symbol; thumbs up already means “good”.
- not: a prohibition sign would clash with “no”.
- do, can, here, different: no clear symbol (Mulberry “can” is a tin can).

**Fringe (2):** please, thank you.

- Folded hands was not used, because it reads as prayer.

## Weak matches kept for Clinical Advisor review

| Word | Folder | File | Why it stayed |
|---|---|---|---|
| all | core | Mulberry `every` | Closest quantity symbol; OpenMoji “100 points” is not “all”. |
| juice | food | Mulberry `orange_juice` | A glass and an orange. OpenMoji “beverage box” is also a specific drink, not clearly better. |
| biscuit | food | Mulberry `biscuit_chocolate_chip` | OpenMoji “cookie” is essentially the same picture. |

The “good” OpenMoji choices **friend** (hug) and **toy** (teddy) are also worth a look, as are the existing gendered Mulberry faces (happy, sad, angry, scared, sleep).

## Options for the remaining gaps
- Keep the styled text-only buttons (what the app does now).
- Commission original CC BY-SA 4.0 symbols in one consistent style, starting with the 12 core function words, then please and thank you.
- Do **not** substitute ARASAAC, PCS or other sets: their licences do not allow this app (see `docs/technical-plan.md`, section 4).
- Mappings can be changed in `symbol-map.json` and the asset catalog without touching Swift code.

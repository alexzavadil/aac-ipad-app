# Symbol coverage and gaps

For the Clinical Advisor to review. Source: Mulberry Symbols 3.6.1 (https://mulberrysymbols.org), licence CC BY-SA 4.0. The mapping lives in `Resources/Vocabulary/symbol-map.json`; symbols are bundled as vector PDFs in `Resources/Assets.xcassets/mulberry/`.

## Coverage

| Set | Words | Exact | Good | Weak | None (text only) | Has a symbol |
|---|---|---|---|---|---|---|
| Core 36 | 36 | 21 | 0 | 2 | 13 | 23 |
| Fringe (starter list) | 51 | 26 | 9 | 7 | 9 | 42 |
| All | 87 | 47 | 9 | 9 | 22 | 65 |

Quality levels: **exact** = same word or concept; **good** = right concept in a different form (gendered, verb form); **weak** = approximation; **none** = no Mulberry symbol, so the button shows text only (the word is still spoken and labelled for VoiceOver).

## Why the core board has gaps
Mulberry is a noun- and verb-heavy set and has almost no function-word symbols. Pronouns (I, you, he, she, it, that), negation (not), and words such as do, can, like, stop, here and different have no symbol. These are some of the most important core words, so this is the main finding for the Clinical Advisor.

## Missing (no symbol)

| Word | Folder | Mulberry file | Quality | Reason |
|---|---|---|---|---|
| I | core | (none) | none | Mulberry 'I' is the alphabet letter, not the pronoun |
| you | core | (none) | none | No pronoun symbols in Mulberry |
| like | core | (none) | none | No 'like' (verb of liking) symbol; 'desiring_*' faces mean wanting |
| he | core | (none) | none | No pronoun symbols; 'man_-_face' is an emotion face |
| she | core | (none) | none | No pronoun symbols; 'lady_-_face' is an emotion face |
| stop | core | (none) | none | No stop symbol (only 'backstop') |
| not | core | (none) | none | No negation symbol |
| it | core | (none) | none | Only IT-assistant (computing) symbols |
| that | core | (none) | none | No demonstrative symbols |
| do | core | (none) | none | No 'do' symbol |
| here | core | (none) | none | No 'here' symbol |
| can | core | (none) | none | Only 'can opener', 'tin can', 'watering can' (the noun) |
| different | core | (none) | none | No 'different' symbol |
| friend | people | (none) | none | No friend symbol |
| iPad | things | (none) | none | No tablet/iPad symbol (only 'touch_screen') |
| hurts | body | (none) | none | No generic 'hurts/pain' symbol; 'stomach_ache', 'headache', 'toothache', 'back_ache' are body-part specific |
| goodbye | social | (none) | none | No goodbye/wave symbol |
| please | social | (none) | none | No social-word symbol |
| thank you | social | (none) | none | No social-word symbol |
| sorry | social | (none) | none | No social-word symbol |
| yes | social | (none) | none | No yes symbol ('thumb'/'thumbs' are body-part symbols) |
| no | social | (none) | none | No no symbol ('no_class', 'no_smoking_sign' are different things) |

## Weak matches (please review)

| Word | Folder | Mulberry file | Quality | Reason |
|---|---|---|---|---|
| finished | core | `finish.svg` | weak | Shows an arrow entering a doorway/finish marker (Descriptive Direction); not obviously 'finished' or 'all done' |
| all | core | `every.svg` | weak | 'every' is the closest quantity symbol; no 'all'. 'whole' is another option |
| juice | food | `orange_juice.svg` | weak | Specific juice (orange); no generic juice symbol |
| biscuit | food | `biscuit_chocolate_chip.svg` | weak | Specific biscuit (choc chip); no generic biscuit |
| tired | feelings | `yawn_,_to.svg` | weak | Yawning, not 'tired' as such |
| sick | feelings | `thermometer.svg` | weak | Thermometer suggests illness/fever; no 'sick' symbol |
| book | things | `read_book_,_to.svg` | weak | Shows reading a book; there is no plain 'book' symbol |
| toy | things | `toy_car.svg` | weak | Specific toy; no generic toy |
| hand | body | `right_hand.svg` | weak | Specific hand (right); 'left_hand' also exists |

## Good matches with a caveat (gendered faces, verb forms)

| Word | Folder | Mulberry file | Quality | Reason |
|---|---|---|---|---|
| happy | feelings | `happy_lady.svg` | good | Gendered face; 'happy_man' also exists. Clinical Advisor may prefer a neutral face |
| sad | feelings | `sad_lady.svg` | good | Gendered face; 'sad_man' also exists |
| angry | feelings | `angry_lady.svg` | good | Gendered face; 'angry_man' also exists |
| scared | feelings | `afraid_lady.svg` | good | Gendered face; 'afraid_man' also exists |
| teacher | people | `teacher_1a.svg` | good | Person variants 1a/1b/2a/2b; pick one |
| home | places | `house.svg` | good | 'house' (building) used for 'home' |
| shops | places | `shop.svg` | good | Singular shop symbol |
| sleep | actions | `sleep_female_,_to.svg` | good | Gendered; 'sleep_male_,_to' also exists |
| tummy | body | `stomach.svg` | good | Body-part symbol; 'stomach_ache' is a separate symbol |

## Options for the gaps
- Keep text-only buttons for missing words (they are already colour-coded and spoken). This is what the app does now.
- Draw original symbols for the highest-value gaps (pronouns, not, stop, do, like, can, here, different, yes, no, please, thank you, sorry, goodbye) and release them under CC BY-SA 4.0 so they can be contributed back to Mulberry.
- Do **not** substitute ARASAAC, PCS or other sets: their licences do not allow this app (see `docs/technical-plan.md`, section 4).
- The 'weak' and 'good' choices can be changed in `symbol-map.json` and the asset catalog without touching Swift code.

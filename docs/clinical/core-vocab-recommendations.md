# Core vocabulary and symbol-gap recommendations (v1)

**Status: pending speech pathologist (SLP) review.** Alex has deferred SLP sign-off. Nothing in this file is a final clinical sign-off. Treat every layout, word, colour and default as a working recommendation for the build, to be revised after an AAC-experienced SLP reviews it.

- Date: 7 December 2026 (Australia/Melbourne)
- Audience: AAC Product Manager and the build team
- Also read: `docs/symbol-gaps.md`; [Clinical MVP Feature Recommendations](https://cursor.com/canvas/store-1d4b9efe-f5e2-4e73-a869-3e3706ecec01/beac3b77-12f9-4f09-8873-7190b257de4e); [AAC App v1: User Stories](https://cursor.com/canvas/store-1d4b9efe-f5e2-4e73-a869-3e3706ecec01/05336756-3699-4b2b-aacf-ea2e65e98e8f)
- Companion list: `docs/clinical/fringe-starter-list.csv`

---

## (a) Text-only core buttons, and OpenMoji

### Are text-only core buttons clinically acceptable for v1?

**Working recommendation (pending SLP review): yes, as a temporary v1 mitigation for low-iconicity function words, not as the long-term look of the home board.**

`docs/symbol-gaps.md` shows why the gaps cluster where they do: Mulberry is noun- and verb-heavy and has almost no pronoun, negation or function-word symbols. Several tempting filenames are wrong (the letter “I”, a tin can for “can”, IT-assistant for “it”). Do not use those misleading pictures.

Evidence that these words are hard to picture, and are often learned by position and modelling:

- ASHA’s Practice Portal treats **orthography (written words)** as a valid AAC symbol type, alongside drawings and photos. It also describes **iconicity**: many symbols are opaque (not guessable). High iconicity in practice often means showing a symbol **together with a written word**, which helps partners as well as users (ASHA cites Wilkinson and McIlvane, 2002). See https://www.asha.org/practice-portal/professional-issues/augmentative-and-alternative-communication/
- In ASHA’s core vocabulary approach, an initial set of words **often stays in the same location** to reduce memory and motor-planning load as the display grows. Core words may be symbols plus text, or (especially for people with literacy) text only.
- Official LAMP Words for Life material states that the communicator **does not have to understand the picture** and can rely on a consistent motor movement to produce the word, with no prerequisite picture-discrimination skills, and that early learning is helped by **consistent auditory feedback** on button selections. https://lampwflapp.com/features
- Thistle and Wilkinson (2018), *American Journal of Speech-Language Pathology*, found that preschoolers without disability located targets **faster by session five** when symbol locations stayed consistent, versus locations that changed. They caution that this still needs replication with children who use AAC. https://pubs.asha.org/doi/10.1044/2018_AJSLP-17-0129

**Risks for pre-literate beginners:** a bare printed word is a poor standalone cue if the child cannot yet read, and a board that mixes rich pictures with empty text cells can be harder for partners to scan. Text-only is therefore a stop-gap, not a claim that “the word is enough.”

**Mitigations for v1 (pending SLP review):**

1. Keep every word, including text-only cells, in a **fixed row and column** as the grid grows.
2. Use **modified Fitzgerald colour** on the cell background so word type is visible at a glance.
3. Always show a **large printed label** (and a VoiceOver label that is the word, not “button”).
4. Teach partners to **model** by pointing to the cell and speaking the word (ASHA’s augmented input / aided language modelling).
5. Do **not** substitute a misleading Mulberry image.
6. In **v1.x**, draw simple original glyphs for the highest-value gaps (pronouns, not, stop, do, like, can, here, different, yes, no, and the social words) and release them under CC BY-SA 4.0, ideally offered back to Mulberry as `docs/symbol-gaps.md` already suggests.

### OpenMoji licence and mixing styles

OpenMoji’s official FAQ (https://openmoji.org/faq/) states that OpenMoji is published under **CC BY-SA 4.0**. You may share and adapt it, including commercially, with:

- **Attribution** (suggested wording: “All emojis designed by OpenMoji – the open-source emoji and icon project. License: CC BY-SA 4.0”), and
- **ShareAlike** for adaptations (same CC BY-SA 4.0 licence).

That is legally compatible with Mulberry (also CC BY-SA 4.0) and with a free App Store app, **if** both sets are credited (the user stories already require this on the About screen).

**Clinical recommendation (pending SLP review): do not put OpenMoji on the core home board in v1.** Mixing a line-drawn AAC set with emoji-style icons on the same 36-word board reduces visual consistency and can make scanning harder. Emoji are also not designed as AAC pictograms (meanings, skin-tone variants, and “cute” vs age-neutral tone vary). Prefer text-only plus colour for v1 function-word gaps, then original Mulberry-like glyphs in v1.x. If the Product Manager still wants OpenMoji for a clearly depicted **fringe** object in v1, keep those icons out of the 36-word home grid and credit OpenMoji.

---

## (1) 36-word core layout (original 6×6)

### Licence for the word list, not for a copied board

Project Core’s Universal Core is a set of **36 words**. The official list is: all, can, different, do, finished, get, go, good, he, help, here, I, in, it, like, look, make, more, not, on, open, put, same, she, some, stop, that, turn, up, want, what, when, where, who, why, you. https://www.med.unc.edu/healthsciences/clds/universal-core-vocabulary/

Project Core’s communication-systems page licences the vocabulary under **CC BY-SA 4.0** (https://project-core.com/communication-systems/). The UNC CLDS page for the same list says **CC BY 4.0**. Those statements do not match. Until Project Core clarifies, **attribute the word list**, do **not** copy Project Core boards drawn in PCS, SymbolStix or Widgit, and treat share-alike as the safer assumption if you publish an adapted list.

Official 36-location board PDFs also appear in commercial or restricted packages (for example a PRC-Saltillo reprint that prohibits commercial use). **Do not copy those board layouts or artwork.**

The grid below is therefore an **original proposed arrangement** of the openly listed 36 words, organised left-to-right by modified Fitzgerald groups (people, verbs, then function/description, then questions). It is **not** Project Core’s official 36-location board. **Pending SLP review.**

Rows are numbered 1–6 from the top. Columns are numbered 1–6 from the left. The default home board in the user stories is 6×6. The 4×4 preset is the **top-left 4×4** (rows 1–4, columns 1–4). Positions never move.

### 6×6 home board (all 36 Universal Core words)

|  | Col 1 (yellow pronouns) | Col 2 (green verbs) | Col 3 (green verbs) | Col 4 (red / blue / grey) | Col 5 (blue descriptors / grey locatives) | Col 6 (purple questions + remaining verbs) |
|---|---|---|---|---|---|---|
| **Row 1** | I | want | stop | not | good | who |
| **Row 2** | you | go | do | more | same | where |
| **Row 3** | it | like | look | here | different | when |
| **Row 4** | that | help | finished | what | in | why |
| **Row 5** | he | get | put | some | on | can |
| **Row 6** | she | make | turn | all | up | open |

### Which 16 words show at 4×4, and where

The 16 words in rows 1–4, columns 1–4 (starred in spirit: they stay in these exact seats on 6×6 and 8×8):

|  | Col 1 | Col 2 | Col 3 | Col 4 |
|---|---|---|---|---|
| **Row 1** | I | want | stop | not |
| **Row 2** | you | go | do | more |
| **Row 3** | it | like | look | here |
| **Row 4** | that | help | finished | what |

This starter set is informed by Banajee, DiCarlo and Stricklin (2003) toddler core (I, want, it, that, go, you, what, more, help, finished / all done) plus Project Core’s early teaching examples GO, NOT and LIKE (https://project-core.com/communication-systems/), and by the need to request, refuse, comment, ask and get help from the first grid. Banajee et al., *Augmentative and Alternative Communication*, 19, 67–73: https://www.tandfonline.com/doi/abs/10.1080/0743461031000112034

Words that wait until 6×6: he, she, get, make, put, turn, some, all, good, same, different, in, on, up, who, where, when, why, can, open.

### What fills the extra 28 seats at 8×8

8×8 has 64 cells. The 36 core words stay in rows 1–6, columns 1–6. The **28 new seats** are columns 7–8 (all eight rows) plus rows 7–8 of columns 1–6. Folder buttons stay on a fixed edge or toolbar and **do not** take these seats (user story US-07 / US-08).

**Working fill (pending SLP review):** a “growth core” of high-frequency words from Banajee et al. (2003) and everyday Australian English that are *not* in the 36 (yes, no, my, me, and so on), plus social words that `docs/symbol-gaps.md` flagged as missing. These words stay on the home board so their motor plans remain stable.

|  | C1 | C2 | C3 | C4 | C5 | C6 | C7 (pink social / red negation) | C8 (grey function) |
|---|---|---|---|---|---|---|---|---|
| **R1** | I | want | stop | not | good | who | yes | and |
| **R2** | you | go | do | more | same | where | no | because |
| **R3** | it | like | look | here | different | when | please | to |
| **R4** | that | help | finished | what | in | why | thank you | for |
| **R5** | he | get | put | some | on | can | sorry | with |
| **R6** | she | make | turn | all | up | open | hello | this |
| **R7** | me | come | need | is | out | now | goodbye | they |
| **R8** | my | see | play | have | off | then | maybe | we |

In the table above, “they” and “we” are pronouns (yellow), not grey; implement colour by part of speech, not by column. “no” is red (negation), “yes” is pink (social).

These 28 are listed as `folder=core-growth` in the CSV.

---

## (2) Fringe folders and starter list

**Pending SLP review.** Proposed eight folders match user story US-07, with clothes kept under Home and toys under Activities (the Clinical MVP also mentioned Things, Time and Clothes as possible extras; those can be added later without moving core seats).

A **Church or community** folder is still an Alex + SLP decision and is **not** in the default list.

The starter list is in:

`docs/clinical/fringe-starter-list.csv`

Columns: `word,folder,part_of_speech,fitzgerald_colour,mulberry_likely`

- **285 unique words** (inside the requested 250–300): 36 core + 28 core-growth + 221 fringe.
- Australian English and vocabulary: mum, nanna, pop, kindy, biscuit, lolly, vegemite, ice-block, meat pie, sausage roll, footy, oval, chemist, tram, maths, jumper, tummy, plaster, and so on.
- `mulberry_likely` is `yes` / `no` / `unknown`. `no` and some `unknown` values for the first 87 words follow `docs/symbol-gaps.md` (including weak matches as `unknown`, and known missing words as `no`). Other flags were checked against official Mulberry 3.x SVG filenames from https://github.com/mulberrysymbols/mulberry-symbols (EN/), using exact or close names such as `mum_parent`. **Do not treat `yes` as a substitute for clinical review of weak or gendered images.**
- Personal photos should still be added in setup for real people and favourite things (US-13, US-16).

Folder counts in the CSV: core 36; core-growth 28; people 24; places 28; food and drink 39; feelings 23; activities 31; school 22; home 30; body and health 24.

---

## (3) Modified Fitzgerald colour map

**Pending SLP review.** Use **modified Fitzgerald**, not the Goossens, Crain and Elder system. The two systems disagree on almost every colour, and mixing them would undo the benefit of colour.

| Category | This app (recommended) | Modified Fitzgerald (PrAACtical AAC) | Thames Valley Children’s Centre “Fitzgerald Key” | Goossens, Crain and Elder (1992) |
|---|---|---|---|---|
| People / pronouns | Yellow | Yellow (pronouns) | Yellow | Orange (pronouns sit in “miscellaneous”) |
| Verbs | Green | Green | Green | **Pink** |
| Nouns | Orange | Orange | Orange | **Yellow** |
| Descriptors (adjectives and, for v1, adverbs) | Blue | Blue adjectives; brown adverbs | Blue (adjectives and adverbs together) | Blue |
| Social / polite words | **Pink** | Pink (prepositions and social words) | Pink/Purple (social lumped together) | Orange (with other miscellaneous) |
| Questions | **Purple** | Purple | (not split out; social is Pink/Purple) | Orange |
| Negation / emergency / “not”, “no” | **Red** | Red (important function, negation, emergency) | Not separately listed | Orange |
| Prepositions, determiners, other function words | Grey | Pink prepositions; grey determiners; white conjunctions | Black “miscellaneous” (articles, conjunctions, prepositions, time, colours, alphabet, numbers) | Green prepositions; orange miscellaneous |

Sources:

- Carole Zangari, “Communication Boards: Colorful Considerations,” PrAACtical AAC, 4 May 2013, which lists both conventions: https://praacticalaac.org/strategy/communication-boards-colorful-considerations/ and the companion PDF https://praacticalaac.org/wp-content/uploads/filebase/downloads/Colorful%20Connections.pdf
- Thames Valley Children’s Centre, Fitzgerald Key Colour Coding: https://www.tvcc.on.ca/resource/fitzgerald-key-colour-coding
- Goossens’, Crain and Elder (1992), *Engineering the Classroom Environment for Interactive Symbolic Communication*, as summarised by AAC Intervention (https://www.aacintervention.com/home/180009852/180009852/tips/2005/01jan2005/colorcoding.pdf). Verify against the book if needed; this brief does not treat that secondary PDF as a substitute for the original.

**Pink versus purple for social words — clear call:** use **pink for social words** (please, thank you, sorry, hello, goodbye, yes, maybe) and **purple for questions** (what, where, when, who, why). That follows the PrAACtical AAC modified Fitzgerald key. TVCC’s “Pink/Purple” for social is a combined bucket and would collide with question-word colour. User story US-09 already used purple for questions and grey for function words; this recommendation **adds pink for social and red for negation**, which is a small, documented refinement of US-09.

Do **not** use Goossens colours in this app (pink verbs, yellow nouns). If a local clinic already uses Goossens, an SLP may later request a theme, but v1 should ship one consistent map.

Colour the **cell background**, not the picture, so the symbol shape stays clear (a point made in the Goossens/AAC Intervention materials). Every cell still has a text label. Colour is an extra cue, not the only way to identify the word (US-09).

### Hex suggestions with dark text

Foreground text and symbols: **`#1A1A1A`**. These backgrounds were checked against WCAG 2.2 Success Criterion 1.4.3 Contrast (Minimum), which requires at least **4.5:1** for normal text: https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum

| Role | Hex | Contrast with `#1A1A1A` (approx.) |
|---|---|---|
| Yellow — people / pronouns | `#F6E59B` | 13.8:1 |
| Green — verbs | `#C5E6C9` | 12.9:1 |
| Orange — nouns | `#F8D0A8` | 12.1:1 |
| Blue — descriptors | `#C5D9F2` | 12.1:1 |
| Pink — social | `#F5C6D4` | 11.5:1 |
| Purple — questions | `#D9C8EC` | 11.1:1 |
| Grey — prepositions and other function words | `#D8D8D8` | 12.2:1 |
| Red — negation / emergency | `#F5B7B1` | 10.2:1 |

All of the pairs above also exceed the 7:1 enhanced (AAA) ratio. TVCC’s **black** miscellaneous colour is not recommended with dark text; grey is the accessible substitute. Re-check contrast if Dark Mode or a high-contrast theme is added (user stories place those in v1.x). Store the map in JSON so an SLP can change it without rewriting the grid (US-09).

---

## (4) Mulberry’s style for children, and OpenMoji on the home board

**Pending SLP review.**

Mulberry’s official site says the set is **“Adult oriented symbols”** because “most proprietary sets are designed for children.” https://mulberrysymbols.org/ For an age-neutral app that is mainly for beginning communicators (including children) but should still be usable as the person grows, that adult orientation is **acceptable, and is often a strength**, provided:

- an SLP reviews individual symbols (especially the **gendered faces** already flagged as “good, with a caveat” in `docs/symbol-gaps.md` — happy, sad, angry, scared, sleep);
- families can add **photos** of real people and favourite things;
- weak matches (finished, juice, biscuit, tired, sick, book, toy, hand) are reviewed or replaced rather than left as slightly wrong pictures.

**OpenMoji does not belong on the home board in v1** (see section (a)). A child-friendly look is better achieved with consistent Mulberry (or later original) glyphs, large type, colour, and personal photos, not by mixing emoji into the 36-word motor plan.

---

## (5) 4×4 / 6×6 / 8×8 versus the 12 / 24 / 36 / 48 reveal path

The Clinical MVP page recommended growing from **12, to 24, to 36, to about 48** visible cells, without moving words. The product decision (US-08) is **4×4 (16), 6×6 (36), and 8×8 (64)** hide-or-mask presets.

**These presets implement the same motor-plan rule (hide or mask, never reflow) if and only if 4×4 is the top-left of 6×6, and 6×6 is the top-left of 8×8.** The layout in section (1) is built that way.

They do **not** match the 12 / 24 / 36 / 48 **counts**:

| MVP path | Product preset | Cell count |
|---|---|---|
| 12 | (none) | — |
| 24 | (none) | — |
| 36 | 6×6 | 36 (good match) |
| ~48 | 8×8 | 64 (28 extra seats, not 12) |

**Working recommendation (pending SLP review):**

- Ship v1 with 4×4 / 6×6 / 8×8 as already decided, using the 16-word 4×4 starter above (four more words than the old “12,” still a small beginner grid).
- Accept that there is **no 24-cell step** in v1. The jump from 16 to 36 is larger than 12 to 24 to 36. Partners will need modelling support at that jump.
- If an intermediate step is added later, a natural hide-mask on this same geometry is **rows 1–4, columns 1–6 (a 4×6 = 24)**, which would sit between 4×4 and 6×6 without moving any word. A later “about 48” could be 6×8 (48) instead of jumping straight to 64.
- Do not add a separate reshuffled 12- or 24-cell board.

---

## (6) Speak-on-select default

User story US-02 turns **speak-on-select on by default** because the audience is beginning communicators, and still provides a full-message Speak control (US-03) and a setting to turn speak-on-select off.

**Working recommendation (pending SLP review): keep speak-on-select ON by default, with Speak-the-message always available, and an easy off switch behind the edit lock.**

Support for immediate word-level speech:

- LAMP Words for Life’s official features page says acquisition of early skills can be enhanced with **consistent auditory feedback to button selections**, and that learners pair a motor movement with the sound it produces. https://lampwflapp.com/features
- The Center for AAC and Autism describes auditory signals as extra sensory input that can support learning, including exploration when a partner is not there. https://www.aacandautism.com/lamp/components
- AAC user Lance McLemore (PRC-Saltillo AAC Language Lab, 2020) describes keeping speech on at the word level so partners are less likely to talk over composition, and so he can hear each word and make fewer mistakes: https://aaclanguagelab.com/articles/speech_settings?mode=view

**Concerns:**

- The same Language Lab article notes that some listeners find word-by-word speech hard to follow or annoying. Fluent users, or noisy classrooms, may prefer to compose in silence and speak once.
- If a new tap **cuts off** the previous utterance (US-02), tapping Speak for the full sentence and then accidentally hitting a cell could truncate the message. Consider a “don’t interrupt a full-message Speak” behaviour (LAMP Words for Life documents a “Prevent Interruption” setting in its user guide).
- Partners may treat the first spoken word as the whole message. Modelling guidance should say: wait, watch the message bar, and listen for Speak.

**Recommended v1 defaults (pending SLP review):**

- Speak-on-select: **on**
- Speak full message: **available** on a dedicated control
- Speak-on-select setting: **off is allowed**, persisted, behind the edit lock
- Default rate: slightly slower than a conversational system default, to help modelling (US-06); exact value for the SLP to confirm
- Default voice: installed Australian English system voice (Karen or Lee if present), as in the user stories

---

## Exclusions already in force

- Do not fill gaps with ARASAAC, PCS, SymbolStix, Widgit or other non-cleared sets (`docs/symbol-gaps.md` and the Clinical MVP page).
- Do not copy LAMP, Unity, Gateway, WordPower, Crescendo or Project Core board artwork.
- Do not claim the app provides therapy, or supports facilitated communication or the Rapid Prompting Method.

---

## What still needs a person

1. An AAC-experienced **SLP** reviews this layout, the 16-word starter, the 28 growth-core words, the CSV, colours, and defaults, then signs or amends them.
2. **Alex** still decides the working name, audience wording, branding, and whether an optional Church or community folder is offered (off by default).
3. A lawyer should already be reviewing Mulberry (and OpenMoji, if used) attribution and ShareAlike before App Store release — that is unchanged from the Clinical MVP page.

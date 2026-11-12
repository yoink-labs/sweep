# Sweep — design system

> A cyanotype survey of the phone's interior.

Sweep is not a dashboard of rounded glass cards. It is a **technical plate**:
Prussian-blue ink, bone paper, a survey grid, hairlines, measurements, and one
warm signal where something leaves. The interface should feel drawn, measured
and calm — never alarmed, never cute, never another mint-gradient cleaner.

Reference points are drafting sheets, cyanotype prints, darkroom contact sheets
and field instruments. The inspiration screenshots from the brief are only a
bar for polish; none of their surfaces, colours or shapes are copied.

## Principles

1. **The drawing is the interface.** A ruler, a ledger, a figure caption or a
   dimension line carries information. Decoration that carries none is removed.
2. **Paper and ink, not gloss.** Flat fills and 0.75 pt hairlines. No material
   blur, no glass cards, no drop shadows on surfaces. Depth comes from the grid,
   the ink wash and the 3D plate.
3. **Two voices, one measurement voice.** New York serif says the human thing.
   SF Mono says the number. SF Pro carries body copy and controls. Rounded type
   is not used.
4. **One warm colour, used once.** Vermilion is delete, risk and the sweep's
   head. Cyan is the instrument light. Nothing else competes.
5. **Honest numbers.** Every figure is read from the device or says it is
   unknown. No invented savings, counts, ratings or scare copy.
6. **Let the space breathe.** Generous margins, one idea per plate, and air
   around the 3D object. The opposite of a density-first utility app.

## Colour

| Token | Hex | Use |
| --- | --- | --- |
| `ink` | `#061420` | Base ink, footers, button text on paper |
| `inkDeep` | `#030A12` | Vignette, deepest shadow |
| `blue` | `#0B2A40` | Raised ink, screen readouts |
| `blueLift` | `#113A55` | Hover/raised plates (rare) |
| `paper` | `#EFE6D3` | Headlines, primary text, primary button fill |
| `paperDim` | `#EFE6D3` 68% | Body copy |
| `paperFaint` | `#EFE6D3` 44% | Annotations, units, secondary detail |
| `cyan` | `#9BE8FF` | Instrument light, live values, emphasis |
| `cyanDeep` | `#2E9FC4` | Secondary cyan, similar-photo category |
| `amber` | `#FFC46B` | Warm category spot (screenshots, videos), completion |
| `vermilion` | `#FF5C3A` | Delete, the sweep head, warning rule |
| `hairline` | `#EFE6D3` 17% | Plate borders, section rules |
| `hairlineSoft` | `#EFE6D3` 9% | Row separators |

Never put body text in `paperFaint`. Never fill a large surface with cyan.
Never introduce a fourth hue without updating this table.

## Type

| Role | Face | Size / style | Notes |
| --- | --- | --- | --- |
| Display | New York (`.serif`) | 40–46 pt, regular, tracking −0.5 | One per screen, left aligned |
| Section title | New York | `.title2` | "What is on this iPhone." |
| Row title | New York | `.body` | Ledger rows, settings rows |
| Number | SF Mono | `.largeTitle`–56 pt, medium, tabular | The measurement voice |
| Unit | SF Mono | `.title3`, 44% paper | Beside the number |
| Annotation | SF Mono | `.caption2`, tracking 1.3, uppercase | Short labels only ("FIG. 01", "TOTAL") |
| Body | SF Pro | `.callout` / `.body`, 4 pt line spacing | 60–75 characters per line |
| Control | SF Pro | `.headline` semibold | Button labels |

Annotation is uppercase because it is drafting lettering, and it is never used
for a sentence. All sizes scale with Dynamic Type; numbers use `@ScaledMetric`.

## Space, shape, motion

- Spacing: 4, 8, 12, 16, 20, 24, 32, 40, 56, 72. Page margin 20 pt.
- Radii: plates **3 pt**, tags 2 pt, nothing else. No capsules except the system
  tab bar. Buttons are rectangles.
- Grid: 32 pt survey grid at 3.2% paper, heavier every fourth line at 5.8%.
- Grain: one generated 220 × 220 tile at 50% soft-light, so ink is never flat.
- Motion: `press` 0.26/0.72, `snap` 0.34/0.84, `settle` 0.62/0.86, `glide`
  0.42 ease. No bouncing loops, no attention-seeking pulses. Every loop stops
  under Reduce Motion.

## Components

- **Plate** — hairline rectangle, near-square corners, optional drafting corner
  ticks. The only panel primitive.
- **SectionBar** — mono label left, optional value right, hairline under.
- **Readout** — large mono number, small unit, annotation caption.
- **RulerBar** — used band + 40 ticks + a vermilion boundary marker. It is a
  measuring rule, not a progress pill; it has a spoken value.
- **LedgerRow** — index, serif title, mono value, hairline. Used for library
  counts, storage rows and settings.
- **SweepButton** — paper fill with ink lettering for the primary action; a
  hairline outline for secondary; a vermilion outline for destructive. Label on
  the left, detail + arrow on the right. 54 pt tall.
- **PageRail** — registration mark, "Sweep", a rule, the page name, optional
  square tool button.
- **Tag** — 2 pt rectangle, mono uppercase, unused as a button.
- **SurveyReticle** — two hairline circles, crosshair and bearing ticks behind
  the 3D object. Decorative, hidden from accessibility.
- **DraftingCorners** — four L marks on the hero plate.

## Screen composition

### Home / survey

```
rail
serif headline + body
[compact]  full-bleed hero plate
           primary action
           storage section
           library ledger
           free promise
[wide]     left: headline, storage, library, promise
           right: hero plate, primary action
```

The hero is the only full-bleed element on compact. Its caption row sits above
the frame, never on top of it. The storage rule and the ledger carry the data.

### Onboarding

Three plates, each a figure sheet: a line drawing, a serif claim, a paragraph,
a page rule, and one bone action. The footer is pinned on compact (pager +
action) and lives in the copy column on wide. Opening the device turns the
sheet into two panes; it never restarts the flow. "Skip" becomes "Not now" on
the permission page.

### Clean / survey inventory

Section bar, serif inventory title, ledger, then a grid of category plates
(index, serif name, mono count, sentence-case caption). No cards, no icons in
coloured blobs.

### Settings / spec sheet

Sections separated by 32 pt: storage (readout + rule + ledger), privacy row,
about, then debug-only tools. Native alerts and sheets are left native.

### Sheets

Permission and privacy sheets use the same ink, serif titles, ledger rows and
mono annotations. Presentation background is the blueprint, never a white sheet.

## The 3D plate

`PhoneHeroView` is SceneKit, built from primitives:

- a dark glass chassis with a luminous cyan rim, shaped like the device the app
  is running on,
- a screen texture drawn from the real free-space reading,
- three cyanotype landscape prints floating on thin leader lines,
- cyan key light, a weak warm rim, and bloom kept low.

**It is the phone in your hand.** `DeviceProfile` resolves the active display's
long/short aspect (never a table of device sizes), the foldable's open/closed
state, and the machine identifier when it is one we know:

| Device | Chassis | Cutout | Caption |
| --- | --- | --- | --- |
| iPhone slab | 2.0–2.2 : 1 tall | Dynamic Island, or a notch on iPhone 11–14 / SE without one | the real name when known, otherwise "this iPhone" |
| iPhone Duo, open | 1.42 : 1 in the display's orientation — landscape when open wide, portrait when held tall | none (under-display camera) | "iPhone Duo, open" |
| iPhone Duo, cover | 1.45 : 1, narrow | corner camera punch-hole | "iPhone Duo, cover" |

The open Duo follows the display's orientation. In landscape the chassis is
wider than tall, the fold runs vertically down the centre, the rim breaks at the
top and bottom centre, and the prints lift off the top and bottom edges. Held
tall, the chassis is portrait, the fold runs horizontally, the rim breaks at the
left and right centre, and the prints sit beside it. The closed cover is a
narrow portrait slab with its corner camera. The shape is a heuristic, not a
device table: an unknown future phone still gets the right proportions, and an
unknown name stays honest.

Idle motion is a slow sway and print bob. Reduce Motion freezes the rig on a
composed frame. Tapping the plate pulses the prints and gives a light haptic.
The view never carries essential text alone; the same values exist in the ledger
below.

The full draw-on intro plays **once**. A fold or an open-Duo rotation re-forms
the current plate with a 0.26 s fade/scale instead of replaying the intro, and
Reduce Motion shows the final state immediately. A slab rotating in the hand
keeps the same hero identity, so nothing is rebuilt at all.

## Copy

- Plain, specific, active. "Open the survey", not "Get started".
- No scare tactics. No "storage critical", no fake counts, no invented savings.
- Free is the differentiator, said once per surface at most: "Free, not
  freemium."
- Deletion copy names the system confirmation and the 30-day Recently Deleted
  window.
- The words on screen are part of the drawing: annotations are measurements,
  not eyebrows.

## iPhone Duo

- Compact width = one plate column. Regular width = two panes, split around the
  fold by the page gap.
- Wide: hero and action on the right, words and numbers on the left. Tall inner
  portrait: one column, action pinned to the bottom (the flat half in laptop).
- Cover: the compact layout, with the system's vertical tab bar on the trailing
  edge.
- Nothing interactive is placed in the fold; only illustration may cross it.
- State lives in `AppModel`, not in layout-scoped state, so opening the device
  never resets the flow.
- No device-size tables and no `UIScreen.main`. The only breakpoint is a
  content-driven 700 pt two-pane threshold from the available width.

## Anti-patterns (do not reintroduce)

- Rounded glass cards with drop shadows.
- Mint-to-violet gradient pills; mint as a default accent.
- SF Rounded for headlines.
- Centred marketing copy on a utility screen.
- Emoji, fake ratings, fake storage alerts, countdowns.
- All-caps body text.
- A fourth colour.
- Decorative numbers ("01 / 02 / 03") where the content is not a sequence.

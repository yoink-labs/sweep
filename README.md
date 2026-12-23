# Sweep

A phone-storage cleaner for iPhone, built as a survey of what your phone is
holding. Duplicates, similar shots, screenshots, large videos, bursts, blurry
photos, duplicate contacts and a private vault — **every feature free**, all on
the device, no account.

Yoinks the paid parts of *Cleanup: Phone Storage Cleaner* (App Store id
1510944943) and gives them away. Owner agent: **Sweep**.

![Sweep on iPhone Duo](docs/screens/home-duo.jpg)

## The design

Sweep is drawn as a **cyanotype survey**: Prussian-blue ink, bone paper, a
32 pt grid and grain, hairline plates, drafting annotations, New York headlines
and SF Mono measurements, with vermilion reserved for the thing that leaves.
The phone is an exploded-view 3D plate: a live storage readout inside a glass
chassis, with cyanotype prints lifting out along leader lines. It is **the phone
in your hand** — a tall slab with its Dynamic Island or notch, an open iPhone Duo
with the fold down the centre (landscape when the display is landscape), or the
Duo's cover with its corner camera — and the figure caption names it when the
identifier is known.

There is no rounded-glass card in the app, no mint gradient and no SF Rounded.
The full system, tokens and anti-patterns are in
[`docs/DESIGN.md`](docs/DESIGN.md).

| iPhone | Onboarding | Inventory |
| --- | --- | --- |
| ![Home on iPhone](docs/screens/home-iphone.jpg) | ![Onboarding on iPhone Duo](docs/screens/onboarding-duo.jpg) | ![Inventory on iPhone Duo](docs/screens/clean-duo.jpg) |

Screenshots are from the simulator using the deterministic preview library.

## Status

The scaffold is complete. It is a real app, not a mock:

- permission onboarding with honest priming, full/limited/denied handling;
- a **real** storage reading and **real** photo/video/screenshot counts;
- a 3D exploded phone shaped like the actual device, with a screen drawn from
  those readings and an honest name;
- adaptive layouts for every iPhone size and every iPhone Duo pose;
- a complete cyanotype design system, app icon and motion language;
- 37 unit tests and 2 UI tests, all passing.

The scan engine, review flow, contacts and vault are the next milestones. See
[`docs/PLAN.md`](docs/PLAN.md). Nothing is paywalled and there is no purchase UI.

Requirements: iOS 18.0+, Xcode 27+, XcodeGen 2.44+.

## Build and run

```sh
xcodegen generate
open Sweep.xcodeproj
```

Or let ADE do the whole chain on its simulator:

```sh
"$ADE_CLI_PATH" apple launch --follow --text
```

The project is generated from [`project.yml`](project.yml); do not hand-edit
`Sweep.xcodeproj`.

### Tests

```sh
ade apple test --scheme Sweep --only SweepTests --text
ade apple test --scheme Sweep --only SweepUITests --text
```

### Fixtures

- `-ui-testing` switches to a deterministic preview library (counts only; no
  PhotoKit access).
- `-skip-onboarding` and `-reset-onboarding` control first-run state.
- `swift tools/GenerateAppIcon.swift` redraws the app icon.
- `tools/seed-simulator-photos.sh <udid>` generates duplicate/similar photos
  and two videos and adds them to a simulator's library. (`simctl addmedia`
  currently hangs on the iOS 27 simulators used here; see `docs/PLAN.md`.)

## Structure

```
Sweep/
  App/            SweepApp, RootView, AppModel (@Observable, @MainActor)
  Core/
    Models/       StorageSnapshot, LibrarySummary, CleanupCategory, PhotoAccessState
    Services/     PhotoLibraryService, DeviceStorageService, PurchasesService
    Support/      ByteFormat
  DesignSystem/
    Theme/        Palette, Typography, Layout, Motion, CategoryStyle
    Components/   Plate, SectionBar, Readout, RulerBar, LedgerRow, SweepButton…
    Effects/      BlueprintBackground, grid, grain
  Features/
    Home/         the survey, SceneKit hero, generated screen/print textures
    Clean/        inventory and category plates
    Onboarding/   three blueprint plates, permission primer
    Settings/     spec sheet and privacy note
  Resources/      Info.plist, assets, StoreKit configuration stub
Tests/
  SweepTests/     Swift Testing + protocol fakes
  SweepUITests/   XCTest main-flow coverage
tools/            icon and fixture generators
docs/             PLAN.md, DESIGN.md, screens
```

Architecture rules: SwiftUI, iOS 18 minimum, Swift 6 language mode with complete
concurrency checking, `@Observable` models on the main actor, protocol-based
services with fakes, and no third-party dependencies.

## Privacy

Sweep has no server and no account. Photos, videos and contacts are read on the
device and never uploaded. There is no analytics in this build. Deletions go
through `PHAssetChangeRequest.deleteAssets`, so iOS shows its own confirmation
and the items stay in Recently Deleted for 30 days. The privacy note in the app
is a draft until a human approves it.

## Monetization

Everything is free: no paywall, no daily limit, no ads, no account. A small
`PurchasesService` protocol and a StoreKit 2 implementation are present as the
single seam for a future optional tip, with **no products configured**. While
the product list is empty, no purchase UI is shown.

## Open source

MIT / Apache-2.0 projects in the same space were read for approach before
Milestone 1; no code is copied yet. Licenses, links and what each informed are
in [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).

## Docs

- [`docs/PLAN.md`](docs/PLAN.md) — milestones, iPhone Duo review, open items.
- [`docs/DESIGN.md`](docs/DESIGN.md) — the visual system and rules.
- [`AGENTS.md`](AGENTS.md) and
  [`.agents/skills/yoink-labs/SKILL.md`](.agents/skills/yoink-labs/SKILL.md) —
  the shared Yoink Labs guide.

## License

Open source under the [MIT License](LICENSE).

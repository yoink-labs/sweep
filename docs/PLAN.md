# Sweep — plan

A phone-storage cleaner for iPhone. Everything on-device, every feature free,
and a design that does not look like the other twelve clones in the category.

Owner agent: **Sweep**. Human owner: arul. Read the shared guide in
[`.agents/skills/yoink-labs/SKILL.md`](../.agents/skills/yoink-labs/SKILL.md)
and [`AGENTS.md`](../AGENTS.md) first.

## Status

| | |
| --- | --- |
| Scaffold | **Done** — [PR #1](https://github.com/yoink-labs/sweep/pull/1), awaiting review |
| Device-aware hero | **Done** — stacked PR #2 (open), based on #1 |
| Current milestone | Milestone 1 — photo scan, duplicate/similar groups, review and delete |
| Next branch | `feat/m1-scan` (stacked on `feat/scaffold`) |
| Builds | iOS 27.0 and 27.1 simulators, iPhone 17 + iPhone Duo |
| Tests | 37 unit tests, 2 UI tests, all passing |
| Free-tier cost | £0 — no backend, no paid API, no analytics in this build |

## Milestones

### 1. Photo library scan, duplicate/similar grouping, review and delete

Delivered in the UI sweep (`feat/ui-sweep`), working against a real PhotoKit
library in the simulator.

- [x] Scan engine: PhotoKit fetch off the main actor, measured file sizes,
      256 px local-only thumbnails, cancellable, progress by stage.
      *Not yet:* resumable across launches, background task.
- [x] Exact duplicates: same pixel size + dHash within 2 bits **and** identical
      byte size (or capture time when PhotoKit gives no size). Look-alikes
      never count as copies; that rule exists because the first version
      called similar shots "duplicates" and preselected them.
- [x] Similar groups: dHash distance within a 120 s window, union-find.
      *Not yet:* `VNGenerateImageFeaturePrintRequest` refinement.
- [x] Best pick: favourite, edited, sharpness, resolution, size, earliest.
      Person can change the keeper; marking the keeper re-picks instead of
      emptying the group.
- [x] Bursts (camera/user pick kept), screenshots, videos by size, blurry
      (Laplacian variance, centre-cropped; never preselected).
- [x] Review: list-detail on the open Duo, stack elsewhere, group cards with
      keep badges, context-menu previews, one-by-one swipe review with undo.
- [x] Delete only through `PHAssetChangeRequest.deleteAssets`; cancelled
      prompt changes nothing and says so. Verified against the real iOS
      prompt on the iPhone 17 simulator (Delete and Don't Allow).
- [x] The receipt counts only assets that actually left the library; if
      none did, there is no completion screen.
- [x] A batch never removes every member of a duplicate/similar/burst group:
      the keeper is held back and the person is told, before and after.
- [x] Completion with the measured bytes, honest Recently Deleted copy,
      confetti and haptic (skipped under Reduce Motion).
- [x] The 3D hero shows scan progress, then the found size.
- [x] Unit tests with fixture images (grouping, blur, best pick, scan model).
- [x] Library changes in Photos prune the results (no ghost tiles).

### Next task (before M2)

- [ ] **Vision refinement for similar shots.** Confirm dHash/time-window
      candidates with `VNGenerateImageFeaturePrintRequest` distances; prints
      only for photos with a neighbour, dHash fallback on failure, cached by
      local identifier. Fixture tests for pairs dHash gets wrong. See the
      TODO in `Sweep/Core/Scan/Grouping.swift`.

### 2. Phone Health and more categories

- [ ] Health dashboard: a real gauge, storage rule and category breakdown.
- [x] Screenshots, large videos, bursts, blurry photos (in M1).
- [ ] Screen recordings (no public PhotoKit subtype; needs a heuristic).
- [ ] Widget-ready snapshots (no widget extension yet).

### 3. Video compression and Live Photo to still

- [ ] `AVAssetExportSession` / `AVAssetWriter` compression with a real size
      preview, save a compressed copy, then offer to delete the original.
- [ ] Live Photo to still, including bulk conversion.

### 4. Contacts merge and private vault

- [ ] Duplicate contacts with a merge preview, via Contacts.
- [ ] Vault: LocalAuthentication + CryptoKit AES-GCM, key in Keychain,
      `.completeFileProtection`, app container only.

### 5. Polish and shipping

- [ ] Widgets.
- [ ] iPhone Duo polish pass: hinge-driven moment if it earns its place,
      Split View and PiP QA.
- [ ] Accessibility audit at accessibility type sizes, VoiceOver and Reduce
      Motion.
- [ ] App Store screenshots across iPhone sizes and Duo poses, preview video,
      featuring nomination.
- [ ] Privacy note and terms reviewed by a human.

## Scaffold delivered

- [x] XcodeGen `project.yml`; app, unit-test and UI-test targets; iOS 18.0
      minimum; Swift 6 language mode with complete concurrency checking; team
      `64PUT29XZ8`.
- [x] Bundle id `com.yoinklabs.sweep`; portrait and landscape on every iPhone;
      no iPad target.
- [x] Honest `Info.plist` strings for photo read, photo add, contacts and Face ID.
- [x] Feature folders: `App/`, `Core/{Models,Services,Support}/`,
      `DesignSystem/{Theme,Components,Effects}/`, `Features/{Home,Clean,Onboarding,Settings}/`.
- [x] Cyanotype design system: palette, type, spacing, radii, motion, grid and
      grain background, plates, rulers, readouts, ledger rows, buttons.
- [x] Exploded-view 3D phone in SceneKit with a live readout screen, cyanotype
      prints lifting out and leader lines. Reduce Motion is honoured.
- [x] The hero is the phone you are using: `DeviceProfile` shapes the chassis
      from the active display, adds the Dynamic Island / notch / Duo corner
      camera, names the device in the figure caption, and keeps unknown models
      as "this iPhone". An open Duo is drawn in the display's orientation — wide
      with a vertical fold when open landscape, portrait with a horizontal fold
      when held tall. The one-time intro does not replay on a fold or rotation;
      the plate re-forms in 0.26 s, and Reduce Motion skips both.
- [x] Responsive layouts: compact, two-column wide, short-wide landscape,
      Duo cover, Duo open, book, laptop, inner portrait. Verified in screenshots.
- [x] Onboarding: three blueprint plates, a pinned footer on compact, a two-pane
      layout on wide, permission priming immediately before the system prompt,
      and a "not now" exit on every page.
- [x] Permission states handled: not determined, authorized, limited, denied and
      restricted, with the limited-library picker and Settings fallback.
- [x] Real device storage reading, real library counts, no invented numbers.
- [x] Live library counts: `PhotoLibraryService` observes `PHPhotoLibrary`
      changes (including the limited-library picker) and the model refreshes on
      the main actor. The three PhotoKit fetches run in a detached task, so a
      50k-item library cannot hitch launch or resume.
- [x] The 3D screen carries only the gauge and the free reading; no
      arm's-length captions.
- [x] `PurchasesService` + StoreKit 2 implementation with **no products**, and
      `Resources/Sweep.storekit` with no products. Nothing is paywalled and no
      purchase UI appears while the product list is empty.
- [x] App icon generated from `tools/GenerateAppIcon.swift`.
- [x] Sample library generator + seeding script in `tools/`.
- [x] 37 unit tests (byte formatting, storage maths, library summary, device
      profiles and orientations, app model including the change-observer refresh
      path, purchases hook) and 2 UI tests (onboarding → every tab; returning
      user → survey).
- [x] `docs/DESIGN.md`, this plan, `THIRD_PARTY_NOTICES.md`.

## iPhone Duo design review

Reviewed against the ten questions in `iphone-duo-design-review` before opening
the scaffold PR.

| Question | Result |
| --- | --- |
| Anything interactive in the fold? | No. In book pose the two columns split on the fold; in laptop pose the CTA is in the lower (flat) region. Only the hero illustration crosses the fold, and it is non-interactive media. |
| Function or hierarchy missing in a pose? | No. The same three destinations and the same actions exist in every pose. |
| Fixed widths or device breakpoints? | No device tables. The only breakpoint is a content-driven 700 pt two-column threshold from the available width, which also handles Split View. |
| Toolbar items map to the side region? | No custom toolbars are used; the few tool buttons are content rails with square buttons, outside the system bar. Native bars are used where they exist. |
| Does the inner display do more than stretch? | Yes: a real two-pane plate on wide, and a pinned action footer on tall inner portrait; the art sheet and the copy become separate panes. |
| Safe area handling | Padding/safe-area based, no symmetric inset arithmetic, backgrounds bleed, foreground stays inside. |
| Split View on both sides / PiP | **Not verified** — no Split View run in this environment. Listed under open items. |
| Reimplemented fold avoidance? | No. System containers and presentations do it; the custom layout leaves the fold gap itself. |
| Controls near their content? | Yes: refresh sits on each page rail; the CTA lives in the same pane as the hero on wide. |
| State survives opening/closing? | Yes. App state is in `AppModel`; the onboarding page index lives in the view and survived a recorded fold. |

Other notes:

- **SDK tier:** built with Xcode 27.2 / iOS 27.1 SDK, deployment target iOS 18.
  The app gets the 27.1 tier on iPhone Duo (full display, system vertical bars)
  when run on the 27.1 runtime.
- **Hinge API:** deliberately not used yet. Layout adapts from size and width;
  the hinge is for effects, and none has earned its place yet. Revisit in the
  Milestone 5 polish pass.
- **Vertical bars:** confirmed on the cover and inner landscape (Home / Clean /
  Settings stack vertically on the trailing edge); inner portrait keeps the
  horizontal tab bar, as the platform specifies.
- **No `UIScreen.main`, no orientation branches, no size cached at launch.**

## Accessibility

- All copy uses Dynamic Type text styles; large numbers use `@ScaledMetric`.
- VoiceOver: the hero has a spoken summary, rulers have spoken values, ledger
  rows combine their label, every icon-only control has a label.
- Reduce Motion: the SceneKit rig freezes, onboarding draw-on animations jump to
  the end, and no looping motion remains.
- Contrast: bone on ink is about 15:1; the faint annotation colour is reserved
  for small labels. Destructive is vermilion, never mint.
- Tap targets are at least 44 pt.

## Open items and known issues

- The accessibility tree and coordinate taps were unavailable on the lane's
  Duo simulator during the UI sweep; UI tests (XCUITest) still ran there in
  all three poses. Taps worked on the iPhone 17 extra device.

- **Seeding now works from inside the app** (Debug only): Settings → Developer
  → *Add sample photos*, or launch with `-seed-library`. It writes copies,
  similar runs, soft photos, Exif-marked screenshots and three videos through
  PhotoKit, so the real scan has something real to find. Debug launch flags
  `-auto-scan`, `-tab review`, `-category <name>` stage proof.
- Previously: **`simctl addmedia` hangs** on the iOS 27.0 / 27.1 simulators used here (both
  the Duo and an iPhone 17, before and after a reboot). The generator and the
  seeding script are ready (`tools/seed-simulator-photos.sh`), but the library
  could not be seeded. Proof screenshots use the deterministic preview library
  (`-ui-testing`); the storage numbers in them are real device readings. This
  needs a machine where `addmedia` works, or a different runtime.
- **Split View, Picture-in-Picture and a physical iPhone Duo** were not
  exercised. The sizing logic is width-driven and should adapt; verify before
  shipping.
- **Scan engine note** in the Clean screen is temporary and is replaced by
  Milestone 1.
- The Home screen's storage section can start under the floating tab bar at
  launch on the smallest phone; it is scrollable content. Revisit in the M5
  polish pass.
- The privacy note is a draft until a human approves it.

## Needs arul

- [ ] Review and approve the cyanotype / survey design direction (serif
      headlines, mono measurements, bone on Prussian ink, vermilion signal)
      before Milestone 1 builds more screens on it.
- [ ] Apple Developer / App Store Connect: create or confirm the app record for
      `com.yoinklabs.sweep` when a TestFlight build is wanted. Nothing here needs
      the portal to build or test in the simulator.
- [ ] Decide whether the optional tip jar is wanted. No products are wired.
- [ ] A physical iPhone Duo for pose and hinge QA (simulator-only today).
- [ ] On a real device with a passcode: open Photos → Recently Deleted after a
      Sweep delete and confirm the items are there. iOS 27 locks that album
      behind the passcode, which the simulator cannot satisfy.
- [ ] Approve the privacy note before release.

## Open source research

Before Milestone 1, these MIT/Apache projects were read for approach (not code):
`iphone-cleaner`, `photoswipe-ios`, `tidybyte`, `TwinPixCleaner`,
`Twinalyzer`. See [`THIRD_PARTY_NOTICES.md`](../THIRD_PARTY_NOTICES.md) for
licenses and what each informed. No GPL/AGPL code was found in the relevant
set and none is used.

## Verification

```sh
# Project generation
xcodegen generate

# Build (simulator)
xcodebuild -project Sweep.xcodeproj -scheme Sweep \
  -destination 'platform=iOS Simulator,name=iPhone 17' build

# Unit tests
ade apple test --scheme Sweep --only SweepTests --text

# UI tests
ade apple test --scheme Sweep --only SweepUITests --text

# Regenerate the icon and sample library
swift tools/GenerateAppIcon.swift
tools/seed-simulator-photos.sh <simulator-udid>
```

Proof screenshots and a recording are attached to the scaffold PR; the design
sheet is in [`docs/DESIGN.md`](DESIGN.md).

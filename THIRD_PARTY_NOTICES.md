# Third-party notices

Sweep currently contains **no third-party source code**. Everything in this
repository is original work written for Yoink Labs, using Apple frameworks
only.

If code is ported or copied in later, this file must gain the project name, the
source URL, the license name, the copyright line and a copy of the license text
(or a link to the committed license file). GPL / AGPL / LGPL code must be
flagged in the pull request and in `docs/PLAN.md` and approved by arul before it
enters the app. Reading a project for ideas is always fine and is recorded
below.

## Researched for Milestone 1 (ideas only, nothing copied)

These were read to inform the scan, grouping and review design. They are not
dependencies and no code from them is in the build yet. Verify the LICENSE
file at the commit actually used before porting anything.

| Project | What it informed | License | Source |
| --- | --- | --- | --- |
| iphone-cleaner | Perceptual-hash + LSH bucketing, Vision feature prints, Laplacian blur scoring, screenshot subtypes, text-heavy detection, aesthetics score | MIT | https://github.com/SPerekrestova/iphone-cleaner |
| PhotoSwipe for iOS | dHash + average colour matching, burst grouping, union-find, neighbour-window comparison, persisted "already decided" set | MIT | https://github.com/noluyorAbi/photoswipe-ios |
| TidyByte | SHA-256 exact duplicates plus Vision feature prints, storage dashboard and video compression shape | MIT | https://github.com/360ghar/tidybyte |
| TwinPixCleaner | Accelerate `vDSP_distancesq`, transitive union-find, feature-print cache with pruning | Apache-2.0 | https://github.com/AkshayKrGupta/TwinPixCleaner |
| Twinalyzer | Pairing a perceptual hash for speed with Vision embeddings for quality | MIT | https://github.com/gbabichev/Twinalyzer |
| SwiftPerceptualHash | A Swift pHash implementation to compare against our own | Check the repository LICENSE before use | https://github.com/Androp0v/SwiftPerceptualHash |

Apple's own sample, *Finding similar images with Vision*, is the reference for
`VNGenerateImageFeaturePrintRequest` usage and is covered by Apple's sample code
license.

## License policy

- Prefer MIT, Apache-2.0 and BSD.
- Keep the copyright line and license text with the ported file.
- Flag copyleft in the PR and in `docs/PLAN.md` before merging.
- Never copy a screenshot, icon or font without its license.

## Algorithms referenced (no code copied)

- **dHash** (difference hash), as described by Neal Krawetz, "Kind of Like
  That" (hackerfactor.com, 2013). Implemented from the description.
- **Variance of the Laplacian** as a focus measure (Pech-Pacheco et al.,
  ICPR 2000). Implemented from the description.
- Ideas (not code) from MIT-licensed open-source cleaners: PhotoSwipe
  (noluyorAbi/photoswipe-ios, time-window neighbour comparison and union-find)
  and TidyByte (360ghar/tidybyte, category set).

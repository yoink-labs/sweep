# Agent guide

This is a Yoink Labs repo. Before touching the backend, auth, email,
analytics, payments, secrets, deploys or anything that could cost money, read
[`.agents/skills/yoink-labs/SKILL.md`](.agents/skills/yoink-labs/SKILL.md).
It explains what Yoink Labs is, the shared stack, naming, secret names and
the deploy and cost rules. App-specific details are in the README.

## Xcode project

`project.yml` is the source of truth. `Sweep.xcodeproj` is committed because
ADE's Apple tooling resolves the scheme from it and does not run XcodeGen
(`ade apple test` fails with `IOS_SIMULATOR_NO_BUILDABLE_TARGET` without it).
After changing `project.yml`, run `xcodegen generate` and commit the regenerated
project. Never hand-edit `Sweep.xcodeproj`, and never let the two drift.

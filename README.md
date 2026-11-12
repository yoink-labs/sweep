# cleanup (working name)

Yoink Labs iOS app: a phone storage cleaner. Yoinks "Cleanup: Phone Storage Cleaner"
(App Store id 1510944943). Runs fully on-device with PhotoKit, Vision, AVFoundation, Contacts,
LocalAuthentication and CryptoKit. No backend. No email cleaner.

Owner agent: Cleanup Worker. Read [`AGENTS.md`](AGENTS.md) and the Yoink Labs guide in
[`.agents/skills/yoink-labs/SKILL.md`](.agents/skills/yoink-labs/SKILL.md) first.

- Platform: SwiftUI, iOS 18+, XcodeGen (`project.yml`), bundle id prefix `dev.yoinklabs.cleanup`
- Monetization: StoreKit 2 subscription; premium features are software locks

# v0id.sign

A native iOS signing app based on the GPL-licensed Quill project. This branch preserves the original source, license, and attribution. No fees or signing-service subscriptions are added.

## Build and install

Use the **Build v0id.sign** GitHub Actions workflow, download the v0id-sign-ipa artifact, unzip it in Files, then import v0id-sign.ipa into a trusted signer (e.g. your existing BariStore). The IPA is unsigned and needs a valid Apple signing identity and profile for the first installation. The compiled ARM64 signer itself does not require JIT. The underlying bundle identifier is retained to keep Quill's callback and internal app-group behavior compatible; an install using the same signed bundle identifier can replace an existing Quill build.

## Free developer certificates

In v0id.sign, open Settings > Get a Certificate > Set up free signing or import certificate > Sign In with Apple ID. A free Apple Account should first accept the Apple Developer agreement at developer.apple.com. Enter your own device's UDID, and complete Apple's verification if requested. The existing Quill authentication engine uses third-party anisette helpers; live sign-in is experimental and service outages can occur. The app asks Apple to issue a development certificate and generates its key locally. It never automatically revokes another existing certificate. If the account has no remaining certificate slots, use your existing signer or import a certificate/profile that you own.

In Settings > All Certificates > Get Info (long-press the card), or in the active certificate detail, export a password-protected P12 through the iOS share sheet and manually reveal its password. Use only a private Files location. An Apple ID identity can request an app-specific development profile and export it. The profile must cover your device, app ID and certificate. Keep the same certificate when signing LiveContainer and importing its JITLess identity.

## Limits

Apple enforces free personal-team limits (3 installed apps per device, 10 app IDs and seven-day profiles). No app-side hard block is imposed for the local estimated App ID count; Apple's service is authoritative. A previously expired profile does not prevent the signer from asking Apple for a new profile using the same development certificate. Imported certificates remain subject to their actual provisioning limits. No shared enterprise certificates, fabricated certificates, revocation bypass, always-on JIT or unlimited installs are promised.

Installation uses the original Quill signing and installation engine. Its server installation uses the existing local/HTTPS infrastructure, while the device-pairing installation requires a supported tunnel and a valid pairing file (not needed for signing or exporting). Successful build, Apple account authentication, and device installation must be verified independently on real hardware.

Do not commit Apple account credentials, pairing records, P12 files, passwords or provisioning profiles. Do not upload them to GitHub Actions.

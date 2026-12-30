# GiftWord Receipt — iOS SwiftUI application

Version 1.0, build 1. Feature parity with the web application was finished
locally on December 29, 2026. NO App Store submission made. No Apple
sign-in, certificate, or profile changes. Not compiled yet: this machine
has no Xcode or Swift compiler, so a macOS compile check is still required
before any signed build or submission.

## What the application does
- Amount first. Give now or Promise later, with a deadline for promises.
  A promise is voluntary: the donor may change mind before transfer.
- Under 250 United States dollars: donor address box hidden and not stored.
  At 250 United States dollars or more: donor address required.
  Over 19,000 United States dollars: creation stops, with the tax advice
  and Internal Revenue Service Form 709 note shown in full words.
- Receiver legal name, email, and address; donor legal name and email,
  optional phone, payment method in full words, lawful purpose list with
  optional detail, and the no goods or services statement with a required
  confirmation switch. Legal wording uses full words, no abbreviations.
- Signature: pen or finger drawing saved inside the receipt record as an
  image, bold typed signature, or cursive typed signature.
- Promise or give-now receipt now; real receipt only after the receiver
  marks the money received, same receipt number. A promise can be marked
  cancelled when the donor changes mind before transfer.
- Share or email through the system share sheet, as a Portable Document
  Format receipt document with the signature drawn inside it, or as words.
  The application sends nothing itself.
- Profile, donors, signatures, and receipts live ONLY on the user's phone
  (UserDefaults and AppStorage). No server, no account, no analytics, no
  retrieval by us. Example words appear only as field prompts, never as
  saved default information.

## Build
Use project.yml with XcodeGen, or create an iOS application target named
GiftPromise in Xcode and add the GiftPromise folder, including
Assets.xcassets with the 1024 by 1024 application icon.
Bundle identifier placeholder: cloud.svai.giftwordreceipt. Creating the
App Store Connect record locks this identifier, so it stays an owner
decision before any submission.

## App Store notes (future, owner go required)
Privacy label: Data Not Collected, as long as no software development
kits are added. Purpose strings: none needed (no camera, location, or
contacts). Review notes: local-only, no payment processing in the
application, gift promise and receipt record tool.
Remaining before submission: macOS compile and device test, real
application screenshots, support contact route, name and trademark check,
App Store Connect record, age rating and privacy and export answers,
European Union trader status for European Union availability, and the
signed archive step, which needs an explicit owner go after a warning
because it uses distribution certificates and profiles.

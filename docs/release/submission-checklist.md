# From here to the App Store

In order. Nothing below has been done yet: no upload, no website, no submission.

## 1. Before TestFlight

- [ ] Go through the [device checklist](../next/device-test-checklist.md) on a real iPhone, using a Release build
- [ ] Confirm the rights to the artwork ([details](privacy-and-licenses.md#needs-the-owners-word))
- [ ] Apple Developer Program membership is active for the team set in Xcode
- [ ] App Store Connect, Apps, New App: platform iOS, name, language English (U.S.), bundle ID `com.knightpath.app`, any SKU. This is where you learn if the name is free
- [ ] In Xcode: Any iOS Device, Product, Archive, then Distribute App, TestFlight. Each upload needs a higher build number than the last (`CURRENT_PROJECT_VERSION`, now 1)

## 2. TestFlight

- [ ] Paste the text from [testflight.md](testflight.md)
- [ ] Test yourself and with people you know first (internal testers need no review)
- [ ] Watch two or three beginners ([how](../next/beginner-observation.md))
- [ ] Fix what stops people. Leave the rest for 1.1

## 3. Web pages

- [ ] Choose a support email address
- [ ] Fill in the bold gaps in [privacy-policy.md](privacy-policy.md) and [support.md](support.md)
- [ ] Put both on the web and open the links on a phone, signed out

## 4. The store page

- [ ] Text, keywords and categories from [app-store-listing.md](app-store-listing.md)
- [ ] Age rating questions. Check that the result is 4+
- [ ] App privacy: Data Not Collected. Publish the answer
- [ ] Screenshots: 1320 × 2868, no transparency, at most ten. Add the headlines first if you want them
- [ ] Content rights, price (Free), countries, and the EU trader question
- [ ] Notes and contact details for App Review

## 5. Submit

- [ ] Choose the build that testers used. Don't submit one nobody has played
- [ ] Release by hand, so you choose the day
- [ ] Keep the archive in Xcode's Organizer. It is needed to read crash reports
- [ ] Tag the commit, for example `v1.0`

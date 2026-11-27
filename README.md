# Replace It

Tracks the things in a household that quietly expire — filters, alarm batteries,
razor blades, contact lens cases, running shoes, car seats — and reminds you
before each one is past its useful life.

Built with SwiftUI + SwiftData, no third-party dependencies.

## Why this app

Competitor research against the live App Store catalog (iTunes Search API) found
several trackers for individual replacement cycles, all with effectively zero
traction (0–20 ratings), and nothing that covers the whole household in one place.
The car-seat expiry checker is the clearest gap: no consumer multi-brand app
exists, but a standalone car-seat app would only be opened ~3 times a decade, so
it lives inside a list you actually revisit.

## Features

- **53 presets** across 9 categories, each with a realistic replacement interval,
  a one-line reason, and a purpose-matched SF Symbol.
- **Status grouping** — Overdue / Due soon (≤30 days) / On track / No schedule.
- **Swipe to replace** or **Replace now** on the detail screen; every replacement
  is appended to the item's history.
- **Expiry tracking** for things with a hard end-of-life date (car seats, alarms).
  An item becomes due at whichever comes first: the interval or the expiry date.
- **Car seat fit check** — advisory stage (rear-facing / booster / probably
  outgrown) from the child's height and weight, with a pointer back to the seat's
  own label.
- **Notifications** 14 days before and on the due date, rescheduled on every
  change.
- Dark mode, Dynamic Type, and iPad support.
- **Widgets** — home screen small/medium and lock screen circular/rectangular,
  fed by a snapshot shared through an App Group (`group.com.jupy.replaceit`).
- **App Intents / Siri** — "What's due in Replace It", "Replace what's due in
  Replace It", plus a `Replace Item` shortcut action.
- **Spotlight** — every tracked item is indexed and opens straight to its detail.
- **Insights** — tracked/overdue/due-soon counts, replacements logged in the last
  90 days, a monthly replacement chart, and an attention list.

## Structure

```
Replace It.xcodeproj          Hand-written project; sources use a synchronized folder
ReplaceIt/
  ReplaceIt.entitlements -> Config/  (App Group, shared with the widget)
  ReplaceItApp.swift          App entry, ModelContainer, notification delegate
  Models/TrackedItem.swift    SwiftData model + due-date/status math
  Models/Presets.swift        Preset catalog
  Models/CarSeatFit.swift     Advisory fit thresholds
  Services/NotificationScheduler.swift
  Support/Formatting.swift    Interval units and relative-date text
  Support/Theme.swift         Status colors, lifecycle ring, icon tile
  Support/DemoSeed.swift      DEBUG-only sample data
  Views/                      List, row, detail, editor, preset browser, settings
ReplaceItWidgets/             WidgetKit extension (own target)
Config/                       Info.plist + entitlements kept out of the synced folders
Checks/                       Headless logic assertions (see below)
```

## Run

Open `Replace It.xcodeproj` in Xcode and run, or:

```bash
xcodebuild -project "Replace It.xcodeproj" -scheme "Replace It" \
  -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 16' \
  CODE_SIGNING_ALLOWED=NO build
```

Set a development team before running on a device.

## Verify

Headless checks for the scheduling, expiry, formatting, and fit logic — no
simulator required:

```bash
./Checks/check.sh
```

## Support & privacy

Hosted on GitHub Pages from `github.com/SohelQ/replace-it`:

- Support — https://sohelq.github.io/replace-it/
- Privacy policy — https://sohelq.github.io/replace-it/privacy.html

## Release

Bundle ID `com.jupy.replaceit`, team `362D29XK4F` (Jupy LLC), automatic signing.
Export compliance is declared in the build settings (`ITSAppUsesNonExemptEncryption = NO`)
and a privacy manifest is bundled.

```bash
xcodebuild -project "Replace It.xcodeproj" -scheme "Replace It" -configuration Release \
  -destination 'generic/platform=iOS' -archivePath build/ReplaceIt.xcarchive \
  -allowProvisioningUpdates archive          # archive + register App ID/profile

./Scripts/upload.sh                          # export and upload to App Store Connect
```

Uploading requires an app record for the bundle ID to exist in App Store Connect;
Apple has no API to create one. After upload, the build appears under TestFlight
once processing finishes (usually 5–15 minutes).

## Sample data

Debug builds accept launch arguments for screenshots and manual testing:

```bash
xcrun simctl launch booted com.sohel.replaceit -demo            # seed sample items
xcrun simctl launch booted com.sohel.replaceit -demo -demo-open "Car seat"
xcrun simctl launch booted com.sohel.replaceit -demo -demo-add -demo-edit
xcrun simctl launch booted com.sohel.replaceit -demo -demo-add -demo-search "wiper"
```

These are compiled out of release builds.

## Icons

Every SF Symbol is a real iOS symbol available at or below the iOS 18 deployment
target (checked against the iOS `CoreGlyphs` `name_availability` catalog: 49
symbols, 0 missing). Debug builds also assert on unknown symbol names in
`ItemGlyph`, because a missing SF Symbol renders as an invisible icon instead of
failing the build.

## Known limits

- Intervals are sensible defaults, not manufacturer instructions. The app says so
  in Settings, on the expiry footer, and in the car-seat fit section.
- Notification permission is requested on the first save; if it is denied, items
  still work but stay silent.
- No iCloud sync or widgets yet — both are natural next steps.

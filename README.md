# Regimen

Zero-bloat stack and reorder tracker, plus Scan-to-Audit. Native SwiftUI for iOS 17+.

Regimen keeps a morning and evening supplement stack, checks bottles off for the day, and counts servings down. Scanning or searching a new bottle opens a verdict: Keep, Transition, or Skip, with dosage meters against your current stack and NIH upper limits.

## Open on a Mac

1. Copy this folder onto a Mac with Xcode 16 or later.
2. Open `Regimen.xcodeproj`.
3. Wait for Xcode to resolve the local `RegimenCore` package.
4. Select the **Regimen** scheme.
5. Choose an iPhone simulator, or your iPhone, and press Run.

If Xcode reports a signing error:

1. Select the Regimen target.
2. Open **Signing & Capabilities**.
3. Choose your Personal Team.
4. If the bundle identifier is taken, change `app.regimen.Regimen` to something unique.

`project.yml` is included if you prefer to regenerate the project with [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```bash
xcodegen generate
```

## First launch

The sample stack is seeded once:

- Morning: Seed Probiotic, Seed Multivitamin, Sports Nutrition Vitamin D3+K2, Fish Oil
- Evening: NAC

Fish Oil starts at 6 servings, so Today shows `6 days left · Reorder` in ochre. Checking a bottle off decrements one serving. Checking it again restores that serving.

To restore the sample stack later, open **Stack**, tap the ellipsis button, and choose **Reset to sample stack**.

## Scan-to-Audit on Simulator

The iOS Simulator has no camera. Open **Today**, tap **Scan**, then tap **Demo Scan: Ro Testosterone Support**. That loads the NIH DSLD label for Roman Testosterone Support and opens the verdict sheet.

The same scanner sheet also has three fallbacks:

- **Search by Name** queries `https://api.ods.od.nih.gov/dsld/v9/search-filter`.
- **Scan Facts Label** reads a Supplement Facts photo with on-device Vision text recognition.
- **Add Manually** lets you enter a bottle and audit it or add it directly.

On a physical iPhone, the live barcode scanner uses VisionKit when `DataScannerViewController` is supported. Camera and photo access prompts use the strings in `Regimen/Info.plist`.

## Barcode lookup

1. Normalize the barcode. A 13-digit code that starts with `0` is reduced to the 12-digit UPC-A form, because DSLD returns no hits for the leading-zero form.
2. Search NIH DSLD and open the newest on-market label.
3. If DSLD has no match, look the barcode up on Open Food Facts, then search DSLD again by brand and product name.
4. If that still fails, use Scan Facts Label or Add Manually.

DSLD and Open Food Facts need a network connection. The demo scan and the sample stack work offline.

## Tests

Domain logic lives in `Packages/RegimenCore`. On a Mac, or on Linux with a Swift toolchain:

```bash
cd Packages/RegimenCore
swift test
```

The tests cover unit normalization, barcode cleanup, the audit engine, Supplement Facts parsing, and DSLD JSON decoding.

## Project layout

- `Regimen/` — SwiftUI app, SwiftData models, scanner, and verdict UI
- `Packages/RegimenCore/` — audit engine, DSLD client, barcode lookup, OCR parser
- `Regimen.xcodeproj` — hand-maintained Xcode project
- `project.yml` — XcodeGen backup

No third-party packages.

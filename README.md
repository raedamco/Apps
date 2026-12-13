# Raedam · Driver

**What if the garage already knew where you parked?** Pull into B12 at Riverplace Garage and the app shows the space, the level and the rate. Start the clock, watch the price change, then end the visit to see the receipt.

[![Driver and services](https://github.com/raedamco/Apps/actions/workflows/checks.yml/badge.svg)](https://github.com/raedamco/Apps/actions/workflows/checks.yml)
[**Try the browser demo**](https://raedam-front-facing-website.web.app/#driver) · [Enforcement](https://theory-parking.web.app/) · [Facility operations](https://raedam-internal.web.app/)

[![A driver parks at B12, advances the meter by three quarter hours and ends the session for $1.50.](docs/driver.gif)](docs/driver.mp4)

**[Watch the 14-second walkthrough](docs/driver.mp4)** or [play it in your browser](https://raedam-front-facing-website.web.app/media/driver.mp4). The film renders the same SwiftUI screens and pricing code as the app. Tap indicators show how to advance the clock. The garage and card are simulated.

| | | |
|:---:|:---:|:---:|
| [![B12 on the garage plan](docs/arrival.png)](docs/arrival.png) | [![Parking time and running cost](docs/parked.png)](docs/parked.png) | [![Receipt for $1.50](docs/receipt.png)](docs/receipt.png) |
| **Arrive.** Confirm B12 on level 2 and the $2 hourly rate. | **Park.** After 37 minutes and 12 seconds, the meter reads $1.24. | **Leave.** A 45-minute visit costs $1.50. The receipt stays on the device. |

## What it does

- **Remembers where you parked.** The plan highlights the car and its space. This demonstration starts with a sample arrival, independent of the [garage sensor prototype](https://github.com/raedamco/Firmware).
- **Keeps time in the background.** The meter uses the start time, so a suspended app can catch up on return. Each tap of **Skip 15 min** adds a quarter hour to the visit.
- **Shows the price as you go.** The app multiplies elapsed seconds by the hourly rate in cents and divides by 3,600. It rounds once to the nearest cent.
- **Keeps the last 20 receipts.** Open **History** to review past visits or clear the list. The offline demo needs no login, location permission, payment details or network access.

## Status

| Verified | How |
| --- | --- |
| Time, price and session history | [Five Swift tests](Tests/DriverTests/VisitTests.swift) cover rounding, background time, restoring a visit, finalizing a receipt and limiting history. |
| Native interface | The macOS app and [media renderer](Tools/Screenshots) build with Swift 6. The three screens above come from that renderer. |
| Parking API | [Ten Node.js tests](Server/functions/test/api.test.js) cover input validation, identity, pricing and payment checks. |
| Server workflow | The [integration test](Server/integration.mjs) uses two local Firebase users to verify profile updates, session isolation, history and concurrent checkout. |

The [iOS build job](https://github.com/raedamco/Apps/actions/workflows/checks.yml) checks Debug and Release builds with the complete asset catalog. Physical-device behavior, live hardware detection, card processing and push delivery remain unverified. The demo makes no charges.

## Run the driver

[Open the browser demo](https://raedam-front-facing-website.web.app/#driver) for a quick tour. On macOS 14 or newer with Xcode 16 or newer, run the native interface from the repository root.

```sh
swift run DriverDemo
```

On iPhone or iPad, open [Raedam.xcodeproj](Raedam/Raedam.xcodeproj) and select an iOS 17 or newer simulator. Physical devices also need a signing team. The [earlier prototype](Raedam/Raedam/Prototype) is available in Debug builds using the `-Prototype` launch argument. Its map can request location permission. Its built-in account and wallet use fictional data.

## How it works

[Visit.swift](Raedam/Raedam/Driver/Visit.swift) moves a visit from arrival to an active meter and finally to a receipt. [DriverRoot.swift](Raedam/Raedam/Driver/DriverRoot.swift) stores a local snapshot after each change. [DriverScreen.swift](Raedam/Raedam/Driver/DriverScreen.swift) renders the visit on iOS and macOS.

| Task | Command from the repository root |
| --- | --- |
| Build the desktop host and rendering tool | `swift build` |
| Run the driver tests | `swift test` |
| Render the three screenshots | `swift run Screenshots` |
| Rebuild the MP4 and GIF with FFmpeg | `Tools/record.sh` |
| Install, lint and test the optional services | `cd Server && npm ci && npm run build` |

The [service guide](Server/README.md) covers the emulator setup, request format and test boundaries. The [enforcement console](https://github.com/raedamco/Software) and [operations dashboard](https://github.com/raedamco/Admin-Website) use their own sample data.

# Raedam · Driver

**What if the garage already knew where you parked?** Pull into B12 at Riverplace Garage and the app shows the space, the level and the rate. Start the clock, watch the price change, then end the visit to see the receipt.

[![Driver and services](https://github.com/raedamco/Apps/actions/workflows/checks.yml/badge.svg)](https://github.com/raedamco/Apps/actions/workflows/checks.yml)
[**Try the browser demo**](https://raedam-front-facing-website.web.app/#driver) · [Enforcement](https://theory-parking.web.app/) · [Facility operations](https://raedam-internal.web.app/)

<p align="center">
  <a href="docs/driver.mp4"><img src="docs/driver.gif" width="320" alt="A driver starts a session in B12, skips ahead 45 minutes and ends the visit for $1.50."/></a>
</p>

**[Watch the 14-second iPhone walkthrough](docs/driver.mp4)** or [play it in your browser](https://raedam-front-facing-website.web.app/media/driver.mp4). This is an iOS Simulator recording of the SwiftUI app. The garage, card and parking session use sample data.

| | | |
|:---:|:---:|:---:|
| [![B12 on the garage plan](docs/arrival.png)](docs/arrival.png) | [![Parking time and running cost](docs/parked.png)](docs/parked.png) | [![Receipt for $1.50](docs/receipt.png)](docs/receipt.png) |
| **Arrive.** Confirm B12 on level 2 and the $2 hourly rate. | **Park.** Two taps of **Skip 15 min** bring the meter to $1.00 at 30 minutes and 2 seconds. | **Leave.** The receipt shows $1.50 for 45 minutes and 5 seconds. |

## What it does

- **Remembers where you parked.** A pin marks B12 on the level 2 floor plan. This demonstration starts with a sample arrival, independent of the [garage sensor prototype](https://github.com/raedamco/Firmware).
- **Keeps time in the background.** The meter uses the start time, so a suspended app can catch up on return. Each tap of **Skip 15 min** adds a quarter hour to the visit.
- **Shows the price as you go.** The app multiplies elapsed seconds by the hourly rate in cents and divides by 3,600. It rounds once to the nearest cent.
- **Keeps the last 20 receipts.** Open **History** to review past visits or clear the list. The offline demo needs no login, location permission, payment details or network access.

## Status

| Verified | How |
| --- | --- |
| Time, price and session history | [Five Swift tests](Tests/DriverTests/VisitTests.swift) cover rounding, background time, restoring a visit, finalizing a receipt and limiting history. |
| Native interface | The [recording script](Tools/record.sh) taps through the visit on an iPhone 16 Pro simulator and saves a screenshot at each stage. |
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
| Build the desktop host | `swift build` |
| Run the driver tests | `swift test` |
| Install, lint and test the optional services | `cd Server && npm ci && npm run build` |

The [service guide](Server/README.md) covers the emulator setup, request format and test boundaries. The [enforcement console](https://github.com/raedamco/Software) and [operations dashboard](https://github.com/raedamco/Admin-Website) use their own sample data.

## Record a walkthrough

Install [AXe](https://github.com/cameroncooke/AXe) 2.2 or later and FFmpeg on your Mac. Run the app in Xcode on an iPhone simulator in portrait mode. Leave it on **Start parking**. Copy the simulator’s identifier from `xcrun simctl list devices booted` and replace `YOUR_SIMULATOR_UDID` below.

```sh
Tools/record.sh YOUR_SIMULATOR_UDID
```

AXe taps the app’s controls while `simctl` records the display. The script keeps the original H.264 frames and their timing in the MP4. It also saves a smaller GIF and three simulator screenshots in [docs](docs). Each take saves two local receipts, one for the film and one for the meter screenshot. The elapsed seconds can vary with host performance.

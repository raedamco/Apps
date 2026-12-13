# Raedam · Driver

**Would you walk four more minutes to save $1.50 an hour?** Compare parking near Portland State before leaving home. Riverplace Garage is an eight-minute walk from campus, with 36 open spaces at $2 an hour. Pick B12 by the stairs and see what a 45-minute visit costs.

[![Driver and services](https://github.com/raedamco/Apps/actions/workflows/checks.yml/badge.svg)](https://github.com/raedamco/Apps/actions/workflows/checks.yml)
[**Try the browser demo**](https://raedam-front-facing-website.web.app/#driver) · [Enforcement](https://theory-parking.web.app/) · [Facility operations](https://raedam-internal.web.app/)

<p align="center">
  <a href="docs/driver.mp4"><img src="docs/driver.gif" width="320" alt="A driver compares three garages, chooses B12 on Level 2 and ends the visit for $1.50."/></a>
</p>

**[Watch the 20-second iPhone walkthrough](docs/driver.mp4)** or [play it in your browser](https://raedam-front-facing-website.web.app/media/driver.mp4). This is an iOS Simulator recording of the SwiftUI app. The garage, card and parking session use sample data.

| | | |
|:---:|:---:|:---:|
| [![Compare garage prices, walk times and openings](docs/find.png)](docs/find.png) | [![B12 by the stairs on the level 2 floor plan](docs/arrival.png)](docs/arrival.png) | [![The active meter and remaining spaces](docs/parked.png)](docs/parked.png) |
| **Compare.** Sort three garages by hourly rate or walking time. | **Choose.** [Level 2](docs/levels.png) has 11 openings. Tap any available space or keep B12. | **Park.** The meter shows $1.00 after half an hour. [The receipt](docs/receipt.png) shows $1.50 after 45 minutes and 5 seconds. |

## What it does

- **Tracks availability.** Riverplace has three floors of 40 spaces. Starting a session in B12 takes Level 2 from 11 openings to 10 and the garage from 36 to 35. Ending the session releases the space. The floor plans and counts are local samples, independent of the [garage sensor prototype](https://github.com/raedamco/Firmware).
- **Keeps time in the background.** The meter uses the start time, so a suspended app can catch up on return. Each tap of **Skip 15 min** adds a quarter hour to the visit.
- **Shows the price as you go.** The app multiplies elapsed seconds by the hourly rate in cents and divides by 3,600. It rounds once to the nearest cent.
- **Keeps the last 20 receipts.** Open **History** to review past visits or clear the list. The offline demo needs no login, location permission, payment details or network access.

## Status

| Verified | How |
| --- | --- |
| Time, price and session history | [Nine Swift tests](Tests/DriverTests/VisitTests.swift) cover garage selection, occupancy, pricing, background time, saved visits and receipts. |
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

[Visit.swift](Raedam/Raedam/Driver/Visit.swift) defines the sample garages and moves a visit from the finder to checkout. [GaragePlan.swift](Raedam/Raedam/Driver/GaragePlan.swift) draws the 40 selectable and occupied bays on each level. [DriverRoot.swift](Raedam/Raedam/Driver/DriverRoot.swift) stores a local snapshot after each change. [DriverScreen.swift](Raedam/Raedam/Driver/DriverScreen.swift) renders the visit on iOS and macOS.

| Task | Command from the repository root |
| --- | --- |
| Build the desktop host | `swift build` |
| Run the driver tests | `swift test` |
| Install, lint and test the optional services | `cd Server && npm ci && npm run build` |

The [service guide](Server/README.md) covers the emulator setup, request format and test boundaries. The [enforcement console](https://github.com/raedamco/Software) and [operations dashboard](https://github.com/raedamco/Admin-Website) use their own sample data.

## Record a walkthrough

Install [AXe](https://github.com/cameroncooke/AXe) 2.2 or later and FFmpeg on your Mac. Run the app in Xcode on an iPhone simulator in portrait mode. Leave it on **Parking near Portland State** with **Lowest price** selected. Copy the simulator’s identifier from `xcrun simctl list devices booted` and replace `YOUR_SIMULATOR_UDID` below.

```sh
Tools/record.sh YOUR_SIMULATOR_UDID
```

AXe taps the app’s controls while `simctl` records the display. The script keeps the original H.264 frames and their timing in the MP4. It also saves a smaller GIF and five simulator screenshots in [docs](docs). Each take saves two local receipts, one for the film and one for the meter screenshot. Set `RECORD_RAW` to a file path to keep the original MOV as well. The elapsed seconds can vary with host performance.

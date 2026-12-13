# Raedam · Driver

**My chemistry final at Portland State University is about to start. Where can I park?**

Omar Waked spent [half an hour looking for parking](https://www.pdx.edu/news/cube-program-provides-launchpad-student-entrepreneurs) before his final. He [arrived late and nearly missed the exam](https://insideportlandstate.pdx.edu/2021/02/24/portland-state-student-entrepreneur-creates-app-to-make-parking-easier/). That experience inspired Raedam.

The rebuilt app shows how the trip could have gone. Before leaving, a student sees 36 openings at Riverplace Garage, a four-minute walk from campus. On Level 2, B12 is open by the stairs.

[![Driver and services](https://github.com/raedamco/Apps/actions/workflows/checks.yml/badge.svg)](https://github.com/raedamco/Apps/actions/workflows/checks.yml)
[**Try the browser demo**](https://raedam-front-facing-website.web.app/#driver) · [Enforcement](https://theory-parking.web.app/) · [Facility operations](https://raedam-internal.web.app/)

<p align="center">
  <a href="docs/driver.mp4"><img src="docs/driver.gif" width="320" alt="A student heading to a final finds the nearest garage with openings, parks in B12 and gets a receipt."/></a>
</p>

**[Watch the 23-second iPhone walkthrough](docs/driver.mp4)** or [play it in your browser](https://raedam-front-facing-website.web.app/media/driver.mp4). This is an iOS Simulator recording of the SwiftUI app. The garage, card and parking session use sample data.

| | | |
|:---:|:---:|:---:|
| [![Available garages sorted by walking time to Portland State University](docs/find.png)](docs/find.png) | [![B12 by the stairs on the level 2 floor plan](docs/arrival.png)](docs/arrival.png) | [![The active meter and remaining spaces](docs/parked.png)](docs/parked.png) |
| **Find.** See which garages have openings and how long the walk will take. | **Choose.** [Level 2](docs/levels.png) has 11 openings. Tap any available space or keep B12. | **Park.** The meter shows $1.00 after half an hour. [The receipt](docs/receipt.png) shows $1.50 after 45 minutes and 5 seconds. |

## What it does

- **Tracks availability.** Riverplace has three floors of 40 spaces. Starting a session in B12 takes Level 2 from 11 openings to 10 and the garage from 36 to 35. Ending the session releases the space. The floor plans and counts are local samples, independent of the [garage sensor prototype](https://github.com/raedamco/Firmware).
- **Keeps time in the background.** The meter uses the start time, so a suspended app can catch up on return. Each tap of **Skip 15 min** adds a quarter hour to the visit.
- **Calculates the receipt.** After you choose a space, the app shows the hourly rate. The meter multiplies elapsed seconds by the rate in cents and divides by 3,600. It rounds once to the nearest cent.
- **Keeps the last 20 receipts.** Open **History** to review past visits or clear the list. The offline demo needs no login, location permission, payment details or network access.

## Status

| Verified | How |
| --- | --- |
| Time, price and session history | [Ten Swift tests](Tests/DriverTests/VisitTests.swift) cover walking times, availability, garage selection, occupancy, pricing, background time, saved visits and receipts. |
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

Install [AXe](https://github.com/cameroncooke/AXe) 2.2 or later and FFmpeg on your Mac. Run the app in Xcode on an iPhone simulator in portrait mode. Leave it on the **Chemistry final** screen at Portland State University. Copy the simulator’s identifier from `xcrun simctl list devices booted` and replace `YOUR_SIMULATOR_UDID` below.

```sh
Tools/record.sh YOUR_SIMULATOR_UDID
```

AXe taps the app’s controls while `simctl` records the display. The script keeps the original H.264 frames and their timing in the MP4. It also saves a smaller GIF and five simulator screenshots in [docs](docs). Each take saves two local receipts, one for the film and one for the meter screenshot. Set `RECORD_RAW` to a file path to keep the original MOV as well. The elapsed seconds can vary with host performance.

import AppKit
import Raedam
import SwiftUI

/// Reproduce the screenshots and silent demo without keys, a network connection or a simulator.
@main
struct Screenshots {
  @MainActor static func main() throws {
    let now = Date(timeIntervalSince1970: 1_700_000_000)
    if CommandLine.arguments.count == 3, CommandLine.arguments[1] == "--frames" {
      try movieFrames(directory: CommandLine.arguments[2], now: now)
      return
    }
    var state: DriverState = .arrival
    try render(state, now: now, path: "docs/arrival.png")
    state.advance(at: now.addingTimeInterval(-2232))
    try render(state, now: now, path: "docs/parked.png")
    state.advance(at: now.addingTimeInterval(468))
    try render(state, now: now, path: "docs/receipt.png")
  }

  @MainActor static func movieFrames(directory: String, now: Date) throws {
    let taps = [78, 150, 198, 243, 306]
    var state: DriverState = .arrival
    for frame in 0..<405 {
      let time = now.addingTimeInterval(Double(frame) / 30)
      if let index = taps.firstIndex(of: frame) {
        if index == 0 || index == taps.count - 1 {
          state.advance(at: time)
        } else {
          state.skipQuarterHour()
        }
      }
      let path = directory + String(format: "/%04d.png", frame)
      let tap = taps.firstIndex { abs($0 - frame) <= 13 }
      try autoreleasepool {
        try render(state, now: time, path: path, scale: 2) {
          if let index = tap {
            let t = Double(frame - taps[index] + 13) / 26
            let action = index == 0 || index == taps.count - 1
            Circle()
              .fill(Color.white.opacity(0.65))
              .stroke(Color.black.opacity(0.45), lineWidth: 1.2)
              .frame(width: 38, height: 38)
              .scaleEffect(0.6 + t)
              .opacity(sin(t * .pi))
              .position(x: action ? 275 : 292, y: action ? 680 : 404)
          }
        }
      }
    }
  }

  @MainActor static func render<Overlay: View>(
    _ state: DriverState, now: Date, path: String, scale: CGFloat = 3,
    @ViewBuilder overlay: () -> Overlay = { EmptyView() }
  ) throws {
    let view = DriverScreen(state: .constant(state), now: now, showHistory: {})
      .frame(width: 390, height: 800)
      .background(Color(red: 248 / 255, green: 248 / 255, blue: 244 / 255))
      .environment(\.colorScheme, .light)
      .overlay(content: overlay)
    if scale == 2,
      let frame = Int(URL(fileURLWithPath: path).deletingPathExtension().lastPathComponent),
      frame % 3 == 0
    {
      let banner = Banner(state: state, now: now, frame: frame, screen: view)
      let output = URL(fileURLWithPath: path).deletingLastPathComponent()
        .appendingPathComponent(String(format: "banner-%04d.png", frame / 3))
      try writePNG(banner, path: output.path, scale: 1)
    }
    try writePNG(view, path: path, scale: scale)
  }

  @MainActor static func writePNG(_ view: some View, path: String, scale: CGFloat) throws {
    let renderer = ImageRenderer(content: view)
    renderer.scale = scale
    guard let image = renderer.cgImage,
      let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
    else { throw CocoaError(.fileWriteUnknown) }
    try data.write(to: URL(fileURLWithPath: path))
  }
}

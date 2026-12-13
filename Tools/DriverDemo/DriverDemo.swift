import Raedam
import SwiftUI

/// Native desktop host for the same driver flow used by the iOS app.
@main
struct DriverDemo: App {
  var body: some Scene {
    WindowGroup("Raedam") {
      DriverRoot()
        .frame(minWidth: 320, idealWidth: 390, minHeight: 540, idealHeight: 800)
    }
    .defaultSize(width: 390, height: 800)
  }
}

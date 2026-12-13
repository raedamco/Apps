import SwiftUI

@main
struct RaedamApp: App {
  var body: some Scene {
    WindowGroup {
      #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-Prototype") {
          PrototypeRoot()
        } else {
          DriverRoot()
        }
      #else
        DriverRoot()
      #endif
    }
  }
}

#if DEBUG
  import SwiftData

  private struct PrototypeRoot: View {
    @StateObject private var auth = AuthViewModel()
    @StateObject private var parking = ParkingViewModel()
    @StateObject private var payment = PaymentViewModel()
    @StateObject private var preferences = UserPreferences()

    var body: some View {
      ContentView()
        .environmentObject(auth)
        .environmentObject(parking)
        .environmentObject(payment)
        .environmentObject(preferences)
        .preferredColorScheme(preferences.isDarkModeEnabled ? .dark : .light)
        .modelContainer(
          for: [User.self, ParkingSession.self, PaymentMethod.self, LocationData.self],
          inMemory: true)
    }
  }
#endif

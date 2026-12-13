#if DEBUG
  import SwiftUI

  struct SettingsView: View {
    @EnvironmentObject var auth: AuthViewModel
    @EnvironmentObject var preferences: UserPreferences

    var body: some View {
      NavigationStack {
        Form {
          Section("Demo profile") {
            Label(auth.currentUser?.fullName ?? "Demo driver", systemImage: "person.crop.circle")
            Button("Sign out", role: .destructive) { auth.signOut() }
          }
          Section("Appearance") {
            Toggle("Dark mode", isOn: $preferences.isDarkModeEnabled)
          }
          Section {
            NavigationLink("Language · " + preferences.selectedLanguage) {
              LanguagePickerView(selectedLanguage: $preferences.selectedLanguage)
            }
            NavigationLink("Currency · " + preferences.selectedCurrency) {
              CurrencyPickerView(selectedCurrency: $preferences.selectedCurrency)
            }
            Toggle("Parking reminders", isOn: $preferences.areParkingRemindersEnabled)
            Toggle("Payment reminders", isOn: $preferences.arePaymentRemindersEnabled)
            Button("Restore defaults") { preferences.resetToDefaults() }
          } header: {
            Text("Saved preferences")
          } footer: {
            Text(
              "These choices are stored locally. The prototype uses English and US dollars and does not send alerts."
            )
          }
          Section("About this build") {
            Text(
              "Raedam explores how a garage could recognize a parked car and keep track of the visit."
            )
            Text(
              "The map can use your location. The account and wallet use fictional data. No payment is processed."
            )
          }
        }
        .navigationTitle("Settings")
      }
    }
  }
#endif

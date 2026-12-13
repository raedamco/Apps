#if DEBUG
  import SwiftUI

  struct AuthView: View {
    @EnvironmentObject var auth: AuthViewModel

    var body: some View {
      VStack(spacing: 20) {
        Wordmark()
        Text("Explore the original prototype")
          .font(.title.bold())
        Text(
          "Use a demo account to try the map, parking history and wallet. The map can ask for your location."
        )
        .foregroundStyle(Color.muted)
        Button("Use demo account") {
          Task {
            await auth.signIn(email: "driver@example.invalid", password: UUID().uuidString)
          }
        }
        .buttonStyle(.borderedProminent)
        .tint(Color.pine)
        .disabled(auth.isLoading)
        if let message = auth.errorMessage { Text(message).foregroundStyle(Color.pine) }
      }
      .multilineTextAlignment(.center)
      .padding(28)
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .foregroundStyle(Color.ink)
      .background(Color.paper.ignoresSafeArea())
    }
  }
#endif

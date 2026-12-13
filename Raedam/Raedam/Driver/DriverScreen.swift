import SwiftUI

/// The iOS app and macOS driver use the same session state machine.
public struct DriverScreen: View {
  @Binding var state: DriverState
  let now: Date
  let showHistory: () -> Void

  public init(state: Binding<DriverState>, now: Date, showHistory: @escaping () -> Void) {
    self._state = state
    self.now = now
    self.showHistory = showHistory
  }

  public var body: some View {
    VStack(alignment: .leading, spacing: 24) {
      HStack {
        Wordmark()
        Spacer()
        Button(action: showHistory) {
          Label("History", systemImage: "clock.arrow.circlepath")
            .font(.system(size: 14, weight: .semibold))
            .frame(minHeight: 44)
        }
      }
      VStack(alignment: .leading, spacing: 6) {
        Text(status)
          .font(.system(size: 12, weight: .bold)).tracking(1.4)
          .foregroundStyle(Color.pine)
        Text(title)
          .font(.system(size: 35, weight: .bold))
          .tracking(-1.2).minimumScaleFactor(0.72).lineLimit(1)
        Text(subtitle).font(.system(size: 16)).foregroundStyle(Color.muted)
      }
      switch state {
      case .arrival:
        GaragePlan()
      case .parked(let visit):
        meter(visit)
      case .receipt(let visit):
        summary(visit)
      }
      VStack(spacing: 15) {
        detail("parkingsign.circle", "Space", "\(Visit.floor)  ·  \(Visit.stall)")
        Divider()
        detail("clock", "Hourly rate", price(Visit.hourlyCents))
        Divider()
        detail("creditcard", "Payment", "Demo card  •• 42")
      }
      .padding(18)
      .background(Color.white, in: RoundedRectangle(cornerRadius: 20))

      VStack(spacing: 12) {
        Button {
          state.advance(at: .now)
        } label: {
          HStack {
            Text(action).font(.system(size: 18, weight: .semibold))
            Spacer()
            Image(systemName: "arrow.right").font(.system(size: 19, weight: .bold))
          }
          .foregroundStyle(Color.signal).padding(.horizontal, 22)
          .frame(height: 58)
          .background(Color.ink, in: Capsule())
        }
        .accessibilityLabel(Text(action))
        .accessibilityIdentifier("visit.advance")
        Text("Demo only. No payment will be taken.")
          .font(.system(size: 13)).foregroundStyle(Color.muted)
          .frame(maxWidth: .infinity)
      }
    }
    .buttonStyle(.plain)
    .foregroundStyle(Color.ink)
    .padding(.horizontal, 22).padding(.vertical, 16)
    .frame(maxWidth: 510)
    .background(Color.paper)
  }

  private var status: String {
    switch state {
    case .arrival: "SPACE DETECTED"
    case .parked: "PARKING ACTIVE"
    case .receipt: "SESSION COMPLETE"
    }
  }

  private var title: String {
    switch state {
    case .arrival: Visit.garage
    case .parked: "You’re parked."
    case .receipt: "You’re all set."
    }
  }

  private var subtitle: String {
    if case .arrival = state { return "Portland, Oregon" }
    return "\(Visit.garage)  ·  Portland, OR"
  }

  private var action: String {
    switch state {
    case .arrival: "Start parking"
    case .parked: "End parking"
    case .receipt: "Park again"
    }
  }

  private func detail(_ icon: String, _ name: String, _ value: String) -> some View {
    HStack(spacing: 10) {
      Image(systemName: icon).frame(width: 20).foregroundStyle(Color.pine)
      Text(name).foregroundStyle(Color.muted)
      Spacer(minLength: 4)
      Text(value).fontWeight(.semibold).multilineTextAlignment(.trailing)
    }
    .font(.system(size: 15)).minimumScaleFactor(0.8)
  }

  private func meter(_ visit: Visit) -> some View {
    VStack(spacing: 11) {
      Text("Elapsed time").font(.system(size: 15))
      Text(duration(visit)).font(.system(size: 54, weight: .medium, design: .rounded))
        .foregroundStyle(Color.signal).monospacedDigit().minimumScaleFactor(0.65).lineLimit(1)
      HStack {
        Text(price(visit.cents(at: now)) + " so far").font(.system(size: 16, weight: .semibold))
        Spacer()
        Button {
          state.skipQuarterHour()
        } label: {
          Label("Skip 15 min", systemImage: "forward.fill")
            .font(.system(size: 14, weight: .semibold))
            .padding(.horizontal, 13).frame(minHeight: 44)
            .background(Color.white.opacity(0.14), in: Capsule())
        }
        .accessibilityIdentifier("visit.skip")
      }
      .padding(.top, 8)
    }
    .padding(.horizontal, 22)
    .foregroundStyle(Color.white)
    .frame(height: 212)
    .background(Color.ink, in: RoundedRectangle(cornerRadius: 24))
  }

  private func summary(_ visit: Visit) -> some View {
    VStack(spacing: 8) {
      Image(systemName: "checkmark.circle.fill")
        .font(.system(size: 36)).foregroundStyle(Color.pine)
      Text(price(visit.cents(at: now)))
        .font(.system(size: 54, weight: .semibold, design: .rounded)).minimumScaleFactor(0.7)
      Text("Total for \(duration(visit))").font(.system(size: 16, weight: .medium))
    }
    .frame(maxWidth: .infinity).frame(height: 212)
    .background(Color.signal, in: RoundedRectangle(cornerRadius: 24))
  }

  private func price(_ cents: Int) -> String {
    String(format: "$%d.%02d", cents / 100, cents % 100)
  }

  private func duration(_ visit: Visit) -> String {
    let seconds = visit.seconds(at: now)
    return String(format: "%02d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60)
  }
}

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

  @State private var shortestWalk = false

  public var body: some View {
    VStack(alignment: .leading, spacing: 21) {
      HStack {
        if case .garage = state {
          back("All garages", to: .arrival)
        } else if case .space(let bay) = state {
          back("Levels", to: .garage(bay.garage))
        } else {
          Wordmark()
        }
        Spacer()
        Button(action: showHistory) {
          Label("History", systemImage: "clock.arrow.circlepath")
        }
      }
      .font(.system(size: 15, weight: .semibold)).frame(minHeight: 44)

      switch state {
      case .arrival:
        finder
      case .garage(let garage):
        levels(garage)
      case .space(let bay):
        heading(
          "CHOOSE A SPACE", bay.garage.name,
          "\(bay.garage.total) open  ·  \(price(bay.garage.hourlyCents))/hr")
        GaragePlan(bay: bay) { state = .space($0) }
        VStack(spacing: 13) {
          detail("parkingsign.circle", "Selected", "\(bay.levelName)  ·  \(bay.label)")
          Divider()
          if bay.number == Bay.recommended {
            detail("stairs", "Location", "By the stairs")
          } else {
            detail("figure.walk", "Walk to campus", "\(bay.garage.walkMinutes) min")
          }
        }
        .padding(16).background(.white, in: RoundedRectangle(cornerRadius: 18))
        advance("Start parking")
      case .parked(let visit):
        heading("PARKING ACTIVE", "You’re parked.", visit.bay.garage.name + "  ·  Portland, OR")
        meter(visit)
        details(visit, active: true)
        advance("End parking")
      case .receipt(let visit):
        heading("SESSION COMPLETE", "You’re all set.", visit.bay.garage.name + "  ·  Portland, OR")
        summary(visit)
        details(visit, active: false)
        advance("Park again")
      }
    }
    .buttonStyle(.plain)
    .foregroundStyle(Color.ink)
    .padding(.horizontal, 22).padding(.vertical, 16)
    .frame(maxWidth: 510)
    .background(Color.paper)
  }

  private func heading(_ status: String, _ title: String, _ subtitle: String) -> some View {
    VStack(alignment: .leading, spacing: 6) {
      Text(status).font(.system(size: 12, weight: .bold)).tracking(1.4)
        .foregroundStyle(Color.pine)
      Text(title).font(.system(size: 35, weight: .bold))
        .tracking(-1.2).minimumScaleFactor(0.70).lineLimit(1)
      Text(subtitle).font(.system(size: 16)).foregroundStyle(Color.muted)
    }
  }

  private func back(_ title: String, to next: DriverState) -> some View {
    Button {
      state = next
    } label: {
      Label(title, systemImage: "chevron.left").frame(minHeight: 44)
    }
  }

  private var finder: some View {
    let choices = Garage.allCases.sorted {
      shortestWalk ? $0.walkMinutes < $1.walkMinutes : $0.hourlyCents < $1.hourlyCents
    }
    return VStack(alignment: .leading, spacing: 15) {
      VStack(alignment: .leading, spacing: 6) {
        Label("PORTLAND, OREGON", systemImage: "location.fill")
          .font(.system(size: 12, weight: .bold)).tracking(1.2).foregroundStyle(Color.pine)
        Text("Parking near\nPortland State")
          .font(.system(size: 40, weight: .bold)).tracking(-1.4).lineSpacing(-3)
          .minimumScaleFactor(0.8).lineLimit(2)
      }
      Picker("Sort garages", selection: $shortestWalk) {
        Text("Lowest price").tag(false)
        Text("Shortest walk").tag(true)
      }
      .pickerStyle(.segmented).padding(.vertical, 5)
      ForEach(choices) { garage in
        let best = garage == choices.first
        Button {
          state = .garage(garage)
        } label: {
          VStack(alignment: .leading, spacing: 11) {
            HStack {
              Text(garage.name).font(.system(size: 21, weight: .bold))
                .tracking(-0.5).minimumScaleFactor(0.75).lineLimit(1)
              Spacer()
              Image(systemName: "arrow.up.right").font(.system(size: 17, weight: .bold))
            }
            .foregroundStyle(best ? Color.white : .ink)
            HStack(spacing: 10) {
              Label("\(garage.walkMinutes) min walk", systemImage: "figure.walk")
              Spacer()
              Text("\(garage.total) open")
                .fontWeight(.semibold)
                .padding(.horizontal, 10).padding(.vertical, 5)
                .foregroundStyle(best ? Color.ink : .pine)
                .background(best ? Color.signal : .pine.opacity(0.10), in: Capsule())
            }
            .font(.system(size: 15)).foregroundStyle(best ? Color.white.opacity(0.85) : .muted)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
              Text(price(garage.hourlyCents))
                .font(.system(size: 27, weight: .semibold, design: .rounded))
              Text("/ hour").font(.system(size: 15))
            }
            .foregroundStyle(best ? Color.signal : .ink)
          }
          .padding(.horizontal, 19).padding(.vertical, 15)
          .background(best ? Color.ink : .white, in: RoundedRectangle(cornerRadius: 22))
        }
        .accessibilityIdentifier("garage.\(garage.id)")
      }
      Text("Demo garages and walking times").font(.system(size: 13))
        .foregroundStyle(Color.muted).frame(maxWidth: .infinity)
    }
  }

  private func levels(_ garage: Garage) -> some View {
    VStack(alignment: .leading, spacing: 17) {
      heading(
        "CHOOSE A LEVEL", garage.name,
        "\(garage.walkMinutes) min walk to Portland State  ·  \(price(garage.hourlyCents))/hr")
      HStack(alignment: .firstTextBaseline) {
        Text("\(garage.total)").font(.system(size: 42, weight: .bold, design: .rounded))
          .foregroundStyle(Color.signal)
        Text("of \(garage.openings.count * Bay.capacity) spaces open")
          .font(.system(size: 18, weight: .medium)).foregroundStyle(.white)
        Spacer()
      }
      .padding(20).background(Color.ink, in: RoundedRectangle(cornerRadius: 22))
      ForEach(garage.openings.indices, id: \.self) { index in
        let level = index + 1
        let count = garage.openings[index]
        Button {
          state = .space(Bay(garage: garage, level: level))
        } label: {
          VStack(alignment: .leading, spacing: 14) {
            HStack {
              Text("Level \(level)").font(.system(size: 21, weight: .bold))
              Spacer()
              Text("\(count) open").foregroundStyle(Color.pine)
              Image(systemName: "chevron.right").font(.system(size: 13))
            }
            .font(.system(size: 16, weight: .semibold))
            HStack(spacing: 3) {
              ForEach(0..<Bay.capacity, id: \.self) { slot in
                RoundedRectangle(cornerRadius: 2)
                  .fill(slot < count ? Color.pine : Color.ink.opacity(0.13))
                  .frame(height: 17)
              }
            }
            .accessibilityHidden(true)
            Text(index == 1 ? "B12 available by the stairs" : "\(Bay.capacity - count) occupied")
              .font(.system(size: 14)).foregroundStyle(Color.muted)
          }
          .padding(18).background(.white, in: RoundedRectangle(cornerRadius: 20))
        }
        .accessibilityIdentifier("level.\(level)")
      }
    }
  }

  private func details(_ visit: Visit, active: Bool) -> some View {
    let bay = visit.bay
    return VStack(spacing: 14) {
      detail("parkingsign.circle", "Space", "\(bay.levelName)  ·  \(bay.label)")
      Divider()
      detail("clock", "Hourly rate", price(bay.garage.hourlyCents))
      Divider()
      if active {
        detail(
          "square.grid.2x2", "Open spaces",
          "\(bay.levelOpenWhileParked) on level  ·  \(bay.garageOpenWhileParked) total")
      } else {
        detail("creditcard", "Payment", "Demo card  •• 42")
      }
    }
    .padding(18)
    .background(Color.white, in: RoundedRectangle(cornerRadius: 20))
  }

  private func advance(_ action: String) -> some View {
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

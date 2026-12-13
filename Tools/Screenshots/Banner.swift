import Raedam
import SwiftUI

/// Landscape preview for the repository. The phone shows the exact same frame as the MP4.
struct Banner<Screen: View>: View {
  let state: DriverState
  let now: Date
  let frame: Int
  let screen: Screen
  private let ink = Color(red: 33 / 255, green: 27 / 255, blue: 45 / 255)
  private let mint = Color(red: 184 / 255, green: 249 / 255, blue: 106 / 255)

  var body: some View {
    ZStack {
      ink
      HStack(spacing: 20) {
        VStack(alignment: .leading, spacing: 0) {
          HStack(spacing: 20) {
            Wordmark(color: .white)
            Rectangle().fill(Color.white.opacity(0.35)).frame(width: 1, height: 18)
            Text("DRIVER").tracking(2.5).font(.system(size: 13, weight: .semibold))
          }
          Spacer()
          Text(stage)
            .font(.system(size: 15, weight: .semibold, design: .monospaced)).tracking(1.5)
            .foregroundStyle(mint)
          Text(main).font(.system(size: 68, weight: .bold)).tracking(-2.8).monospacedDigit()
            .padding(.top, 12)
          Text(detail)
            .font(.system(size: 28, weight: .medium)).foregroundStyle(.white.opacity(0.8))
            .padding(.top, 4)
          Spacer()
          Label(Visit.garage + "   ·   Portland, OR", systemImage: "mappin.and.ellipse")
            .font(.system(size: 16, weight: .medium))
          HStack(spacing: 7) {
            ForEach(0..<3) { index in
              let start = [0, 78, 306][index]
              let span = [78, 228, 99][index]
              let progress = max(0, min(1, Double(frame - start) / Double(span)))
              ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.18)).frame(width: 113, height: 4)
                Capsule().fill(mint).frame(width: 113 * progress, height: 4)
              }
            }
          }.padding(.top, 24)
        }
        .foregroundStyle(Color.white)
        .padding(.vertical, 66).padding(.leading, 62)
        Spacer()
        ZStack {
          Circle().fill(mint.opacity(0.10)).frame(width: 406, height: 406)
          ForEach([350, 404, 458], id: \.self) { size in
            Circle().stroke(mint.opacity(0.32), lineWidth: 1.5)
              .frame(width: CGFloat(size), height: CGFloat(size))
          }
          screen.clipShape(RoundedRectangle(cornerRadius: 42))
            .overlay(RoundedRectangle(cornerRadius: 42).stroke(.white.opacity(0.34), lineWidth: 7))
            .scaleEffect(0.595)
        }
        .frame(width: 440, height: 540)
      }
    }
    .frame(width: 960, height: 540)
    .clipped()
  }

  private var stage: String {
    switch state {
    case .arrival: "01    ARRIVAL"
    case .parked: "02    PARKING ACTIVE"
    case .receipt: "03    RECEIPT"
    }
  }

  private var main: String {
    switch state {
    case .arrival: return "Space " + Visit.stall
    case .parked(let visit):
      let seconds = visit.seconds(at: now)
      return String(format: "%02d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60)
    case .receipt(let visit):
      return String(format: "$%.2f total", Double(visit.cents(at: now)) / 100)
    }
  }

  private var detail: String {
    switch state {
    case .arrival: return Visit.floor + "   ·   $2.00 per hour"
    case .parked(let visit):
      return String(format: "$%.2f so far", Double(visit.cents(at: now)) / 100)
    case .receipt(let visit):
      return "\(visit.seconds(at: now) / 60) minutes in " + Visit.stall
    }
  }
}

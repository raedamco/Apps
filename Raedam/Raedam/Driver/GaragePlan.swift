import SwiftUI

extension Color {
  static let ink = Color(red: 33 / 255, green: 27 / 255, blue: 45 / 255)
  static let signal = Color(red: 184 / 255, green: 249 / 255, blue: 106 / 255)
  static let pine = Color(red: 31 / 255, green: 112 / 255, blue: 79 / 255)
  static let paper = Color(red: 248 / 255, green: 248 / 255, blue: 244 / 255)
  static let muted = Color(red: 100 / 255, green: 96 / 255, blue: 107 / 255)
}

/// Raedam's lowercase wordmark, drawn at the source artwork's 386 × 66 view box.
public struct Wordmark: View {
  let color: Color
  public init(color: Color? = nil) { self.color = color ?? .ink }

  public var body: some View {
    Canvas { context, size in
      context.scaleBy(x: size.width / 386, y: size.height / 66)
      let path = Path { path in
        path.move(to: CGPoint(x: 6, y: 58))
        path.addLine(to: CGPoint(x: 6, y: 40))
        path.addQuadCurve(to: CGPoint(x: 25, y: 22), control: CGPoint(x: 6, y: 22))
        for x: CGFloat in [72, 203, 274] {
          path.addEllipse(in: CGRect(x: x - 18, y: 22, width: 36, height: 36))
          path.move(to: CGPoint(x: x + 18, y: 40))
          path.addLine(to: CGPoint(x: x + 18, y: x == 203 ? 5 : 58))
        }
        path.move(to: CGPoint(x: 139, y: 40))
        path.addArc(
          center: CGPoint(x: 139, y: 40), radius: 18,
          startAngle: .zero, endAngle: .degrees(-310), clockwise: true)
        for x: CGFloat in [327, 353.5] {
          path.move(to: CGPoint(x: x, y: 58))
          path.addArc(
            center: CGPoint(x: x + 13.25, y: 35), radius: 13.25,
            startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
          path.addLine(to: CGPoint(x: x + 26.5, y: 58))
        }
      }
      context.stroke(
        path, with: .color(color), style: .init(lineWidth: 7.6, lineCap: .round, lineJoin: .round))
    }
    .frame(width: 116, height: 20)
    .accessibilityLabel("Raedam")
  }
}

/// Every marked bay has the same availability as the selected level.
struct GaragePlan: View {
  let bay: Bay
  let choose: (Bay) -> Void

  var body: some View {
    VStack(spacing: 6) {
      HStack {
        Text(bay.levelName)
        Spacer()
        Text("\(bay.openings.count) of \(Bay.capacity) open").foregroundStyle(Color.signal)
      }
      .font(.system(size: 14, weight: .semibold)).padding(.bottom, 6)
      row(0)
      HStack {
        Label("Stairs", systemImage: "stairs")
        Image(systemName: "arrow.down.right").font(.caption)
        Spacer()
        Image(systemName: "arrow.right")
        Spacer()
        Image(systemName: "arrow.right")
      }
      .font(.system(size: 13, weight: .semibold)).frame(height: 23)
      row(1)
      row(2)
      HStack {
        Image(systemName: "arrow.left")
        Spacer()
        Image(systemName: "arrow.left")
        Spacer()
        Label("Ramp", systemImage: "arrow.turn.up.left")
      }
      .font(.system(size: 13, weight: .semibold)).frame(height: 23)
      row(3)
      HStack(spacing: 6) {
        Circle().fill(Color.signal).frame(width: 8)
        Text("Selected")
        Spacer()
        Circle().stroke(Color.signal).frame(width: 8)
        Text("Open")
        Spacer()
        Circle().fill(Color.white.opacity(0.35)).frame(width: 8)
        Text("Occupied")
      }
      .font(.system(size: 12)).frame(height: 18).padding(.top, 6)
    }
    .foregroundStyle(.white)
    .padding(16)
    .background(Color.ink, in: RoundedRectangle(cornerRadius: 23))
    .accessibilityElement(children: .contain)
    .accessibilityLabel("Garage plan, \(bay.levelName)")
  }

  private func row(_ row: Int) -> some View {
    HStack(spacing: 3) {
      ForEach(1...10, id: \.self) { column in
        let number = row * 10 + column
        let selected = number == bay.number
        let open = bay.openings.contains(number)
        let label = Bay.label(number)
        Button {
          if let next = bay.selecting(number) { choose(next) }
        } label: {
          Text(label)
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .minimumScaleFactor(0.64)
            .lineLimit(1)
            .foregroundStyle(selected ? Color.ink : open ? .signal : .white.opacity(0.5))
            .frame(maxWidth: .infinity, minHeight: 36)
            .background(
              selected ? Color.signal : Color.white.opacity(0.09),
              in: RoundedRectangle(cornerRadius: 5)
            )
            .overlay {
              RoundedRectangle(cornerRadius: 5)
                .stroke(open ? Color.signal : .white.opacity(0.18), lineWidth: 1)
            }
        }
        .disabled(!open)
        .accessibilityLabel("\(label), \(selected ? "selected" : open ? "open" : "occupied")")
        .accessibilityIdentifier("bay.\(label)")
      }
    }
  }
}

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

/// A schematic of the garage rather than a network map or the device's location.
struct GaragePlan: View {
  var body: some View {
    Canvas { context, size in
      context.translateBy(x: size.width / 2, y: size.height / 2)
      context.rotate(by: .degrees(-12))
      let mark = Color.white.opacity(0.32)
      for row in [-1, 1] {
        for index in -6...6 {
          let x = CGFloat(index * 52)
          let y: CGFloat = row == 1 ? 39 : -127
          let selected = row == 1 && index == 0
          let stall = CGRect(x: x - 26, y: y, width: 52, height: 88)
          context.stroke(Path(stall), with: .color(mark), lineWidth: 1)
          if selected {
            context.fill(Path(stall.insetBy(dx: 1, dy: 1)), with: .color(.signal.opacity(0.22)))
            context.stroke(Path(stall), with: .color(.signal), lineWidth: 2)
          }
          if selected || (index + row * 2) % 3 != 0 {
            drawCar(&context, at: CGPoint(x: x, y: stall.midY), selected: selected)
          }
        }
      }

      var lane = Path()
      lane.move(to: CGPoint(x: -320, y: 0))
      lane.addLine(to: CGPoint(x: 320, y: 0))
      context.stroke(lane, with: .color(mark), style: .init(lineWidth: 1.5, dash: [10, 8]))
      for x in [-114, 114] {
        context.draw(
          Text(Image(systemName: "arrow.right")).font(.system(size: 23, weight: .bold))
            .foregroundColor(.white), at: CGPoint(x: x, y: 0))
      }
    }
    .overlay {
      VStack(spacing: -4) {
        Text(Visit.stall).font(.system(size: 28, weight: .bold, design: .rounded))
          .foregroundStyle(Color.ink).padding(.horizontal, 16).padding(.vertical, 9)
          .background(Color.signal, in: RoundedRectangle(cornerRadius: 14))
        Image(systemName: "arrowtriangle.down.fill").font(.system(size: 18)).foregroundStyle(
          Color.signal)
      }
      .offset(x: 6, y: -4)
    }
    .frame(height: 212)
    .background(Color.ink, in: RoundedRectangle(cornerRadius: 24))
    .clipShape(RoundedRectangle(cornerRadius: 24))
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("Garage plan, \(Visit.floor), space \(Visit.stall)")
  }

  private func drawCar(_ context: inout GraphicsContext, at origin: CGPoint, selected: Bool) {
    let body: Color = selected ? .signal : Color(red: 0.4, green: 0.38, blue: 0.45)
    let glass: Color = selected ? .ink : .ink.opacity(0.6)
    var car = context
    car.translateBy(x: origin.x, y: origin.y)
    func roundedRect(_ rect: CGRect, _ radius: CGFloat, _ color: Color) {
      car.fill(Path(roundedRect: rect, cornerRadius: radius), with: .color(color))
    }
    roundedRect(CGRect(x: -17, y: -35, width: 34, height: 70), 9, body)
    roundedRect(CGRect(x: -20, y: -13, width: 40, height: 4), 2, body)
    roundedRect(CGRect(x: -14, y: -22, width: 28, height: 45), 6, glass)
    roundedRect(CGRect(x: -11, y: -11, width: 22, height: 27), 4, body)
    for x in [-13, 6] {
      roundedRect(CGRect(x: x, y: -33, width: 7, height: 3), 2, .white.opacity(0.7))
    }
  }
}

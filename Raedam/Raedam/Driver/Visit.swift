import Foundation

/// Sample garages within walking distance of Portland State University.
public enum Garage: String, Codable, Sendable, CaseIterable, Identifiable {
  case riverplace, parkBlocks, campus
  public var id: String { rawValue }

  var name: String {
    switch self {
    case .riverplace: Visit.garage
    case .parkBlocks: "Park Blocks Garage"
    case .campus: "Campus Center Garage"
    }
  }

  var hourlyCents: Int {
    switch self {
    case .riverplace: Visit.hourlyCents
    case .parkBlocks: 250
    case .campus: 350
    }
  }

  var walkMinutes: Int {
    switch self {
    case .riverplace: 4
    case .parkBlocks: 6
    case .campus: 8
    }
  }

  static var nearestAvailable: [Garage] {
    allCases.filter { $0.total > 0 }.sorted { $0.walkMinutes < $1.walkMinutes }
  }

  var openings: [Int] {
    switch self {
    case .riverplace: [6, 11, 19]
    case .parkBlocks: [5, 6, 3]
    case .campus: [2, 3, 2]
    }
  }

  var total: Int { openings.reduce(0, +) }
}

/// A floor has four rows of ten bays. B12 is the closest open bay to the stairwell.
public struct Bay: Codable, Equatable, Sendable {
  static let capacity = 40
  static let recommended = 12
  static let sample = Bay(garage: .riverplace, level: 2)
  private static let order = [
    12, 3, 8, 17, 19, 25, 27, 30, 32, 34, 39, 5, 15, 24, 26, 29, 33, 36, 38,
  ]

  let garage: Garage
  let level: Int
  let number: Int

  init(garage: Garage, level: Int, number: Int = recommended) {
    self.garage = garage
    self.level = level
    self.number = number
  }

  public init(from decoder: Decoder) throws {
    let fields = try decoder.container(keyedBy: CodingKeys.self)
    let garage = try fields.decode(Garage.self, forKey: .garage)
    let level = try fields.decode(Int.self, forKey: .level)
    let number = try fields.decode(Int.self, forKey: .number)
    guard (1...garage.openings.count).contains(level),
      (1...Self.capacity).contains(number)
    else {
      throw DecodingError.dataCorruptedError(
        forKey: .number, in: fields, debugDescription: "Bay outside the garage floor plan")
    }
    self.init(garage: garage, level: level, number: number)
  }

  static func label(_ number: Int) -> String {
    let row = ["A", "B", "C", "D"][(number - 1) / 10]
    return row + String(number)
  }

  var label: String { Self.label(number) }
  var openings: ArraySlice<Int> { Self.order.prefix(garage.openings[level - 1]) }
  var levelOpenWhileParked: Int { openings.count - 1 }
  var garageOpenWhileParked: Int { garage.total - 1 }
  var levelName: String { "Level \(level)" }

  func selecting(_ next: Int) -> Bay? {
    guard openings.contains(next) else { return nil }
    return Bay(garage: garage, level: level, number: next)
  }
}

/// One simulated garage visit. The clock uses elapsed time, including time spent in the background.
public struct Visit: Equatable, Sendable, Codable, Identifiable {
  public let id: UUID
  public let start: Date
  public private(set) var end: Date?
  private var skippedMinutes = 0

  public static let hourlyCents = 200
  public static let garage = "Riverplace Garage"
  public static let stall = "B12"
  public static let floor = "Level 2"

  // Older receipts predate the finder and always used Riverplace B12.
  private var selection: Bay?
  var bay: Bay { selection ?? .sample }

  public init(start: Date, bay: Bay? = nil) {
    selection = bay
    id = UUID()
    self.start = start
  }

  public func seconds(at date: Date) -> Int {
    max(0, Int((end ?? date).timeIntervalSince(start))) + skippedMinutes * 60
  }

  public func cents(at date: Date) -> Int {
    // Prorate at one-second resolution and round once, to the nearest cent.
    (seconds(at: date) * bay.garage.hourlyCents + 1800) / 3600
  }

  public mutating func skipQuarterHour() {
    guard end == nil else { return }
    skippedMinutes += 15
  }

  public mutating func finish(at date: Date) {
    guard end == nil else { return }
    end = max(date, start)
  }
}

public enum DriverState: Equatable, Sendable, Codable {
  case arrival
  case garage(Garage)
  case space(Bay)
  case parked(Visit)
  case receipt(Visit)

  public mutating func advance(at date: Date) {
    switch self {
    case .arrival, .garage:
      return
    case .space(let bay):
      guard bay.openings.contains(bay.number) else { return }
      self = .parked(Visit(start: date, bay: bay))
    case .parked(var visit):
      visit.finish(at: date)
      self = .receipt(visit)
    case .receipt:
      self = .arrival
    }
  }

  public mutating func skipQuarterHour() {
    guard case .parked(var visit) = self else { return }
    visit.skipQuarterHour()
    self = .parked(visit)
  }
}

/// Keep the most recent 20 receipts and any active session in one on-device snapshot.
struct DriverJournal: Equatable, Codable {
  private(set) var state: DriverState = .arrival
  private(set) var history: [Visit] = []

  mutating func record(_ next: DriverState) {
    state = next
    if case .receipt(let visit) = next, visit.id != history.first?.id {
      history = [visit] + history.prefix(19)
    }
  }

  mutating func clearHistory() {
    history.removeAll()
    if case .receipt = state { state = .arrival }
  }
}

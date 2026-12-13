import Foundation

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

  public init(start: Date) {
    id = UUID()
    self.start = start
  }

  public func seconds(at date: Date) -> Int {
    max(0, Int((end ?? date).timeIntervalSince(start))) + skippedMinutes * 60
  }

  public func cents(at date: Date) -> Int {
    // Prorate at one-second resolution and round once, to the nearest cent.
    (seconds(at: date) * Self.hourlyCents + 1800) / 3600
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
  case parked(Visit)
  case receipt(Visit)

  public mutating func advance(at date: Date) {
    switch self {
    case .arrival:
      self = .parked(Visit(start: date))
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

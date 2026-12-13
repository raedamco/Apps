import Foundation
import Testing

@testable import Raedam

private let start = Date(timeIntervalSince1970: 1_700_000_000)

@Test func visitLifecycle() {
  var state: DriverState = .arrival
  state.advance(at: start)
  state.skipQuarterHour()
  state.skipQuarterHour()
  state.advance(at: start.addingTimeInterval(900))
  guard case .receipt(let visit) = state else {
    Issue.record("Missing receipt")
    return
  }
  #expect(visit.seconds(at: .distantFuture) == 2700)
  #expect(visit.cents(at: .distantFuture) == 150)
  state.advance(at: .distantFuture)
  #expect(state == .arrival)
}

@Test func receiptIsImmutable() {
  var visit = Visit(start: start)
  visit.finish(at: start.addingTimeInterval(3600))
  let receipt = visit
  visit.finish(at: .distantFuture)
  visit.skipQuarterHour()
  #expect(visit == receipt)
  #expect(visit.cents(at: .distantFuture) == 200)
}

@Test func clockChangesAndRounding() {
  let visit = Visit(start: start)
  #expect(visit.seconds(at: .distantPast) == 0)
  #expect(visit.cents(at: start.addingTimeInterval(8)) == 0)
  #expect(visit.cents(at: start.addingTimeInterval(9)) == 1)
  #expect(visit.cents(at: start.addingTimeInterval(2232)) == 124)
}

@Test func restoringParkedVisit() throws {
  var state: DriverState = .parked(Visit(start: start))
  state.skipQuarterHour()
  let data = try JSONEncoder().encode(state)
  #expect(try JSONDecoder().decode(DriverState.self, from: data) == state)
}

@Test func historyKeepsLatestReceiptsAndPreservesActiveSession() throws {
  var journal = DriverJournal()
  for day in 1...25 {
    var visit = Visit(start: start.addingTimeInterval(Double(day) * 86400))
    visit.skipQuarterHour()
    visit.finish(at: visit.start)
    journal.record(.receipt(visit))
    journal.record(.receipt(visit))
  }
  #expect(journal.history.count == 20)
  #expect(journal.history.first?.start == start.addingTimeInterval(25 * 86400))
  #expect(journal.history.last?.start == start.addingTimeInterval(6 * 86400))
  let snapshot = try JSONEncoder().encode(journal)
  #expect(try JSONDecoder().decode(DriverJournal.self, from: snapshot) == journal)
  let active = DriverState.parked(Visit(start: start))
  journal.record(active)
  journal.clearHistory()
  #expect(journal.history.isEmpty)
  #expect(journal.state == active)
}

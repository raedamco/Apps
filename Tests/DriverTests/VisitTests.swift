import Foundation
import Testing

@testable import Raedam

private let start = Date(timeIntervalSince1970: 1_700_000_000)

@Test func visitLifecycle() {
  var state: DriverState = .space(.sample)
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

@Test func selectingAnOpenBayIsRequired() {
  var state: DriverState = .arrival
  state.advance(at: start)
  #expect(state == .arrival)
  state = .garage(.riverplace)
  state.advance(at: start)
  #expect(state == .garage(.riverplace))
  let occupied = Bay(garage: .riverplace, level: 2, number: 1)
  state = .space(occupied)
  state.advance(at: start)
  #expect(state == .space(occupied))
  #expect(Bay.sample.selecting(1) == nil)
}

@Test func riverplaceWalkthrough() throws {
  let bay = Bay.sample
  #expect(bay.garage.openings == [6, 11, 19])
  #expect(bay.levelName == "Level 2")
  #expect(bay.label == "B12")
  #expect(bay.garage.total == 36)
  #expect(bay.openings.count == 11)
  var state: DriverState = .space(bay)
  state.advance(at: start)
  guard case .parked(let active) = state else {
    Issue.record("Expected an active visit")
    return
  }
  #expect(active.bay.levelOpenWhileParked == 10)
  #expect(active.bay.garageOpenWhileParked == 35)
  for _ in 0..<3 { state.skipQuarterHour() }
  state.advance(at: start.addingTimeInterval(6))
  guard case .receipt(let receipt) = state else {
    Issue.record("Expected a receipt")
    return
  }
  #expect(receipt.cents(at: .distantFuture) == 150)
  #expect(receipt.bay.openings.count == 11)
}

@Test func everyGaragePreservesChoiceAndRate() throws {
  for garage in Garage.allCases {
    for index in garage.openings.indices {
      let level = Bay(garage: garage, level: index + 1)
      #expect(Set(level.openings).count == garage.openings[index])
      for number in level.openings {
        let choice = try #require(level.selecting(number))
        var visit = Visit(start: start, bay: choice)
        visit.finish(at: start.addingTimeInterval(3600))
        let saved = try JSONEncoder().encode(visit)
        let restored = try JSONDecoder().decode(Visit.self, from: saved)
        #expect(restored.bay == choice)
        #expect(restored.cents(at: .now) == garage.hourlyCents)
      }
    }
  }
  #expect(Visit(start: start).bay == .sample)
}

@Test func invalidSavedBaysDoNotReachFloorPlan() throws {
  for malformed in [Bay(garage: .campus, level: 4), Bay(garage: .parkBlocks, level: 2, number: 41)]
  {
    let bytes = try JSONEncoder().encode(malformed)
    #expect(throws: DecodingError.self) { try JSONDecoder().decode(Bay.self, from: bytes) }
  }
}

@Test func finderShowsOpenGaragesByWalkTime() {
  let options = Garage.nearestAvailable
  #expect(options.map(\.walkMinutes) == [4, 6, 8])
  #expect(options.map(\.total) == [36, 14, 7])
  #expect(options.first == .riverplace)
  #expect(options.allSatisfy { $0.total > 0 })
}

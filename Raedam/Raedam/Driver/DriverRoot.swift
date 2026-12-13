import SwiftUI

public struct DriverRoot: View {
  public init() {}
  @AppStorage("raedam.visits.v1") private var saved = Data()
  @State private var journal = DriverJournal()
  @State private var showingHistory = false
  @State private var restored = false

  public var body: some View {
    GeometryReader { bounds in
      ScrollView {
        TimelineView(.periodic(from: .now, by: 1)) { context in
          DriverScreen(
            state: Binding(
              get: { journal.state },
              set: { journal.record($0) }
            ),
            now: context.date
          ) { showingHistory = true }
        }
        .frame(maxWidth: .infinity, minHeight: bounds.size.height)
      }
      .scrollBounceBehavior(.basedOnSize)
    }
    .background(Color.paper.ignoresSafeArea())
    .preferredColorScheme(.light)
    .onAppear {
      guard !restored else { return }
      restored = true
      guard let previous = try? JSONDecoder().decode(DriverJournal.self, from: saved) else {
        return
      }
      journal = previous
    }
    .onChange(of: journal) {
      if let data = try? JSONEncoder().encode(journal) { saved = data }
    }
    .sheet(isPresented: $showingHistory) {
      NavigationStack {
        List(journal.history) { visit in
          HStack {
            VStack(alignment: .leading, spacing: 5) {
              Text(visit.bay.garage.name).font(.headline)
              Text("\(visit.bay.levelName) · \(visit.bay.label)").font(.caption)
              Text(visit.start.formatted(date: .abbreviated, time: .shortened))
                .font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            Text(Double(visit.cents(at: .now)) / 100, format: .currency(code: "USD"))
              .monospacedDigit()
          }
        }
        .overlay {
          if journal.history.isEmpty {
            ContentUnavailableView(
              "No receipts yet", systemImage: "parkingsign.circle",
              description: Text("End a demo session to see your first receipt."))
          }
        }
        .navigationTitle("Parking history")
        .toolbar {
          ToolbarItem(placement: .confirmationAction) {
            Button("Done") { showingHistory = false }
          }
          ToolbarItem(placement: .cancellationAction) {
            Button("Clear history", role: .destructive) {
              journal.clearHistory()
            }.disabled(journal.history.isEmpty)
          }
        }
      }
    }
  }
}

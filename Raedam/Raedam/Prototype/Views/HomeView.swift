#if DEBUG
  //
  //  HomeView.swift
  //  Raedam
  //
  //  Created by Omar Waked on 5/15/21.
  //
  //

  import SwiftUI
  import MapKit

  struct HomeView: View {
    @EnvironmentObject var parkingViewModel: ParkingViewModel
    @EnvironmentObject var authViewModel: AuthViewModel
    @Binding var tab: Int
    @State private var starting = false
    @State private var selected: ParkingSession?
    @State private var region = MKCoordinateRegion(
      center: CLLocationCoordinate2D(latitude: 45.51, longitude: -122.68),
      span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
    )

    var body: some View {
      NavigationStack {
        ScrollView {
          VStack(spacing: 20) {
            // Header
            headerSection

            // Active Parking Session
            if !parkingViewModel.activeSessions.isEmpty {
              activeParkingSection
            }

            // Quick Actions
            quickActionsSection

            // Recent Activity
            recentActivitySection

            // Map Preview
            mapPreviewSection
          }
          .padding()
        }
        .navigationTitle("Home")
        .navigationBarTitleDisplayMode(.large)
        .refreshable {
          await refreshData()
        }
      }
      .sheet(isPresented: $starting) { StartParkingSheet() }
      .sheet(item: $selected) { ParkingSessionDetailSheet(session: $0) }
      .onAppear {
        Task {
          await parkingViewModel.requestLocationPermission()
          await parkingViewModel.getCurrentLocation()
          await parkingViewModel.loadParkingHistory()
        }
      }
    }

    private var headerSection: some View {
      VStack(alignment: .leading, spacing: 8) {
        HStack {
          VStack(alignment: .leading) {
            Text("Welcome back,")
              .font(.title2)
              .foregroundColor(.secondary)

            Text(authViewModel.currentUser?.firstName ?? "User")
              .font(.largeTitle)
              .fontWeight(.bold)
          }

          Spacer()

          Button(action: {
            tab = 3
          }) {
            Image(systemName: "person.circle.fill")
              .font(.system(size: 50))
              .foregroundColor(.blue)
          }
        }

        if parkingViewModel.currentLocation != nil {
          HStack {
            Image(systemName: "location.fill")
              .foregroundColor(.red)
            Text("Location available")
              .font(.subheadline)
              .foregroundColor(.secondary)
          }
        }
      }
      .padding()
      .background(Color(.systemGray6))
      .cornerRadius(15)
    }

    private var activeParkingSection: some View {
      VStack(alignment: .leading, spacing: 12) {
        HStack {
          Image(systemName: "car.fill")
            .foregroundColor(.green)
          Text("Active Parking")
            .font(.headline)
            .fontWeight(.semibold)
          Spacer()
          Text("\(parkingViewModel.activeSessions.count)")
            .font(.caption)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.green)
            .foregroundColor(.white)
            .clipShape(Capsule())
        }

        ForEach(parkingViewModel.activeSessions, id: \.id) { session in
          ActiveParkingCard(session: session) {
            selected = session
          }
        }
      }
      .padding()
      .background(Color(.systemGray6))
      .cornerRadius(15)
    }

    private var quickActionsSection: some View {
      VStack(alignment: .leading, spacing: 12) {
        Text("Quick Actions")
          .font(.headline)
          .fontWeight(.semibold)

        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 16) {
          QuickActionButton(
            title: "Start Parking",
            icon: "car.fill",
            color: .green
          ) {
            starting = true
          }

          QuickActionButton(
            title: "Parking Map",
            icon: "location.fill",
            color: .blue
          ) {
            tab = 1
          }

          QuickActionButton(
            title: "Payment",
            icon: "creditcard.fill",
            color: .orange
          ) {
            tab = 2
          }

          QuickActionButton(
            title: "History",
            icon: "clock.fill",
            color: .purple
          ) {
            tab = 1
          }
        }
      }
      .padding()
      .background(Color(.systemGray6))
      .cornerRadius(15)
    }

    private var recentActivitySection: some View {
      VStack(alignment: .leading, spacing: 12) {
        Text("Recent Activity")
          .font(.headline)
          .fontWeight(.semibold)

        if parkingViewModel.parkingHistory.isEmpty {
          Text("No recent parking activity")
            .font(.subheadline)
            .foregroundColor(.secondary)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding()
        } else {
          ForEach(parkingViewModel.parkingHistory.prefix(3), id: \.id) { session in
            RecentActivityRow(session: session)
          }
        }
      }
      .padding()
      .background(Color(.systemGray6))
      .cornerRadius(15)
    }

    private var mapPreviewSection: some View {
      VStack(alignment: .leading, spacing: 12) {
        Text("Map Preview")
          .font(.headline)
          .fontWeight(.semibold)

        Map(initialPosition: .region(region)) {
          if let location = parkingViewModel.activeSessions.first?.location {
            Marker(location.address, coordinate: location.coordinate).tint(.green)
          }
        }
        .frame(height: 200)
        .clipShape(RoundedRectangle(cornerRadius: 15))
      }
      .padding()
      .background(Color(.systemGray6))
      .cornerRadius(15)
    }

    private func refreshData() async {
      await parkingViewModel.loadParkingHistory()
      await parkingViewModel.getCurrentLocation()
    }
  }

  struct RecentActivityRow: View {
    let session: ParkingSession

    var body: some View {
      HStack {
        VStack(alignment: .leading, spacing: 4) {
          if let location = session.location {
            Text(location.address)
              .font(.subheadline)
              .lineLimit(1)
          } else {
            Text("Unknown Location")
              .font(.subheadline)
              .foregroundColor(.secondary)
          }

          Text("\(session.startTime, style: .date)")
            .font(.caption)
            .foregroundColor(.secondary)
        }

        Spacer()

        VStack(alignment: .trailing, spacing: 4) {
          Text(session.formattedCost)
            .font(.subheadline)
            .fontWeight(.semibold)

          Text(session.formattedDuration)
            .font(.caption)
            .foregroundColor(.secondary)
        }
      }
      .padding()
      .background(Color.white)
      .cornerRadius(10)
    }
  }

  #Preview {
    HomeView(tab: .constant(0))
      .environmentObject(ParkingViewModel())
      .environmentObject(AuthViewModel())
  }
#endif

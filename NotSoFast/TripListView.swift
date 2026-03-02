//
//  TripListView.swift
//  NotSoFast
//
//  Created by Risko Ruus on 11.02.2026.
//

import SwiftUI
import SwiftData

struct TripListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Trip.startDate, order: .reverse) private var trips: [Trip]
    @Binding var navigationPath: NavigationPath
    
    var body: some View {
        Group {
            if trips.isEmpty {
                ContentUnavailableView(
                    "No Trips Recorded",
                    systemImage: "bus",
                    description: Text("Tap the + button to start recording a trip")
                )
            } else {
                List {
                    ForEach(trips) { trip in
                        NavigationLink(value: trip) {
                            TripRowView(trip: trip)
                        }
                    }
                    .onDelete(perform: deleteTrips)
                }
            }
        }
        .navigationTitle("My Trips")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                EditButton()
            }
            ToolbarItem(placement: .primaryAction) {
                Button {
                    navigationPath.append(AppDestination.recording)
                } label: {
                    Label("New Trip", systemImage: "plus")
                }
            }
        }
    }
    
    private func deleteTrips(offsets: IndexSet) {
        withAnimation {
            for index in offsets {
                modelContext.delete(trips[index])
            }
        }
    }
}

struct TripRowView: View {
    let trip: Trip
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                // Date and time
                VStack(alignment: .leading, spacing: 2) {
                    Text(trip.startDate, format: .dateTime.day().month().year())
                        .font(.headline)
                    Text(trip.startDate, format: .dateTime.hour().minute())
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                // Status indicator
                if trip.isRecording {
                    Label("Recording", systemImage: "record.circle")
                        .font(.caption)
                        .foregroundStyle(.red)
                } else {
                    Text(trip.formattedDuration)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            
            HStack(spacing: 16) {
                // Max speed indicator
                HStack(spacing: 4) {
                    Image(systemName: "speedometer")
                        .foregroundStyle(trip.maxSpeed > 50 ? .red : .blue)
                    Text("\(Int(trip.maxSpeed)) km/h max")
                        .font(.caption)
                }
                
                // Bus line if available
                if !trip.busLineNumber.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "bus")
                            .foregroundStyle(.secondary)
                        Text("Line \(trip.busLineNumber)")
                            .font(.caption)
                    }
                }
                
                // Over 50 indicator
                if trip.timeOver50 > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                        Text("Over 50")
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    @Previewable @State var navigationPath = NavigationPath()
    NavigationStack {
        TripListView(navigationPath: $navigationPath)
    }
    .modelContainer(for: [Trip.self, SpeedReading.self], inMemory: true)
}

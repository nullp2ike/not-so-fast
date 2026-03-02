//
//  ContentView.swift
//  NotSoFast
//
//  Created by Risko Ruus on 11.02.2026.
//

import SwiftUI
import SwiftData

/// Navigation destinations for the app
enum AppDestination: Hashable {
    case recording
    case tripDetail(Trip)
}

struct ContentView: View {
    @State private var navigationPath = NavigationPath()
    
    var body: some View {
        NavigationStack(path: $navigationPath) {
            TripListView(navigationPath: $navigationPath)
                .navigationDestination(for: AppDestination.self) { destination in
                    switch destination {
                    case .recording:
                        RecordingView(navigationPath: $navigationPath)
                    case .tripDetail(let trip):
                        TripDetailView(trip: trip)
                    }
                }
                // Keep backward compatibility for direct Trip navigation
                .navigationDestination(for: Trip.self) { trip in
                    TripDetailView(trip: trip)
                }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Trip.self, SpeedReading.self, VideoClip.self], inMemory: true)
}

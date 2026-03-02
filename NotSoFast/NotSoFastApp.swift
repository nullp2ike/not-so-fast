//
//  NotSoFastApp.swift
//  NotSoFast
//
//  Created by Risko Ruus on 11.02.2026.
//

import SwiftUI
import SwiftData

@main
struct NotSoFastApp: App {
    private let modelContainer: ModelContainer?
    private let initializationError: Error?
    
    init() {
        let schema = Schema([
            Trip.self,
            SpeedReading.self,
            VideoClip.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            self.modelContainer = try ModelContainer(for: schema, configurations: [modelConfiguration])
            self.initializationError = nil
            
            // Recover any incomplete trips from previous app sessions
            if let container = self.modelContainer {
                TripRecoveryManager.recoverIncompleteTrips(in: container)
            }
        } catch {
            self.modelContainer = nil
            self.initializationError = error
        }
    }

    var body: some Scene {
        WindowGroup {
            if let container = modelContainer {
                ContentView()
                    .modelContainer(container)
            } else {
                DatabaseErrorView(error: initializationError)
            }
        }
    }
}

/// View displayed when the database fails to initialize
struct DatabaseErrorView: View {
    let error: Error?
    
    var body: some View {
        ContentUnavailableView {
            Label("Database Error", systemImage: "exclamationmark.triangle.fill")
        } description: {
            Text("The app's database could not be initialized. Please try restarting the app or reinstalling if the problem persists.")
        } actions: {
            if let error = error {
                Text(error.localizedDescription)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding()
            }
        }
    }
}

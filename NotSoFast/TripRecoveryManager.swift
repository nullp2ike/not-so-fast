//
//  TripRecoveryManager.swift
//  NotSoFast
//
//  Handles recovery of incomplete trips from previous app sessions.
//

import Foundation
import SwiftData

/// Manages recovery of trips that were left in an incomplete state
/// (e.g., app crashed while recording)
enum TripRecoveryManager {
    
    /// Recovers incomplete trips by setting their end date to the last known data point
    /// - Parameter container: The model container to use for database access
    @MainActor
    static func recoverIncompleteTrips(in container: ModelContainer) {
        let context = container.mainContext
        
        // Find all trips without an end date (incomplete recordings)
        let descriptor = FetchDescriptor<Trip>(
            predicate: #Predicate<Trip> { $0.endDate == nil }
        )
        
        do {
            let incompleteTrips = try context.fetch(descriptor)
            
            for trip in incompleteTrips {
                recoverTrip(trip)
            }
            
            if !incompleteTrips.isEmpty {
                try context.save()
                print("Recovered \(incompleteTrips.count) incomplete trip(s)")
            }
        } catch {
            print("Failed to recover incomplete trips: \(error.localizedDescription)")
        }
    }
    
    /// Recovers a single incomplete trip by setting appropriate end date
    private static func recoverTrip(_ trip: Trip) {
        // Try to find the last speed reading timestamp
        let lastReadingTime = trip.speedReadings
            .map { $0.timestamp }
            .max()
        
        // Try to find the last video clip end time
        let lastVideoTime = trip.videoClips
            .compactMap { $0.endTimestamp ?? $0.startTimestamp }
            .max()
        
        // Use the latest of: last reading, last video, or start date + small buffer
        let candidates = [lastReadingTime, lastVideoTime].compactMap { $0 }
        let recoveredEndDate = candidates.max() ?? trip.startDate.addingTimeInterval(1)
        
        trip.endDate = recoveredEndDate
        trip.validateDates()
        trip.updateStatistics()
        
        // Add a note indicating the trip was recovered
        let recoveryNote = "[Auto-recovered: Recording may be incomplete]"
        if !trip.notes.contains(recoveryNote) {
            trip.notes = trip.notes.isEmpty ? recoveryNote : "\(trip.notes)\n\(recoveryNote)"
        }
    }
}

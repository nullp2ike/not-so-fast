//
//  Trip.swift
//  NotSoFast
//
//  Created by Risko Ruus on 11.02.2026.
//

import Foundation
import SwiftData

@Model
final class Trip {
    @Attribute(.unique) var id: UUID
    var startDate: Date
    var endDate: Date?
    var busLineNumber: String
    var licensePlate: String
    var notes: String
    
    // Cached statistics - updated when readings change
    var cachedMaxSpeed: Double = 0
    var cachedAverageSpeed: Double = 0
    var cachedTimeOver50: TimeInterval = 0
    
    // Track last count to avoid redundant recalculation
    @Transient private var lastStatisticsReadingsCount: Int = -1
    
    @Relationship(deleteRule: .cascade, inverse: \SpeedReading.trip)
    var speedReadings: [SpeedReading] = []
    
    @Relationship(deleteRule: .cascade, inverse: \VideoClip.trip)
    var videoClips: [VideoClip] = []
    
    var isRecording: Bool {
        endDate == nil
    }
    
    var duration: TimeInterval? {
        guard let end = endDate else { return nil }
        let interval = end.timeIntervalSince(startDate)
        // Ensure we don't return negative duration
        return max(0, interval)
    }
    
    var formattedDuration: String {
        guard let duration = duration else { return "Recording..." }
        if duration == 0 && endDate != nil {
            return "0:00"
        }
        return duration.formattedDuration
    }
    
    /// Validates and corrects the trip dates if needed
    /// Call this after setting endDate to ensure data integrity
    func validateDates() {
        guard let end = endDate else { return }
        if end < startDate {
            // Swap dates if they're in wrong order
            let temp = startDate
            startDate = end
            endDate = temp
        }
    }
    
    var maxSpeed: Double {
        cachedMaxSpeed
    }
    
    var averageSpeed: Double {
        cachedAverageSpeed
    }
    
    var timeOver50: TimeInterval {
        cachedTimeOver50
    }
    
    /// Updates cached statistics. Call this after adding speed readings.
    /// Uses single-pass algorithm for efficiency with large datasets.
    /// Note: Readings are typically already in chronological order since they're
    /// recorded sequentially, so sorting is O(n) in the best case.
    func updateStatistics() {
        // Skip if already computed for current data
        guard speedReadings.count != lastStatisticsReadingsCount else { return }
        lastStatisticsReadingsCount = speedReadings.count
        
        guard !speedReadings.isEmpty else {
            cachedMaxSpeed = 0
            cachedAverageSpeed = 0
            cachedTimeOver50 = 0
            return
        }
        
        // Sort readings once for all calculations
        // Use a stable sort that's efficient for nearly-sorted data
        let sortedReadings = speedReadings.sorted { $0.timestamp < $1.timestamp }
        
        // Single pass to calculate max, sum (for average), and time over threshold
        var maxSpeed: Double = 0
        var totalSpeed: Double = 0
        var totalTimeOver50: TimeInterval = 0
        let threshold = SpeedThreshold.danger
        
        for i in 0..<sortedReadings.count {
            let reading = sortedReadings[i]
            let speedKmh = reading.speedKmh
            
            // Track max speed
            if speedKmh > maxSpeed {
                maxSpeed = speedKmh
            }
            
            // Accumulate for average
            totalSpeed += speedKmh
            
            // Calculate time over threshold (needs previous reading)
            if i > 0 {
                let previous = sortedReadings[i - 1]
                let intervalDuration = reading.timestamp.timeIntervalSince(previous.timestamp)
                
                // Skip invalid intervals (negative or extremely long)
                guard intervalDuration > 0 && intervalDuration < LocationConstants.maxReadingIntervalSeconds else { continue }
                
                let prevSpeed = previous.speedKmh
                let prevOver = prevSpeed > threshold
                let currOver = speedKmh > threshold
                
                if prevOver && currOver {
                    // Both readings over threshold - count entire interval
                    totalTimeOver50 += intervalDuration
                } else if prevOver && !currOver {
                    // Crossed below threshold - calculate partial time using linear interpolation
                    let speedDiff = prevSpeed - speedKmh
                    if speedDiff > 0 {
                        let fractionOver = min(1.0, max(0, (prevSpeed - threshold) / speedDiff))
                        totalTimeOver50 += intervalDuration * fractionOver
                    }
                } else if !prevOver && currOver {
                    // Crossed above threshold - calculate partial time using linear interpolation
                    let speedDiff = speedKmh - prevSpeed
                    if speedDiff > 0 {
                        let fractionOver = min(1.0, max(0, (speedKmh - threshold) / speedDiff))
                        totalTimeOver50 += intervalDuration * fractionOver
                    }
                }
                // If both under threshold, add nothing
            }
        }
        
        cachedMaxSpeed = maxSpeed
        cachedAverageSpeed = totalSpeed / Double(sortedReadings.count)
        cachedTimeOver50 = totalTimeOver50
    }
    
    init(id: UUID = UUID(), startDate: Date = Date(), busLineNumber: String = "", licensePlate: String = "", notes: String = "") {
        self.id = id
        self.startDate = startDate
        self.busLineNumber = busLineNumber
        self.licensePlate = licensePlate
        self.notes = notes
    }
}

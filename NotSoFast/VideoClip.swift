//
//  VideoClip.swift
//  NotSoFast
//
//  Created by Claude on 12.02.2026.
//

import Foundation
import SwiftData
import CoreLocation

@Model
final class VideoClip {
    @Attribute(.unique) var id: UUID
    var startTimestamp: Date
    var endTimestamp: Date?
    var fileName: String
    var startLatitude: Double?
    var startLongitude: Double?
    var endLatitude: Double?
    var endLongitude: Double?
    var trip: Trip?
    
    var duration: TimeInterval? {
        guard let end = endTimestamp else { return nil }
        let interval = end.timeIntervalSince(startTimestamp)
        // Ensure we don't return negative duration
        return max(0, interval)
    }
    
    var formattedDuration: String {
        guard let duration = duration else { return "Recording..." }
        if duration == 0 && endTimestamp != nil {
            return "0:00"
        }
        return duration.formattedDuration
    }
    
    /// Validates and corrects the clip timestamps if needed
    func validateTimestamps() {
        guard let end = endTimestamp else { return }
        if end < startTimestamp {
            // Swap timestamps if they're in wrong order
            let temp = startTimestamp
            startTimestamp = end
            endTimestamp = temp
        }
    }
    
    var startCoordinate: CLLocationCoordinate2D? {
        CoordinateValidation.coordinate(latitude: startLatitude, longitude: startLongitude)
    }
    
    var endCoordinate: CLLocationCoordinate2D? {
        CoordinateValidation.coordinate(latitude: endLatitude, longitude: endLongitude)
    }
    
    var hasLocation: Bool {
        guard let lat = startLatitude, let lon = startLongitude else { return false }
        return CoordinateValidation.isValid(latitude: lat, longitude: lon)
    }
    
    var fileURL: URL {
        VideoFileManager.url(for: fileName)
    }
    
    var fileExists: Bool {
        VideoFileManager.fileExists(fileName)
    }
    
    init(
        id: UUID = UUID(),
        startTimestamp: Date = Date(),
        fileName: String,
        startLatitude: Double? = nil,
        startLongitude: Double? = nil,
        trip: Trip? = nil
    ) {
        self.id = id
        self.startTimestamp = startTimestamp
        self.fileName = fileName
        self.startLatitude = startLatitude
        self.startLongitude = startLongitude
        self.trip = trip
    }
    
    /// Deletes the associated video file from disk
    /// - Throws: VideoFileError if the file cannot be deleted
    func deleteFile() throws {
        try VideoFileManager.deleteFile(fileName)
    }
}

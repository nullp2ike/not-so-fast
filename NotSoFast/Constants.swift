//
//  Constants.swift
//  NotSoFast
//
//  Application-wide constants to avoid magic numbers scattered throughout the codebase.
//

import Foundation
import CoreLocation

/// Constants for location tracking and GPS accuracy
enum LocationConstants {
    /// Distance filter in meters - updates will be sent when the user moves this distance
    static let distanceFilterMeters: Double = 5
    
    /// Maximum acceptable horizontal accuracy in meters for GPS readings
    /// Readings with worse accuracy will be filtered out
    static let maxAcceptableAccuracyMeters: Double = 100
    
    /// Maximum interval between readings before they're considered invalid (in seconds)
    static let maxReadingIntervalSeconds: TimeInterval = 60
    
    /// Maximum realistic speed in meters per second (150 km/h ≈ 42 m/s)
    /// GPS readings above this are likely erroneous and will be clamped
    static let maxRealisticSpeedMetersPerSecond: Double = 42.0
}

/// Constants for video recording
enum VideoConstants {
    /// Minimum required disk space for video recording (in bytes)
    static let minimumRequiredSpaceBytes: Int64 = 100 * 1024 * 1024  // 100 MB
    
    /// Warning threshold for low disk space during recording (in bytes)
    static let lowDiskSpaceWarningBytes: Int64 = 50 * 1024 * 1024   // 50 MB
    
    /// Critical threshold to stop recording (in bytes)
    static let criticalDiskSpaceBytes: Int64 = 10 * 1024 * 1024     // 10 MB
}

/// Constants for the recording view UI
enum RecordingUIConstants {
    /// Maximum number of live speed readings to keep in memory (~5 minutes at 1Hz)
    static let maxLiveReadings: Int = 300
    
    /// Timer update interval for recording duration display (in seconds)
    static let durationUpdateInterval: TimeInterval = 0.5
}

/// Constants for input validation
enum ValidationConstants {
    /// Maximum length for bus line number field
    static let maxBusLineNumberLength: Int = 20
    
    /// Maximum length for license plate field
    static let maxLicensePlateLength: Int = 15
    
    /// Maximum length for notes field
    static let maxNotesLength: Int = 500
    
    /// Warning threshold for notes length (show character count warning)
    static let notesWarningThreshold: Int = 450
}

/// Shared utility for coordinate validation
enum CoordinateValidation {
    /// Validates that coordinates are within valid ranges and are finite numbers
    /// - Parameters:
    ///   - latitude: Must be between -90 and 90, and not NaN or Infinity
    ///   - longitude: Must be between -180 and 180, and not NaN or Infinity
    /// - Returns: true if coordinates are valid finite numbers within range
    static func isValid(latitude: Double, longitude: Double) -> Bool {
        // Check for NaN and Infinity first
        guard latitude.isFinite && longitude.isFinite else { return false }
        
        return latitude >= -90 && latitude <= 90 &&
               longitude >= -180 && longitude <= 180
    }
    
    /// Validates and returns a coordinate if valid, nil otherwise
    static func coordinate(latitude: Double?, longitude: Double?) -> CLLocationCoordinate2D? {
        guard let lat = latitude, let lon = longitude,
              isValid(latitude: lat, longitude: lon) else { return nil }
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }
}

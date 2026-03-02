//
//  SpeedReading.swift
//  NotSoFast
//
//  Created by Risko Ruus on 11.02.2026.
//

import Foundation
import SwiftData
import CoreLocation

@Model
final class SpeedReading {
    var timestamp: Date
    var speedMetersPerSecond: Double
    var latitude: Double?
    var longitude: Double?
    var trip: Trip?
    
    var speedKmh: Double {
        speedMetersPerSecond * SpeedThreshold.metersPerSecondToKmh
    }
    
    // Time offset from trip start in seconds
    var timeOffset: TimeInterval {
        guard let trip = trip else { return 0 }
        return timestamp.timeIntervalSince(trip.startDate)
    }
    
    var coordinate: CLLocationCoordinate2D? {
        CoordinateValidation.coordinate(latitude: latitude, longitude: longitude)
    }
    
    var hasLocation: Bool {
        guard let lat = latitude, let lon = longitude else { return false }
        return CoordinateValidation.isValid(latitude: lat, longitude: lon)
    }
    
    init(timestamp: Date = Date(), speedMetersPerSecond: Double, latitude: Double? = nil, longitude: Double? = nil, trip: Trip? = nil) {
        self.timestamp = timestamp
        self.speedMetersPerSecond = max(0, speedMetersPerSecond) // Ensure non-negative speed
        
        // Validate and store coordinates
        if let lat = latitude, let lon = longitude,
           CoordinateValidation.isValid(latitude: lat, longitude: lon) {
            self.latitude = lat
            self.longitude = lon
        } else {
            self.latitude = nil
            self.longitude = nil
        }
        
        self.trip = trip
    }
}

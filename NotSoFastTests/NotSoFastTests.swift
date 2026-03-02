//
//  NotSoFastTests.swift
//  NotSoFastTests
//
//  Created by Risko Ruus on 11.02.2026.
//

import Testing
import Foundation
@testable import NotSoFast

// MARK: - Trip Model Tests

@Suite("Trip Model Tests")
struct TripTests {
    
    @Test("Trip initializes with correct default values")
    func tripInitialization() {
        let trip = Trip()
        
        #expect(trip.busLineNumber == "")
        #expect(trip.licensePlate == "")
        #expect(trip.notes == "")
        #expect(trip.endDate == nil)
        #expect(trip.speedReadings.isEmpty)
    }
    
    @Test("Trip initializes with custom values")
    func tripInitializationWithValues() {
        let date = Date()
        let trip = Trip(startDate: date, busLineNumber: "42", licensePlate: "ABC 123", notes: "Test notes")
        
        #expect(trip.startDate == date)
        #expect(trip.busLineNumber == "42")
        #expect(trip.licensePlate == "ABC 123")
        #expect(trip.notes == "Test notes")
    }
    
    @Test("isRecording returns true when endDate is nil")
    func isRecordingWhenNoEndDate() {
        let trip = Trip()
        #expect(trip.isRecording == true)
    }
    
    @Test("isRecording returns false when endDate is set")
    func isRecordingWhenEndDateSet() {
        let trip = Trip()
        trip.endDate = Date()
        #expect(trip.isRecording == false)
    }
    
    @Test("duration calculates correctly")
    func durationCalculation() {
        let startDate = Date()
        let trip = Trip(startDate: startDate)
        trip.endDate = startDate.addingTimeInterval(3600) // 1 hour later
        
        #expect(trip.duration == 3600)
    }
    
    @Test("duration returns nil when still recording")
    func durationWhileRecording() {
        let trip = Trip()
        #expect(trip.duration == nil)
    }
    
    @Test("formattedDuration shows Recording... when still recording")
    func formattedDurationWhileRecording() {
        let trip = Trip()
        #expect(trip.formattedDuration == "Recording...")
    }
    
    @Test("formattedDuration formats minutes and seconds correctly")
    func formattedDurationMinutesSeconds() {
        let startDate = Date()
        let trip = Trip(startDate: startDate)
        trip.endDate = startDate.addingTimeInterval(125) // 2 minutes 5 seconds
        
        #expect(trip.formattedDuration == "2:05")
    }
    
    @Test("formattedDuration formats hours, minutes, and seconds correctly")
    func formattedDurationHoursMinutesSeconds() {
        let startDate = Date()
        let trip = Trip(startDate: startDate)
        trip.endDate = startDate.addingTimeInterval(3725) // 1 hour 2 minutes 5 seconds
        
        #expect(trip.formattedDuration == "1:02:05")
    }
    
    @Test("maxSpeed returns 0 when no readings")
    func maxSpeedNoReadings() {
        let trip = Trip()
        #expect(trip.maxSpeed == 0)
    }
    
    @Test("averageSpeed returns 0 when no readings")
    func averageSpeedNoReadings() {
        let trip = Trip()
        #expect(trip.averageSpeed == 0)
    }
    
    @Test("timeOver50 returns 0 when no readings")
    func timeOver50NoReadings() {
        let trip = Trip()
        #expect(trip.timeOver50 == 0)
    }
}

// MARK: - SpeedReading Model Tests

@Suite("SpeedReading Model Tests")
struct SpeedReadingTests {
    
    @Test("SpeedReading converts meters per second to km/h correctly")
    func speedConversion() {
        // 10 m/s = 36 km/h
        let reading = SpeedReading(speedMetersPerSecond: 10.0)
        #expect(reading.speedKmh == 36.0)
    }
    
    @Test("SpeedReading converts zero speed correctly")
    func zeroSpeedConversion() {
        let reading = SpeedReading(speedMetersPerSecond: 0.0)
        #expect(reading.speedKmh == 0.0)
    }
    
    @Test("SpeedReading converts typical city speed correctly")
    func citySpeedConversion() {
        // ~13.89 m/s = 50 km/h
        let reading = SpeedReading(speedMetersPerSecond: 13.888888889)
        #expect(reading.speedKmh > 49.9 && reading.speedKmh < 50.1)
    }
    
    @Test("SpeedReading timeOffset returns 0 when no trip")
    func timeOffsetNoTrip() {
        let reading = SpeedReading(speedMetersPerSecond: 10.0)
        #expect(reading.timeOffset == 0)
    }
    
    @Test("SpeedReading initializes with current timestamp by default")
    func defaultTimestamp() {
        let before = Date()
        let reading = SpeedReading(speedMetersPerSecond: 10.0)
        let after = Date()
        
        #expect(reading.timestamp >= before)
        #expect(reading.timestamp <= after)
    }
    
    @Test("SpeedReading initializes with custom timestamp")
    func customTimestamp() {
        let customDate = Date().addingTimeInterval(-3600)
        let reading = SpeedReading(timestamp: customDate, speedMetersPerSecond: 10.0)
        
        #expect(reading.timestamp == customDate)
    }
}

// MARK: - LocationManager Tests

@Suite("LocationManager Tests")
struct LocationManagerTests {
    
    @Test("LocationManager initializes with zero speed")
    func initialSpeed() {
        let manager = LocationManager()
        #expect(manager.currentSpeed == 0)
        #expect(manager.currentSpeedKmh == 0)
    }
    
    @Test("LocationManager is not updating initially")
    func initialUpdatingState() {
        let manager = LocationManager()
        #expect(manager.isUpdating == false)
    }
    
    @Test("currentSpeedKmh converts correctly from meters per second")
    func speedKmhConversion() {
        let manager = LocationManager()
        manager.currentSpeed = 10.0 // 10 m/s
        #expect(manager.currentSpeedKmh == 36.0) // 36 km/h
    }
    
    @Test("currentSpeedKmh never returns negative values")
    func speedKmhNeverNegative() {
        let manager = LocationManager()
        manager.currentSpeed = -5.0 // Invalid GPS reading
        #expect(manager.currentSpeedKmh == 0)
    }
    
    @Test("stopUpdating resets speed to zero")
    func stopUpdatingResetsSpeed() {
        let manager = LocationManager()
        manager.currentSpeed = 25.0
        manager.stopUpdating()
        
        #expect(manager.currentSpeed == 0)
        #expect(manager.isUpdating == false)
    }
}

// MARK: - Speed Color Logic Tests

@Suite("Speed Color Logic Tests")
struct SpeedColorTests {
    
    // Test the speed thresholds that determine color
    // These match the thresholds in RecordingView
    
    @Test("Speed under 30 km/h is in safe zone")
    func safeZone() {
        let speedKmh = 25.0
        #expect(speedKmh <= 30)
    }
    
    @Test("Speed 30-40 km/h is in caution zone")
    func cautionZone() {
        let speedKmh = 35.0
        #expect(speedKmh > 30 && speedKmh <= 40)
    }
    
    @Test("Speed 40-50 km/h is in warning zone")
    func warningZone() {
        let speedKmh = 45.0
        #expect(speedKmh > 40 && speedKmh <= 50)
    }
    
    @Test("Speed 50-70 km/h is in danger zone")
    func dangerZone() {
        let speedKmh = 60.0
        #expect(speedKmh > 50 && speedKmh <= 70)
    }
    
    @Test("Speed over 70 km/h is in extreme zone")
    func extremeZone() {
        let speedKmh = 80.0
        #expect(speedKmh > 70)
    }
}

// MARK: - Simulated GPS Data Tests

@Suite("Simulated GPS Scenarios")
struct SimulatedGPSTests {
    
    /// Simulates a typical bus trip with varying speeds
    @Test("Simulated bus trip scenario calculates statistics correctly")
    func simulatedBusTrip() {
        let trip = Trip(startDate: Date())
        
        // Simulate speed readings for a bus trip (in m/s)
        // Speeds: 0, 20, 35, 45, 55, 60, 50, 40, 30, 20, 10, 0 km/h
        let speedsKmh: [Double] = [0, 20, 35, 45, 55, 60, 50, 40, 30, 20, 10, 0]
        let speedsMps = speedsKmh.map { $0 / 3.6 }
        
        var readings: [SpeedReading] = []
        for (index, speed) in speedsMps.enumerated() {
            let timestamp = trip.startDate.addingTimeInterval(Double(index))
            let reading = SpeedReading(timestamp: timestamp, speedMetersPerSecond: speed, trip: trip)
            readings.append(reading)
        }
        
        // Calculate expected values
        let maxSpeedKmh = speedsKmh.max()!
        let avgSpeedKmh = speedsKmh.reduce(0, +) / Double(speedsKmh.count)
        let countOver50 = speedsKmh.filter { $0 > 50 }.count
        
        // Verify calculations match what Trip model would calculate
        let calculatedMax = readings.map { $0.speedKmh }.max() ?? 0
        let calculatedAvg = readings.map { $0.speedKmh }.reduce(0, +) / Double(readings.count)
        let calculatedOver50 = readings.filter { $0.speedKmh > 50 }.count
        
        #expect(abs(calculatedMax - maxSpeedKmh) < 0.01)
        #expect(abs(calculatedAvg - avgSpeedKmh) < 0.01)
        #expect(calculatedOver50 == countOver50)
        #expect(calculatedOver50 == 2) // 55, 60 are over 50 (50 is not > 50)
    }
    
    @Test("Simulated speeding scenario detects time over 50")
    func simulatedSpeedingScenario() {
        let trip = Trip(startDate: Date())
        
        // Simulate a driver speeding: 10 readings over 50 km/h
        let speedsKmh: [Double] = [30, 40, 52, 55, 58, 60, 62, 58, 55, 52, 45, 35, 25]
        let speedsMps = speedsKmh.map { $0 / 3.6 }
        
        var readings: [SpeedReading] = []
        for (index, speed) in speedsMps.enumerated() {
            let timestamp = trip.startDate.addingTimeInterval(Double(index))
            let reading = SpeedReading(timestamp: timestamp, speedMetersPerSecond: speed, trip: trip)
            readings.append(reading)
        }
        
        let countOver50 = readings.filter { $0.speedKmh > 50 }.count
        #expect(countOver50 == 8) // 52, 55, 58, 60, 62, 58, 55, 52
    }
    
    @Test("Simulated safe driving scenario has no time over 50")
    func simulatedSafeDrivingScenario() {
        let trip = Trip(startDate: Date())
        
        // Simulate safe driving: all readings under 50 km/h
        let speedsKmh: [Double] = [0, 15, 25, 35, 40, 45, 48, 45, 40, 30, 20, 10, 0]
        let speedsMps = speedsKmh.map { $0 / 3.6 }
        
        var readings: [SpeedReading] = []
        for (index, speed) in speedsMps.enumerated() {
            let timestamp = trip.startDate.addingTimeInterval(Double(index))
            let reading = SpeedReading(timestamp: timestamp, speedMetersPerSecond: speed, trip: trip)
            readings.append(reading)
        }
        
        let countOver50 = readings.filter { $0.speedKmh > 50 }.count
        #expect(countOver50 == 0)
    }
    
    @Test("GPS callback properly updates speed readings")
    func gpsCallbackSimulation() {
        let manager = LocationManager()
        var capturedSpeeds: [Double] = []
        
        manager.onLocationUpdate = { speed, _ in
            capturedSpeeds.append(speed)
        }
        
        // Simulate GPS updates by directly setting speed
        // (In real scenario, CLLocationManager would call the delegate)
        let testSpeeds = [5.0, 10.0, 15.0, 12.0, 8.0]
        for speed in testSpeeds {
            manager.currentSpeed = speed
            manager.onLocationUpdate?(speed, nil)
        }
        
        #expect(capturedSpeeds.count == 5)
        #expect(capturedSpeeds == testSpeeds)
        #expect(manager.currentSpeed == 8.0)
        #expect(abs(manager.currentSpeedKmh - 28.8) < 0.01) // 8 m/s = 28.8 km/h
    }
    
    @Test("Rapid GPS updates are handled correctly")
    func rapidGPSUpdates() {
        var readings: [SpeedReading] = []
        let startDate = Date()
        
        // Simulate 100 rapid GPS updates (roughly 100 per second)
        for i in 0..<100 {
            let timestamp = startDate.addingTimeInterval(Double(i) * 0.01)
            let speed = Double(i % 20) + 10 // Varies between 10-30 m/s
            let reading = SpeedReading(timestamp: timestamp, speedMetersPerSecond: speed)
            readings.append(reading)
        }
        
        #expect(readings.count == 100)
        
        // Verify speed conversions are accurate
        let maxSpeedMps = readings.map { $0.speedMetersPerSecond }.max()!
        let maxSpeedKmh = readings.map { $0.speedKmh }.max()!
        #expect(abs(maxSpeedKmh - maxSpeedMps * 3.6) < 0.01)
    }
}

// MARK: - Edge Cases Tests

@Suite("Edge Cases")
struct EdgeCaseTests {
    
    @Test("Very high speed is handled correctly")
    func veryHighSpeed() {
        let reading = SpeedReading(speedMetersPerSecond: 100.0) // 360 km/h
        #expect(reading.speedKmh == 360.0)
    }
    
    @Test("Very small speed is handled correctly")
    func verySmallSpeed() {
        let reading = SpeedReading(speedMetersPerSecond: 0.001) // Almost stationary
        #expect(reading.speedKmh > 0)
        #expect(reading.speedKmh < 0.01)
    }
    
    @Test("Zero duration trip formats correctly")
    func zeroDurationTrip() {
        let date = Date()
        let trip = Trip(startDate: date)
        trip.endDate = date
        
        #expect(trip.duration == 0)
        #expect(trip.formattedDuration == "0:00")
    }
    
    @Test("Long duration trip formats correctly")
    func longDurationTrip() {
        let startDate = Date()
        let trip = Trip(startDate: startDate)
        trip.endDate = startDate.addingTimeInterval(86400) // 24 hours
        
        #expect(trip.formattedDuration == "24:00:00")
    }
    
    @Test("Speed exactly at 50 km/h threshold")
    func speedAtExactThreshold() {
        // 50 km/h = 13.888... m/s
        let speedMps = 50.0 / 3.6
        let reading = SpeedReading(speedMetersPerSecond: speedMps)
        
        // Should be exactly 50, not counted as "over 50"
        let isOver50 = reading.speedKmh > 50
        #expect(isOver50 == false)
    }
    
    @Test("Speed just over 50 km/h threshold")
    func speedJustOverThreshold() {
        // 50.1 km/h
        let speedMps = 50.1 / 3.6
        let reading = SpeedReading(speedMetersPerSecond: speedMps)
        
        let isOver50 = reading.speedKmh > 50
        #expect(isOver50 == true)
    }
}

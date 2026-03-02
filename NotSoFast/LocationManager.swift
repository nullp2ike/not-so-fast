//
//  LocationManager.swift
//  NotSoFast
//
//  Created by Risko Ruus on 11.02.2026.
//

import Foundation
import CoreLocation

@Observable
@MainActor
final class LocationManager: NSObject, CLLocationManagerDelegate {
    private let locationManager = CLLocationManager()
    
    var currentSpeed: Double = 0 // meters per second
    var currentSpeedKmh: Double {
        max(0, currentSpeed * SpeedThreshold.metersPerSecondToKmh)
    }
    
    var currentLocation: CLLocation?
    var authorizationStatus: CLAuthorizationStatus = .notDetermined
    var isUpdating: Bool = false
    var lastError: String?
    var hasLowAccuracy: Bool = false
    private var consecutiveLowAccuracyCount: Int = 0
    
    var onLocationUpdate: ((Double, CLLocationCoordinate2D?) -> Void)?
    
    /// Called when authorization is revoked while recording
    var onAuthorizationRevoked: (() -> Void)?
    
    // Flag to track if we should start updating after authorization
    private var pendingStart: Bool = false
    
    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        locationManager.activityType = .automotiveNavigation
        // Get updates frequently for smooth speed display
        locationManager.distanceFilter = LocationConstants.distanceFilterMeters
        authorizationStatus = locationManager.authorizationStatus
    }
    
    deinit {
        locationManager.stopUpdatingLocation()
        // Note: onLocationUpdate is cleaned up by ARC when this object deallocates
    }
    
    private func configureBackgroundUpdates() {
        // Only enable background updates if the capability is available
        #if !targetEnvironment(simulator)
        if Bundle.main.object(forInfoDictionaryKey: "UIBackgroundModes") != nil {
            locationManager.allowsBackgroundLocationUpdates = true
            locationManager.showsBackgroundLocationIndicator = true
        }
        #endif
    }
    
    func requestAuthorization() {
        locationManager.requestWhenInUseAuthorization()
    }
    
    func startUpdating() {
        guard authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways else {
            pendingStart = true
            requestAuthorization()
            return
        }
        configureBackgroundUpdates()
        locationManager.startUpdatingLocation()
        isUpdating = true
        lastError = nil
    }
    
    func stopUpdating() {
        locationManager.stopUpdatingLocation()
        isUpdating = false
        currentSpeed = 0
    }
    
    // MARK: - CLLocationManagerDelegate
    
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            authorizationStatus = status
            
            switch status {
            case .authorizedWhenInUse, .authorizedAlways:
                // If we were waiting for authorization and now have it, start updating
                if pendingStart {
                    pendingStart = false
                    startUpdating()
                }
            case .denied:
                let wasUpdating = isUpdating
                pendingStart = false
                lastError = "Location access denied. Please enable Location Services in Settings."
                // If we were actively updating (recording), notify that authorization was revoked
                if wasUpdating {
                    stopUpdating()
                    onAuthorizationRevoked?()
                }
            case .restricted:
                let wasUpdating = isUpdating
                pendingStart = false
                lastError = "Location access is restricted on this device."
                // If we were actively updating (recording), notify that authorization was revoked
                if wasUpdating {
                    stopUpdating()
                    onAuthorizationRevoked?()
                }
            case .notDetermined:
                // Still waiting for user to respond to permission prompt
                break
            @unknown default:
                break
            }
        }
    }
    
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        
        let accuracy = location.horizontalAccuracy
        let speed = location.speed
        let coordinate = location.coordinate
        
        Task { @MainActor in
            currentLocation = location
            
            // Track low accuracy readings to warn user
            // Note: accuracy < 0 means invalid, accuracy >= threshold means too imprecise
            if accuracy < 0 || accuracy >= LocationConstants.maxAcceptableAccuracyMeters {
                consecutiveLowAccuracyCount += 1
                // Warn user after 3 consecutive low-accuracy readings
                if consecutiveLowAccuracyCount >= 3 && !hasLowAccuracy {
                    hasLowAccuracy = true
                }
                return // Skip this reading
            } else {
                // Good accuracy - reset counter and clear warning
                consecutiveLowAccuracyCount = 0
                hasLowAccuracy = false
            }
            
            // speed is in meters per second, negative means invalid
            // Clamp to realistic maximum to filter GPS errors
            if speed >= 0 {
                let clampedSpeed = min(speed, LocationConstants.maxRealisticSpeedMetersPerSecond)
                currentSpeed = clampedSpeed
                // Pass both speed and coordinate
                onLocationUpdate?(clampedSpeed, coordinate)
            }
        }
    }
    
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        let errorMessage = error.localizedDescription
        Task { @MainActor in
            lastError = errorMessage
            print("Location manager error: \(errorMessage)")
        }
    }
}

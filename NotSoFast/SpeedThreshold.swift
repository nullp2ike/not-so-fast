//
//  SpeedThreshold.swift
//  NotSoFast
//
//  Shared utility for consistent speed threshold colors throughout the app.
//

import SwiftUI

/// Speed zones for efficient comparison (avoids Color comparison overhead)
enum SpeedZone: Int, Equatable {
    case safe = 0      // 0-30 km/h
    case caution = 1   // 30-40 km/h
    case warning = 2   // 40-50 km/h
    case danger = 3    // 50-70 km/h
    case extreme = 4   // 70+ km/h
    
    var color: Color {
        switch self {
        case .safe: return .green
        case .caution: return .yellow
        case .warning: return .orange
        case .danger: return .red
        case .extreme: return .purple
        }
    }
    
    static func zone(for speedKmh: Double) -> SpeedZone {
        if speedKmh > SpeedThreshold.extreme {
            return .extreme
        } else if speedKmh > SpeedThreshold.danger {
            return .danger
        } else if speedKmh > SpeedThreshold.warning {
            return .warning
        } else if speedKmh > SpeedThreshold.caution {
            return .caution
        } else {
            return .safe
        }
    }
}

/// Speed thresholds in km/h used throughout the app
enum SpeedThreshold {
    /// Conversion factor from meters per second to kilometers per hour
    static let metersPerSecondToKmh: Double = 3.6
    
    static let caution: Double = 30
    static let warning: Double = 40
    static let danger: Double = 50
    static let extreme: Double = 70
    
    /// Returns the appropriate color for a given speed in km/h
    /// - Parameter speedKmh: Speed in kilometers per hour
    /// - Parameter showIdleAsBlue: If true, speeds under caution threshold show as blue (for live displays)
    static func color(for speedKmh: Double, showIdleAsBlue: Bool = false) -> Color {
        if speedKmh > extreme {
            return .purple
        } else if speedKmh > danger {
            return .red
        } else if speedKmh > warning {
            return .orange
        } else if speedKmh > caution {
            return showIdleAsBlue ? .green : .yellow
        } else {
            return showIdleAsBlue ? .blue : .green
        }
    }
    
    /// Returns the appropriate color for a speed display
    /// Uses blue for very slow speeds to indicate "safe/idle"
    static func displayColor(for speedKmh: Double) -> Color {
        color(for: speedKmh, showIdleAsBlue: true)
    }
    
    /// Returns the appropriate color for map segments
    /// Uses yellow for 30-40 range and green for under 30
    static func mapColor(for speedKmh: Double) -> Color {
        color(for: speedKmh, showIdleAsBlue: false)
    }
}

/// Speed levels for haptic feedback
enum SpeedHapticLevel: Int, Comparable {
    case none = 0
    case warning = 1   // 40 km/h
    case danger = 2    // 50 km/h
    case extreme = 3   // 70 km/h
    
    static func level(for speedKmh: Double) -> SpeedHapticLevel {
        if speedKmh > SpeedThreshold.extreme {
            return .extreme
        } else if speedKmh > SpeedThreshold.danger {
            return .danger
        } else if speedKmh > SpeedThreshold.warning {
            return .warning
        } else {
            return .none
        }
    }
    
    static func < (lhs: SpeedHapticLevel, rhs: SpeedHapticLevel) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

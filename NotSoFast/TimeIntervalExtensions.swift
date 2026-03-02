//
//  TimeIntervalExtensions.swift
//  NotSoFast
//
//  Shared duration formatting utilities.
//

import Foundation

extension TimeInterval {
    /// Formats duration as "M:SS" or "H:MM:SS" depending on length
    var formattedDuration: String {
        let totalSeconds = Int(self)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60
        
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }
    
    /// Formats duration as "Xm Ys" or "Ys" for display in statistics
    var formattedTimeOver: String {
        if self == 0 {
            return "None"
        }
        let totalSeconds = Int(self)
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        if minutes > 0 {
            return "\(minutes)m \(seconds)s"
        } else {
            return "\(seconds)s"
        }
    }
}

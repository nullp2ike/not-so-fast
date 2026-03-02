//
//  LiveSpeedChartView.swift
//  NotSoFast
//
//  Simplified live chart view using lightweight data points for recording display.
//

import SwiftUI

/// Simplified live chart view using lightweight data points
struct LiveSpeedChartView: View {
    let speedReadings: [(timestamp: Date, speed: Double)]
    let tripStartDate: Date
    
    var body: some View {
        SpeedChartFromDataPoints(
            dataPoints: speedReadings.map { reading in
                SpeedDataPoint(timestamp: reading.timestamp, speedKmh: reading.speed)
            },
            tripStartDate: tripStartDate
        )
    }
}

//
//  SpeedChartView.swift
//  NotSoFast
//
//  Created by Risko Ruus on 11.02.2026.
//

import SwiftUI
import Charts

/// Simple data point for chart display (avoids creating @Model objects)
struct SpeedDataPoint: Identifiable {
    let id: UUID
    let timestamp: Date
    let speedKmh: Double
    
    init(timestamp: Date, speedKmh: Double) {
        self.id = UUID()
        self.timestamp = timestamp
        self.speedKmh = speedKmh
    }
    
    init(from reading: SpeedReading) {
        self.id = UUID()
        self.timestamp = reading.timestamp
        self.speedKmh = reading.speedKmh
    }
}

struct SpeedChartView: View {
    let speedReadings: [SpeedReading]
    let tripStartDate: Date
    
    // Cached computed values to avoid recalculation on every render
    @State private var cachedChartData: [SpeedDataPoint] = []
    @State private var cachedMaxTime: Double = 60
    @State private var cachedMaxSpeed: Double = 80
    
    var body: some View {
        SpeedChartContent(
            chartData: cachedChartData,
            tripStartDate: tripStartDate,
            maxTime: cachedMaxTime,
            maxSpeed: cachedMaxSpeed
        )
        .onAppear {
            computeCachedValues()
        }
        .onChange(of: speedReadings.count) {
            computeCachedValues()
        }
    }
    
    private func computeCachedValues() {
        cachedChartData = speedReadings.map { SpeedDataPoint(from: $0) }
            .sorted { $0.timestamp < $1.timestamp }
        
        cachedMaxTime = cachedChartData.last.map { $0.timestamp.timeIntervalSince(tripStartDate) } ?? 60
        
        let maxRecorded = cachedChartData.map { $0.speedKmh }.max() ?? 0
        cachedMaxSpeed = max(SpeedThreshold.extreme + 10, maxRecorded + 10)
    }
}

/// Chart view that works with simple data points
struct SpeedChartFromDataPoints: View {
    let dataPoints: [SpeedDataPoint]
    let tripStartDate: Date
    
    private var maxTime: Double {
        dataPoints.last.map { $0.timestamp.timeIntervalSince(tripStartDate) } ?? 60
    }
    
    private var maxSpeed: Double {
        let maxRecorded = dataPoints.map { $0.speedKmh }.max() ?? 0
        return max(SpeedThreshold.extreme + 10, maxRecorded + 10)
    }
    
    var body: some View {
        SpeedChartContent(
            chartData: dataPoints.sorted { $0.timestamp < $1.timestamp },
            tripStartDate: tripStartDate,
            maxTime: maxTime,
            maxSpeed: maxSpeed
        )
    }
}

/// Shared chart content implementation
private struct SpeedChartContent: View {
    let chartData: [SpeedDataPoint]
    let tripStartDate: Date
    let maxTime: Double
    let maxSpeed: Double
    
    var body: some View {
        Chart {
            // Speed line
            ForEach(chartData) { point in
                LineMark(
                    x: .value("Time", point.timestamp.timeIntervalSince(tripStartDate)),
                    y: .value("Speed", point.speedKmh)
                )
                .foregroundStyle(.blue)
                .lineStyle(StrokeStyle(lineWidth: 2))
            }
            
            // Area under the line for speeds over danger threshold
            ForEach(chartData) { point in
                if point.speedKmh > SpeedThreshold.danger {
                    AreaMark(
                        x: .value("Time", point.timestamp.timeIntervalSince(tripStartDate)),
                        yStart: .value("Threshold", SpeedThreshold.danger),
                        yEnd: .value("Speed", point.speedKmh)
                    )
                    .foregroundStyle(.red.opacity(0.3))
                }
            }
            
            // Caution threshold line (30 km/h)
            RuleMark(y: .value("Caution", SpeedThreshold.caution))
                .foregroundStyle(.green.opacity(0.7))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [5, 5]))
                .annotation(position: .trailing, alignment: .leading) {
                    Text("\(Int(SpeedThreshold.caution))")
                        .font(.caption2)
                        .foregroundStyle(.green)
                }
            
            // Warning threshold line (40 km/h)
            RuleMark(y: .value("Warning", SpeedThreshold.warning))
                .foregroundStyle(.yellow.opacity(0.7))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [5, 5]))
                .annotation(position: .trailing, alignment: .leading) {
                    Text("\(Int(SpeedThreshold.warning))")
                        .font(.caption2)
                        .foregroundStyle(.yellow)
                }
            
            // Danger threshold line (50 km/h - main limit)
            RuleMark(y: .value("Danger", SpeedThreshold.danger))
                .foregroundStyle(.red)
                .lineStyle(StrokeStyle(lineWidth: 2))
                .annotation(position: .trailing, alignment: .leading) {
                    Text("\(Int(SpeedThreshold.danger))")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundStyle(.red)
                }
            
            // Extreme threshold line (70 km/h)
            RuleMark(y: .value("Extreme", SpeedThreshold.extreme))
                .foregroundStyle(.purple.opacity(0.7))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [5, 5]))
                .annotation(position: .trailing, alignment: .leading) {
                    Text("\(Int(SpeedThreshold.extreme))")
                        .font(.caption2)
                        .foregroundStyle(.purple)
                }
        }
        .chartYScale(domain: 0...maxSpeed)
        .chartXScale(domain: 0...max(maxTime, 60))
        .chartYAxis {
            AxisMarks(values: .stride(by: 10)) { value in
                AxisGridLine()
                AxisValueLabel {
                    if let speed = value.as(Double.self) {
                        Text("\(Int(speed))")
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks { value in
                AxisGridLine()
                AxisValueLabel {
                    if let seconds = value.as(Double.self) {
                        Text(formatTime(seconds))
                    }
                }
            }
        }
        .frame(height: 250)
    }
    
    private func formatTime(_ seconds: Double) -> String {
        let minutes = Int(seconds) / 60
        let secs = Int(seconds) % 60
        if minutes > 0 {
            return "\(minutes)m"
        } else {
            return "\(secs)s"
        }
    }
}

#Preview {
    // Create sample data for preview
    let sampleData: [(Double, Double)] = [
        (0, 0), (5, 15), (10, 25), (15, 35), (20, 45),
        (25, 55), (30, 60), (35, 52), (40, 48), (45, 42),
        (50, 38), (55, 55), (60, 65), (65, 58), (70, 45)
    ]
    
    struct PreviewReading {
        let timestamp: Date
        let speedKmh: Double
        
        func timeIntervalSince(_ date: Date) -> TimeInterval {
            timestamp.timeIntervalSince(date)
        }
    }
    
    let startDate = Date()
    
    return VStack {
        Text("Speed Chart Preview")
            .font(.headline)
        
        // Note: This preview won't work perfectly without real SpeedReading objects
        // but demonstrates the chart structure
        Chart {
            ForEach(sampleData, id: \.0) { point in
                LineMark(
                    x: .value("Time", point.0),
                    y: .value("Speed", point.1)
                )
                .foregroundStyle(.blue)
            }
            
            RuleMark(y: .value("Danger", SpeedThreshold.danger))
                .foregroundStyle(.red)
                .lineStyle(StrokeStyle(lineWidth: 2))
        }
        .frame(height: 250)
        .padding()
    }
}

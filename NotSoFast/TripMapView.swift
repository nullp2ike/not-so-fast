//
//  TripMapView.swift
//  NotSoFast
//
//  Created by Risko Ruus on 12.02.2026.
//

import SwiftUI
import MapKit

struct TripMapView: View {
    let speedReadings: [SpeedReading]
    var videoClips: [VideoClip] = []
    var onVideoClipTapped: ((VideoClip) -> Void)?
    
    // Cached computed values for performance
    @State private var cachedRouteSegments: [RouteSegment] = []
    @State private var cachedVideoSegments: [VideoSegment] = []
    @State private var cachedMapRegion: MKCoordinateRegion?
    @State private var cachedReadingsWithLocation: [SpeedReading] = []
    @State private var cachedClipsWithLocation: [VideoClip] = []
    @State private var lastComputedReadingsCount: Int = -1
    @State private var lastComputedClipsCount: Int = -1
    
    private var readingsWithLocation: [SpeedReading] {
        cachedReadingsWithLocation
    }
    
    private var clipsWithLocation: [VideoClip] {
        cachedClipsWithLocation
    }
    
    private var mapRegion: MKCoordinateRegion {
        cachedMapRegion ?? defaultRegion
    }
    
    private var defaultRegion: MKCoordinateRegion {
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 59.437, longitude: 24.7536),
            span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
        )
    }
    
    var body: some View {
        if readingsWithLocation.isEmpty {
            ContentUnavailableView(
                "No Location Data",
                systemImage: "map",
                description: Text("This trip doesn't have location data recorded.")
            )
            .frame(height: 300)
            .onAppear { computeCachedValues() }
            .onChange(of: speedReadings.count) { computeCachedValues() }
            .onChange(of: videoClips.count) { computeCachedValues() }
        } else {
            Map(initialPosition: .region(mapRegion)) {
                // Draw route segments colored by speed
                ForEach(cachedRouteSegments) { segment in
                    MapPolyline(coordinates: segment.coordinates)
                        .stroke(segment.color, lineWidth: 4)
                }
                
                // Draw video coverage segments (thicker, with distinct style)
                ForEach(cachedVideoSegments) { segment in
                    MapPolyline(coordinates: segment.coordinates)
                        .stroke(.cyan, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                }
                
                // Video clip markers
                ForEach(clipsWithLocation, id: \.id) { clip in
                    if let coord = clip.startCoordinate {
                        Annotation("", coordinate: coord) {
                            Button {
                                onVideoClipTapped?(clip)
                            } label: {
                                Image(systemName: "video.circle.fill")
                                    .font(.title2)
                                    .foregroundStyle(.white, .cyan)
                                    .background(Circle().fill(.white).frame(width: 24, height: 24))
                            }
                        }
                    }
                }
                
                // Start marker
                if let first = readingsWithLocation.first?.coordinate {
                    Annotation("Start", coordinate: first) {
                        Image(systemName: "flag.fill")
                            .foregroundStyle(.green)
                            .padding(4)
                            .background(Circle().fill(.white))
                    }
                }
                
                // End marker
                if let last = readingsWithLocation.last?.coordinate, readingsWithLocation.count > 1 {
                    Annotation("End", coordinate: last) {
                        Image(systemName: "flag.checkered")
                            .foregroundStyle(.red)
                            .padding(4)
                            .background(Circle().fill(.white))
                    }
                }
            }
            .frame(height: 300)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .onAppear { computeCachedValues() }
            .onChange(of: speedReadings.count) { computeCachedValues() }
            .onChange(of: videoClips.count) { computeCachedValues() }
        }
    }
    
    // MARK: - Cache Computation
    
    private func computeCachedValues() {
        // Skip if already computed for current data
        guard speedReadings.count != lastComputedReadingsCount || 
              videoClips.count != lastComputedClipsCount else {
            return
        }
        
        lastComputedReadingsCount = speedReadings.count
        lastComputedClipsCount = videoClips.count
        
        // Compute readings with location
        let sortedReadings = speedReadings.filter { $0.hasLocation }.sorted { $0.timestamp < $1.timestamp }
        cachedReadingsWithLocation = sortedReadings
        
        // Compute clips with location
        cachedClipsWithLocation = videoClips.filter { $0.hasLocation }
        
        // Compute map region using single-pass algorithm to find bounds
        if !sortedReadings.isEmpty {
            var minLat = Double.infinity
            var maxLat = -Double.infinity
            var minLon = Double.infinity
            var maxLon = -Double.infinity
            
            for reading in sortedReadings {
                guard let coord = reading.coordinate else { continue }
                minLat = min(minLat, coord.latitude)
                maxLat = max(maxLat, coord.latitude)
                minLon = min(minLon, coord.longitude)
                maxLon = max(maxLon, coord.longitude)
            }
            
            // Only proceed if we found valid bounds
            guard minLat != Double.infinity else {
                cachedMapRegion = nil
                return
            }
            
            let center = CLLocationCoordinate2D(
                latitude: (minLat + maxLat) / 2,
                longitude: (minLon + maxLon) / 2
            )
            
            let latDelta = max(0.005, (maxLat - minLat) * 1.3)
            let lonDelta = max(0.005, (maxLon - minLon) * 1.3)
            
            cachedMapRegion = MKCoordinateRegion(
                center: center,
                span: MKCoordinateSpan(latitudeDelta: latDelta, longitudeDelta: lonDelta)
            )
        } else {
            cachedMapRegion = nil
        }
        
        // Compute route segments
        cachedRouteSegments = computeRouteSegments(from: sortedReadings)
        
        // Compute video segments
        cachedVideoSegments = computeVideoSegments(from: sortedReadings)
    }
    
    // Segment of the route with a specific color based on speed
    private struct RouteSegment: Identifiable {
        let id: UUID
        let coordinates: [CLLocationCoordinate2D]
        let zone: SpeedZone
        
        var color: Color { zone.color }
        
        init(coordinates: [CLLocationCoordinate2D], zone: SpeedZone) {
            self.id = UUID()
            self.coordinates = coordinates
            self.zone = zone
        }
    }
    
    private struct VideoSegment: Identifiable {
        let id: UUID
        let coordinates: [CLLocationCoordinate2D]
        
        init(coordinates: [CLLocationCoordinate2D]) {
            self.id = UUID()
            self.coordinates = coordinates
        }
    }
    
    private func computeRouteSegments(from readings: [SpeedReading]) -> [RouteSegment] {
        guard readings.count >= 2 else { return [] }
        
        var segments: [RouteSegment] = []
        var currentSegmentCoords: [CLLocationCoordinate2D] = []
        var currentZone: SpeedZone?
        
        for i in 0..<(readings.count - 1) {
            let current = readings[i]
            let next = readings[i + 1]
            
            guard let currentCoord = current.coordinate,
                  let nextCoord = next.coordinate else { continue }
            
            // Use average speed of the two points for segment zone
            let avgSpeed = (current.speedKmh + next.speedKmh) / 2
            let zone = SpeedZone.zone(for: avgSpeed)
            
            if currentZone == nil {
                // First segment
                currentZone = zone
                currentSegmentCoords = [currentCoord, nextCoord]
            } else if zone == currentZone {
                // Same zone - extend current segment (efficient Int comparison)
                currentSegmentCoords.append(nextCoord)
            } else {
                // Zone changed - save current segment and start new one
                segments.append(RouteSegment(coordinates: currentSegmentCoords, zone: currentZone!))
                currentZone = zone
                currentSegmentCoords = [currentCoord, nextCoord]
            }
        }
        
        // Don't forget the last segment
        if let zone = currentZone, currentSegmentCoords.count >= 2 {
            segments.append(RouteSegment(coordinates: currentSegmentCoords, zone: zone))
        }
        
        return segments
    }
    
    private func computeVideoSegments(from readings: [SpeedReading]) -> [VideoSegment] {
        guard !readings.isEmpty else { return [] }
        
        var segments: [VideoSegment] = []
        
        for clip in cachedClipsWithLocation {
            // Use binary search to find readings within clip's time range
            // Readings are already sorted by timestamp
            let startIndex = binarySearchFirstIndex(in: readings, where: { $0.timestamp >= clip.startTimestamp })
            guard startIndex < readings.count else {
                // No readings start at or after clip start
                if let startCoord = clip.startCoordinate, let endCoord = clip.endCoordinate {
                    segments.append(VideoSegment(coordinates: [startCoord, endCoord]))
                }
                continue
            }
            
            let endTime = clip.endTimestamp ?? Date.distantFuture
            let endIndex = binarySearchFirstIndex(in: readings, where: { $0.timestamp > endTime })
            
            let clipReadings = Array(readings[startIndex..<endIndex])
            
            if clipReadings.count >= 2 {
                let coordinates = clipReadings.compactMap { $0.coordinate }
                if coordinates.count >= 2 {
                    segments.append(VideoSegment(coordinates: coordinates))
                }
            } else if let startCoord = clip.startCoordinate, let endCoord = clip.endCoordinate {
                // Use clip's own start/end coordinates
                segments.append(VideoSegment(coordinates: [startCoord, endCoord]))
            }
        }
        
        return segments
    }
    
    /// Binary search to find the first index where the predicate returns true
    /// Assumes the array transitions from all-false to all-true (sorted)
    private func binarySearchFirstIndex(in readings: [SpeedReading], where predicate: (SpeedReading) -> Bool) -> Int {
        var low = 0
        var high = readings.count
        
        while low < high {
            let mid = low + (high - low) / 2
            if predicate(readings[mid]) {
                high = mid
            } else {
                low = mid + 1
            }
        }
        
        return low
    }
    
}

// Map legend view for speed colors
struct MapSpeedLegend: View {
    var showVideoLegend: Bool = false
    
    var body: some View {
        HStack(spacing: 12) {
            legendItem(color: SpeedThreshold.color(for: 0), text: "0-30")
            legendItem(color: SpeedThreshold.color(for: 35), text: "30-40")
            legendItem(color: SpeedThreshold.color(for: 45), text: "40-50")
            legendItem(color: SpeedThreshold.color(for: 60), text: "50-70")
            legendItem(color: SpeedThreshold.color(for: 75), text: "70+")
            if showVideoLegend {
                legendItem(color: .cyan, text: "Video")
            }
        }
        .font(.caption)
    }
    
    private func legendItem(color: Color, text: String) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 2)
                .fill(color)
                .frame(width: 16, height: 4)
            Text(text)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    TripMapView(speedReadings: [])
}

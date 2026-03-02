//
//  RecordingView.swift
//  NotSoFast
//
//  Created by Risko Ruus on 11.02.2026.
//

import SwiftUI
import SwiftData
import CoreLocation
import AVFoundation

struct RecordingView: View {
    @Environment(\.modelContext) private var modelContext
    @Binding var navigationPath: NavigationPath
    
    @State private var locationManager = LocationManager()
    @State private var videoManager = VideoRecordingManager()
    @State private var currentTrip: Trip?
    @State private var isRecording = false
    @State private var elapsedTime: TimeInterval = 0
    @State private var timer: Timer?
    @State private var recordingStartTime: Date?
    
    /// Circular buffer for efficient O(1) removal of old readings
    @State private var liveReadingsBuffer: CircularBuffer<(timestamp: Date, speed: Double)> = CircularBuffer(capacity: RecordingUIConstants.maxLiveReadings)
    
    /// Live speed readings for chart display (derived from buffer)
    @State private var liveSpeedReadings: [(timestamp: Date, speed: Double)] = []
    
    // Video recording state
    @State private var showCameraPreview = false
    @State private var currentVideoClip: VideoClip?
    @State private var videoRecordingTimer: Timer?
    
    // Error handling
    @State private var showSaveError = false
    @State private var saveErrorMessage = ""
    @State private var showAuthorizationRevokedAlert = false
    
    // Navigation state for trip completion
    @State private var completedTrip: Trip?
    
    // Haptic feedback tracking
    @State private var lastHapticThreshold: SpeedHapticLevel = .none
    
    // Shared haptic manager to avoid recreating generators
    private static let hapticManager = HapticManager()
    
    var body: some View {
        VStack(spacing: 20) {
            // Camera preview when video recording
            if showCameraPreview && videoManager.isSessionRunning {
                cameraPreviewSection
            }
            
            // Current speed display
            speedDisplay
            
            // GPS accuracy warning
            if isRecording && locationManager.hasLowAccuracy {
                HStack(spacing: 8) {
                    Image(systemName: "location.slash.fill")
                        .foregroundStyle(.orange)
                    Text("Poor GPS accuracy - some readings may be skipped")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(Color.orange.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            
            // Live chart
            if !liveSpeedReadings.isEmpty {
                liveChartView
            } else if isRecording {
                VStack(spacing: 8) {
                    ProgressView()
                    Text("Waiting for GPS signal...")
                        .foregroundStyle(.secondary)
                    if let error = locationManager.lastError {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                    Text("Make sure Location Services are enabled")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(height: 200)
            }
            
            // Recording controls
            recordingControls
            
            // Video recording controls (only show when trip is recording)
            if isRecording {
                videoRecordingControls
            }
            
            // Elapsed time
            if isRecording {
                Text("Duration: \(formattedElapsedTime)")
                    .font(.headline)
                    .monospacedDigit()
            }
            
            Spacer()
        }
        .padding()
        .navigationTitle("Record Trip")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            locationManager.requestAuthorization()
        }
        .onDisappear {
            // Ensure all timers are cleaned up
            timer?.invalidate()
            timer = nil
            videoRecordingTimer?.invalidate()
            videoRecordingTimer = nil
            
            stopRecording()
            stopVideoRecording()
        }
        .task {
            // Request camera permissions on appear
            _ = await videoManager.requestAuthorization()
        }
        .alert("Save Error", isPresented: $showSaveError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(saveErrorMessage)
        }
        .alert("Location Access Revoked", isPresented: $showAuthorizationRevokedAlert) {
            Button("OK", role: .cancel) {
                stopRecording()
            }
        } message: {
            Text("Location access was revoked while recording. The trip has been stopped. Please enable Location Services in Settings to record trips.")
        }
        .onChange(of: completedTrip) { _, trip in
            if let trip = trip {
                // Replace RecordingView with TripDetailView in the navigation stack
                // Remove the recording destination and push the trip detail
                if !navigationPath.isEmpty {
                    navigationPath.removeLast()
                }
                navigationPath.append(AppDestination.tripDetail(trip))
                completedTrip = nil
            }
        }
        .onChange(of: locationManager.currentSpeedKmh) { _, newSpeed in
            triggerHapticFeedbackIfNeeded(for: newSpeed)
        }
        .onChange(of: videoManager.lastError) { _, error in
            if let error = error, !error.isEmpty {
                saveErrorMessage = error
                showSaveError = true
                // Clear the error after showing it
                videoManager.lastError = nil
            }
        }
        .onChange(of: videoManager.lowDiskSpaceWarning) { _, isLow in
            if isLow {
                saveErrorMessage = "Warning: Low disk space. Recording may stop soon."
                showSaveError = true
            }
        }
    }
    
    private var cameraPreviewSection: some View {
        ZStack(alignment: .topTrailing) {
            CameraPreviewView(session: videoManager.captureSession)
                .frame(height: 200)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            
            // Recording indicator
            if videoManager.isRecording {
                HStack(spacing: 6) {
                    Circle()
                        .fill(.red)
                        .frame(width: 10, height: 10)
                    Text(formatVideoDuration(videoManager.recordingDuration))
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(.black.opacity(0.6)))
                .padding(8)
            }
        }
    }
    
    private var speedDisplay: some View {
        VStack(spacing: 8) {
            Text("\(Int(locationManager.currentSpeedKmh))")
                .font(.system(size: 80, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(speedColor)
                .contentTransition(.numericText())
                .animation(.snappy, value: Int(locationManager.currentSpeedKmh))
            
            Text("km/h")
                .font(.title2)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(speedColor.opacity(0.1))
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Current speed: \(Int(locationManager.currentSpeedKmh)) kilometers per hour")
    }
    
    private var speedColor: Color {
        SpeedThreshold.displayColor(for: locationManager.currentSpeedKmh)
    }
    
    private var liveChartView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Live Speed")
                .font(.headline)
            
            LiveSpeedChartView(
                speedReadings: liveSpeedReadings,
                tripStartDate: currentTrip?.startDate ?? Date()
            )
        }
    }
    
    private var recordingControls: some View {
        HStack(spacing: 40) {
            if isRecording {
                Button {
                    stopRecording()
                } label: {
                    VStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(.red)
                                .frame(width: 72, height: 72)
                            
                            Image(systemName: "stop.fill")
                                .font(.system(size: 28))
                                .foregroundStyle(.white)
                        }
                        
                        Text("Stop")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundStyle(.red)
                    }
                }
                .accessibilityLabel("Stop recording")
                .accessibilityHint("Stops the current trip recording")
            } else {
                Button {
                    startRecording()
                } label: {
                    VStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(.green)
                                .frame(width: 72, height: 72)
                            
                            Image(systemName: "record.circle")
                                .font(.system(size: 32))
                                .foregroundStyle(.white)
                        }
                        
                        Text("Record")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundStyle(.green)
                    }
                }
                .accessibilityLabel("Start recording")
                .accessibilityHint("Starts a new trip recording")
            }
        }
    }
    
    private var videoRecordingControls: some View {
        VStack(spacing: 12) {
            Divider()
            
            HStack(spacing: 20) {
                // Toggle camera preview
                Button {
                    toggleCameraPreview()
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: showCameraPreview ? "video.slash.fill" : "video.fill")
                            .font(.title2)
                        Text(showCameraPreview ? "Hide Camera" : "Show Camera")
                            .font(.caption)
                    }
                    .foregroundStyle(showCameraPreview ? .orange : .blue)
                }
                .accessibilityLabel(showCameraPreview ? "Hide camera preview" : "Show camera preview")
                
                // Video record button
                if showCameraPreview && videoManager.isSessionRunning {
                    Button {
                        if videoManager.isRecording {
                            stopVideoRecording()
                        } else {
                            startVideoRecording()
                        }
                    } label: {
                        VStack(spacing: 4) {
                            ZStack {
                                Circle()
                                    .stroke(lineWidth: 3)
                                    .frame(width: 50, height: 50)
                                
                                if videoManager.isRecording {
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(.red)
                                        .frame(width: 20, height: 20)
                                } else {
                                    Circle()
                                        .fill(.red)
                                        .frame(width: 40, height: 40)
                                }
                            }
                            Text(videoManager.isRecording ? "Stop Video" : "Record Video")
                                .font(.caption)
                        }
                        .foregroundStyle(.red)
                    }
                    .accessibilityLabel(videoManager.isRecording ? "Stop video recording" : "Start video recording")
                }
            }
            
            // Video clips count
            if let trip = currentTrip, !trip.videoClips.isEmpty {
                Text("\(trip.videoClips.count) video clip(s) recorded")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
    
    private var formattedElapsedTime: String {
        elapsedTime.formattedDuration
    }
    
    private func formatVideoDuration(_ duration: TimeInterval) -> String {
        duration.formattedDuration
    }
    
    private func startRecording() {
        // Create new trip
        let trip = Trip(startDate: Date())
        modelContext.insert(trip)
        currentTrip = trip
        
        // Reset state
        liveSpeedReadings = []
        liveReadingsBuffer.clear()
        elapsedTime = 0
        recordingStartTime = Date()
        isRecording = true
        
        // Capture trip weakly to avoid retain cycles
        // Note: Since RecordingView is a struct, we capture the trip (class) weakly
        // The modelContext is accessed directly since SwiftUI manages its lifecycle
        locationManager.onLocationUpdate = { [weak trip] speed, coordinate in
            guard let trip = trip else { return }
            
            // Create speed reading with location
            let reading = SpeedReading(
                timestamp: Date(),
                speedMetersPerSecond: speed,
                latitude: coordinate?.latitude,
                longitude: coordinate?.longitude,
                trip: trip
            )
            modelContext.insert(reading)
            
            // Add to live display using circular buffer for O(1) performance
            liveReadingsBuffer.append((timestamp: reading.timestamp, speed: reading.speedKmh))
            liveSpeedReadings = liveReadingsBuffer.toArray()
        }
        
        // Handle authorization being revoked while recording
        locationManager.onAuthorizationRevoked = {
            showAuthorizationRevokedAlert = true
        }
        
        locationManager.startUpdating()
        
        // Start elapsed time tracking using withAnimation for smooth updates
        startElapsedTimeTimer()
    }
    
    private func startElapsedTimeTimer() {
        timer?.invalidate()
        // Use Date-based calculation to prevent timer drift
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if let startTime = recordingStartTime {
                elapsedTime = Date().timeIntervalSince(startTime)
            }
        }
    }
    
    private func stopRecording() {
        guard isRecording else { return }
        
        // Stop any video recording first
        stopVideoRecording()
        
        // Stop location updates and clear callbacks
        locationManager.stopUpdating()
        locationManager.onLocationUpdate = nil
        locationManager.onAuthorizationRevoked = nil
        
        // Stop timer
        timer?.invalidate()
        timer = nil
        
        // Update trip end date, validate, and compute final statistics
        if let trip = currentTrip {
            trip.endDate = Date()
            trip.validateDates()
            trip.updateStatistics()
        }
        
        // Save context with error handling
        var saveSucceeded = false
        do {
            try modelContext.save()
            saveSucceeded = true
        } catch {
            saveErrorMessage = "Failed to save trip: \(error.localizedDescription)"
            showSaveError = true
        }
        
        isRecording = false
        showCameraPreview = false
        
        // Only navigate to trip details if save succeeded
        // Navigation is handled by onChange(of: completedTrip)
        if saveSucceeded, let trip = currentTrip {
            completedTrip = trip
        }
    }
    
    private func toggleCameraPreview() {
        if showCameraPreview {
            // Hide camera
            stopVideoRecording()
            videoManager.stopSession()
            showCameraPreview = false
        } else {
            // Show camera
            videoManager.setupSession()
            videoManager.startSession()
            showCameraPreview = true
        }
    }
    
    private func startVideoRecording() {
        guard let trip = currentTrip else { return }
        
        let clipID = UUID()
        let fileName = VideoFileManager.generateFileName(tripID: trip.id, clipID: clipID)
        
        // Create video clip record
        let clip = VideoClip(
            id: clipID,
            startTimestamp: Date(),
            fileName: fileName,
            startLatitude: locationManager.currentLocation?.coordinate.latitude,
            startLongitude: locationManager.currentLocation?.coordinate.longitude,
            trip: trip
        )
        modelContext.insert(clip)
        currentVideoClip = clip
        
        // Capture clip weakly to avoid closure capture issues
        // Set up callback for when recording finishes
        videoManager.onRecordingFinished = { [weak clip, modelContext, weak videoManager] url, startCoord, endCoord in
            guard let clip = clip else { return }
            
            // Update clip with end information
            clip.endTimestamp = Date()
            clip.endLatitude = endCoord?.latitude
            clip.endLongitude = endCoord?.longitude
            
            do {
                try modelContext.save()
            } catch {
                // Show error to user via videoManager's lastError (observed by the view)
                videoManager?.lastError = "Failed to save video clip: \(error.localizedDescription)"
            }
        }
        
        videoManager.startRecording(
            tripID: trip.id,
            clipID: clipID,
            currentLocation: locationManager.currentLocation?.coordinate
        )
        
        // Start timer to update duration display
        videoRecordingTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in
            videoManager.updateRecordingDuration()
        }
    }
    
    private func stopVideoRecording() {
        guard videoManager.isRecording else { return }
        
        videoRecordingTimer?.invalidate()
        videoRecordingTimer = nil
        
        videoManager.stopRecording(currentLocation: locationManager.currentLocation?.coordinate)
    }
    
    // MARK: - Haptic Feedback
    
    private func triggerHapticFeedbackIfNeeded(for speedKmh: Double) {
        guard isRecording else { return }
        
        let currentLevel = SpeedHapticLevel.level(for: speedKmh)
        
        // Only trigger haptic when crossing into a higher threshold
        if currentLevel.rawValue > lastHapticThreshold.rawValue {
            triggerHapticFeedback(for: currentLevel)
        }
        
        lastHapticThreshold = currentLevel
    }
    
    private func triggerHapticFeedback(for level: SpeedHapticLevel) {
        Self.hapticManager.trigger(for: level)
    }
}

#Preview {
    @Previewable @State var navigationPath = NavigationPath()
    NavigationStack {
        RecordingView(navigationPath: $navigationPath)
            .modelContainer(for: [Trip.self, SpeedReading.self, VideoClip.self], inMemory: true)
    }
}

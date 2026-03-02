//
//  TripDetailView.swift
//  NotSoFast
//
//  Created by Risko Ruus on 11.02.2026.
//

import SwiftUI
import SwiftData

struct TripDetailView: View {
    @Bindable var trip: Trip
    @Environment(\.modelContext) private var modelContext
    
    @State private var selectedVideoClip: VideoClip?
    @State private var showingVideoPlayer = false
    @State private var showDeleteError = false
    @State private var deleteErrorMessage = ""
    @State private var showSaveError = false
    @State private var saveErrorMessage = ""
    @State private var hasPendingChanges = false
    
    /// Cached sorted video clips to avoid sorting on every render
    @State private var cachedSortedVideoClips: [VideoClip] = []
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Trip summary
                tripSummarySection
                
                // Route map
                mapSection
                
                // Video clips section
                if !trip.videoClips.isEmpty {
                    videoClipsSection
                }
                
                // Speed chart
                chartSection
                
                // Speed statistics
                statisticsSection
                
                // Notes section
                notesSection
            }
            .padding()
        }
        .navigationTitle("Trip Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if hasPendingChanges {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        trip.validateDates()
                        do {
                            try modelContext.save()
                            hasPendingChanges = false
                        } catch {
                            saveErrorMessage = "Failed to save changes: \(error.localizedDescription)"
                            showSaveError = true
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showingVideoPlayer) {
            if let clip = selectedVideoClip {
                VideoPlayerView(videoClip: clip)
            }
        }
        .alert("Delete Error", isPresented: $showDeleteError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(deleteErrorMessage)
        }
        .alert("Save Error", isPresented: $showSaveError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(saveErrorMessage)
        }
        .onDisappear {
            // Save any pending changes when leaving the view
            saveChangesIfNeeded()
        }
        .onChange(of: trip.busLineNumber) { _, _ in hasPendingChanges = true }
        .onChange(of: trip.licensePlate) { _, _ in hasPendingChanges = true }
        .onChange(of: trip.notes) { _, _ in hasPendingChanges = true }
        .onAppear {
            updateCachedVideoClips()
        }
        .onChange(of: trip.videoClips.count) { _, _ in
            updateCachedVideoClips()
        }
    }
    
    private func updateCachedVideoClips() {
        cachedSortedVideoClips = trip.videoClips.sorted { $0.startTimestamp < $1.startTimestamp }
    }
    
    private var tripSummarySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Summary")
                .font(.headline)
            
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Date")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(trip.startDate, format: .dateTime.day().month().year())
                        .font(.body)
                }
                
                Spacer()
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Start Time")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(trip.startDate, format: .dateTime.hour().minute())
                        .font(.body)
                }
                
                Spacer()
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Duration")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(trip.formattedDuration)
                        .font(.body)
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.systemGray6))
            )
        }
    }
    
    private var mapSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Route Map")
                .font(.headline)
            
            TripMapView(
                speedReadings: trip.speedReadings,
                videoClips: trip.videoClips,
                onVideoClipTapped: { clip in
                    selectedVideoClip = clip
                    showingVideoPlayer = true
                }
            )
            
            // Legend for speed colors
            MapSpeedLegend(showVideoLegend: !trip.videoClips.isEmpty)
        }
    }
    
    private var videoClipsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Video Clips")
                    .font(.headline)
                Spacer()
                Text("\(trip.videoClips.count) clip(s)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            LazyVStack(spacing: 12) {
                ForEach(cachedSortedVideoClips, id: \.id) { clip in
                    VideoClipRow(clip: clip) {
                        selectedVideoClip = clip
                        showingVideoPlayer = true
                    } onDelete: {
                        deleteVideoClip(clip)
                    }
                }
            }
        }
    }
    
    private var chartSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Speed Graph")
                .font(.headline)
            
            if trip.speedReadings.isEmpty {
                Text("No speed data recorded")
                    .foregroundStyle(.secondary)
                    .frame(height: 200)
                    .frame(maxWidth: .infinity)
            } else {
                SpeedChartView(
                    speedReadings: trip.speedReadings,
                    tripStartDate: trip.startDate
                )
            }
            
            // Legend
            HStack(spacing: 16) {
                legendItem(color: .green, text: "30 km/h")
                legendItem(color: .yellow, text: "40 km/h")
                legendItem(color: .red, text: "50 km/h")
                legendItem(color: .purple, text: "70 km/h")
            }
            .font(.caption)
        }
    }
    
    private func legendItem(color: Color, text: String) -> some View {
        HStack(spacing: 4) {
            Rectangle()
                .fill(color)
                .frame(width: 16, height: 3)
            Text(text)
                .foregroundStyle(.secondary)
        }
    }
    
    private var statisticsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Statistics")
                .font(.headline)
            
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 12) {
                StatCard(
                    title: "Max Speed",
                    value: "\(Int(trip.maxSpeed)) km/h",
                    color: trip.maxSpeed > 50 ? .red : .blue
                )
                
                StatCard(
                    title: "Avg Speed",
                    value: "\(Int(trip.averageSpeed)) km/h",
                    color: .blue
                )
                
                StatCard(
                    title: "Time Over 50",
                    value: formatTimeOver50(trip.timeOver50),
                    color: trip.timeOver50 > 0 ? .red : .green
                )
                
                StatCard(
                    title: "Readings",
                    value: "\(trip.speedReadings.count)",
                    color: .gray
                )
            }
        }
    }
    
    private func formatTimeOver50(_ seconds: TimeInterval) -> String {
        seconds.formattedTimeOver
    }
    
    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Notes")
                .font(.headline)
            
            VStack(spacing: 12) {
                HStack {
                    Text("Bus Line")
                        .foregroundStyle(.secondary)
                    Spacer()
                    TextField("e.g., 42", text: $trip.busLineNumber)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 150)
                        .multilineTextAlignment(.trailing)
                        .onChange(of: trip.busLineNumber) { _, newValue in
                            if newValue.count > ValidationConstants.maxBusLineNumberLength {
                                trip.busLineNumber = String(newValue.prefix(ValidationConstants.maxBusLineNumberLength))
                            }
                        }
                        .accessibilityLabel("Bus line number")
                }
                
                HStack {
                    Text("License Plate")
                        .foregroundStyle(.secondary)
                    Spacer()
                    TextField("e.g., ABC 123", text: $trip.licensePlate)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 150)
                        .multilineTextAlignment(.trailing)
                        .textInputAutocapitalization(.characters)
                        .onChange(of: trip.licensePlate) { _, newValue in
                            if newValue.count > ValidationConstants.maxLicensePlateLength {
                                trip.licensePlate = String(newValue.prefix(ValidationConstants.maxLicensePlateLength))
                            }
                        }
                        .accessibilityLabel("Vehicle license plate")
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Additional Notes")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(trip.notes.count)/\(ValidationConstants.maxNotesLength)")
                            .font(.caption2)
                            .foregroundStyle(trip.notes.count > ValidationConstants.notesWarningThreshold ? .orange : .secondary)
                    }
                    TextEditor(text: $trip.notes)
                        .frame(minHeight: 100)
                        .padding(8)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color(.systemGray4), lineWidth: 1)
                        )
                        .onChange(of: trip.notes) { _, newValue in
                            if newValue.count > ValidationConstants.maxNotesLength {
                                trip.notes = String(newValue.prefix(ValidationConstants.maxNotesLength))
                            }
                        }
                        .accessibilityLabel("Additional notes about the trip")
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.systemGray6))
            )
        }
    }
    
    private func saveChangesIfNeeded() {
        guard hasPendingChanges else { return }
        
        trip.validateDates()
        do {
            try modelContext.save()
            hasPendingChanges = false
        } catch {
            // Log the error - onDisappear alerts may not display
            print("Failed to save trip changes: \(error.localizedDescription)")
        }
    }
    
    private func deleteVideoClip(_ clip: VideoClip) {
        // Check if file exists before attempting deletion
        let fileExists = clip.fileExists
        
        do {
            try clip.deleteFile()
            modelContext.delete(clip)
        } catch {
            // If the file didn't exist but we still want to remove the record,
            // delete from database and show a more helpful message
            if !fileExists {
                modelContext.delete(clip)
                deleteErrorMessage = "Video file was already deleted from device. Record has been removed."
            } else {
                deleteErrorMessage = "Could not delete video: \(error.localizedDescription)"
            }
            showDeleteError = true
        }
    }
}

struct VideoClipRow: View {
    let clip: VideoClip
    let onTap: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                // Thumbnail
                VideoClipThumbnail(videoClip: clip)
                    .frame(width: 80, height: 60)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                
                // Info
                VStack(alignment: .leading, spacing: 4) {
                    Text(clip.startTimestamp, format: .dateTime.hour().minute().second())
                        .font(.headline)
                    
                    HStack(spacing: 8) {
                        if let duration = clip.duration {
                            Label(formatDuration(duration), systemImage: "clock")
                        }
                        
                        if clip.hasLocation {
                            Image(systemName: "location.fill")
                                .foregroundStyle(.green)
                        }
                        
                        if !clip.fileExists {
                            Label("Missing", systemImage: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                // Play icon
                Image(systemName: "play.circle.fill")
                    .font(.title)
                    .foregroundStyle(.blue)
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.systemGray6))
            )
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(role: .destructive) {
                onDelete()
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }
    
    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemGray6))
        )
    }
}

#Preview {
    NavigationStack {
        TripDetailView(trip: {
            let trip = Trip(startDate: Date().addingTimeInterval(-3600))
            trip.endDate = Date()
            trip.busLineNumber = "42"
            trip.licensePlate = "ABC 123"
            trip.notes = "Driver was going too fast on Main Street"
            return trip
        }())
    }
    .modelContainer(for: [Trip.self, SpeedReading.self, VideoClip.self], inMemory: true)
}

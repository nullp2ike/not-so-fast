//
//  VideoRecordingManager.swift
//  NotSoFast
//
//  Created by Claude on 12.02.2026.
//

import Foundation
import AVFoundation
import CoreLocation
import os

@Observable
@MainActor
final class VideoRecordingManager: NSObject {
    private(set) var captureSession: AVCaptureSession?
    private var movieOutput: AVCaptureMovieFileOutput?
    private var recordingDelegate: VideoRecordingDelegate?
    private let sessionQueue = DispatchQueue(label: "com.notsofast.videosession")
    
    var isRecording: Bool = false
    var isSessionRunning: Bool = false
    var recordingDuration: TimeInterval = 0
    var currentOutputURL: URL?
    var authorizationStatus: AVAuthorizationStatus = .notDetermined
    var lastError: String?
    var lowDiskSpaceWarning: Bool = false
    
    // Recording state machine to prevent race conditions
    // Protected by stateLock for thread safety
    private enum RecordingState {
        case idle
        case starting  // startRecording called, waiting for delegate callback
        case recording // delegate confirmed recording started
        case stopping  // stopRecording called, waiting for delegate callback
    }
    private var _recordingState: RecordingState = .idle
    private let stateLock = OSAllocatedUnfairLock()
    
    /// Thread-safe access to recording state
    private var recordingState: RecordingState {
        get {
            stateLock.lock()
            defer { stateLock.unlock() }
            return _recordingState
        }
        set {
            stateLock.lock()
            defer { stateLock.unlock() }
            _recordingState = newValue
        }
    }
    
    /// Thread-safe state transition - returns true if transition was allowed
    private func transitionState(from expected: RecordingState, to newState: RecordingState) -> Bool {
        stateLock.lock()
        defer { stateLock.unlock() }
        guard _recordingState == expected else { return false }
        _recordingState = newState
        return true
    }
    
    /// Thread-safe check and transition for multiple expected states
    private func transitionState(fromAny expected: [RecordingState], to newState: RecordingState) -> RecordingState? {
        stateLock.lock()
        defer { stateLock.unlock() }
        guard expected.contains(_recordingState) else { return nil }
        let previousState = _recordingState
        _recordingState = newState
        return previousState
    }
    
    // Location tracking for video clips
    var startCoordinate: CLLocationCoordinate2D?
    var endCoordinate: CLLocationCoordinate2D?
    
    // Callback when recording finishes
    var onRecordingFinished: ((URL, CLLocationCoordinate2D?, CLLocationCoordinate2D?) -> Void)?
    
    override init() {
        super.init()
        checkAuthorization()
    }
    
    // Note: Resources are cleaned up by ARC when this object deallocates.
    // The AVCaptureSession will stop running when deallocated.
    
    func checkAuthorization() {
        authorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)
    }
    
    func requestAuthorization() async -> Bool {
        let videoGranted = await AVCaptureDevice.requestAccess(for: .video)
        let audioGranted = await AVCaptureDevice.requestAccess(for: .audio)
        await MainActor.run {
            authorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)
        }
        return videoGranted && audioGranted
    }
    
    func setupSession() {
        guard captureSession == nil else { return }
        
        let session = AVCaptureSession()
        session.beginConfiguration()
        session.sessionPreset = .high
        
        // Add video input
        guard let videoDevice = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let videoInput = try? AVCaptureDeviceInput(device: videoDevice),
              session.canAddInput(videoInput) else {
            lastError = "Could not configure video input"
            return
        }
        session.addInput(videoInput)
        
        // Add audio input
        if let audioDevice = AVCaptureDevice.default(for: .audio),
           let audioInput = try? AVCaptureDeviceInput(device: audioDevice),
           session.canAddInput(audioInput) {
            session.addInput(audioInput)
        }
        
        // Add movie output
        let output = AVCaptureMovieFileOutput()
        if session.canAddOutput(output) {
            session.addOutput(output)
            movieOutput = output
        } else {
            lastError = "Could not configure movie output"
            return
        }
        
        session.commitConfiguration()
        captureSession = session
    }
    
    func startSession() {
        guard let session = captureSession else { return }
        
        sessionQueue.async { [weak self] in
            guard !session.isRunning else {
                Task { @MainActor in
                    self?.isSessionRunning = true
                }
                return
            }
            session.startRunning()
            let running = session.isRunning
            Task { @MainActor in
                self?.isSessionRunning = running
            }
        }
    }
    
    func stopSession() {
        guard let session = captureSession else { return }
        
        sessionQueue.async { [weak self] in
            guard session.isRunning else {
                Task { @MainActor in
                    self?.isSessionRunning = false
                }
                return
            }
            session.stopRunning()
            Task { @MainActor in
                self?.isSessionRunning = false
            }
        }
    }
    
    func startRecording(tripID: UUID, clipID: UUID, currentLocation: CLLocationCoordinate2D?) {
        guard let output = movieOutput, !output.isRecording else { return }
        
        // Thread-safe state transition - only start if we're idle
        guard transitionState(from: .idle, to: .starting) else { return }
        
        // Check disk space before starting with detailed error reporting
        switch VideoFileManager.checkDiskSpace() {
        case .sufficient:
            break
        case .insufficient(let available, let required):
            let availableMB = available / (1024 * 1024)
            let requiredMB = required / (1024 * 1024)
            lastError = "Insufficient disk space. Available: \(availableMB)MB, Required: \(requiredMB)MB"
            recordingState = .idle  // Reset state on error
            return
        case .checkFailed(let error):
            if let error = error {
                lastError = "Could not check disk space: \(error.localizedDescription)"
            } else {
                lastError = "Could not determine available disk space"
            }
            recordingState = .idle  // Reset state on error
            return
        }
        
        // Ensure videos directory exists
        do {
            try VideoFileManager.ensureVideosDirectoryExists()
        } catch {
            lastError = error.localizedDescription
            recordingState = .idle  // Reset state on error
            return
        }
        
        let fileName = "\(tripID.uuidString)_\(clipID.uuidString).mov"
        let outputURL = VideoFileManager.url(for: fileName)
        
        // Remove existing file if present, with error handling
        if FileManager.default.fileExists(atPath: outputURL.path) {
            do {
                try FileManager.default.removeItem(at: outputURL)
            } catch {
                lastError = "Failed to remove existing file: \(error.localizedDescription)"
                recordingState = .idle  // Reset state on error
                return
            }
        }
        
        currentOutputURL = outputURL
        startCoordinate = currentLocation
        endCoordinate = nil
        recordingDuration = 0
        // State already set to .starting via transitionState above
        lowDiskSpaceWarning = false
        
        let delegate = VideoRecordingDelegate(
            onStart: { [weak self] in
                Task { @MainActor in
                    guard let self = self else { return }
                    // Thread-safe transition: only move to recording if still starting
                    if self.transitionState(from: .starting, to: .recording) {
                        self.isRecording = true
                    } else if self.recordingState == .stopping {
                        // Stop was requested before recording fully started - stop now
                        self.movieOutput?.stopRecording()
                    }
                }
            },
            onFinish: { [weak self] url, error in
                Task { @MainActor in
                    guard let self = self else { return }
                    self.isRecording = false
                    self.recordingState = .idle  // Always reset to idle on finish
                    self.recordingDelegate = nil // Clear delegate to break retain cycle
                    
                    // Apply file protection to the recorded video
                    if let url = url {
                        let fileName = url.lastPathComponent
                        VideoFileManager.applyFileProtection(to: fileName)
                    }
                    
                    if let error = error {
                        self.lastError = error.localizedDescription
                    } else if let url = url {
                        self.onRecordingFinished?(url, self.startCoordinate, self.endCoordinate)
                    }
                }
            }
        )
        recordingDelegate = delegate
        
        output.startRecording(to: outputURL, recordingDelegate: delegate)
    }
    
    func stopRecording(currentLocation: CLLocationCoordinate2D?) {
        endCoordinate = currentLocation
        
        // Thread-safe state transition
        guard let previousState = transitionState(fromAny: [.starting, .recording], to: .stopping) else {
            // Either idle or already stopping - nothing to do
            return
        }
        
        if previousState == .recording {
            // Normal case - recording is active, stop it
            movieOutput?.stopRecording()
        }
        // If previousState was .starting, the onStart callback will handle stopping
    }
    
    func updateRecordingDuration() {
        guard let output = movieOutput, output.isRecording else { return }
        recordingDuration = output.recordedDuration.seconds
        
        // Check disk space periodically during recording
        checkDiskSpaceDuringRecording()
    }
    
    /// Checks disk space during recording and warns if getting low
    private func checkDiskSpaceDuringRecording() {
        let availableSpace = VideoFileManager.availableDiskSpace
        
        if availableSpace < VideoConstants.lowDiskSpaceWarningBytes && !lowDiskSpaceWarning {
            lowDiskSpaceWarning = true
            lastError = "Low disk space - recording may stop soon"
        }
        
        // Stop recording if critically low
        if availableSpace < VideoConstants.criticalDiskSpaceBytes {
            stopRecording(currentLocation: endCoordinate)
            lastError = "Recording stopped: disk space critically low"
        }
    }
}

private class VideoRecordingDelegate: NSObject, AVCaptureFileOutputRecordingDelegate {
    let onStart: () -> Void
    let onFinish: (URL?, Error?) -> Void
    
    init(onStart: @escaping () -> Void, onFinish: @escaping (URL?, Error?) -> Void) {
        self.onStart = onStart
        self.onFinish = onFinish
    }
    
    func fileOutput(_ output: AVCaptureFileOutput, didStartRecordingTo fileURL: URL, from connections: [AVCaptureConnection]) {
        onStart()
    }
    
    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connections: [AVCaptureConnection], error: Error?) {
        onFinish(outputFileURL, error)
    }
}

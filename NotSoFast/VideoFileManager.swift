//
//  VideoFileManager.swift
//  NotSoFast
//
//  Shared utility for managing video files.
//

import Foundation

/// Errors that can occur during video file operations
enum VideoFileError: LocalizedError {
    case fileNotFound(String)
    case deletionFailed(String, Error)
    case directoryCreationFailed(Error)
    case insufficientDiskSpace(available: Int64, required: Int64)
    case diskSpaceCheckFailed(Error?)
    
    var errorDescription: String? {
        switch self {
        case .fileNotFound(let fileName):
            return "Video file '\(fileName)' not found"
        case .deletionFailed(let fileName, let underlyingError):
            return "Failed to delete video file '\(fileName)': \(underlyingError.localizedDescription)"
        case .directoryCreationFailed(let error):
            return "Failed to create videos directory: \(error.localizedDescription)"
        case .insufficientDiskSpace(let available, let required):
            let availableMB = available / (1024 * 1024)
            let requiredMB = required / (1024 * 1024)
            return "Insufficient disk space. Available: \(availableMB)MB, Required: \(requiredMB)MB"
        case .diskSpaceCheckFailed(let error):
            if let error = error {
                return "Could not check disk space: \(error.localizedDescription)"
            }
            return "Could not determine available disk space"
        }
    }
}

enum VideoFileManager {
    /// The directory where video files are stored
    /// Uses Application Support for better security than Documents directory
    static var videosDirectory: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return appSupport.appendingPathComponent("Videos", isDirectory: true)
    }
    
    /// Ensures the videos directory exists, creating it if necessary
    /// - Throws: VideoFileError.directoryCreationFailed if the directory cannot be created
    static func ensureVideosDirectoryExists() throws {
        let videosDir = videosDirectory
        if !FileManager.default.fileExists(atPath: videosDir.path) {
            do {
                try FileManager.default.createDirectory(at: videosDir, withIntermediateDirectories: true)
            } catch {
                throw VideoFileError.directoryCreationFailed(error)
            }
        }
        
        // Apply file protection to the videos directory for security
        // This ensures video files are encrypted when the device is locked
        do {
            try FileManager.default.setAttributes(
                [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication],
                ofItemAtPath: videosDir.path
            )
        } catch {
            // Log the error but don't fail - file protection is a security enhancement
            print("Warning: Failed to apply file protection to videos directory: \(error.localizedDescription)")
        }
    }
    
    /// Applies file protection to a video file after it's been written
    /// - Parameter fileName: The name of the file to protect
    /// - Returns: true if protection was applied successfully, false otherwise
    @discardableResult
    static func applyFileProtection(to fileName: String) -> Bool {
        let fileURL = url(for: fileName)
        do {
            try FileManager.default.setAttributes(
                [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication],
                ofItemAtPath: fileURL.path
            )
            return true
        } catch {
            // Log the error - this is a security concern but shouldn't prevent video playback
            print("Warning: Failed to apply file protection to \(fileName): \(error.localizedDescription)")
            return false
        }
    }
    
    /// Minimum required disk space for video recording
    static let minimumRequiredSpace: Int64 = VideoConstants.minimumRequiredSpaceBytes
    
    /// Result of disk space check
    enum DiskSpaceResult {
        case sufficient
        case insufficient(available: Int64, required: Int64)
        case checkFailed(Error?)
    }
    
    /// Checks if there's enough disk space for video recording
    /// - Returns: DiskSpaceResult indicating whether space is sufficient, insufficient, or check failed
    static func checkDiskSpace() -> DiskSpaceResult {
        do {
            let attrs = try FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory())
            if let freeSpace = attrs[.systemFreeSize] as? Int64 {
                if freeSpace >= minimumRequiredSpace {
                    return .sufficient
                } else {
                    return .insufficient(available: freeSpace, required: minimumRequiredSpace)
                }
            }
            return .checkFailed(nil)
        } catch {
            return .checkFailed(error)
        }
    }
    
    /// Checks if there's enough disk space for video recording (convenience method)
    /// - Returns: true if sufficient space is available, false otherwise
    static func hasSufficientDiskSpace() -> Bool {
        switch checkDiskSpace() {
        case .sufficient:
            return true
        case .insufficient, .checkFailed:
            return false
        }
    }
    
    /// Gets available disk space in bytes
    static var availableDiskSpace: Int64 {
        do {
            let attrs = try FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory())
            return attrs[.systemFreeSize] as? Int64 ?? 0
        } catch {
            return 0
        }
    }
    
    /// Returns the full URL for a video file with the given name
    static func url(for fileName: String) -> URL {
        videosDirectory.appendingPathComponent(fileName)
    }
    
    /// Checks if a video file exists
    static func fileExists(_ fileName: String) -> Bool {
        FileManager.default.fileExists(atPath: url(for: fileName).path)
    }
    
    /// Deletes a video file if it exists
    /// - Throws: VideoFileError if the file cannot be deleted
    static func deleteFile(_ fileName: String) throws {
        let fileURL = url(for: fileName)
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            // File doesn't exist - this is not an error, might have been deleted already
            return
        }
        
        do {
            try FileManager.default.removeItem(at: fileURL)
        } catch {
            throw VideoFileError.deletionFailed(fileName, error)
        }
    }
    
    /// Generates a unique file name for a video clip
    /// Format: {tripID}_{clipID}.mov to match VideoRecordingManager
    static func generateFileName(tripID: UUID, clipID: UUID) -> String {
        "\(tripID.uuidString)_\(clipID.uuidString).mov"
    }
}

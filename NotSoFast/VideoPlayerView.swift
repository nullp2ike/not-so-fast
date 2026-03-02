//
//  VideoPlayerView.swift
//  NotSoFast
//
//  Created by Claude on 12.02.2026.
//

import SwiftUI
import AVKit

struct VideoPlayerView: View {
    let videoClip: VideoClip
    @Environment(\.dismiss) private var dismiss
    @State private var player: AVPlayer?
    @State private var fileExists: Bool = false
    @State private var isLoading: Bool = true
    
    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView("Loading video...")
                } else if fileExists, let player = player {
                    VideoPlayer(player: player)
                        .ignoresSafeArea()
                } else {
                    ContentUnavailableView(
                        "Video Not Found",
                        systemImage: "film.slash",
                        description: Text("The video file could not be found.")
                    )
                }
            }
            .navigationTitle("Video Clip")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .task {
                await loadVideo()
            }
            .onDisappear {
                player?.pause()
                player = nil
            }
        }
    }
    
    private func loadVideo() async {
        // Check file existence and create player atomically
        let url = videoClip.fileURL
        let exists = FileManager.default.fileExists(atPath: url.path)
        
        await MainActor.run {
            fileExists = exists
            if exists {
                player = AVPlayer(url: url)
            }
            isLoading = false
        }
    }
}

struct VideoClipThumbnail: View {
    let videoClip: VideoClip
    @State private var thumbnail: UIImage?
    @State private var thumbnailError: Bool = false
    
    var body: some View {
        Group {
            if let thumbnail = thumbnail {
                Image(uiImage: thumbnail)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else if thumbnailError {
                Rectangle()
                    .fill(Color(.systemGray5))
                    .overlay {
                        VStack(spacing: 4) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                            Text("Preview unavailable")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
            } else if !videoClip.fileExists {
                Rectangle()
                    .fill(Color(.systemGray5))
                    .overlay {
                        Image(systemName: "video.slash.fill")
                            .foregroundStyle(.secondary)
                    }
            } else {
                Rectangle()
                    .fill(Color(.systemGray5))
                    .overlay {
                        ProgressView()
                    }
            }
        }
        .task {
            await loadThumbnail()
        }
    }
    
    private func loadThumbnail() async {
        guard videoClip.fileExists else {
            await MainActor.run {
                thumbnailError = true
            }
            return
        }
        
        let asset = AVURLAsset(url: videoClip.fileURL)
        let imageGenerator = AVAssetImageGenerator(asset: asset)
        imageGenerator.appliesPreferredTrackTransform = true
        imageGenerator.maximumSize = CGSize(width: 200, height: 200)
        
        do {
            let cgImage = try await imageGenerator.image(at: .zero).image
            await MainActor.run {
                thumbnail = UIImage(cgImage: cgImage)
            }
        } catch {
            await MainActor.run {
                thumbnailError = true
            }
        }
    }
}

#Preview {
    VideoPlayerView(videoClip: VideoClip(fileName: "test.mov"))
}

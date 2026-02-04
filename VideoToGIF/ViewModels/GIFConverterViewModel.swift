import SwiftUI
import AVFoundation
import Photos
import UniformTypeIdentifiers

@MainActor
class GIFConverterViewModel: ObservableObject {
    @Published var selectedVideoURL: URL? {
        didSet {
            loadVideoInfo()
        }
    }
    @Published var settings = GIFSettings()
    @Published var videoDuration: Double?
    @Published var videoSize: CGSize?
    
    @Published var isConverting = false
    @Published var conversionProgress: Double = 0
    @Published var convertedGIFData: Data?
    @Published var showSaveSuccess = false
    
    private let gifConverter = GIFConverter()
    
    private func loadVideoInfo() {
        guard let url = selectedVideoURL else {
            videoDuration = nil
            videoSize = nil
            return
        }
        
        let asset = AVAsset(url: url)
        Task {
            do {
                let duration = try await asset.load(.duration)
                let tracks = try await asset.loadTracks(withMediaType: .video)
                
                await MainActor.run {
                    self.videoDuration = duration.seconds
                    self.settings.startTime = 0
                    self.settings.endTime = min(duration.seconds, 10) // Default max 10 seconds
                    
                    if let track = tracks.first {
                        Task {
                            if let size = try? await track.load(.naturalSize) {
                                await MainActor.run {
                                    self.videoSize = size
                                }
                            }
                        }
                    }
                }
            } catch {
                print("Error loading video info: \(error)")
            }
        }
    }
    
    func convertToGIF() async {
        guard let videoURL = selectedVideoURL else { return }
        
        isConverting = true
        conversionProgress = 0
        convertedGIFData = nil
        
        do {
            let gifData = try await gifConverter.convert(
                videoURL: videoURL,
                settings: settings
            ) { [weak self] progress in
                Task { @MainActor in
                    self?.conversionProgress = progress
                }
            }
            
            await MainActor.run {
                self.convertedGIFData = gifData
                self.isConverting = false
            }
        } catch {
            await MainActor.run {
                self.isConverting = false
            }
            print("Conversion error: \(error)")
        }
    }
    
    func saveToPhotos() {
        guard let gifData = convertedGIFData else { return }
        
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { [weak self] status in
            guard status == .authorized else { return }
            
            PHPhotoLibrary.shared().performChanges {
                let request = PHAssetCreationRequest.forAsset()
                request.addResource(with: .photo, data: gifData, options: nil)
            } completionHandler: { success, error in
                if success {
                    Task { @MainActor in
                        self?.showSaveSuccess = true
                        try? await Task.sleep(nanoseconds: 2_000_000_000)
                        self?.showSaveSuccess = false
                    }
                }
            }
        }
    }
}

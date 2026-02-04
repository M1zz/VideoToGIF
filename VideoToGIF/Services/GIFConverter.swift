import AVFoundation
import CoreImage
import ImageIO
import MobileCoreServices
import UniformTypeIdentifiers

class GIFConverter {
    private let context = CIContext()
    
    func convert(
        videoURL: URL,
        settings: GIFSettings,
        progressHandler: @escaping (Double) -> Void
    ) async throws -> Data {
        let asset = AVAsset(url: videoURL)
        
        // Load asset properties
        let duration = try await asset.load(.duration)
        let tracks = try await asset.loadTracks(withMediaType: .video)
        
        guard let videoTrack = tracks.first else {
            throw GIFError.noVideoTrack
        }
        
        let naturalSize = try await videoTrack.load(.naturalSize)
        let transform = try await videoTrack.load(.preferredTransform)
        
        // Calculate actual size considering rotation
        let videoSize = calculateActualSize(naturalSize: naturalSize, transform: transform)
        
        // Calculate output size
        let outputSize = calculateOutputSize(originalSize: videoSize, settings: settings)
        
        // Calculate time range
        let startTime = CMTime(seconds: settings.startTime, preferredTimescale: 600)
        let endTime = CMTime(seconds: settings.endTime, preferredTimescale: 600)
        let timeRange = CMTimeRange(start: startTime, end: endTime)
        
        // Calculate frame interval based on FPS and speed
        let effectiveFPS = settings.fps
        let frameInterval = 1.0 / effectiveFPS
        let adjustedDuration = (settings.endTime - settings.startTime) / settings.speed
        let totalFrames = Int(adjustedDuration * effectiveFPS)
        
        // Extract frames
        var frames: [CGImage] = []
        
        let imageGenerator = AVAssetImageGenerator(asset: asset)
        imageGenerator.requestedTimeToleranceAfter = .zero
        imageGenerator.requestedTimeToleranceBefore = .zero
        imageGenerator.maximumSize = outputSize
        imageGenerator.appliesPreferredTrackTransform = true
        
        for frameIndex in 0..<totalFrames {
            let progress = Double(frameIndex) / Double(totalFrames) * 0.8 // 80% for extraction
            progressHandler(progress)
            
            // Calculate time for this frame considering speed
            let frameTime = settings.startTime + (Double(frameIndex) * frameInterval * settings.speed)
            let requestTime = CMTime(seconds: frameTime, preferredTimescale: 600)
            
            do {
                let (cgImage, _) = try await imageGenerator.image(at: requestTime)
                
                // Apply filters if needed
                let processedImage = applyFilters(to: cgImage, settings: settings)
                frames.append(processedImage)
            } catch {
                continue
            }
        }
        
        guard !frames.isEmpty else {
            throw GIFError.noFramesExtracted
        }
        
        // Apply reverse/boomerang
        frames = applyPlaybackOptions(to: frames, settings: settings)
        
        // Create GIF
        let gifData = try createGIF(
            from: frames,
            settings: settings,
            progressHandler: { gifProgress in
                progressHandler(0.8 + gifProgress * 0.2) // Last 20%
            }
        )
        
        progressHandler(1.0)
        return gifData
    }
    
    private func calculateActualSize(naturalSize: CGSize, transform: CGAffineTransform) -> CGSize {
        let rect = CGRect(origin: .zero, size: naturalSize).applying(transform)
        return CGSize(width: abs(rect.width), height: abs(rect.height))
    }
    
    private func calculateOutputSize(originalSize: CGSize, settings: GIFSettings) -> CGSize {
        guard let maxDimension = settings.outputSize.maxDimension else {
            return originalSize
        }
        
        let aspectRatio = originalSize.width / originalSize.height
        
        if originalSize.width > originalSize.height {
            let width = min(originalSize.width, maxDimension)
            return CGSize(width: width, height: width / aspectRatio)
        } else {
            let height = min(originalSize.height, maxDimension)
            return CGSize(width: height * aspectRatio, height: height)
        }
    }
    
    private func applyFilters(to image: CGImage, settings: GIFSettings) -> CGImage {
        var ciImage = CIImage(cgImage: image)
        
        // Apply filter
        switch settings.filter {
        case .none:
            break
        case .grayscale:
            if let filter = CIFilter(name: "CIColorMonochrome") {
                filter.setValue(ciImage, forKey: kCIInputImageKey)
                filter.setValue(CIColor(color: .gray), forKey: kCIInputColorKey)
                filter.setValue(1.0, forKey: kCIInputIntensityKey)
                if let output = filter.outputImage {
                    ciImage = output
                }
            }
        case .sepia:
            if let filter = CIFilter(name: "CISepiaTone") {
                filter.setValue(ciImage, forKey: kCIInputImageKey)
                filter.setValue(0.8, forKey: kCIInputIntensityKey)
                if let output = filter.outputImage {
                    ciImage = output
                }
            }
        case .vintage:
            if let filter = CIFilter(name: "CIPhotoEffectInstant") {
                filter.setValue(ciImage, forKey: kCIInputImageKey)
                if let output = filter.outputImage {
                    ciImage = output
                }
            }
        case .vibrant:
            if let filter = CIFilter(name: "CIVibrance") {
                filter.setValue(ciImage, forKey: kCIInputImageKey)
                filter.setValue(1.5, forKey: "inputAmount")
                if let output = filter.outputImage {
                    ciImage = output
                }
            }
        case .cool:
            if let filter = CIFilter(name: "CIColorMatrix") {
                filter.setValue(ciImage, forKey: kCIInputImageKey)
                filter.setValue(CIVector(x: 0.9, y: 0, z: 0, w: 0), forKey: "inputRVector")
                filter.setValue(CIVector(x: 0, y: 1.0, z: 0, w: 0), forKey: "inputGVector")
                filter.setValue(CIVector(x: 0, y: 0, z: 1.1, w: 0), forKey: "inputBVector")
                if let output = filter.outputImage {
                    ciImage = output
                }
            }
        case .warm:
            if let filter = CIFilter(name: "CIColorMatrix") {
                filter.setValue(ciImage, forKey: kCIInputImageKey)
                filter.setValue(CIVector(x: 1.1, y: 0, z: 0, w: 0), forKey: "inputRVector")
                filter.setValue(CIVector(x: 0, y: 1.0, z: 0, w: 0), forKey: "inputGVector")
                filter.setValue(CIVector(x: 0, y: 0, z: 0.9, w: 0), forKey: "inputBVector")
                if let output = filter.outputImage {
                    ciImage = output
                }
            }
        }
        
        // Apply brightness/contrast/saturation if modified
        if settings.brightness != 0 || settings.contrast != 1.0 || settings.saturation != 1.0 {
            if let filter = CIFilter(name: "CIColorControls") {
                filter.setValue(ciImage, forKey: kCIInputImageKey)
                filter.setValue(settings.brightness, forKey: kCIInputBrightnessKey)
                filter.setValue(settings.contrast, forKey: kCIInputContrastKey)
                filter.setValue(settings.saturation, forKey: kCIInputSaturationKey)
                if let output = filter.outputImage {
                    ciImage = output
                }
            }
        }
        
        guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else {
            return image
        }
        
        return cgImage
    }
    
    private func applyPlaybackOptions(to frames: [CGImage], settings: GIFSettings) -> [CGImage] {
        var result = frames
        
        if settings.reversePlayback {
            result = result.reversed()
        }
        
        if settings.boomerang {
            // Forward + Backward (excluding last frame to avoid duplicate)
            let reversed = Array(frames.dropLast().reversed())
            result = frames + reversed
        }
        
        return result
    }
    
    private func createGIF(
        from frames: [CGImage],
        settings: GIFSettings,
        progressHandler: @escaping (Double) -> Void
    ) throws -> Data {
        let data = NSMutableData()
        
        guard let destination = CGImageDestinationCreateWithData(
            data,
            UTType.gif.identifier as CFString,
            frames.count,
            nil
        ) else {
            throw GIFError.failedToCreateDestination
        }
        
        // GIF properties
        let gifProperties: [String: Any] = [
            kCGImagePropertyGIFDictionary as String: [
                kCGImagePropertyGIFLoopCount as String: settings.loopCount
            ]
        ]
        CGImageDestinationSetProperties(destination, gifProperties as CFDictionary)
        
        // Frame delay
        let frameDelay = 1.0 / settings.fps
        
        // Add frames
        for (index, frame) in frames.enumerated() {
            let frameProperties: [String: Any] = [
                kCGImagePropertyGIFDictionary as String: [
                    kCGImagePropertyGIFDelayTime as String: frameDelay,
                    kCGImagePropertyGIFUnclampedDelayTime as String: frameDelay
                ]
            ]
            CGImageDestinationAddImage(destination, frame, frameProperties as CFDictionary)
            progressHandler(Double(index) / Double(frames.count))
        }
        
        guard CGImageDestinationFinalize(destination) else {
            throw GIFError.failedToFinalize
        }
        
        return data as Data
    }
}

enum GIFError: Error {
    case noVideoTrack
    case noFramesExtracted
    case failedToCreateDestination
    case failedToFinalize
    
    var localizedDescription: String {
        switch self {
        case .noVideoTrack:
            return "No video track found"
        case .noFramesExtracted:
            return "Failed to extract frames"
        case .failedToCreateDestination:
            return "Failed to create GIF destination"
        case .failedToFinalize:
            return "Failed to finalize GIF"
        }
    }
}

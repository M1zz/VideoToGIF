import SwiftUI
import UIKit
import ImageIO

struct GIFImageView: UIViewRepresentable {
    let data: Data
    
    func makeUIView(context: Context) -> UIImageView {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        imageView.clipsToBounds = true
        loadGIF(into: imageView)
        return imageView
    }
    
    func updateUIView(_ uiView: UIImageView, context: Context) {
        loadGIF(into: uiView)
    }
    
    private func loadGIF(into imageView: UIImageView) {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return }
        
        let frameCount = CGImageSourceGetCount(source)
        var images: [UIImage] = []
        var totalDuration: Double = 0
        
        for i in 0..<frameCount {
            guard let cgImage = CGImageSourceCreateImageAtIndex(source, i, nil) else { continue }
            
            let image = UIImage(cgImage: cgImage)
            images.append(image)
            
            // Get frame duration
            if let properties = CGImageSourceCopyPropertiesAtIndex(source, i, nil) as? [String: Any],
               let gifProperties = properties[kCGImagePropertyGIFDictionary as String] as? [String: Any] {
                
                let delayTime = gifProperties[kCGImagePropertyGIFUnclampedDelayTime as String] as? Double
                    ?? gifProperties[kCGImagePropertyGIFDelayTime as String] as? Double
                    ?? 0.1
                
                totalDuration += max(delayTime, 0.02) // Minimum 20ms
            } else {
                totalDuration += 0.1
            }
        }
        
        imageView.animationImages = images
        imageView.animationDuration = totalDuration
        imageView.animationRepeatCount = 0 // Infinite
        imageView.startAnimating()
    }
}

// Alternative SwiftUI native approach for displaying animated GIF
struct AnimatedGIFView: View {
    let data: Data
    @State private var frames: [UIImage] = []
    @State private var currentFrameIndex = 0
    @State private var frameDurations: [Double] = []
    
    var body: some View {
        Group {
            if !frames.isEmpty {
                Image(uiImage: frames[currentFrameIndex])
                    .resizable()
                    .aspectRatio(contentMode: .fit)
            } else {
                ProgressView()
            }
        }
        .onAppear {
            loadGIFFrames()
            startAnimation()
        }
    }
    
    private func loadGIFFrames() {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return }
        
        let frameCount = CGImageSourceGetCount(source)
        var loadedFrames: [UIImage] = []
        var durations: [Double] = []
        
        for i in 0..<frameCount {
            guard let cgImage = CGImageSourceCreateImageAtIndex(source, i, nil) else { continue }
            
            loadedFrames.append(UIImage(cgImage: cgImage))
            
            if let properties = CGImageSourceCopyPropertiesAtIndex(source, i, nil) as? [String: Any],
               let gifProperties = properties[kCGImagePropertyGIFDictionary as String] as? [String: Any] {
                
                let delay = gifProperties[kCGImagePropertyGIFUnclampedDelayTime as String] as? Double
                    ?? gifProperties[kCGImagePropertyGIFDelayTime as String] as? Double
                    ?? 0.1
                
                durations.append(max(delay, 0.02))
            } else {
                durations.append(0.1)
            }
        }
        
        frames = loadedFrames
        frameDurations = durations
    }
    
    private func startAnimation() {
        guard !frames.isEmpty else { return }
        
        func animateNextFrame() {
            guard !frames.isEmpty else { return }
            
            let duration = frameDurations.isEmpty ? 0.1 : frameDurations[currentFrameIndex]
            
            DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
                currentFrameIndex = (currentFrameIndex + 1) % frames.count
                animateNextFrame()
            }
        }
        
        animateNextFrame()
    }
}

#Preview {
    // Preview with placeholder
    Text("GIF Preview")
}

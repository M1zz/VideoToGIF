import Foundation

struct GIFSettings {
    // Timing
    var startTime: Double = 0
    var endTime: Double = 5
    
    // Frame Rate
    var fps: Double = 15
    
    // Output Size
    var outputSize: OutputSize = .medium
    
    // Playback
    var speed: Double = 1.0
    var loopCount: Int = 0 // 0 = infinite
    var reversePlayback: Bool = false
    var boomerang: Bool = false // play forward then backward
    
    // Quality
    var quality: Quality = .medium
    var ditherMode: DitherMode = .floydSteinberg
    
    // Color
    var maxColors: Int = 256
    var preserveTransparency: Bool = false
    
    // Filters
    var filter: Filter = .none
    var brightness: Double = 0
    var contrast: Double = 1.0
    var saturation: Double = 1.0
    
    // Crop
    var cropEnabled: Bool = false
    var cropRect: CGRect = .zero
    
    enum OutputSize: CaseIterable {
        case small      // 240p
        case medium     // 480p
        case large      // 720p
        case original
        
        var displayName: String {
            switch self {
            case .small: return "Small"
            case .medium: return "Medium"
            case .large: return "Large"
            case .original: return "Original"
            }
        }
        
        var maxDimension: CGFloat? {
            switch self {
            case .small: return 240
            case .medium: return 480
            case .large: return 720
            case .original: return nil
            }
        }
    }
    
    enum Quality: CaseIterable {
        case low, medium, high
        
        var displayName: String {
            switch self {
            case .low: return "Low"
            case .medium: return "Medium"
            case .high: return "High"
            }
        }
    }
    
    enum DitherMode: CaseIterable {
        case none
        case floydSteinberg
        case ordered
        
        var displayName: String {
            switch self {
            case .none: return "None"
            case .floydSteinberg: return "Floyd-Steinberg"
            case .ordered: return "Ordered"
            }
        }
    }
    
    enum Filter: CaseIterable {
        case none
        case grayscale
        case sepia
        case vintage
        case vibrant
        case cool
        case warm
        
        var displayName: String {
            switch self {
            case .none: return "None"
            case .grayscale: return "Grayscale"
            case .sepia: return "Sepia"
            case .vintage: return "Vintage"
            case .vibrant: return "Vibrant"
            case .cool: return "Cool"
            case .warm: return "Warm"
            }
        }
        
        var iconName: String {
            switch self {
            case .none: return "circle.slash"
            case .grayscale: return "circle.lefthalf.filled"
            case .sepia: return "sun.max"
            case .vintage: return "camera.filters"
            case .vibrant: return "sparkles"
            case .cool: return "snowflake"
            case .warm: return "flame"
            }
        }
    }
}

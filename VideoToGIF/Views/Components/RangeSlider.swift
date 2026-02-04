import SwiftUI

struct RangeSlider: View {
    @Binding var lowValue: Double
    @Binding var highValue: Double
    let bounds: ClosedRange<Double>
    
    @State private var isDraggingLow = false
    @State private var isDraggingHigh = false
    @State private var isDraggingRange = false
    @State private var lastDragValue: Double = 0
    
    private let trackHeight: CGFloat = 6
    private let thumbSize: CGFloat = 24
    
    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width - thumbSize
            let range = bounds.upperBound - bounds.lowerBound
            
            ZStack(alignment: .leading) {
                // Background Track
                RoundedRectangle(cornerRadius: trackHeight / 2)
                    .fill(Color(.systemGray4))
                    .frame(height: trackHeight)
                    .padding(.horizontal, thumbSize / 2)
                
                // Selected Range Track
                RoundedRectangle(cornerRadius: trackHeight / 2)
                    .fill(Color.blue)
                    .frame(
                        width: CGFloat((highValue - lowValue) / range) * width,
                        height: trackHeight
                    )
                    .offset(x: CGFloat((lowValue - bounds.lowerBound) / range) * width + thumbSize / 2)
                    .gesture(
                        DragGesture()
                            .onChanged { gesture in
                                if !isDraggingRange {
                                    isDraggingRange = true
                                    lastDragValue = lowValue
                                }
                                
                                let delta = gesture.translation.width / width * range
                                let rangeWidth = highValue - lowValue
                                
                                var newLow = lastDragValue + delta
                                newLow = max(bounds.lowerBound, min(bounds.upperBound - rangeWidth, newLow))
                                
                                lowValue = newLow
                                highValue = newLow + rangeWidth
                            }
                            .onEnded { _ in
                                isDraggingRange = false
                            }
                    )
                
                // Low Thumb
                Circle()
                    .fill(.white)
                    .frame(width: thumbSize, height: thumbSize)
                    .shadow(color: .black.opacity(0.15), radius: 4, x: 0, y: 2)
                    .overlay(
                        Circle()
                            .stroke(Color.blue, lineWidth: isDraggingLow ? 3 : 2)
                    )
                    .scaleEffect(isDraggingLow ? 1.1 : 1.0)
                    .offset(x: CGFloat((lowValue - bounds.lowerBound) / range) * width)
                    .gesture(
                        DragGesture()
                            .onChanged { gesture in
                                isDraggingLow = true
                                let newValue = bounds.lowerBound + (gesture.location.x / width) * range
                                lowValue = max(bounds.lowerBound, min(highValue - 0.1, newValue))
                            }
                            .onEnded { _ in
                                isDraggingLow = false
                            }
                    )
                
                // High Thumb
                Circle()
                    .fill(.white)
                    .frame(width: thumbSize, height: thumbSize)
                    .shadow(color: .black.opacity(0.15), radius: 4, x: 0, y: 2)
                    .overlay(
                        Circle()
                            .stroke(Color.blue, lineWidth: isDraggingHigh ? 3 : 2)
                    )
                    .scaleEffect(isDraggingHigh ? 1.1 : 1.0)
                    .offset(x: CGFloat((highValue - bounds.lowerBound) / range) * width)
                    .gesture(
                        DragGesture()
                            .onChanged { gesture in
                                isDraggingHigh = true
                                let newValue = bounds.lowerBound + (gesture.location.x / width) * range
                                highValue = max(lowValue + 0.1, min(bounds.upperBound, newValue))
                            }
                            .onEnded { _ in
                                isDraggingHigh = false
                            }
                    )
            }
        }
        .animation(.easeOut(duration: 0.1), value: isDraggingLow)
        .animation(.easeOut(duration: 0.1), value: isDraggingHigh)
    }
}

#Preview {
    struct PreviewWrapper: View {
        @State var low: Double = 2
        @State var high: Double = 8
        
        var body: some View {
            VStack {
                RangeSlider(lowValue: $low, highValue: $high, bounds: 0...10)
                    .frame(height: 30)
                    .padding()
                
                Text("Low: \(low, specifier: "%.1f") - High: \(high, specifier: "%.1f")")
            }
        }
    }
    
    return PreviewWrapper()
}

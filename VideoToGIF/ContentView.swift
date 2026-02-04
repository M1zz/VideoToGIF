import SwiftUI
import PhotosUI
import AVKit

struct ContentView: View {
    @StateObject private var viewModel = GIFConverterViewModel()
    @State private var showingVideoPicker = false
    @State private var showingSettings = false
    @State private var showingExportSheet = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 20) {
                        // Video Selection Area
                        videoSelectionSection
                        
                        if viewModel.selectedVideoURL != nil {
                            // Video Preview
                            videoPreviewSection
                            
                            // Trimming Controls
                            trimmingSection
                            
                            // Quick Settings
                            quickSettingsSection
                            
                            // Convert Button
                            convertButton
                        }
                        
                        // GIF Preview
                        if viewModel.isConverting {
                            conversionProgressSection
                        }
                        
                        if let gifData = viewModel.convertedGIFData {
                            gifPreviewSection(gifData: gifData)
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Video to GIF")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if viewModel.selectedVideoURL != nil {
                        Button {
                            showingSettings = true
                        } label: {
                            Image(systemName: "slider.horizontal.3")
                        }
                    }
                }
            }
            .sheet(isPresented: $showingVideoPicker) {
                VideoPicker(videoURL: $viewModel.selectedVideoURL)
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView(settings: $viewModel.settings)
            }
            .sheet(isPresented: $showingExportSheet) {
                if let gifData = viewModel.convertedGIFData {
                    ShareSheet(items: [gifData])
                }
            }
        }
    }
    
    // MARK: - Video Selection Section
    private var videoSelectionSection: some View {
        VStack(spacing: 12) {
            if viewModel.selectedVideoURL == nil {
                Button {
                    showingVideoPicker = true
                } label: {
                    VStack(spacing: 16) {
                        Image(systemName: "video.badge.plus")
                            .font(.system(size: 60))
                            .foregroundStyle(.blue)
                        
                        Text("Select Video")
                            .font(.headline)
                        
                        Text("Choose a video from your library")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 200)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)
            }
        }
    }
    
    // MARK: - Video Preview Section
    private var videoPreviewSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Video Preview")
                    .font(.headline)
                
                Spacer()
                
                Button("Change") {
                    showingVideoPicker = true
                }
                .font(.subheadline)
            }
            
            if let url = viewModel.selectedVideoURL {
                VideoPlayer(player: AVPlayer(url: url))
                    .frame(height: 220)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                
                // Video Info
                if let duration = viewModel.videoDuration {
                    HStack {
                        Label(String(format: "%.1fs", duration), systemImage: "clock")
                        Spacer()
                        if let size = viewModel.videoSize {
                            Label("\(Int(size.width))×\(Int(size.height))", systemImage: "aspectratio")
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
    
    // MARK: - Trimming Section
    private var trimmingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Trim Video")
                .font(.headline)
            
            if let duration = viewModel.videoDuration {
                VStack(spacing: 8) {
                    RangeSlider(
                        lowValue: $viewModel.settings.startTime,
                        highValue: $viewModel.settings.endTime,
                        bounds: 0...duration
                    )
                    .frame(height: 30)
                    
                    HStack {
                        Text(formatTime(viewModel.settings.startTime))
                            .font(.caption.monospacedDigit())
                        
                        Spacer()
                        
                        Text("Duration: \(formatTime(viewModel.settings.endTime - viewModel.settings.startTime))")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.blue)
                        
                        Spacer()
                        
                        Text(formatTime(viewModel.settings.endTime))
                            .font(.caption.monospacedDigit())
                    }
                    .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
    
    // MARK: - Quick Settings Section
    private var quickSettingsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Quick Settings")
                .font(.headline)
            
            // FPS
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Frame Rate")
                    Spacer()
                    Text("\(Int(viewModel.settings.fps)) FPS")
                        .foregroundStyle(.blue)
                }
                .font(.subheadline)
                
                Slider(value: $viewModel.settings.fps, in: 5...30, step: 1)
            }
            
            Divider()
            
            // Size
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Output Size")
                    Spacer()
                    Text(viewModel.settings.outputSize.displayName)
                        .foregroundStyle(.blue)
                }
                .font(.subheadline)
                
                Picker("Size", selection: $viewModel.settings.outputSize) {
                    ForEach(GIFSettings.OutputSize.allCases, id: \.self) { size in
                        Text(size.displayName).tag(size)
                    }
                }
                .pickerStyle(.segmented)
            }
            
            Divider()
            
            // Speed
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Playback Speed")
                    Spacer()
                    Text(String(format: "%.1fx", viewModel.settings.speed))
                        .foregroundStyle(.blue)
                }
                .font(.subheadline)
                
                Slider(value: $viewModel.settings.speed, in: 0.25...3.0, step: 0.25)
            }
            
            // More Settings Button
            Button {
                showingSettings = true
            } label: {
                HStack {
                    Image(systemName: "gear")
                    Text("More Options")
                    Spacer()
                    Image(systemName: "chevron.right")
                }
                .font(.subheadline)
                .foregroundStyle(.blue)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
    
    // MARK: - Convert Button
    private var convertButton: some View {
        Button {
            Task {
                await viewModel.convertToGIF()
            }
        } label: {
            HStack {
                Image(systemName: "wand.and.stars")
                Text("Convert to GIF")
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(.blue)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .disabled(viewModel.isConverting)
    }
    
    // MARK: - Conversion Progress Section
    private var conversionProgressSection: some View {
        VStack(spacing: 16) {
            ProgressView(value: viewModel.conversionProgress)
                .progressViewStyle(.linear)
            
            Text("Converting... \(Int(viewModel.conversionProgress * 100))%")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
    
    // MARK: - GIF Preview Section
    private func gifPreviewSection(gifData: Data) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Result")
                    .font(.headline)
                
                Spacer()
                
                Text(formatFileSize(gifData.count))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            GIFImageView(data: gifData)
                .frame(height: 220)
                .frame(maxWidth: .infinity)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            
            HStack(spacing: 12) {
                Button {
                    viewModel.saveToPhotos()
                } label: {
                    HStack {
                        Image(systemName: "square.and.arrow.down")
                        Text("Save")
                    }
                    .font(.subheadline.weight(.medium))
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(Color(.systemGray5))
                    .foregroundStyle(.primary)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                
                Button {
                    showingExportSheet = true
                } label: {
                    HStack {
                        Image(systemName: "square.and.arrow.up")
                        Text("Share")
                    }
                    .font(.subheadline.weight(.medium))
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(.blue)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
            
            if viewModel.showSaveSuccess {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text("Saved to Photos!")
                }
                .font(.subheadline)
                .transition(.opacity)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
    
    // MARK: - Helper Functions
    private func formatTime(_ seconds: Double) -> String {
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        let ms = Int((seconds.truncatingRemainder(dividingBy: 1)) * 10)
        return String(format: "%d:%02d.%d", mins, secs, ms)
    }
    
    private func formatFileSize(_ bytes: Int) -> String {
        let kb = Double(bytes) / 1024
        let mb = kb / 1024
        if mb >= 1 {
            return String(format: "%.1f MB", mb)
        } else {
            return String(format: "%.0f KB", kb)
        }
    }
}

// MARK: - Share Sheet
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#Preview {
    ContentView()
}

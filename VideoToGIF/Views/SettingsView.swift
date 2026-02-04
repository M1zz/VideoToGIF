import SwiftUI

struct SettingsView: View {
    @Binding var settings: GIFSettings
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            Form {
                // MARK: - Frame Rate Section
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Frame Rate")
                            Spacer()
                            Text("\(Int(settings.fps)) FPS")
                                .foregroundStyle(.secondary)
                        }
                        
                        Slider(value: $settings.fps, in: 5...30, step: 1)
                        
                        Text("Higher FPS = smoother animation but larger file size")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Frame Rate")
                }
                
                // MARK: - Output Size Section
                Section {
                    Picker("Size", selection: $settings.outputSize) {
                        ForEach(GIFSettings.OutputSize.allCases, id: \.self) { size in
                            HStack {
                                Text(size.displayName)
                                if let maxDim = size.maxDimension {
                                    Text("(\(Int(maxDim))px)")
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .tag(size)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                } header: {
                    Text("Output Size")
                } footer: {
                    Text("Smaller size = smaller file size")
                }
                
                // MARK: - Playback Section
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Speed")
                            Spacer()
                            Text(String(format: "%.2fx", settings.speed))
                                .foregroundStyle(.secondary)
                        }
                        
                        Slider(value: $settings.speed, in: 0.25...3.0, step: 0.25)
                        
                        HStack {
                            ForEach([0.5, 1.0, 1.5, 2.0], id: \.self) { speed in
                                Button(String(format: "%.1fx", speed)) {
                                    settings.speed = speed
                                }
                                .buttonStyle(.bordered)
                                .tint(settings.speed == speed ? .blue : .gray)
                            }
                        }
                    }
                    
                    Toggle("Reverse Playback", isOn: $settings.reversePlayback)
                    
                    Toggle("Boomerang (Forward & Backward)", isOn: $settings.boomerang)
                    
                    Stepper("Loop Count: \(settings.loopCount == 0 ? "∞" : "\(settings.loopCount)")", 
                            value: $settings.loopCount, in: 0...10)
                } header: {
                    Text("Playback")
                } footer: {
                    Text("Loop count 0 = infinite loop")
                }
                
                // MARK: - Filters Section
                Section {
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 12) {
                        ForEach(GIFSettings.Filter.allCases, id: \.self) { filter in
                            FilterButton(
                                filter: filter,
                                isSelected: settings.filter == filter
                            ) {
                                settings.filter = filter
                            }
                        }
                    }
                    .padding(.vertical, 8)
                } header: {
                    Text("Filters")
                }
                
                // MARK: - Color Adjustments Section
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "sun.max")
                                .frame(width: 24)
                            Text("Brightness")
                            Spacer()
                            Text(String(format: "%.0f%%", settings.brightness * 100))
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $settings.brightness, in: -0.5...0.5)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "circle.lefthalf.filled")
                                .frame(width: 24)
                            Text("Contrast")
                            Spacer()
                            Text(String(format: "%.0f%%", settings.contrast * 100))
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $settings.contrast, in: 0.5...2.0)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "drop.fill")
                                .frame(width: 24)
                            Text("Saturation")
                            Spacer()
                            Text(String(format: "%.0f%%", settings.saturation * 100))
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $settings.saturation, in: 0...2.0)
                    }
                    
                    Button("Reset Adjustments") {
                        settings.brightness = 0
                        settings.contrast = 1.0
                        settings.saturation = 1.0
                    }
                    .foregroundStyle(.blue)
                } header: {
                    Text("Color Adjustments")
                }
                
                // MARK: - Quality Section
                Section {
                    Picker("Quality", selection: $settings.quality) {
                        ForEach(GIFSettings.Quality.allCases, id: \.self) { quality in
                            Text(quality.displayName).tag(quality)
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Max Colors")
                            Spacer()
                            Text("\(settings.maxColors)")
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: Binding(
                            get: { Double(settings.maxColors) },
                            set: { settings.maxColors = Int($0) }
                        ), in: 16...256, step: 16)
                    }
                    
                    Picker("Dither Mode", selection: $settings.ditherMode) {
                        ForEach(GIFSettings.DitherMode.allCases, id: \.self) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }
                } header: {
                    Text("Quality")
                } footer: {
                    Text("Higher quality and more colors = larger file size")
                }
                
                // MARK: - Reset Section
                Section {
                    Button("Reset All Settings", role: .destructive) {
                        let startTime = settings.startTime
                        let endTime = settings.endTime
                        settings = GIFSettings()
                        settings.startTime = startTime
                        settings.endTime = endTime
                    }
                }
            }
            .navigationTitle("GIF Options")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct FilterButton: View {
    let filter: GIFSettings.Filter
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: filter.iconName)
                    .font(.title2)
                    .frame(width: 50, height: 50)
                    .background(isSelected ? Color.blue : Color(.systemGray5))
                    .foregroundStyle(isSelected ? .white : .primary)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                
                Text(filter.displayName)
                    .font(.caption2)
                    .foregroundStyle(isSelected ? .blue : .secondary)
            }
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    SettingsView(settings: .constant(GIFSettings()))
}

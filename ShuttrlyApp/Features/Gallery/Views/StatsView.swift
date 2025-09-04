//
//  StatsView.swift
//  ShuttrlyApp
//
//  Created by Jules Antoine on 28/08/2025.
//

import SwiftUI

// MARK: - Stats View
// Displays photo statistics and analytics

struct StatsView: View {
    
    // MARK: - Properties
    
    let stats: PhotoStats?
    @Environment(\.dismiss) private var dismiss
    
    // MARK: - Body
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    if let stats = stats {
                        statsContent(stats: stats)
                    } else {
                        noStatsView
                    }
                }
                .padding()
            }
            .navigationTitle("Photo Statistics")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .appBackground()
    }
    
    // MARK: - Stats Content
    
    private func statsContent(stats: PhotoStats) -> some View {
        VStack(spacing: 20) {
            // Overview section
            overviewSection(stats: stats)
            
            // File types section
            fileTypesSection(stats: stats)
            
            // Camera equipment section
            if !stats.cameraMakes.isEmpty || !stats.cameraModels.isEmpty {
                cameraEquipmentSection(stats: stats)
            }
            
            // Recent activity section
            recentActivitySection(stats: stats)
            
            // Storage section
            storageSection(stats: stats)
        }
    }
    
    // MARK: - Overview Section
    
    private func overviewSection(stats: PhotoStats) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Overview")
                .font(.title2)
                .fontWeight(.bold)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                GalleryStatCard(
                    title: "Total Photos",
                    value: "\(stats.totalPhotos)",
                    icon: "photo.on.rectangle",
                    color: .blue
                )
                
                GalleryStatCard(
                    title: "This Week",
                    value: "\(stats.photosThisWeek)",
                    icon: "calendar",
                    color: .green
                )
                
                GalleryStatCard(
                    title: "This Month",
                    value: "\(stats.photosThisMonth)",
                    icon: "calendar.badge.plus",
                    color: .orange
                )
                
                GalleryStatCard(
                    title: "RAW Photos",
                    value: "\(stats.rawPhotos)",
                    icon: "camera",
                    color: .purple
                )
            }
        }
        .padding()
        .modifier(LiquidGlassModifier())
    }
    
    // MARK: - File Types Section
    
    private func fileTypesSection(stats: PhotoStats) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("File Types")
                .font(.title2)
                .fontWeight(.bold)
            
            VStack(spacing: 8) {
                FileTypeRow(
                    type: "JPEG",
                    count: stats.jpegPhotos,
                    total: stats.totalPhotos,
                    color: .blue
                )
                
                FileTypeRow(
                    type: "RAW",
                    count: stats.rawPhotos,
                    total: stats.totalPhotos,
                    color: .purple
                )
                
                FileTypeRow(
                    type: "Other",
                    count: stats.totalPhotos - stats.jpegPhotos - stats.rawPhotos,
                    total: stats.totalPhotos,
                    color: .gray
                )
            }
        }
        .padding()
        .modifier(LiquidGlassModifier())
    }
    
    // MARK: - Camera Equipment Section
    
    private func cameraEquipmentSection(stats: PhotoStats) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Camera Equipment")
                .font(.title2)
                .fontWeight(.bold)
            
            if !stats.cameraMakes.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Camera Makes")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    
                    ForEach(stats.cameraMakes.prefix(3), id: \.cameraMake) { make in
                        EquipmentRow(
                            name: make.cameraMake,
                            count: make.count,
                            total: stats.totalPhotos
                        )
                    }
                }
            }
            
            if !stats.cameraModels.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Camera Models")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    
                    ForEach(stats.cameraModels.prefix(3), id: \.cameraModel) { model in
                        EquipmentRow(
                            name: model.cameraModel,
                            count: model.count,
                            total: stats.totalPhotos
                        )
                    }
                }
            }
        }
        .padding()
        .modifier(LiquidGlassModifier())
    }
    
    // MARK: - Recent Activity Section
    
    private func recentActivitySection(stats: PhotoStats) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Activity")
                .font(.title2)
                .fontWeight(.bold)
            
            VStack(spacing: 8) {
                ActivityRow(
                    title: "This Week",
                    count: stats.photosThisWeek,
                    icon: "calendar"
                )
                
                ActivityRow(
                    title: "This Month",
                    count: stats.photosThisMonth,
                    icon: "calendar.badge.plus"
                )
            }
        }
        .padding()
        .modifier(LiquidGlassModifier())
    }
    
    // MARK: - Storage Section
    
    private func storageSection(stats: PhotoStats) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Storage")
                .font(.title2)
                .fontWeight(.bold)
            
            VStack(spacing: 8) {
                StorageRow(
                    title: "Total Size",
                    value: formatBytes(stats.totalSizeBytes),
                    icon: "externaldrive"
                )
                
                StorageRow(
                    title: "Average Size",
                    value: formatBytes(stats.averageSizeBytes),
                    icon: "chart.bar"
                )
            }
        }
        .padding()
        .modifier(LiquidGlassModifier())
    }
    
    // MARK: - No Stats View
    
    private var noStatsView: some View {
        VStack(spacing: 16) {
            Image(systemName: "chart.bar")
                .font(.system(size: 50))
                .foregroundColor(.secondary)
            
            Text("No Statistics Available")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Upload some photos to see statistics here")
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - Helper Methods
    
    private func formatBytes(_ bytes: Int) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(bytes))
    }
}

// MARK: - Gallery Stat Card Component

struct GalleryStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            Text(value)
                .font(.title)
                .fontWeight(.bold)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(UIColor.systemBackground))
        .cornerRadius(8)
    }
}

// MARK: - File Type Row Component

struct FileTypeRow: View {
    let type: String
    let count: Int
    let total: Int
    let color: Color
    
    private var percentage: Double {
        guard total > 0 else { return 0 }
        return Double(count) / Double(total)
    }
    
    var body: some View {
        HStack {
            Circle()
                .fill(color)
                .frame(width: 12, height: 12)
            
            Text(type)
                .font(.subheadline)
                .fontWeight(.medium)
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(count)")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                Text("\(Int(percentage * 100))%")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
}

// MARK: - Equipment Row Component

struct EquipmentRow: View {
    let name: String
    let count: Int
    let total: Int
    
    private var percentage: Double {
        guard total > 0 else { return 0 }
        return Double(count) / Double(total)
    }
    
    var body: some View {
        HStack {
            Text(name)
                .font(.subheadline)
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(count)")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                Text("\(Int(percentage * 100))%")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
}

// MARK: - Activity Row Component

struct ActivityRow: View {
    let title: String
    let count: Int
    let icon: String
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(.accentColor)
                .frame(width: 20)
            
            Text(title)
                .font(.subheadline)
            
            Spacer()
            
            Text("\(count)")
                .font(.subheadline)
                .fontWeight(.semibold)
        }
    }
}

// MARK: - Storage Row Component

struct StorageRow: View {
    let title: String
    let value: String
    let icon: String
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(.accentColor)
                .frame(width: 20)
            
            Text(title)
                .font(.subheadline)
            
            Spacer()
            
            Text(value)
                .font(.subheadline)
                .fontWeight(.semibold)
        }
    }
}

// MARK: - Preview

#Preview {
    StatsView(stats: PhotoStats(
        totalPhotos: 150,
        rawPhotos: 45,
        jpegPhotos: 105,
        cameraMakes: [
            CameraMake(cameraMake: "Canon", count: 80),
            CameraMake(cameraMake: "Nikon", count: 70)
        ],
        cameraModels: [
            CameraModel(cameraModel: "EOS R5", count: 50),
            CameraModel(cameraModel: "D850", count: 30)
        ],
        photosThisWeek: 12,
        photosThisMonth: 45,
        totalSizeBytes: 2_500_000_000,
        averageSizeBytes: 16_666_666,
        totalSizeMB: 2500.0,
        averageSizeMB: 16.67
    ))
}


//
//  PhotoDetailView.swift
//  ShuttrlyApp
//
//  Created by Jules Antoine on 28/08/2025.
//

import SwiftUI
import Combine
import MapKit

// MARK: - Photo Detail View
// Displays detailed information about a selected photo

struct PhotoDetailView: View {
    
    // MARK: - Properties
    
    let photo: Photo
    @Environment(\.dismiss) private var dismiss
    @State private var photoDetail: PhotoDetail?
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var showingDeleteAlert = false
    @State private var cancellables = Set<AnyCancellable>()
    
    private let galleryService = GalleryService()
    
    // MARK: - Computed Properties
    
    /// Creates a liquid glass effect modifier for cards
    private var liquidGlassEffect: some ViewModifier {
        LiquidGlassModifier()
    }
    
    /// Gets the primary text color for icon coloring
    private var iconColor: Color {
        return .primary
    }
    
    /// Creates a gradient from the photo's dominant colors
    private var dominantColorsGradient: some View {
        print("🎨 Photo dominant colors: \(photo.dominantColors)")
        let colors = photo.dominantColors.compactMap { hexToColor($0) }
        print("🎨 Converted colors count: \(colors.count)")
        
        if colors.isEmpty {
            // Fallback to a beautiful gradient when no dominant colors
            print("🎨 Using fallback gradient")
            return AnyView(
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color.blue.opacity(0.4),
                        Color.purple.opacity(0.3),
                        Color.pink.opacity(0.2),
                        Color.orange.opacity(0.1)
                    ]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        } else if colors.count == 1 {
            // Single color - create a subtle gradient
            print("🎨 Using single color gradient")
            return AnyView(
                LinearGradient(
                    gradient: Gradient(colors: [colors[0], colors[0].opacity(0.7)]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        } else {
            // Multiple colors - create a gradient
            print("🎨 Using multi-color gradient")
            return AnyView(
                LinearGradient(
                    gradient: Gradient(colors: colors),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        }
    }
    
    // MARK: - Body
    
    var body: some View {
        NavigationView {
            ZStack {
                // Background gradient that covers the entire screen
                dominantColorsGradient
                    .ignoresSafeArea(.all)
                
                ScrollView {
                    VStack(spacing: 20) {
                        // Photo image
                        photoImageView
                        
                        // Photo information
                        if let detail = photoDetail {
                            photoInfoView(detail: detail)
                        } else if isLoading {
                            loadingView
                        } else if let error = errorMessage {
                            errorView(message: error)
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle(photo.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button("Delete", role: .destructive) {
                            showingDeleteAlert = true
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .alert("Delete Photo", isPresented: $showingDeleteAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Delete", role: .destructive) {
                    // Handle photo deletion
                }
            } message: {
                Text("Are you sure you want to delete this photo? This action cannot be undone.")
            }
        }
        .onAppear {
            loadPhotoDetail()
        }
    }
    
    // MARK: - Photo Image View
    
    private var photoImageView: some View {
        AsyncImage(url: URL(string: photo.thumbnailURL ?? "")) { image in
            image
                .resizable()
                .aspectRatio(photo.aspectRatio, contentMode: .fit)
        } placeholder: {
            Rectangle()
                .fill(Color(.systemGray5))
                .aspectRatio(photo.aspectRatio, contentMode: .fit)
                .overlay {
                    ProgressView()
                        .scaleEffect(1.2)
                }
        }
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 12, x: 0, y: 4)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color(.systemGray4), lineWidth: 0.5)
        )
    }
    
    // MARK: - Photo Info View
    
    private func photoInfoView(detail: PhotoDetail) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            // Basic info
            basicInfoSection(detail: detail)
            
            // Camera info
            if !detail.cameraInfo.isEmpty || !detail.lensInfo.isEmpty {
                cameraInfoSection(detail: detail)
            }
            
            // Exposure info
            if !detail.exposureInfo.isEmpty {
                exposureInfoSection(detail: detail)
            }
            
            // File info
            fileInfoSection(detail: detail)
            
            // Tags
            if !detail.tagsArray.isEmpty {
                tagsSection(detail: detail)
            }
            
            // Location info
            if detail.hasLocation {
                locationSection(detail: detail)
            }
            
            // Date info
            dateInfoSection(detail: detail)
        }
    }
    
    // MARK: - Basic Info Section
    
    private func basicInfoSection(detail: PhotoDetail) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "info.circle.fill")
                    .foregroundColor(iconColor)
                Text("Basic Information")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 8) {
                GalleryInfoRow(label: "Title", value: detail.title)
                
                if let description = detail.description, !description.isEmpty {
                    GalleryInfoRow(label: "Description", value: description)
                }
                
                GalleryInfoRow(label: "Dimensions", value: "\(detail.width ?? 0) × \(detail.height ?? 0)")
                GalleryInfoRow(label: "Aspect Ratio", value: String(format: "%.2f", detail.aspectRatio))
            }
        }
        .padding(16)
        .modifier(liquidGlassEffect)
    }
    
    // MARK: - Camera Info Section
    
    private func cameraInfoSection(detail: PhotoDetail) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "camera.fill")
                    .foregroundColor(iconColor)
                Text("Camera Information")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 8) {
                if !detail.cameraInfo.isEmpty {
                    GalleryInfoRow(label: "Camera", value: detail.cameraInfo)
                }
                
                if !detail.lensInfo.isEmpty {
                    GalleryInfoRow(label: "Lens", value: detail.lensInfo)
                }
                
                // Show 35mm equivalent if available, otherwise focal length
                if let focalLength35mm = detail.focalLength35mm {
                    GalleryInfoRow(label: "35mm Equivalent", value: "\(focalLength35mm)mm")
                } else if let focalLength = detail.focalLength, !focalLength.isEmpty {
                    GalleryInfoRow(label: "Focal Length", value: "\(focalLength)mm")
                }
            }
        }
        .padding(16)
        .modifier(liquidGlassEffect)
    }
    
    // MARK: - Exposure Info Section
    
    private func exposureInfoSection(detail: PhotoDetail) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "camera.aperture")
                    .foregroundColor(iconColor)
                Text("Exposure Settings")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 8) {
                // ISO
                if let iso = detail.iso {
                    GalleryInfoRow(label: "ISO", value: "\(iso)")
                }
                
                // Shutter Speed
                if let shutterSpeed = detail.shutterSpeed, !shutterSpeed.isEmpty {
                    GalleryInfoRow(label: "Shutter Speed", value: shutterSpeed)
                }
                
                // Aperture
                if let aperture = detail.aperture, !aperture.isEmpty {
                    GalleryInfoRow(label: "Aperture", value: aperture)
                }
                
                // Exposure Mode
                if let exposureMode = detail.exposureMode, !exposureMode.isEmpty {
                    GalleryInfoRow(label: "Exposure Mode", value: exposureMode)
                }
                
                // White Balance
                if let whiteBalance = detail.whiteBalance, !whiteBalance.isEmpty {
                    GalleryInfoRow(label: "White Balance", value: whiteBalance)
                }
                
                // Flash
                if let flash = detail.flash, !flash.isEmpty {
                    GalleryInfoRow(label: "Flash", value: flash)
                }
            }
        }
        .padding(16)
        .modifier(liquidGlassEffect)
    }
    
    // MARK: - File Info Section
    
    private func fileInfoSection(detail: PhotoDetail) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "doc.fill")
                    .foregroundColor(iconColor)
                Text("File Information")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 8) {
                GalleryInfoRow(label: "File Size", value: detail.formattedFileSize)
                
                if let fileExtension = detail.fileExtension {
                    GalleryInfoRow(label: "Format", value: fileExtension.uppercased())
                }
                
                if let isRaw = detail.isRaw {
                    GalleryInfoRow(label: "Type", value: isRaw ? "RAW" : "Processed")
                }
            }
        }
        .padding(16)
        .modifier(liquidGlassEffect)
    }
    
    // MARK: - Tags Section
    
    private func tagsSection(detail: PhotoDetail) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "tag.fill")
                    .foregroundColor(iconColor)
                Text("Tags")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                Spacer()
            }
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 8) {
                ForEach(detail.tagsArray, id: \.self) { tag in
                    Text(tag.hasPrefix("#") ? String(tag.dropFirst()) : tag)
                        .font(.caption)
                        .fontWeight(.medium)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.accentColor.opacity(0.15))
                        .foregroundColor(.accentColor)
                        .cornerRadius(12)
                }
            }
        }
        .padding(16)
        .modifier(liquidGlassEffect)
    }
    
    // MARK: - Location Section
    
    private func locationSection(detail: PhotoDetail) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "location.fill")
                    .foregroundColor(iconColor)
                Text("Location")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                Spacer()
            }
            
            if let latitude = detail.latitude, let longitude = detail.longitude {
                Map(coordinateRegion: .constant(MKCoordinateRegion(
                    center: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
                    span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                )), annotationItems: [LocationAnnotation(coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude))]) { annotation in
                    MapPin(coordinate: annotation.coordinate, tint: .red)
                }
                .frame(height: 200)
                .cornerRadius(12)
            }
        }
        .padding(16)
        .modifier(liquidGlassEffect)
    }
    
    // MARK: - Date Info Section
    
    private func dateInfoSection(detail: PhotoDetail) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "calendar")
                    .foregroundColor(iconColor)
                Text("Date Information")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 8) {
                if let dateTaken = detail.dateTaken {
                    GalleryInfoRow(label: "Date Taken", value: formatDate(dateTaken))
                }
                GalleryInfoRow(label: "Created", value: formatDate(detail.createdAt))
                GalleryInfoRow(label: "Updated", value: formatDate(detail.updatedAt))
            }
        }
        .padding(16)
        .modifier(liquidGlassEffect)
    }
    
    // MARK: - Loading View
    
    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.2)
            Text("Loading photo details...")
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
    }
    
    // MARK: - Error View
    
    private func errorView(message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 40))
                .foregroundColor(.orange)
            
            Text("Error Loading Details")
                .font(.headline)
            
            Text(message)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding()
    }
    
    // MARK: - Private Methods
    
    private func formatDate(_ dateString: String) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSSSS'Z'"
        formatter.timeZone = TimeZone(abbreviation: "UTC")
        
        if let date = formatter.date(from: dateString) {
            let displayFormatter = DateFormatter()
            displayFormatter.dateStyle = .medium
            displayFormatter.timeStyle = .short
            displayFormatter.locale = Locale.current
            return displayFormatter.string(from: date)
        }
        
        return dateString
    }
    
    private func loadPhotoDetail() {
        Task {
            do {
                photoDetail = try await withCheckedThrowingContinuation { continuation in
                    galleryService.fetchPhotoDetail(photoId: photo.id)
                    .sink(
                        receiveCompletion: { completion in
                            if case .failure(let error) = completion {
                                continuation.resume(throwing: error)
                            }
                        },
                        receiveValue: { detail in
                            continuation.resume(returning: detail)
                        }
                    )
                    .store(in: &cancellables)
                }
                isLoading = false
            } catch {
                errorMessage = error.localizedDescription
                isLoading = false
            }
        }
    }
}

// MARK: - Color Utilities

extension PhotoDetailView {
    /// Converts a hex color string to SwiftUI Color
    private func hexToColor(_ hex: String) -> Color? {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            return nil
        }
        
        return Color(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Gallery Info Row Component

struct GalleryInfoRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .frame(width: 100, alignment: .leading)
            
            Text(value)
                .font(.subheadline)
                .foregroundColor(.primary)
            
            Spacer()
        }
    }
}

// MARK: - Preview

#Preview {
    PhotoDetailView(photo: Photo(
        id: 1,
        title: "Sample Photo",
        thumbnailURL: "https://thumbs.dreamstime.com/b/coucher-de-soleil-sur-la-plage-ramberg-%C3%A0-lofoten-arhipelgo-norv%C3%A8ge-paysage-le-ciel-dor%C3%A9-r%C3%A9fl%C3%A9chit-une-sable-avec-des-373111636.jpg",
        dominantColors: ["#FF5733", "#33FF57", "#3357FF"],
        width: 1920,
        height: 1080,
        cameraMake: "Canon",
        cameraModel: "EOS R5",
        createdAt: "2025-01-01T12:00:00.000000Z"
    ))
}

// MARK: - Location Annotation

struct LocationAnnotation: Identifiable {
    let id = UUID()
    let coordinate: CLLocationCoordinate2D
}


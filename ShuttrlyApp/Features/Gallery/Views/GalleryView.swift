//
//  GalleryView.swift
//  ShuttrlyApp
//
//  Created by Jules Antoine on 2025-01-27.
//

import SwiftUI
import Foundation

// MARK: - Gallery View
// Main gallery view displaying photos in a grid layout

struct GalleryView: View {
    
    // MARK: - Properties
    
    @StateObject private var viewModel = GalleryViewModel()
    @State private var showingFilters = false
    @State private var showingStats = false
    @State private var scrollPosition: String?
    
    // MARK: - Body
    
    var body: some View {
        NavigationView {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 0) {
                        // Header with stats and controls
                        headerView
                        
                        // Search bar
                        searchBar
                        
                        // Content
                        if viewModel.isLoading && viewModel.photos.isEmpty {
                            loadingView
                        } else if viewModel.hasError {
                            errorView
                        } else if viewModel.photos.isEmpty {
                            emptyStateView
                        } else {
                            photoGridView
                        }
                    }
                }
                .onChange(of: viewModel.showingPhotoDetail) { _, isShowing in
                    if !isShowing, let position = scrollPosition {
                        // Restore scroll position when photo detail is closed
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                proxy.scrollTo(position, anchor: .center)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Gallery")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    toolbarMenu
                }
            }
            .refreshable {
                await viewModel.loadPhotos()
            }
            .sheet(isPresented: $showingFilters) {
                FilterView(
                    selectedTags: $viewModel.selectedTags,
                    selectedCameraMake: $viewModel.selectedCameraMake,
                    selectedCameraModel: $viewModel.selectedCameraModel,
                    sortBy: $viewModel.sortBy,
                    availableTags: viewModel.availableTags,
                    availableCameraMakes: viewModel.availableCameraMakes,
                    availableCameraModels: viewModel.availableCameraModels,
                    onApply: {
                        showingFilters = false
                        Task {
                            await viewModel.searchPhotos()
                        }
                    }
                )
                .onAppear {
                    // Force reload camera lists when filter view appears
                    viewModel.loadCameraLists()
                }
            }
            .sheet(isPresented: $showingStats) {
                StatsView(stats: viewModel.photoStats)
            }
            .sheet(isPresented: $viewModel.showingPhotoDetail) {
                if let selectedPhoto = viewModel.selectedPhoto {
                    PhotoDetailView(photo: selectedPhoto)
                }
            }
            .appBackground()
        }
        .onAppear {
            viewModel.loadInitialData()
        }
    }
    
    // MARK: - Header View
    
    private var headerView: some View {
        VStack(spacing: 16) {
            // Stats row
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Gallery")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    Text("\(viewModel.totalPhotos) photos")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Action buttons
                HStack(spacing: 12) {
                    Button(action: {
                        showingStats = true
                    }) {
                        Image(systemName: "chart.bar.fill")
                            .font(.title2)
                            .foregroundColor(.accentColor)
                    }
                    
                    Button(action: {
                        showingFilters = true
                    }) {
                        Image(systemName: "line.3.horizontal.decrease.circle")
                            .font(.title2)
                            .foregroundColor(.accentColor)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
        }
    }
    
    // MARK: - Search Bar
    
    private var searchBar: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
                .font(.system(size: 16))
            
            TextField("Search photos...", text: .constant(""))
                .textFieldStyle(PlainTextFieldStyle())
                .font(.system(size: 16))
            
            if false {
                Button(action: {
                    // Clear search
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.white.opacity(0.2), lineWidth: 0.5)
        )
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }
    
    // MARK: - Photo Grid View
    
    private var photoGridView: some View {
        GeometryReader { geometry in
            let columnWidth = (geometry.size.width - 28) / 2 // 12px spacing + 16px padding
            let leftColumnPhotos = getLeftColumnPhotos()
            let rightColumnPhotos = getRightColumnPhotos()
            
            HStack(alignment: .top, spacing: 12) {
                // Left column
                LazyVStack(spacing: 12) {
                    ForEach(leftColumnPhotos, id: \.id) { photo in
                        PhotoThumbnailView(
                            photo: photo,
                            columnWidth: columnWidth,
                            onTap: {
                                scrollPosition = "photo_\(photo.id)"
                                viewModel.selectedPhoto = photo
                                viewModel.showingPhotoDetail = true
                            }
                        )
                        .id("photo_\(photo.id)")
                        .onAppear {
                            // Load more photos when reaching near the end of left column
                            if let currentIndex = leftColumnPhotos.firstIndex(where: { $0.id == photo.id }),
                               currentIndex >= leftColumnPhotos.count - 3 { // Load when 3 photos from end
                                Task {
                                    await viewModel.loadMorePhotos()
                                }
                            }
                        }
                    }
                    
                    // Loading indicator for left column
                    if viewModel.isLoadingMore && !leftColumnPhotos.isEmpty {
                        ProgressView()
                            .frame(width: columnWidth, height: 100)
                    }
                    
                    // End of list indicator for left column
                    if !viewModel.hasMorePages && !leftColumnPhotos.isEmpty && !viewModel.isLoadingMore {
                        VStack(spacing: 8) {
                            Text("No more photos")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text("\(viewModel.photos.count) of \(viewModel.totalPhotos) photos")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        .frame(width: columnWidth, height: 60)
                        .padding(.top, 8)
                    }
                }
                
                // Right column
                LazyVStack(spacing: 12) {
                    ForEach(rightColumnPhotos, id: \.id) { photo in
                        PhotoThumbnailView(
                            photo: photo,
                            columnWidth: columnWidth,
                            onTap: {
                                scrollPosition = "photo_\(photo.id)"
                                viewModel.selectedPhoto = photo
                                viewModel.showingPhotoDetail = true
                            }
                        )
                        .id("photo_\(photo.id)")
                        .onAppear {
                            // Load more photos when reaching near the end of right column
                            if let currentIndex = rightColumnPhotos.firstIndex(where: { $0.id == photo.id }),
                               currentIndex >= rightColumnPhotos.count - 3 { // Load when 3 photos from end
                                Task {
                                    await viewModel.loadMorePhotos()
                                }
                            }
                        }
                    }
                    
                    // Loading indicator for right column
                    if viewModel.isLoadingMore && !rightColumnPhotos.isEmpty {
                        ProgressView()
                            .frame(width: columnWidth, height: 100)
                    }
                    
                    // End of list indicator for right column
                    if !viewModel.hasMorePages && !rightColumnPhotos.isEmpty && !viewModel.isLoadingMore {
                        VStack(spacing: 8) {
                            Text("No more photos")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text("\(viewModel.photos.count) of \(viewModel.totalPhotos) photos")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        .frame(width: columnWidth, height: 60)
                        .padding(.top, 8)
                    }
                }
            }
            .padding(.horizontal)
        }
        .frame(minHeight: calculateGridHeight())
    }
    
    private func getLeftColumnPhotos() -> [Photo] {
        return viewModel.photos.enumerated().compactMap { index, photo in
            index % 2 == 0 ? photo : nil
        }
    }
    
    private func getRightColumnPhotos() -> [Photo] {
        return viewModel.photos.enumerated().compactMap { index, photo in
            index % 2 == 1 ? photo : nil
        }
    }
    
    private func calculateGridHeight() -> CGFloat {
        // Calculate approximate height based on number of photos
        let photoCount = viewModel.photos.count
        let rows = (photoCount + 1) / 2
        let baseHeight: CGFloat = 200
        let spacing: CGFloat = 12
        let totalSpacing = CGFloat(rows - 1) * spacing
        return CGFloat(rows) * baseHeight + totalSpacing + 100 // Extra padding
    }
    
    // MARK: - Loading View
    
    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.2)
            Text("Loading photos...")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
    
    // MARK: - Error View
    
    private var errorView: some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundColor(.red)
            
            Text("Error Loading Photos")
                .font(.headline)
            
            Text(viewModel.errorMessage ?? "Unknown error occurred")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Button("Retry") {
                Task {
                    await viewModel.loadPhotos()
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
    
    // MARK: - Empty State View
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "photo.on.rectangle")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            
            Text("No Photos Found")
                .font(.headline)
            
            Text("Start by uploading some photos to see them here")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
    
    // MARK: - Toolbar Menu
    
    private var toolbarMenu: some View {
        Menu {
            Button(action: {
                showingFilters = true
            }) {
                Label("Filters", systemImage: "line.3.horizontal.decrease.circle")
            }
            
            Button(action: {
                Task {
                    await viewModel.loadPhotos()
                }
            }) {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
        } label: {
            Image(systemName: "ellipsis.circle")
        }
    }
}

// MARK: - Photo Thumbnail View

struct PhotoThumbnailView: View {
    let photo: Photo
    let columnWidth: CGFloat
    let onTap: (() -> Void)?
    
    var body: some View {
        AsyncImage(url: URL(string: photo.thumbnailURL ?? "")) { image in
            image
                .resizable()
                .aspectRatio(contentMode: .fill)
        } placeholder: {
            Rectangle()
                .fill(Color.gray.opacity(0.3))
                .overlay(
                    ProgressView()
                        .scaleEffect(0.8)
                )
        }
        .frame(width: columnWidth, height: calculateHeight())
        .clipped()
        .cornerRadius(12)
        .overlay(
            // Subtle border
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.white.opacity(0.2), lineWidth: 1)
        )
        .shadow(
            color: .black.opacity(0.1),
            radius: 4,
            x: 0,
            y: 2
        )
        .onTapGesture {
            onTap?()
        }
    }
    
    private func calculateHeight() -> CGFloat {
        let aspectRatio = photo.aspectRatio
        let baseHeight: CGFloat = 200
        
        // Adjust height based on aspect ratio
        if aspectRatio > 1.5 {
            // Very wide images - make them shorter
            return baseHeight * 0.8
        } else if aspectRatio < 0.7 {
            // Very tall images - make them taller
            return baseHeight * 1.4
        } else {
            // Normal aspect ratios
            return baseHeight
        }
    }
}

// MARK: - Preview

#Preview {
    GalleryView()
}

// MARK: - Color Extension for Hex Support

extension Color {
    init?(hex: String) {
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
        
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
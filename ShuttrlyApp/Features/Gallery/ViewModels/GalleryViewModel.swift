//
//  GalleryViewModel.swift
//  ShuttrlyApp
//
//  Created by Jules Antoine on 28/08/2025.
//

import Foundation
import Combine
import SwiftUI

// MARK: - Gallery View Model
// Manages the state and business logic for the photo gallery

@MainActor
class GalleryViewModel: ObservableObject {
    
    // MARK: - Published Properties
    
    @Published var photos: [Photo] = []
    @Published var isLoading = false
    @Published var isLoadingMore = false
    @Published var errorMessage: String?
    @Published var hasError = false
    @Published var currentPage = 1
    @Published var hasMorePages = true
    @Published var totalPhotos = 0
    @Published var selectedPhoto: Photo?
    @Published var showingPhotoDetail = false
    
    // Filter properties
    @Published var searchQuery = ""
    @Published var selectedTags: [String] = []
    @Published var selectedCameraMake: String?
    @Published var selectedCameraModel: String?
    @Published var sortBy: SortOption = .dateTakenDesc
    @Published var showingFilters = false
    
    // Stats properties
    @Published var photoStats: PhotoStats?
    @Published var availableTags: [String] = []
    @Published var availableCameraMakes: [String] = []
    @Published var availableCameraModels: [String] = []
    
    // MARK: - Private Properties
    
    private let galleryService = GalleryService()
    private var cancellables = Set<AnyCancellable>()
    private let pageSize = 20
    
    // MARK: - Initialization
    
    init() {
        setupSearchDebouncing()
        loadInitialData()
    }
    
    // MARK: - Public Methods
    
    /// Load initial photos and stats
    func loadInitialData() {
        Task {
            await loadPhotos()
            await loadStats()
            await loadTags()
        }
    }
    
    /// Load photos for current page
    func loadPhotos() async {
        guard !isLoading else { return }
        
        isLoading = true
        hasError = false
        errorMessage = nil
        
        do {
            let response: PhotoListResponse
            
            // Always use fetchGallery with all filters
            response = try await withCheckedThrowingContinuation { continuation in
                galleryService.fetchGallery(
                    tags: selectedTags.isEmpty ? nil : selectedTags.joined(separator: ","),
                    cameraMake: selectedCameraMake,
                    cameraModel: selectedCameraModel,
                    sortBy: sortBy.rawValue,
                    page: currentPage,
                    pageSize: pageSize
                )
                .sink(
                    receiveCompletion: { completion in
                        if case .failure(let error) = completion {
                            continuation.resume(throwing: error)
                        }
                    },
                    receiveValue: { response in
                        continuation.resume(returning: response)
                    }
                )
                .store(in: &cancellables)
            }
            
            if currentPage == 1 {
                photos = response.results
            } else {
                photos.append(contentsOf: response.results)
            }
            
            totalPhotos = response.count
            hasMorePages = response.results.count == pageSize
            
            // Load camera lists from photos
            loadCameraLists()
            
        } catch {
            handleError(error)
        }
        
        isLoading = false
    }
    
    /// Load more photos (pagination)
    func loadMorePhotos() async {
        guard hasMorePages && !isLoading && !isLoadingMore else { return }
        
        isLoadingMore = true
        currentPage += 1
        
        do {
            let response: PhotoListResponse = try await withCheckedThrowingContinuation { continuation in
                galleryService.fetchGallery(
                    tags: selectedTags.isEmpty ? nil : selectedTags.joined(separator: ","),
                    cameraMake: selectedCameraMake,
                    cameraModel: selectedCameraModel,
                    sortBy: sortBy.rawValue,
                    page: currentPage,
                    pageSize: pageSize
                )
                .sink(
                    receiveCompletion: { completion in
                        if case .failure(let error) = completion {
                            continuation.resume(throwing: error)
                        }
                    },
                    receiveValue: { response in
                        continuation.resume(returning: response)
                    }
                )
                .store(in: &cancellables)
            }
            
            photos.append(contentsOf: response.results)
            hasMorePages = response.results.count == pageSize
            
        } catch {
            // Don't show error for pagination failures, just stop loading more
            print("Failed to load more photos: \(error)")
            hasMorePages = false
        }
        
        isLoadingMore = false
    }
    
    /// Refresh photos (reset to first page)
    func refreshPhotos() async {
        currentPage = 1
        hasMorePages = true
        await loadPhotos()
    }
    
    /// Load photo statistics
    func loadStats() async {
        do {
            photoStats = try await withCheckedThrowingContinuation { continuation in
                galleryService.fetchPhotoStats()
                .sink(
                    receiveCompletion: { completion in
                        if case .failure(let error) = completion {
                            continuation.resume(throwing: error)
                        }
                    },
                    receiveValue: { stats in
                        continuation.resume(returning: stats)
                    }
                )
                .store(in: &cancellables)
            }
            
            // Load camera lists after stats are loaded
            loadCameraLists()
        } catch {
            print("Failed to load photo stats: \(error)")
        }
    }
    
    /// Load available tags
    func loadTags() async {
        do {
            let response = try await withCheckedThrowingContinuation { continuation in
                galleryService.fetchTags()
                .sink(
                    receiveCompletion: { completion in
                        if case .failure(let error) = completion {
                            continuation.resume(throwing: error)
                        }
                    },
                    receiveValue: { response in
                        continuation.resume(returning: response)
                    }
                )
                .store(in: &cancellables)
            }
            availableTags = response.tags
        } catch {
            print("Failed to load tags: \(error)")
        }
    }
    
    /// Search photos with current filters
    func searchPhotos() async {
        currentPage = 1
        hasMorePages = true
        await loadPhotos()
    }
    
    /// Clear all filters and search
    func clearFilters() {
        searchQuery = ""
        selectedTags = []
        selectedCameraMake = nil
        selectedCameraModel = nil
        sortBy = .dateDesc
    }
    
    /// Select a photo for detail view
    func selectPhoto(_ photo: Photo) {
        selectedPhoto = photo
        showingPhotoDetail = true
    }
    
    /// Delete a photo
    func deletePhoto(_ photo: Photo) async {
        do {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                galleryService.deletePhoto(photoId: photo.id)
                .sink(
                    receiveCompletion: { completion in
                        if case .failure(let error) = completion {
                            continuation.resume(throwing: error)
                        } else {
                            continuation.resume()
                        }
                    },
                    receiveValue: { _ in
                        continuation.resume()
                    }
                )
                .store(in: &cancellables)
            }
            
            // Remove photo from local array
            photos.removeAll { $0.id == photo.id }
            totalPhotos = max(0, totalPhotos - 1)
            
            // Reload stats
            await loadStats()
            
        } catch {
            handleError(error)
        }
    }
    
    /// Toggle tag selection
    func toggleTag(_ tag: String) {
        if selectedTags.contains(tag) {
            selectedTags.removeAll { $0 == tag }
        } else {
            selectedTags.append(tag)
        }
    }
    
    /// Load available camera makes and models from photo stats
    func loadCameraLists() {
        // Use camera data from photo stats if available
        if let stats = photoStats {
            availableCameraMakes = stats.cameraMakeNames
            availableCameraModels = stats.cameraModelNames
        } else {
            // Fallback: extract from photos if stats not available
            let makes = Set(photos.compactMap { $0.cameraMake }.filter { !$0.isEmpty })
            let models = Set(photos.compactMap { $0.cameraModel }.filter { !$0.isEmpty })
            
            availableCameraMakes = Array(makes).sorted()
            availableCameraModels = Array(models).sorted()
        }
        
        print("📷 Camera Makes loaded: \(availableCameraMakes)")
        print("📷 Camera Models loaded: \(availableCameraModels)")
    }
    
    // MARK: - Private Methods
    
    private func setupSearchDebouncing() {
        // Debounce search query changes
        $searchQuery
            .debounce(for: .milliseconds(500), scheduler: RunLoop.main)
            .removeDuplicates()
            .sink { [weak self] _ in
                Task { @MainActor in
                    await self?.searchPhotos()
                }
            }
            .store(in: &cancellables)
        
        // React to filter changes
        Publishers.CombineLatest4($selectedTags, $selectedCameraMake, $selectedCameraModel, $sortBy)
            .debounce(for: .milliseconds(300), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                Task { @MainActor in
                    await self?.searchPhotos()
                }
            }
            .store(in: &cancellables)
    }
    
    private func handleError(_ error: Error) {
        hasError = true
        
        if let networkError = error as? NetworkError {
            errorMessage = networkError.localizedDescription
        } else {
            errorMessage = "An unexpected error occurred: \(error.localizedDescription)"
        }
        
        print("Gallery error: \(error)")
    }
}

// MARK: - Supporting Types
// SortOption and Combine extensions are defined in GalleryConfiguration.swift

//
//  CachedAsyncImage.swift
//  ShuttrlyApp
//
//  Created by Jules Antoine on 28/08/2025.
//

import SwiftUI
import UIKit

// MARK: - Cached Async Image
// Combines AsyncImage with local caching for offline access
// Automatically caches images when they're loaded from the network

struct CachedAsyncImage<Content: View, Placeholder: View>: View {
    
    // MARK: - Properties
    
    let url: String?
    let content: (Image) -> Content
    let placeholder: () -> Placeholder
    
    @StateObject private var imageCacheService = ImageCacheService()
    @State private var cachedImage: UIImage?
    @State private var isLoading = false
    
    // MARK: - Initialization
    
    init(
        url: String?,
        @ViewBuilder content: @escaping (Image) -> Content,
        @ViewBuilder placeholder: @escaping () -> Placeholder
    ) {
        self.url = url
        self.content = content
        self.placeholder = placeholder
    }
    
    // MARK: - Body
    
    var body: some View {
        Group {
            if let cachedImage = cachedImage {
                // Show cached image
                content(Image(uiImage: cachedImage))
            } else {
                // Try to load from network with caching
                AsyncImage(url: URL(string: url ?? "")) { phase in
                    switch phase {
                    case .empty:
                        placeholder()
                            .onAppear {
                                isLoading = true
                            }
                    case .success(let image):
                        // Show the loaded image and cache it
                        content(image)
                            .task {
                                // Download and cache the image properly when image loads
                                await downloadAndCacheImage(from: url)
                            }
                    case .failure(let error):
                        placeholder()
                            .onAppear {
                                isLoading = false
                                print("❌ CachedAsyncImage: Failed to load image from URL: \(url ?? "nil"), error: \(error.localizedDescription)")
                            }
                    @unknown default:
                        placeholder()
                    }
                }
            }
        }
        .task {
            // Try to load from cache first when view appears
            await loadFromCache()
        }
    }
    
    // MARK: - Private Methods
    
    private func loadFromCache() async {
        guard let url = url, !url.isEmpty else {
            return
        }
        
        // Load from cache on background thread
        let imageCacheService = self.imageCacheService
        let image = await Task.detached(priority: .userInitiated) {
            return imageCacheService.getCachedImage(forKey: url)
        }.value
        
        if let image = image {
            await MainActor.run {
                self.cachedImage = image
            }
        }
    }
    
    private func downloadAndCacheImage(from urlString: String?) async {
        guard let urlString = urlString, !urlString.isEmpty,
              let url = URL(string: urlString) else {
            return
        }
        
        // Download image
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            
            guard let image = UIImage(data: data) else {
                print("❌ CachedAsyncImage: Failed to create image from data")
                return
            }
            
            // Cache the image
            await MainActor.run {
                self.imageCacheService.cacheImage(image, forKey: urlString)
                self.cachedImage = image
            }
        } catch {
            print("❌ CachedAsyncImage: Download error: \(error.localizedDescription)")
        }
    }
}

// MARK: - Extensions

extension Image {
    func asUIImage() -> UIImage? {
        // Convert SwiftUI Image to UIImage using UIGraphicsImageRenderer
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 100, height: 100))
        
        return renderer.image { context in
            // For now, we'll return a placeholder image
            // In a real implementation, you might want to use a more sophisticated approach
            UIColor.systemGray.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 100, height: 100))
        }
    }
}

// MARK: - Convenience Initializers

extension CachedAsyncImage where Content == Image, Placeholder == Color {
    init(url: String?) {
        self.init(url: url) { image in
            image
        } placeholder: {
            Color.gray.opacity(0.3)
        }
    }
}

// MARK: - Preview

#Preview {
    CachedAsyncImage(url: "https://example.com/test.jpg") { image in
        image
            .resizable()
            .aspectRatio(contentMode: .fill)
            .frame(width: 100, height: 100)
            .clipShape(Circle())
    } placeholder: {
        Color.gray.opacity(0.3)
            .frame(width: 100, height: 100)
            .clipShape(Circle())
    }
}

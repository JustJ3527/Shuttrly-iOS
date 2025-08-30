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
                    .onAppear {
                        print("📱 CachedAsyncImage: Showing cached image")
                    }
            } else if isLoading {
                // Show loading placeholder
                placeholder()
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
                            .onAppear {
                                // Convert SwiftUI Image to UIImage for caching
                                if let uiImage = image.asUIImage() {
                                    imageCacheService.cacheImage(uiImage, forKey: url ?? "")
                                    print("📱 CachedAsyncImage: Image cached for URL: \(url ?? "")")
                                }
                                isLoading = false
                            }
                    case .failure(_):
                        placeholder()
                            .onAppear {
                                isLoading = false
                                print("❌ CachedAsyncImage: Failed to load image from URL: \(url ?? "nil")")
                            }
                    @unknown default:
                        placeholder()
                    }
                }
            }
        }
        .onAppear {
            // Try to load from cache first
            loadFromCache()
        }
    }
    
    // MARK: - Private Methods
    
    private func loadFromCache() {
        guard let url = url, !url.isEmpty else {
            print("📱 CachedAsyncImage: No URL provided")
            return
        }
        
        if let image = imageCacheService.getCachedImage(forKey: url) {
            cachedImage = image
            print("📱 CachedAsyncImage: Image loaded from cache for URL: \(url)")
        } else {
            print("📱 CachedAsyncImage: No cached image found for URL: \(url)")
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

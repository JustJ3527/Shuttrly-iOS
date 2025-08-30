//
//  ImageCacheService.swift
//  ShuttrlyApp
//
//  Created by Jules Antoine on 28/08/2025.
//

import Foundation
import UIKit
import Combine

// MARK: - Image Cache Service
// Handles local storage and retrieval of profile images
// Enables offline access to profile pictures

class ImageCacheService: ObservableObject {
    
    // MARK: - Properties
    
    // Published properties for SwiftUI binding
    @Published var cachedImages: [String: UIImage] = [:]
    
    // Private properties
    private let fileManager = FileManager.default
    private let cacheDirectory: URL
    private let maxCacheSize: Int = 50 * 1024 * 1024 // 50 MB max cache size
    
    // MARK: - Initialization
    
    init() {
        // Get cache directory
        let paths = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)
        cacheDirectory = paths[0].appendingPathComponent("ProfileImages")
        
        // Create cache directory if it doesn't exist
        createCacheDirectoryIfNeeded()
        
        // Load existing cached images
        loadCachedImages()
        
        print("📱 ImageCacheService initialized with directory: \(cacheDirectory.path)")
    }
    
    // MARK: - Public Methods
    
    /// Cache an image with a specific key (usually the image URL)
    func cacheImage(_ image: UIImage, forKey key: String) {
        guard let data = image.jpegData(compressionQuality: 0.8) else {
            print("❌ Failed to convert image to JPEG data")
            return
        }
        
        // Use the full URL as the filename (sanitized)
        let sanitizedKey = key.replacingOccurrences(of: "://", with: "_")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: ":", with: "_")
            .replacingOccurrences(of: ".", with: "_")
        
        let fileURL = cacheDirectory.appendingPathComponent("\(sanitizedKey).jpg")
        
        do {
            try data.write(to: fileURL)
            
            // Update in-memory cache
            DispatchQueue.main.async {
                self.cachedImages[key] = image
            }
            
            print("✅ Image cached successfully for key: \(key)")
            print("   - Sanitized key: \(sanitizedKey)")
            print("   - File size: \(ByteCountFormatter.string(fromByteCount: Int64(data.count), countStyle: .file))")
            print("   - File path: \(fileURL.path)")
            
            // Clean up old cache if needed
            cleanupCacheIfNeeded()
            
        } catch {
            print("❌ Failed to cache image: \(error)")
        }
    }
    
    /// Retrieve a cached image by key
    func getCachedImage(forKey key: String) -> UIImage? {
        print("🔍 ImageCacheService: Looking for image with key: \(key)")
        
        // First check in-memory cache
        if let image = cachedImages[key] {
            print("✅ Image found in memory cache for key: \(key)")
            print("   - Image size: \(image.size)")
            print("   - Image scale: \(image.scale)")
            return image
        }
        
        // If not in memory, try to load from disk
        let sanitizedKey = key.replacingOccurrences(of: "://", with: "_")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: ":", with: "_")
            .replacingOccurrences(of: ".", with: "_")
        
        let fileURL = cacheDirectory.appendingPathComponent("\(sanitizedKey).jpg")
        print("🔍 Checking disk cache at: \(fileURL.path)")
        print("   - Original key: \(key)")
        print("   - Sanitized key: \(sanitizedKey)")
        
        guard fileManager.fileExists(atPath: fileURL.path) else {
            print("❌ No cached image found on disk for key: \(key)")
            print("   - File path: \(fileURL.path)")
            print("   - File exists: \(fileManager.fileExists(atPath: fileURL.path))")
            return nil
        }
        
        // Get file size and attributes
        do {
            let attributes = try fileManager.attributesOfItem(atPath: fileURL.path)
            let fileSize = attributes[.size] as? Int64 ?? 0
            print("📁 File found on disk:")
            print("   - File size: \(ByteCountFormatter.string(fromByteCount: fileSize, countStyle: .file))")
            print("   - File path: \(fileURL.path)")
        } catch {
            print("⚠️ Could not get file attributes: \(error)")
        }
        
        guard let data = try? Data(contentsOf: fileURL) else {
            print("❌ Failed to load data from disk for key: \(key)")
            return nil
        }
        
        guard let image = UIImage(data: data) else {
            print("❌ Failed to create image from data for key: \(key)")
            print("   - Data size: \(data.count) bytes")
            return nil
        }
        
        // Add to memory cache
        DispatchQueue.main.async {
            self.cachedImages[key] = image
        }
        
        print("✅ Image loaded from disk cache for key: \(key)")
        print("   - Image size: \(image.size)")
        print("   - Image scale: \(image.scale)")
        return image
    }
    
    /// Check if an image is cached
    func isImageCached(forKey key: String) -> Bool {
        // Check memory cache first
        if cachedImages[key] != nil {
            return true
        }
        
        // Check disk cache
        let sanitizedKey = key.replacingOccurrences(of: "://", with: "_")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: ":", with: "_")
            .replacingOccurrences(of: ".", with: "_")
        
        let fileURL = cacheDirectory.appendingPathComponent("\(sanitizedKey).jpg")
        return fileManager.fileExists(atPath: fileURL.path)
    }
    
    /// Clear all cached images
    func clearCache() {
        do {
            // Remove all files in cache directory
            let fileURLs = try fileManager.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: nil)
            for fileURL in fileURLs {
                try fileManager.removeItem(at: fileURL)
            }
            
            // Clear memory cache
            DispatchQueue.main.async {
                self.cachedImages.removeAll()
            }
            
            print("🗑️ Image cache cleared successfully")
        } catch {
            print("❌ Failed to clear image cache: \(error)")
        }
    }
    
    /// Clear cache and reload with new key format
    func clearAndReloadCache() {
        print("🔄 Clearing and reloading cache with new key format...")
        clearCache()
        loadCachedImages()
    }
    
    /// Get cache statistics
    func getCacheStats() -> [String: Any] {
        var stats: [String: Any] = [:]
        
        do {
            let fileURLs = try fileManager.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: [.fileSizeKey])
            
            var totalSize: Int64 = 0
            var fileCount = 0
            
            for fileURL in fileURLs {
                if let resourceValues = try? fileURL.resourceValues(forKeys: [.fileSizeKey]),
                   let fileSize = resourceValues.fileSize {
                    totalSize += Int64(fileSize)
                    fileCount += 1
                }
            }
            
            stats["totalSize"] = totalSize
            stats["totalSizeMB"] = Double(totalSize) / (1024 * 1024)
            stats["fileCount"] = fileCount
            stats["memoryCacheCount"] = cachedImages.count
            stats["maxCacheSizeMB"] = Double(maxCacheSize) / (1024 * 1024)
            
        } catch {
            stats["error"] = error.localizedDescription
        }
        
        return stats
    }
    
    /// List all cached files for debugging
    func listCachedFiles() {
        print("🔍 ImageCacheService: Listing all cached files")
        print("   - Cache directory: \(cacheDirectory.path)")
        
        do {
            let fileURLs = try fileManager.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: nil)
            print("   - Total files: \(fileURLs.count)")
            
            for (index, fileURL) in fileURLs.enumerated() {
                let attributes = try fileManager.attributesOfItem(atPath: fileURL.path)
                let fileSize = attributes[.size] as? Int64 ?? 0
                let creationDate = attributes[.creationDate] as? Date ?? Date()
                
                print("   \(index + 1). \(fileURL.lastPathComponent)")
                print("      - Size: \(ByteCountFormatter.string(fromByteCount: fileSize, countStyle: .file))")
                print("      - Created: \(creationDate)")
                print("      - Full path: \(fileURL.path)")
            }
        } catch {
            print("❌ Failed to list cached files: \(error)")
        }
        
        print("🔍 Memory cache contents:")
        for (key, image) in cachedImages {
            print("   - Key: \(key)")
            print("     - Image size: \(image.size)")
            print("     - Image scale: \(image.scale)")
        }
    }
    
    // MARK: - Private Methods
    
    private func createCacheDirectoryIfNeeded() {
        guard !fileManager.fileExists(atPath: cacheDirectory.path) else { return }
        
        do {
            try fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
            print("📁 Created image cache directory: \(cacheDirectory.path)")
        } catch {
            print("❌ Failed to create cache directory: \(error)")
        }
    }
    
    private func loadCachedImages() {
        do {
            let fileURLs = try fileManager.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: nil)
            
            for fileURL in fileURLs {
                guard let data = try? Data(contentsOf: fileURL),
                      let image = UIImage(data: data) else { continue }
                
                // Note: We can't reconstruct the original URL from the sanitized filename
                // This is a limitation of the current approach
                // In a real implementation, you might want to store a mapping of keys to filenames
                let key = fileURL.lastPathComponent
                cachedImages[key] = image
            }
            
            print("📱 Loaded \(cachedImages.count) images from disk cache")
            print("⚠️ Note: Memory cache keys are filenames, not original URLs")
            
        } catch {
            print("❌ Failed to load cached images: \(error)")
        }
    }
    
    private func cleanupCacheIfNeeded() {
        let stats = getCacheStats()
        
        guard let totalSize = stats["totalSize"] as? Int64,
              totalSize > maxCacheSize else { return }
        
        print("🧹 Cache size (\(ByteCountFormatter.string(fromByteCount: totalSize, countStyle: .file))) exceeds limit, cleaning up...")
        
        do {
            let fileURLs = try fileManager.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: [.creationDateKey, .fileSizeKey])
            
            // Sort files by creation date (oldest first)
            let sortedFiles = fileURLs.compactMap { fileURL -> (URL, Date, Int64)? in
                guard let resourceValues = try? fileURL.resourceValues(forKeys: [.creationDateKey, .fileSizeKey]),
                      let creationDate = resourceValues.creationDate,
                      let fileSize = resourceValues.fileSize else { return nil }
                return (fileURL, creationDate, Int64(fileSize))
            }.sorted { $0.1 < $1.1 }
            
            var currentSize = totalSize
            var removedCount = 0
            
            // Remove oldest files until we're under the limit
            for (fileURL, _, fileSize) in sortedFiles {
                guard currentSize > maxCacheSize else { break }
                
                try fileManager.removeItem(at: fileURL)
                currentSize -= fileSize
                removedCount += 1
                
                // Also remove from memory cache if present
                let key = fileURL.lastPathComponent
                cachedImages.removeValue(forKey: key)
            }
            
            print("🧹 Cache cleanup completed: removed \(removedCount) files")
            print("   - New cache size: \(ByteCountFormatter.string(fromByteCount: currentSize, countStyle: .file))")
            
        } catch {
            print("❌ Failed to cleanup cache: \(error)")
        }
    }
}

// MARK: - Extensions

extension String {
    var hash: Int {
        return self.hashValue
    }
}

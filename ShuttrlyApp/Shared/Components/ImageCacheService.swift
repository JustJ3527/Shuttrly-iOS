//
//  ImageCacheService.swift
//  ShuttrlyApp
//
//  Created by Jules Antoine on 28/08/2025.
//

import UIKit
import Combine
import Foundation

// MARK: - Image Cache Service
// Manages local storage and retrieval of UIImage objects for offline access

@MainActor
class ImageCacheService: ObservableObject {
    
    // MARK: - Properties
    
    /// In-memory cache for fast access
    private var memoryCache: [String: UIImage] = [:]
    
    /// Maximum cache size in bytes (50 MB)
    private let maxCacheSize: Int64 = 50 * 1024 * 1024
    
    /// Persistent storage directory path (Documents folder)
    private let cacheDirectory: URL
    
    /// File manager for disk operations
    private let fileManager = FileManager.default
    
    // MARK: - Initialization
    
    init() {
        // Get Documents directory (persistent, never cleared by system)
        let paths = fileManager.urls(for: .documentDirectory, in: .userDomainMask)
        cacheDirectory = paths[0].appendingPathComponent("ProfileImages")
        
        // Create cache directory if it doesn't exist
        createCacheDirectoryIfNeeded()
        
        // Load existing images from disk
        loadImagesFromDisk()
        
        print("📱 ImageCacheService initialized with PERSISTENT directory: \(cacheDirectory.path)")
        print("💾 Images will be stored in Documents folder (never cleared by system)")
    }
    
    // MARK: - Public Methods
    
    /// Cache an image with a specific key
    func cacheImage(_ image: UIImage, forKey key: String) {
        let sanitizedKey = sanitizedKey(from: key)
        
        // Store in memory cache
        memoryCache[sanitizedKey] = image
        
        // Store on disk
        saveImageToDisk(image, withKey: sanitizedKey)
        
        // Cleanup if cache is too large
        cleanupCacheIfNeeded()
        
        print("✅ Image cached successfully for key: \(key)")
        print("   - Sanitized key: \(sanitizedKey)")
        print("   - Memory cache size: \(memoryCache.count) images")
    }
    
    /// Get a cached image for a specific key
    func getCachedImage(forKey key: String) -> UIImage? {
        let sanitizedKey = sanitizedKey(from: key)
        
        // Check memory cache first
        if let cachedImage = memoryCache[sanitizedKey] {
            print("📱 Image found in memory cache for key: \(key)")
            return cachedImage
        }
        
        // Check disk cache
        if let diskImage = loadImageFromDisk(withKey: sanitizedKey) {
            // Store in memory cache for future access
            memoryCache[sanitizedKey] = diskImage
            print("📱 Image loaded from disk cache for key: \(key)")
            return diskImage
        }
        
        print("❌ No cached image found for key: \(key)")
        return nil
    }
    
    /// Check if an image is stored in persistent storage for a specific key
    func isImageCached(forKey key: String) -> Bool {
        let sanitizedKey = sanitizedKey(from: key)
        
        // Check memory cache
        if memoryCache[sanitizedKey] != nil {
            return true
        }
        
        // Check persistent storage
        let fileURL = cacheDirectory.appendingPathComponent("\(sanitizedKey).jpg")
        let exists = fileManager.fileExists(atPath: fileURL.path)
        print("🔍 Checking persistent storage for key: \(key)")
        print("   - Sanitized key: \(sanitizedKey)")
        print("   - File path: \(fileURL.path)")
        print("   - File exists: \(exists)")
        return exists
    }
    
    /// Clear all cached images
    func clearCache() {
        memoryCache.removeAll()
        
        do {
            let files = try fileManager.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: nil)
            for file in files {
                try fileManager.removeItem(at: file)
            }
            print("🗑️ Image cache cleared successfully")
        } catch {
            print("❌ Error clearing image cache: \(error)")
        }
    }
    
    /// List all cached files for debugging
    func listCachedFiles() {
        print("🔍 ImageCacheService: Listing all cached files")
        print("   - Cache directory: \(cacheDirectory.path)")
        
        do {
            let files = try fileManager.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: nil)
            print("   - Total files: \(files.count)")
            
            if !files.isEmpty {
                print("   - Files:")
                for file in files {
                    let fileSize = try fileManager.attributesOfItem(atPath: file.path)[.size] as? Int64 ?? 0
                    let sizeMB = Double(fileSize) / (1024 * 1024)
                    print("     • \(file.lastPathComponent) (\(String(format: "%.2f", sizeMB)) MB)")
                }
            }
        } catch {
            print("❌ Error listing cached files: \(error)")
        }
        
        print("🔍 Memory cache contents:")
        for (key, _) in memoryCache {
            print("   • \(key)")
        }
    }
    
    /// Force migration to Documents folder and clear old Caches folder
    func forceMigrationToDocuments() {
        print("🔄 Forcing migration to Documents folder...")
        
        // Get old Caches directory path
        let oldCachePaths = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)
        let oldCacheDirectory = oldCachePaths[0].appendingPathComponent("ProfileImages")
        
        print("📁 Old cache directory: \(oldCacheDirectory.path)")
        print("📁 New Documents directory: \(cacheDirectory.path)")
        
        // Check if old cache exists and has files
        if fileManager.fileExists(atPath: oldCacheDirectory.path) {
            do {
                let oldFiles = try fileManager.contentsOfDirectory(at: oldCacheDirectory, includingPropertiesForKeys: nil)
                let imageFiles = oldFiles.filter { $0.pathExtension == "jpg" }
                
                if !imageFiles.isEmpty {
                    print("📦 Found \(imageFiles.count) images in old Caches folder, migrating to Documents...")
                    
                    // Copy files from old cache to new Documents folder
                    for oldFile in imageFiles {
                        let fileName = oldFile.lastPathComponent
                        let newFile = cacheDirectory.appendingPathComponent(fileName)
                        
                        try fileManager.copyItem(at: oldFile, to: newFile)
                        print("📋 Migrated: \(fileName)")
                    }
                    
                    // Clear old cache
                    try fileManager.removeItem(at: oldCacheDirectory)
                    print("🗑️ Old Caches folder cleared")
                }
            } catch {
                print("❌ Error during migration: \(error)")
            }
        }
        
        // Clear memory cache and reload from new Documents folder
        memoryCache.removeAll()
        loadImagesFromDisk()
        
        print("✅ Migration to Documents folder completed")
    }
    
    /// Smart cache format checking and reloading
    func clearAndReloadCache() {
        print("🔄 Checking cache format compatibility...")
        
        // Check if cache directory exists and has files
        guard fileManager.fileExists(atPath: cacheDirectory.path) else {
            print("📁 Cache directory doesn't exist, creating...")
            createCacheDirectoryIfNeeded()
            return
        }
        
        do {
            let files = try fileManager.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: nil)
            
            if files.isEmpty {
                print("📁 Cache is empty, no need to clear")
                return
            }
            
            // Check if files use the correct format (should contain underscores and end with .jpg)
            let hasCorrectFormat = files.allSatisfy { file in
                let filename = file.lastPathComponent
                return filename.contains("_") && filename.hasSuffix(".jpg")
            }
            
            if hasCorrectFormat {
                print("✅ Cache format is already correct, no need to clear")
                // Just reload the existing cache
                loadImagesFromDisk()
            } else {
                print("🔄 Old format detected, clearing cache...")
                clearCache()
                loadImagesFromDisk()
            }
        } catch {
            print("❌ Error checking cache format: \(error)")
        }
    }
    
    // MARK: - Private Methods
    
    /// Create persistent storage directory if it doesn't exist
    private func createCacheDirectoryIfNeeded() {
        if !fileManager.fileExists(atPath: cacheDirectory.path) {
            do {
                try fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
                print("📁 Created persistent storage directory: \(cacheDirectory.path)")
            } catch {
                print("❌ Error creating persistent storage directory: \(error)")
            }
        }
    }
    
    /// Load all images from persistent storage into memory cache
    private func loadImagesFromDisk() {
        do {
            let files = try fileManager.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: nil)
            let imageFiles = files.filter { $0.pathExtension == "jpg" }
            
            print("📱 Loaded \(imageFiles.count) images from persistent storage")
            
            for file in imageFiles {
                let key = file.deletingPathExtension().lastPathComponent
                if let image = loadImageFromDisk(withKey: key) {
                    memoryCache[key] = image
                }
            }
            
            print("⚠️ Note: Memory cache keys are filenames, not original URLs")
        } catch {
            print("❌ Error loading images from persistent storage: \(error)")
        }
    }
    
    /// Save image to persistent storage
    private func saveImageToDisk(_ image: UIImage, withKey key: String) {
        let fileURL = cacheDirectory.appendingPathComponent("\(key).jpg")
        
        do {
            if let imageData = image.jpegData(compressionQuality: 0.8) {
                try imageData.write(to: fileURL)
                print("💾 Image saved to persistent storage: \(fileURL.lastPathComponent)")
            }
        } catch {
            print("❌ Error saving image to persistent storage: \(error)")
        }
    }
    
    /// Load image from persistent storage
    private func loadImageFromDisk(withKey key: String) -> UIImage? {
        let fileURL = cacheDirectory.appendingPathComponent("\(key).jpg")
        
        let filePath = fileURL.path
        print("🔍 Checking persistent storage at: \(filePath)")
        print("   - File exists: \(fileManager.fileExists(atPath: filePath))")
        
        do {
            let imageData = try Data(contentsOf: fileURL)
            if let image = UIImage(data: imageData) {
                print("✅ Image loaded successfully from persistent storage")
                return image
            }
        } catch {
            print("❌ Error loading image from persistent storage: \(error)")
        }
        
        return nil
    }
    
    /// Cleanup cache if it exceeds maximum size
    private func cleanupCacheIfNeeded() {
        do {
            let files = try fileManager.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: [.creationDateKey, .fileSizeKey])
            
            // Calculate total cache size
            var totalSize: Int64 = 0
            var fileInfos: [(url: URL, size: Int64, date: Date)] = []
            
            for file in files {
                let attributes = try fileManager.attributesOfItem(atPath: file.path)
                let fileSize = attributes[.size] as? Int64 ?? 0
                let creationDate = attributes[.creationDate] as? Date ?? Date()
                
                totalSize += fileSize
                fileInfos.append((url: file, size: fileSize, date: creationDate))
            }
            
            // If cache is too large, remove oldest files
            if totalSize > maxCacheSize {
                print("🧹 Cache size (\(totalSize / (1024 * 1024)) MB) exceeds limit (\(maxCacheSize / (1024 * 1024)) MB), cleaning up...")
                
                // Sort by creation date (oldest first)
                fileInfos.sort { $0.date < $1.date }
                
                var removedSize: Int64 = 0
                for fileInfo in fileInfos {
                    if totalSize - removedSize <= maxCacheSize {
                        break
                    }
                    
                    try fileManager.removeItem(at: fileInfo.url)
                    removedSize += fileInfo.size
                    
                    // Remove from memory cache if present
                    let key = fileInfo.url.deletingPathExtension().lastPathComponent
                    memoryCache.removeValue(forKey: key)
                    
                    print("🗑️ Removed old cached image: \(fileInfo.url.lastPathComponent)")
                }
                
                print("🧹 Cache cleanup completed. Removed \(removedSize / (1024 * 1024)) MB")
            }
        } catch {
            print("❌ Error during cache cleanup: \(error)")
        }
    }
    
    /// Sanitize URL to create a valid filename
    private func sanitizedKey(from urlString: String) -> String {
        // Replace invalid characters with underscores
        var sanitized = urlString
            .replacingOccurrences(of: "://", with: "_")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: ".", with: "_")
            .replacingOccurrences(of: "-", with: "_")
            .replacingOccurrences(of: ":", with: "_")
        
        // Remove any remaining invalid characters
        sanitized = sanitized.components(separatedBy: CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "_")).joined()
        
        // Ensure it's not too long
        if sanitized.count > 100 {
            sanitized = String(sanitized.prefix(100))
        }
        
        return sanitized
    }
}

//
//  UserCacheService.swift
//  ShuttrlyApp
//
//  Created by Jules Antoine on 28/08/2025.
//

import Foundation
import Combine

// MARK: - User Cache Service
// Handles local storage and retrieval of user profile data
// Enables offline access to essential user information

class UserCacheService: ObservableObject {
    
    // MARK: - Properties
    
    // Published properties for SwiftUI binding
    @Published var cachedProfile: CachedUserProfile?
    @Published var isOfflineMode: Bool = false
    
    // Private properties
    private let userDefaults = UserDefaults.standard
    private let cacheKey = AppConstants.StorageKeys.cachedUserProfile
    private let lastUpdateKey = AppConstants.StorageKeys.lastProfileUpdate
    
    // MARK: - Initialization
    
    init() {
        loadCachedProfile()
        checkOfflineStatus()
    }
    
    // MARK: - Public Methods
    
    /// Save user profile to local cache
    func cacheProfile(_ profile: ComprehensiveUserProfile) {
        let cachedProfile = CachedUserProfile(from: profile)
        
        do {
            let data = try JSONEncoder().encode(cachedProfile)
            userDefaults.set(data, forKey: cacheKey)
            userDefaults.set(Date(), forKey: lastUpdateKey)
            
            // Update published property
            DispatchQueue.main.async {
                self.cachedProfile = cachedProfile
                self.isOfflineMode = false
            }
            
            print("✅ User profile cached successfully for: \(cachedProfile.username)")
        } catch {
            print("❌ Failed to cache user profile: \(error)")
        }
    }
    
    /// Retrieve cached profile if available and valid
    func getCachedProfile() -> CachedUserProfile? {
        guard let data = userDefaults.data(forKey: cacheKey) else {
            return nil
        }
        
        do {
            let profile = try JSONDecoder().decode(CachedUserProfile.self, from: data)
            
            // Check if cache is still valid
            if profile.isCacheValid {
                return profile
            } else if profile.isCacheExpired {
                // Cache is too old, clear it
                clearCache()
                return nil
            } else {
                // Cache is somewhat old but still usable
                return profile
            }
        } catch {
            print("❌ Failed to decode cached profile: \(error)")
            clearCache()
            return nil
        }
    }
    
                    /// Load cached profile into published property
                func loadCachedProfile() {
                    cachedProfile = getCachedProfile()
                    
                    // Log detailed cache information
                    if let profile = cachedProfile {
                        print("🔍 CACHE DETAILS:")
                        print("   - ID: \(profile.id)")
                        print("   - Username: \(profile.username)")
                        print("   - First Name: \(profile.firstName ?? "nil")")
                        print("   - Last Name: \(profile.lastName ?? "nil")")
                        print("   - Full Name: \(profile.fullName ?? "nil")")
                        print("   - Display Name: \(profile.displayName)")
                        print("   - Profile Picture URL: \(profile.profilePictureURL ?? "nil")")
                        print("   - Is Default Picture: \(profile.isDefaultProfilePicture)")
                        print("   - Is Private: \(profile.isPrivate)")
                        print("   - Is Active: \(profile.isActive)")
                        print("   - Last Updated: \(profile.lastUpdated)")
                        print("   - Date Joined: \(profile.dateJoined)")
                        print("   - Cache Valid: \(profile.isCacheValid)")
                        print("   - Cache Expired: \(profile.isCacheExpired)")
                        print("   - Has Profile Picture: \(profile.hasProfilePicture)")
                    } else {
                        print("🔍 CACHE DETAILS: No cached profile found")
                    }
                }
    
    /// Clear all cached profile data
    func clearCache() {
        userDefaults.removeObject(forKey: cacheKey)
        userDefaults.removeObject(forKey: lastUpdateKey)
        
        DispatchQueue.main.async {
            self.cachedProfile = nil
        }
        
        print("🗑️ User profile cache cleared")
    }
    
    /// Check if we have valid cached data
    var hasValidCache: Bool {
        return cachedProfile != nil && cachedProfile!.isCacheValid
    }
    
    /// Check if we have any cached data (even if expired)
    var hasAnyCache: Bool {
        return cachedProfile != nil
    }
    
    /// Get last update time of cache
    var lastCacheUpdate: Date? {
        return userDefaults.object(forKey: lastUpdateKey) as? Date
    }
    
    /// Check if we should use offline mode
    func checkOfflineStatus() {
        // This will be called by NetworkManager when network status changes
        // For now, we'll check if we have valid cache
        isOfflineMode = !hasValidCache
    }
    
    /// Force offline mode (useful for testing or when network is definitely unavailable)
    func setOfflineMode(_ offline: Bool) {
        isOfflineMode = offline
    }
    
    // MARK: - Cache Validation
    
    /// Validate cache integrity
    func validateCache() -> Bool {
        guard let profile = cachedProfile else { return false }
        
        // Basic validation
        let isValid = !profile.username.isEmpty && 
                     profile.id > 0 &&
                     !profile.isCacheExpired
        
        if !isValid {
            clearCache()
        }
        
        return isValid
    }
    
    /// Get cache statistics for debugging
    func getCacheStats() -> [String: Any] {
        var stats: [String: Any] = [:]
        
        if let profile = cachedProfile {
            stats["username"] = profile.username
            stats["cacheAge"] = Date().timeIntervalSince(profile.lastUpdated)
            stats["isValid"] = profile.isCacheValid
            stats["isExpired"] = profile.isCacheExpired
        } else {
            stats["status"] = "No cache"
        }
        
        if let lastUpdate = lastCacheUpdate {
            stats["lastUpdate"] = lastUpdate
        }
        
        return stats
    }
}

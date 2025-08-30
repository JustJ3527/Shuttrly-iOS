//
//  CachedUserProfile.swift
//  ShuttrlyApp
//
//  Created by Jules Antoine on 28/08/2025.
//

import Foundation

// MARK: - Cached User Profile Model
// Lightweight model for storing essential user information locally
// This allows offline display of basic user profile data

struct CachedUserProfile: Codable {
    // MARK: - Essential Properties
    
    // Basic user identification
    let id: Int
    let username: String
    
    // Personal information
    let firstName: String?
    let lastName: String?
    let fullName: String?
    
    // Profile picture
    let profilePictureURL: String?
    let profilePictureFilename: String?
    let isDefaultProfilePicture: Bool
    
    // Account status
    let isPrivate: Bool
    let isActive: Bool
    
    // Timestamps
    let lastUpdated: Date
    let dateJoined: String
    
    // MARK: - Computed Properties
    
    /// Get display name (firstName + lastName or username as fallback)
    var displayName: String {
        if let firstName = firstName, let lastName = lastName, !firstName.isEmpty, !lastName.isEmpty {
            return "\(firstName) \(lastName)"
        } else if let firstName = firstName, !firstName.isEmpty {
            return firstName
        } else if let lastName = lastName, !lastName.isEmpty {
            return lastName
        } else {
            return username
        }
    }
    
    /// Check if profile picture is available
    var hasProfilePicture: Bool {
        return profilePictureURL != nil && !isDefaultProfilePicture
    }
    
    // MARK: - Initialization
    
    init(from comprehensiveProfile: ComprehensiveUserProfile) {
        self.id = comprehensiveProfile.userId
        self.username = comprehensiveProfile.basicInfo.username
        self.firstName = comprehensiveProfile.basicInfo.firstName
        self.lastName = comprehensiveProfile.basicInfo.lastName
        self.fullName = comprehensiveProfile.basicInfo.fullName
        self.profilePictureURL = comprehensiveProfile.profilePicture.url
        self.profilePictureFilename = comprehensiveProfile.profilePicture.filename
        self.isDefaultProfilePicture = comprehensiveProfile.profilePicture.isDefault
        self.isPrivate = comprehensiveProfile.basicInfo.isPrivate
        self.isActive = comprehensiveProfile.accountStatus.isActive
        self.lastUpdated = Date()
        self.dateJoined = comprehensiveProfile.timestamps.dateJoined
    }
    
    // MARK: - Cache Management
    
    /// Check if cache is still valid (less than 24 hours old)
    var isCacheValid: Bool {
        let cacheAge = Date().timeIntervalSince(lastUpdated)
        let maxCacheAge: TimeInterval = 24 * 60 * 60 // 24 hours
        return cacheAge < maxCacheAge
    }
    
    /// Check if cache is expired (more than 7 days old)
    var isCacheExpired: Bool {
        let cacheAge = Date().timeIntervalSince(lastUpdated)
        let maxCacheAge: TimeInterval = 7 * 24 * 60 * 60 // 7 days
        return cacheAge > maxCacheAge
    }
}

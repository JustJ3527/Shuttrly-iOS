//
//  CacheTestHelper.swift
//  ShuttrlyApp
//
//  Created by Jules Antoine on 28/08/2025.
//

import Foundation

// MARK: - Cache Test Helper
// Helper class to test cache functionality and simulate offline behavior

class CacheTestHelper {
    
    // MARK: - Properties
    
    static let shared = CacheTestHelper()
    
    // MARK: - Test Methods
    
    /// Test the cache system by creating a mock profile and caching it
    func testCacheSystem() {
        print("🧪 Testing cache system...")
        
        // Create a mock comprehensive profile
        let mockProfile = createMockComprehensiveProfile()
        
        // Test UserCacheService
        let cacheService = UserCacheService()
        
        // Cache the profile
        cacheService.cacheProfile(mockProfile)
        
        // Verify cache
        if let cached = cacheService.getCachedProfile() {
            print("✅ Cache test successful:")
            print("   - Username: \(cached.username)")
            print("   - Display name: \(cached.displayName)")
            print("   - Has profile picture: \(cached.hasProfilePicture)")
            print("   - Cache age: \(Date().timeIntervalSince(cached.lastUpdated)) seconds")
            print("   - Is valid: \(cached.isCacheValid)")
        } else {
            print("❌ Cache test failed")
        }
    }
    
    /// Simulate offline mode by forcing cache usage
    func simulateOfflineMode() {
        print("📱 Simulating offline mode...")
        
        let profileService = ProfileService()
        
        // Force offline mode
        profileService.loadFromCacheOnly()
        
        print("📱 Offline mode simulation complete")
        print("   - Is offline: \(profileService.isOfflineMode)")
        print("   - Has cached profile: \(profileService.cachedProfile != nil)")
        print("   - Is loading: \(profileService.isLoading)")
    }
    
    /// Clear all test data
    func clearTestData() {
        print("🧹 Clearing test data...")
        
        let cacheService = UserCacheService()
        cacheService.clearCache()
        
        print("✅ Test data cleared")
    }
    
    // MARK: - Private Methods
    
    private func createMockComprehensiveProfile() -> ComprehensiveUserProfile {
        return ComprehensiveUserProfile(
            userId: 999,
            basicInfo: BasicUserInfo(
                username: "test_user",
                email: "test@example.com",
                firstName: "Test",
                lastName: "User",
                fullName: "Test User",
                dateOfBirth: "1990-01-01",
                age: 33,
                bio: "This is a test user for cache testing",
                isPrivate: false
            ),
            profilePicture: ProfilePicture(
                url: "https://example.com/test.jpg",
                filename: "test.jpg",
                isDefault: false
            ),
            bannerPicture: nil,
            accountStatus: AccountStatus(
                isActive: true,
                isStaff: false,
                isSuperuser: false,
                isOnline: false,
                isAnonymized: false
            ),
            verificationStatus: VerificationStatus(
                isEmailVerified: true,
                emailVerificationCode: nil,
                verificationCodeSentAt: nil,
                canSendVerificationCode: true
            ),
            twoFactorAuth: TwoFactorAuth(
                email2FAEnabled: false,
                email2FACode: nil,
                email2FASentAt: nil,
                totpEnabled: false,
                twoFATOTPSecret: nil
            ),
            timestamps: UserTimestamps(
                dateJoined: "2024-01-01T00:00:00Z",
                lastLoginDate: "2024-01-01T00:00:00Z",
                lastLoginIP: "127.0.0.1",
                ipAddress: "127.0.0.1"
            ),
            permissions: UserPermissions(
                userPermissions: [],
                groups: [],
                isStaff: false,
                isSuperuser: false
            ),
            photoStatistics: PhotoStatistics(
                totalPhotos: 0,
                totalSizeBytes: 0,
                totalSizeMB: 0.0,
                rawPhotos: 0,
                jpegPhotos: 0,
                recentPhotos: 0
            ),
            collectionStatistics: CollectionStatistics(
                totalCollections: 0,
                privateCollections: 0,
                publicCollections: 0,
                collections: []
            ),
            trustedDevices: TrustedDevices(
                count: 0,
                devices: []
            ),
            securityInfo: SecurityInfo(
                passwordChanged: "2024-01-01T00:00:00Z",
                failedLoginAttempts: 0,
                accountLockedUntil: nil
            ),
            apiEndpoints: APIEndpoints(
                profile: "/test/profile/",
                profileFull: "/test/profile/full/",
                updateProfile: "/test/profile/update/",
                photos: "/test/photos/",
                collections: "/test/collections/",
                stats: "/test/stats/"
            ),
            webUrls: WebURLs(
                profilePage: "https://test.com/profile/",
                photosPage: "https://test.com/photos/",
                collectionsPage: "https://test.com/collections/",
                settingsPage: "https://test.com/settings/"
            ),
            gdprCompliance: GDPRCompliance(
                isAnonymized: false,
                dataRetentionPolicy: "7 years",
                rightToBeForgotten: "https://test.com/gdpr/forgotten",
                dataPortability: "https://test.com/gdpr/portability"
            ),
            socialStatistics: nil
        )
    }
}

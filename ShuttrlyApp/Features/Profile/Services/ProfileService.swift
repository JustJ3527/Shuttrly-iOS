//
//  ProfileService.swift
//  ShuttrlyApp
//
//  Created by Jules Antoine on 28/08/2025.
//

import Foundation
import Combine
import UIKit

// MARK: - Profile Service
// Handles user profile management (fetching, updating, statistics)

class ProfileService: ObservableObject {
    
    // MARK: - Properties
    
    // Published properties for SwiftUI binding
    @Published var currentProfile: ComprehensiveUserProfile?
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var successMessage: String?
    
    // Profile editing state
    @Published var isEditing: Bool = false
    @Published var hasUnsavedChanges: Bool = false
    
    // Cache management
    @Published var isOfflineMode: Bool = false
    @Published var cachedProfile: CachedUserProfile?
    @Published var connectionError: String? = nil
    
    // Private properties
    private let networkManager: NetworkManager
    private let userCacheService: UserCacheService
    private let authService: AuthService?
    private let imageCacheService = ImageCacheService()
    private var cancellables: Set<AnyCancellable> = []
    private var autoRefreshTimer: Timer?
    
    // MARK: - Initialization
    
    init(networkManager: NetworkManager = NetworkManager.shared, userCacheService: UserCacheService = UserCacheService(), authService: AuthService? = nil) {
        self.networkManager = networkManager
        self.userCacheService = userCacheService
        self.authService = authService
        
        // Setup cache bindings
        setupCacheBindings()
        
        // Load cached profile immediately if available
        if let cached = userCacheService.getCachedProfile() {
            self.cachedProfile = cached
            self.isOfflineMode = true
            print("📱 ProfileService: Loaded cached profile on init for: \(cached.username)")
            
                            // Debug image cache
                print("🔍 Debugging image cache...")
                imageCacheService.listCachedFiles()
                
                // Force migration to Documents folder and clear old Caches folder
                print("🔄 Forcing migration to Documents folder...")
                // imageCacheService.forceMigrationToDocuments() // Method not available
                
                // Check if profile picture is cached
                if let profilePictureURL = cached.profilePictureURL,
                   !profilePictureURL.isEmpty {
                    print("📱 Checking if profile picture is cached...")
                                         if imageCacheService.isImageCached(forKey: profilePictureURL) {
                         print("✅ Profile picture found in cache")
                     } else {
                         print("❌ Profile picture not in cache, attempting download immediately...")
                         // Force download immediately, even in offline mode
                         DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                             self?.forceDownloadProfilePicture()
                         }
                     }
                }
            }
    }
    
    // MARK: - Public Methods
    
    /// Fetch the complete user profile
    func fetchProfile() {
        // First, try to load from cache for immediate display
        if let cached = userCacheService.getCachedProfile() {
            print("📱 ProfileService: Cache found, switching to offline mode")
            print("   - Cached username: \(cached.username)")
            print("   - Cached display name: \(cached.displayName)")
            print("   - Current isLoading: \(self.isLoading)")
            print("   - Current errorMessage: \(self.errorMessage ?? "nil")")
            
            self.cachedProfile = cached
            self.isOfflineMode = true
            self.isLoading = false
            self.errorMessage = nil
            
            print("📱 ProfileService: After cache setup:")
            print("   - isOfflineMode: \(self.isOfflineMode)")
            print("   - isLoading: \(self.isLoading)")
            print("   - errorMessage: \(self.errorMessage ?? "nil")")
            print("   - cachedProfile: \(self.cachedProfile?.username ?? "nil")")
            
            // Start background refresh to update cache with latest data
            self.refreshProfileInBackground()
            return
        }
        
        // No cache available, proceed with API call
        isLoading = true
        errorMessage = nil
        
        networkManager.performRequest(
            endpoint: AppConstants.API.Endpoints.userProfileFull,
            responseType: ComprehensiveUserProfile.self
        )
        .receive(on: DispatchQueue.main)
                    .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        self?.handleError(error)
                        // On network error, switch to offline mode
                        self?.switchToOfflineMode()
                    }
                },
                receiveValue: { [weak self] profile in
                    self?.handleProfileReceived(profile)
                }
            )
            .store(in: &cancellables)
    }
    
    /// Load profile from cache only (for offline access)
    func loadFromCacheOnly() {
        if let cached = userCacheService.getCachedProfile() {
            self.cachedProfile = cached
            self.isOfflineMode = true
            self.isLoading = false
            self.errorMessage = nil
            print("📱 Loaded profile from cache only for: \(cached.username)")
        } else {
            self.isOfflineMode = true
            self.isLoading = false
            self.errorMessage = "No cached profile available"
            print("📱 No cached profile available")
        }
    }
    
    /// Update user profile information
    func updateProfile(_ request: ProfileUpdateRequest) {
        isLoading = true
        errorMessage = nil
        successMessage = nil
        
        networkManager.performRequest(
            endpoint: AppConstants.API.Endpoints.updateProfile,
            method: .PUT,
            requestBody: request,
            responseType: ProfileUpdateResponse.self
        )
        .receive(on: DispatchQueue.main)
        .sink(
            receiveCompletion: { [weak self] completion in
                self?.isLoading = false
                if case .failure(let error) = completion {
                    self?.handleError(error)
                }
            },
            receiveValue: { [weak self] response in
                self?.handleProfileUpdated(response)
            }
        )
        .store(in: &cancellables)
    }
    
    /// Delete a trusted device
    func deleteTrustedDevice(_ deviceToken: String) {
        isLoading = true
        errorMessage = nil
        
        let deleteRequest = DeleteDeviceRequest(deviceToken: deviceToken)
        
        networkManager.performRequest(
            endpoint: AppConstants.API.Endpoints.deleteTrustedDevice,
            method: .DELETE,
            requestBody: deleteRequest,
            responseType: DeleteDeviceResponse.self
        )
        .receive(on: DispatchQueue.main)
        .sink(
            receiveCompletion: { [weak self] completion in
                self?.isLoading = false
                if case .failure(let error) = completion {
                    self?.handleError(error)
                }
            },
            receiveValue: { [weak self] response in
                self?.handleDeviceDeleted(response)
            }
        )
        .store(in: &cancellables)
    }
    
    /// Upload a new profile picture
    func uploadProfilePicture(_ imageData: Data) {
        isLoading = true
        errorMessage = nil
        
        // Create multipart form data
        let boundary = UUID().uuidString
        var request = URLRequest(url: URL(string: AppConstants.API.baseURL + AppConstants.API.Endpoints.uploadProfilePicture)!)
        request.httpMethod = "POST"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        
        var body = Data()
        
        // Add image data
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"profile_picture\"; filename=\"profile.jpg\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(imageData)
        body.append("\r\n".data(using: .utf8)!)
        
        // Add boundary end
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        
        request.httpBody = body
        
        // Perform upload using NetworkManager
        networkManager.performCustomRequest(request)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        self?.handleError(error)
                    }
                },
                receiveValue: { [weak self] data in
                    self?.handleProfilePictureUploaded(data)
                }
            )
            .store(in: &cancellables)
    }
    
    /// Clear error message
    func clearError() {
        errorMessage = nil
    }
    
    /// Clear success message
    func clearSuccess() {
        successMessage = nil
    }
    
    // MARK: - Private Methods
    
    private func handleProfileReceived(_ profile: ComprehensiveUserProfile) {
        currentProfile = profile
        
        // Debug banner picture
        if let bannerPicture = profile.bannerPicture {
            print("📱 ProfileService: Banner picture found")
            print("   - URL: \(bannerPicture.url ?? "nil")")
            print("   - Filename: \(bannerPicture.filename ?? "nil")")
        } else {
            print("📱 ProfileService: No banner picture in profile")
        }
        
        // Cache the profile for offline access
        userCacheService.cacheProfile(profile)
        
        // Update cache-related properties
        self.cachedProfile = userCacheService.cachedProfile
        self.isOfflineMode = false
        
        // Cache profile picture if available
        cacheProfilePicture(from: profile)
        
        // Cache banner picture if available
        if let bannerUrl = profile.bannerPicture?.url, !bannerUrl.isEmpty {
            cacheBannerPicture(from: profile)
        }
        
        // Restart session refresh timer when connectivity is restored
        restartSessionRefreshTimer()
        
        // Start automatic profile refresh
        startAutoRefreshTimer()
        
        print("✅ Profile loaded successfully for user: \(profile.basicInfo.username)")
    }
    
    private func handleProfileUpdated(_ response: ProfileUpdateResponse) {
        successMessage = response.message
        // Refresh profile data
        fetchProfile()
        print("✅ Profile updated successfully: \(response.message)")
        
        // Notify that editing should stop
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            NotificationCenter.default.post(name: .profileUpdateCompleted, object: nil)
        }
    }
    
    private func handleDeviceDeleted(_ response: DeleteDeviceResponse) {
        successMessage = "Device removed successfully"
        // Refresh profile data to update trusted devices list
        fetchProfile()
        print("✅ Trusted device deleted successfully")
    }
    
    private func handleProfilePictureUploaded(_ data: Data) {
        successMessage = "Profile picture updated successfully"
        // Refresh profile data to show new picture
        fetchProfile()
        print("✅ Profile picture uploaded successfully")
    }
    
    private func handleError(_ error: Error) {
        // Check if this is a connectivity error
        if let urlError = error as? URLError {
            switch urlError.code {
            case .cannotConnectToHost, .networkConnectionLost, .notConnectedToInternet:
                print("📱 Network connectivity error detected: \(urlError.localizedDescription)")
                // Force offline mode for connectivity issues
                self.forceOfflineMode()
                return
            default:
                break
            }
        }
        
        if let networkError = error as? NetworkError {
            switch networkError {
            case .unauthorized:
                errorMessage = "Session expired. Please log in again."
            case .forbidden:
                errorMessage = "You don't have permission to perform this action."
            case .notFound:
                errorMessage = "Profile not found."
            case .serverError:
                errorMessage = "Server error. Please try again later."
            case .decodingError(let decodingError):
                errorMessage = "Data error: \(decodingError.localizedDescription)"
            default:
                errorMessage = "An error occurred: \(networkError.localizedDescription)"
            }
        } else {
            errorMessage = "An unexpected error occurred: \(error.localizedDescription)"
        }
        
        print("❌ Profile service error: \(error)")
    }
    
    // MARK: - Cache Management
    
    /// Switch to offline mode when network is unavailable
    private func switchToOfflineMode() {
        if let cached = userCacheService.getCachedProfile() {
            self.cachedProfile = cached
            self.isOfflineMode = true
            print("📱 Switched to offline mode using cached profile")
        } else {
            self.isOfflineMode = true
            print("📱 Switched to offline mode - no cached profile available")
        }
    }
    
    /// Setup bindings with cache service
    private func setupCacheBindings() {
        userCacheService.$cachedProfile
            .assign(to: \.cachedProfile, on: self)
            .store(in: &cancellables)
        
        userCacheService.$isOfflineMode
            .assign(to: \.isOfflineMode, on: self)
            .store(in: &cancellables)
    }
    
    /// Load profile from cache (for offline access)
    func loadFromCache() {
        if let cached = userCacheService.getCachedProfile() {
            self.cachedProfile = cached
            self.isOfflineMode = true
            print("📱 Loaded profile from cache")
        }
    }
    
    /// Force offline mode when network errors occur
    func forceOfflineMode() {
        // Stop auto-refresh timer when going offline
        stopAutoRefreshTimer()
        
        if let cached = userCacheService.getCachedProfile() {
            self.cachedProfile = cached
            self.isOfflineMode = true
            self.isLoading = false
            self.errorMessage = nil
            print("📱 Forced offline mode with cached profile for: \(cached.username)")
        } else {
            self.isOfflineMode = true
            self.isLoading = false
            self.errorMessage = "No cached profile available"
            print("📱 Forced offline mode - no cached profile available")
        }
    }
    
    /// Force refresh profile from network (ignoring cache)
    func forceRefreshProfile() {
        print("🔄 Force refreshing profile from network...")
        self.isLoading = true
        self.errorMessage = nil
        self.isOfflineMode = false
        self.cachedProfile = nil
        
        // Make direct network request
        networkManager.performRequest(
            endpoint: AppConstants.API.Endpoints.userProfileFull,
            responseType: ComprehensiveUserProfile.self
        )
        .receive(on: DispatchQueue.main)
        .sink(
            receiveCompletion: { [weak self] completion in
                if case .failure(let error) = completion {
                    print("❌ Force refresh failed: \(error.localizedDescription)")
                    self?.handleError(error)
                }
            },
            receiveValue: { [weak self] profile in
                self?.handleProfileReceived(profile)
                print("✅ Force refresh successful")
            }
        )
        .store(in: &cancellables)
    }
    
    /// Force download of profile picture if not cached
    func forceDownloadProfilePicture() {
        guard let cachedProfile = cachedProfile,
              let profilePictureURL = cachedProfile.profilePictureURL,
              !profilePictureURL.isEmpty else {
            print("📱 No profile picture URL available for download")
            return
        }
        
        print("📱 Force downloading profile picture: \(profilePictureURL)")
        
        // Check if already cached first
        if imageCacheService.isImageCached(forKey: profilePictureURL) {
            print("✅ Profile picture already cached, no need to download")
            return
        }
        
        // Create a temporary profile object for caching
        let tempProfile = ComprehensiveUserProfile(
            userId: cachedProfile.id,
            basicInfo: BasicUserInfo(
                username: cachedProfile.username,
                email: nil,
                firstName: cachedProfile.firstName,
                lastName: cachedProfile.lastName,
                fullName: cachedProfile.fullName,
                dateOfBirth: nil,
                age: nil,
                bio: nil,
                isPrivate: cachedProfile.isPrivate
            ),
            profilePicture: ProfilePicture(
                url: profilePictureURL,
                filename: cachedProfile.profilePictureFilename,
                isDefault: cachedProfile.isDefaultProfilePicture
            ),
            bannerPicture: nil,
            accountStatus: AccountStatus(
                isActive: cachedProfile.isActive,
                isStaff: false,
                isSuperuser: false,
                isOnline: false,
                isAnonymized: false
            ),
            verificationStatus: VerificationStatus(
                isEmailVerified: true,
                emailVerificationCode: nil,
                verificationCodeSentAt: nil,
                canSendVerificationCode: false
            ),
            twoFactorAuth: TwoFactorAuth(
                email2FAEnabled: false,
                email2FACode: nil,
                email2FASentAt: nil,
                totpEnabled: false,
                twoFATOTPSecret: nil
            ),
            timestamps: UserTimestamps(
                dateJoined: cachedProfile.dateJoined,
                lastLoginDate: nil,
                lastLoginIP: nil,
                ipAddress: nil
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
                passwordChanged: nil,
                failedLoginAttempts: 0,
                accountLockedUntil: nil
            ),
            apiEndpoints: APIEndpoints(
                profile: "",
                profileFull: "",
                updateProfile: "",
                photos: "",
                collections: "",
                stats: ""
            ),
            webUrls: WebURLs(
                profilePage: "",
                photosPage: "",
                collectionsPage: "",
                settingsPage: ""
            ),
            gdprCompliance: GDPRCompliance(
                isAnonymized: false,
                dataRetentionPolicy: "",
                rightToBeForgotten: "",
                dataPortability: ""
            ),
            socialStatistics: nil
        )
        
        // Cache the profile picture
        cacheProfilePicture(from: tempProfile)
    }
    
    /// Clear cache (useful for logout)
    func clearCache() {
        userCacheService.clearCache()
        self.cachedProfile = nil
        self.isOfflineMode = false
    }
    
    /// Restart session refresh timer when connectivity is restored
    private func restartSessionRefreshTimer() {
        authService?.restartSessionRefreshTimer()
    }
    
    /// Start automatic profile refresh timer
    private func startAutoRefreshTimer() {
        stopAutoRefreshTimer()
        
        // Refresh profile every 5 minutes
        autoRefreshTimer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            print("🔄 Auto-refresh timer triggered")
            self?.refreshProfileInBackground()
        }
        
        print("📱 Auto-refresh timer started (5 minute intervals)")
    }
    
    /// Stop automatic profile refresh timer
    private func stopAutoRefreshTimer() {
        autoRefreshTimer?.invalidate()
        autoRefreshTimer = nil
        print("📱 Auto-refresh timer stopped")
    }
    
    /// Cache profile picture for offline access
    private func cacheProfilePicture(from profile: ComprehensiveUserProfile) {
        guard let profilePictureURL = profile.profilePicture.url,
              !profilePictureURL.isEmpty,
              !profile.profilePicture.isDefault else {
            print("📱 No profile picture to cache or using default image")
            return
        }
        
        print("📱 Attempting to cache profile picture from: \(profilePictureURL)")
        print("📱 Profile picture URL is valid: \(URL(string: profilePictureURL) != nil)")
        
        // Check if image is already cached
        if imageCacheService.isImageCached(forKey: profilePictureURL) {
            print("📱 Image already cached, skipping download")
            return
        }
        
        print("📱 Image not cached, starting download...")
        
        // Download and cache the image
        URLSession.shared.dataTask(with: URL(string: profilePictureURL)!) { [weak self] data, response, error in
            if let error = error {
                print("❌ Download error: \(error.localizedDescription)")
                return
            }
            
            guard let data = data else {
                print("❌ No data received")
                return
            }
            
            print("📱 Received \(data.count) bytes of image data")
            
            guard let image = UIImage(data: data) else {
                print("❌ Failed to create image from data")
                return
            }
            
            // Cache the image
            self?.imageCacheService.cacheImage(image, forKey: profilePictureURL)
            
            print("✅ Profile picture cached successfully")
            print("💾 Image stored in persistent storage (Documents folder)")
        }.resume()
    }
    
    /// Cache banner picture for offline access
    private func cacheBannerPicture(from profile: ComprehensiveUserProfile) {
        guard let bannerURL = profile.bannerPicture?.url,
              !bannerURL.isEmpty else {
            print("📱 No banner picture to cache")
            return
        }
        
        print("📱 Attempting to cache banner picture from: \(bannerURL)")
        
        // Check if image is already cached
        if imageCacheService.isImageCached(forKey: bannerURL) {
            print("📱 Banner image already cached, skipping download")
            return
        }
        
        print("📱 Banner image not cached, starting download...")
        
        // Download and cache the image
        URLSession.shared.dataTask(with: URL(string: bannerURL)!) { [weak self] data, response, error in
            if let error = error {
                print("❌ Banner download error: \(error.localizedDescription)")
                return
            }
            
            guard let data = data else {
                print("❌ No banner data received")
                return
            }
            
            print("📱 Received \(data.count) bytes of banner image data")
            
            guard let image = UIImage(data: data) else {
                print("❌ Failed to create banner image from data")
                return
            }
            
            // Cache the image
            self?.imageCacheService.cacheImage(image, forKey: bannerURL)
            
            print("✅ Banner picture cached successfully")
        }.resume()
    }
    
    /// Refresh profile in background without blocking UI
    private func refreshProfileInBackground() {
        // Only try to refresh if we're not already loading
        guard !isLoading else { return }
        
        print("🔄 Attempting to refresh profile in background...")
        
        networkManager.performRequest(
            endpoint: AppConstants.API.Endpoints.userProfileFull,
            responseType: ComprehensiveUserProfile.self
        )
        .receive(on: DispatchQueue.main)
        .sink(
            receiveCompletion: { [weak self] completion in
                if case .failure(let error) = completion {
                    print("📱 Background refresh failed: \(error.localizedDescription)")
                    
                    // Check if it's a connection error
                    if let networkError = error as? NetworkError {
                        switch networkError {
                        case .decodingError(let underlyingError):
                            if let urlError = underlyingError as? URLError,
                               urlError.code == .cannotConnectToHost || 
                               urlError.code == .networkConnectionLost || 
                               urlError.code == .timedOut {
                                
                                DispatchQueue.main.async {
                                    self?.connectionError = "No internet connection. Using cached profile."
                                }
                                print("📱 Connection error detected: \(urlError.localizedDescription)")
                            }
                        case .httpError(let statusCode):
                            if statusCode >= 500 {
                                // Server error, not connection issue
                                print("📱 Server error detected: HTTP \(statusCode)")
                            }
                        default:
                            break
                        }
                    } else if let urlError = error as? URLError {
                        // Direct URLError (connection issues)
                        if urlError.code == .cannotConnectToHost || 
                           urlError.code == .networkConnectionLost || 
                           urlError.code == .timedOut {
                            
                            DispatchQueue.main.async {
                                self?.connectionError = "No internet connection. Using cached profile."
                            }
                            print("📱 Connection error detected: \(urlError.localizedDescription)")
                        }
                    }
                    
                    // Don't show error to user for background refresh
                    // Keep offline mode active if refresh fails
                }
            },
            receiveValue: { [weak self] profile in
                guard let self = self else { return }
                
                // Update the main profile data
                self.currentProfile = profile
                
                // Update cache
                self.userCacheService.cacheProfile(profile)
                
                // Switch back to online mode
                self.isOfflineMode = false
                self.cachedProfile = nil
                
                // Cache profile picture if available
                self.cacheProfilePicture(from: profile)
                
                // Restart session refresh timer
                self.restartSessionRefreshTimer()
                
                print("✅ Background refresh successful - profile updated")
                print("   - New username: \(profile.basicInfo.username)")
                print("   - Switched to online mode")
            }
        )
        .store(in: &cancellables)
    }
}

// MARK: - Supporting Models

struct DeleteDeviceRequest: Codable {
    let deviceToken: String
    
    enum CodingKeys: String, CodingKey {
        case deviceToken = "device_token"
    }
}

struct DeleteDeviceResponse: Codable {
    let success: Bool
    let message: String
}


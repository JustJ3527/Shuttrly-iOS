//
//  ProfileView.swift
//  ShuttrlyApp
//
//  Created by Jules Antoine on 28/08/2025.
//

import SwiftUI
import Foundation

// MARK: - Profile View
// Main profile view for displaying and editing user profile

struct ProfileView: View {
    
    // MARK: - Properties
    
    @StateObject private var viewModel = ProfileViewModel()
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var registrationService: RegistrationService
    @Environment(\.colorScheme) var colorScheme
    
    // State for navigation
    @State private var showingAuthentication = false
    
    // MARK: - Body
    
    var body: some View {
        Group {
            if authService.isAuthenticated {
                // User is authenticated, show profile
                authenticatedProfileView
            } else if registrationService.shouldRedirectToProfile {
                // Registration completed, show profile (will be authenticated soon)
                authenticatedProfileView
                    .onAppear {
                        // Reset redirect flag since we're showing profile
                        registrationService.resetRedirectFlag()
                    }
            } else {
                // User is not authenticated, show authentication
                AuthenticationView()
                    .environmentObject(authService)
                    .environmentObject(registrationService)
            }
        }
        .onAppear {
            // Check authentication status
            authService.checkAuthenticationStatus()
        }
    }
    
    // MARK: - Authenticated Profile View
    
    private var authenticatedProfileView: some View {
        ZStack {
            NavigationView {
                ScrollView {
                    VStack(spacing: 0) {
                        if let profile = viewModel.profile {
                            newProfileHeader(profile)
                            newProfileStats(profile)
                            profileTabs(profile)
                            postsGrid(profile)
                        } else if let cachedProfile = viewModel.cachedProfile {
                            // Create a temporary ComprehensiveUserProfile from cached data
                            let tempProfile = createProfileFromCache(cachedProfile)
                            newProfileHeader(tempProfile)
                            newProfileStats(tempProfile)
                            profileTabs(tempProfile)
                            postsGrid(tempProfile)
                        } else if viewModel.isLoading {
                            loadingView
                        } else {
                            emptyStateView
                        }
                    }
                }
                .appBackground()
                .navigationBarTitleDisplayMode(.inline)
                .toolbarBackground(.hidden, for: .navigationBar)
                .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
                .refreshable {
                    viewModel.loadProfile()
                }
            }
        }
        .onAppear {
            print("📱 ProfileView: onAppear called")
            print("   - viewModel.isLoading: \(viewModel.isLoading)")
            print("   - viewModel.errorMessage: \(viewModel.errorMessage ?? "nil")")
            print("   - viewModel.profile: \(viewModel.profile != nil ? "exists" : "nil")")
            print("   - viewModel.cachedProfile: \(viewModel.cachedProfile != nil ? "exists" : "nil")")
            print("   - viewModel.isOfflineMode: \(viewModel.isOfflineMode)")
            
            // Debug banner
            if let profile = viewModel.profile {
                print("📱 ProfileView: Profile exists, checking banner...")
                if let banner = profile.bannerPicture {
                    print("   - Banner picture exists: \(banner.url ?? "nil")")
                } else {
                    print("   - No banner picture")
                }
            }

            viewModel.loadProfile()
        }
        .overlay(
            // Connection error notification
            Group {
                if let connectionError = viewModel.connectionError {
                    VStack {
                        AnimatedErrorNotification(
                            message: connectionError,
                            errorType: .network,
                            onDismiss: {
                                viewModel.connectionError = nil
                            }
                        )
                        .padding(.top, 60)
                        
                        Spacer()
                    }
                }
            }
        )
        .alert("Error", isPresented: Binding<Bool>(
            get: { viewModel.errorMessage != nil },
            set: { _ in viewModel.clearError() }
        )) {
            Button("OK") { viewModel.clearError() }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .alert("Success", isPresented: Binding<Bool>(
            get: { viewModel.successMessage != nil },
            set: { _ in viewModel.clearSuccess() }
        )) {
            Button("OK") { viewModel.clearSuccess() }
        } message: {
            Text(viewModel.successMessage ?? "")
        }
    }
    
    // MARK: - New View Components (Instagram-style)
    
    @ViewBuilder
    private func newProfileHeader(_ profile: ComprehensiveUserProfile) -> some View {
        VStack(spacing: 0) {
            // Banner with gradient
            ZStack(alignment: .topTrailing) {
                // Banner image or gradient
                if let bannerPicture = profile.bannerPicture,
                   let bannerUrl = bannerPicture.url,
                   !bannerUrl.isEmpty {
                    CachedAsyncImage(url: bannerUrl) { image in
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    } placeholder: {
                        LinearGradient(
                            colors: [
                                Color("primaryDefaultColor").opacity(0.6),
                                Color("primaryDefaultColor").opacity(0.8)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    }
                    .frame(height: 200)
                    .clipped()
                } else {
                    // Default gradient banner
                    LinearGradient(
                        colors: [
                            Color("primaryDefaultColor").opacity(0.6),
                            Color("primaryDefaultColor").opacity(0.8)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(height: 200)
                }
                
                // Menu button
                Button(action: {
                    // TODO: Show menu
                }) {
                    Image(systemName: "ellipsis")
                        .foregroundColor(.white)
                        .padding(8)
                        .background(Color.gray.opacity(0.3))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .padding(.top, 8)
                .padding(.trailing, 16)
            }
            .ignoresSafeArea(edges: .top)
            
            // Profile picture and user info section
            VStack(spacing: 12) {
                // Profile picture with online indicator
                ZStack(alignment: .bottomTrailing) {
                    if let profilePicture = profile.profilePicture.url, !profilePicture.isEmpty {
                        CachedAsyncImage(url: profilePicture) { image in
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Color.gray.opacity(0.3)
                        }
                        .frame(width: 100, height: 100)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Color.white, lineWidth: 3))
                    } else {
                        Image(systemName: "person.circle.fill")
                            .resizable()
                            .frame(width: 100, height: 100)
                            .foregroundColor(Color("primaryDefaultColor"))
                            .overlay(Circle().stroke(Color.white, lineWidth: 3))
                    }
                    
                    // Online indicator
                    if profile.accountStatus.isOnline {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 16, height: 16)
                            .overlay(Circle().stroke(Color.white, lineWidth: 2))
                            .offset(x: -2, y: -2)
                    }
                }
                .offset(y: -50)
                
                // Action buttons
                HStack(spacing: 12) {
                    Button(action: {
                        // TODO: Handle follow/unfollow
                    }) {
                        Text("Following")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(Color("primaryDefaultColor"))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Color.gray.opacity(0.1))
                            .cornerRadius(8)
                    }
                    
                    Button(action: {
                        // TODO: Handle message
                    }) {
                        Text("Message")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.gray)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Color.gray.opacity(0.1))
                            .cornerRadius(8)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, -30)
                
                // User name and username
                VStack(spacing: 4) {
                    Text(profile.basicInfo.fullName ?? "User")
                        .font(.system(size: 24, weight: .bold))
                    
                    Text("@\(profile.basicInfo.username)")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                }
                .padding(.top, 8)
            }
        }

    }
    
    @ViewBuilder
    private func newProfileStats(_ profile: ComprehensiveUserProfile) -> some View {
        HStack(spacing: 0) {
            // Posts count
            StatItem(
                title: "POSTS",
                value: "\(profile.socialStatistics?.postsCount ?? viewModel.posts.count)",
                color: Color("primaryDefaultColor")
            )
            
            Divider()
                .frame(height: 40)
            
            // Followers count
            StatItem(
                title: "FOLLOWERS",
                value: "\(profile.socialStatistics?.followersCount ?? 0)",
                color: Color("primaryDefaultColor")
            )
            
            Divider()
                .frame(height: 40)
            
            // Following count
            StatItem(
                title: "FOLLOWING",
                value: "\(profile.socialStatistics?.followingCount ?? 0)",
                color: Color("primaryDefaultColor")
            )
        }
        .padding(.vertical, 16)
        .background(Color.gray.opacity(0.05))
        .cornerRadius(12)
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }
    
    @ViewBuilder
    private func profileTabs(_ profile: ComprehensiveUserProfile) -> some View {
        HStack(spacing: 0) {
            // Posts tab
            Button(action: {
                viewModel.selectedTab = ProfileTab.posts
            }) {
                VStack(spacing: 4) {
                    HStack(spacing: 4) {
                        Image(systemName: "square.grid.2x2")
                        Text("\(viewModel.posts.count)")
                    }
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(viewModel.selectedTab == ProfileTab.posts ? Color("primaryDefaultColor") : .gray)
                    
                    if viewModel.selectedTab == ProfileTab.posts {
                        Rectangle()
                            .fill(Color("primaryDefaultColor"))
                            .frame(height: 2)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            
            // Collections tab
            Button(action: {
                viewModel.selectedTab = ProfileTab.collections
            }) {
                VStack(spacing: 4) {
                    HStack(spacing: 4) {
                        Image(systemName: "folder")
                        Text("\(profile.collectionStatistics.totalCollections)")
                    }
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(viewModel.selectedTab == ProfileTab.collections ? Color("primaryDefaultColor") : .gray)
                    
                    if viewModel.selectedTab == ProfileTab.collections {
                        Rectangle()
                            .fill(Color("primaryDefaultColor"))
                            .frame(height: 2)
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
    }
    
    @ViewBuilder
    private func postsGrid(_ profile: ComprehensiveUserProfile) -> some View {
        if viewModel.selectedTab == ProfileTab.posts {
            if viewModel.isLoadingPosts {
                ProgressView()
                    .padding()
            } else if viewModel.posts.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "photo.on.rectangle")
                        .font(.system(size: 50))
                        .foregroundColor(.gray)
                    Text("No posts yet")
                        .foregroundColor(.gray)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                LazyVGrid(columns: [
                    GridItem(.flexible(), spacing: 2),
                    GridItem(.flexible(), spacing: 2),
                    GridItem(.flexible(), spacing: 2)
                ], spacing: 2) {
                    ForEach(viewModel.posts) { post in
                        PostGridItem(post: post)
                    }
                }
                .padding(.horizontal, 16)
            }
        } else {
            // Collections view
            VStack(spacing: 16) {
                if profile.collectionStatistics.collections.isEmpty {
                    Image(systemName: "folder")
                        .font(.system(size: 50))
                        .foregroundColor(.gray)
                    Text("No collections yet")
                        .foregroundColor(.gray)
                } else {
                    ForEach(profile.collectionStatistics.collections) { collection in
                        CollectionRow(collection: collection)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 40)
        }
    }
    
    
    // MARK: - Old View Components (kept for compatibility)
    
    @ViewBuilder
    private func profileHeader(_ profile: ComprehensiveUserProfile) -> some View {
        VStack(spacing: 16) {
            // Profile Picture
            ZStack {
                if let profilePicture = profile.profilePicture.url, !profilePicture.isEmpty {
                    CachedAsyncImage(url: profilePicture) { image in
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Color.gray.opacity(0.3)
                    }
                    .frame(width: 120, height: 120)
                    .clipShape(Circle())
                } else {
                    Image(systemName: "person.circle.fill")
                        .resizable()
                        .frame(width: 120, height: 120)
                        .foregroundColor(Color("primaryDefaultColor"))
                }
                
                // Edit button overlay
                if viewModel.isEditing {
                    Button(action: {
                        // TODO: Implement image picker
                    }) {
                        Image(systemName: "camera.fill")
                            .foregroundColor(.white)
                            .padding(8)
                            .background(Color("primaryDefaultColor"))
                            .clipShape(Circle())
                    }
                    .offset(x: 40, y: 40)
                }
            }
            
            // User Info
            VStack(spacing: 8) {
                Text(profile.basicInfo.fullName ?? "User")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text("@\(profile.basicInfo.username)")
                    .font(.subheadline)
                    .foregroundColor(Color("textDefaultColor"))
                
                if let bio = profile.basicInfo.bio, !bio.isEmpty {
                    Text(bio)
                        .font(.body)
                        .foregroundColor(Color("textDefaultColor"))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
            }
        }
        .padding()
        .cornerRadius(16)
    }
    
    @ViewBuilder
    private func profileStats(_ profile: ComprehensiveUserProfile) -> some View {
        HStack(spacing: 20) {
            StatCard(
                title: "Photos",
                value: "\(profile.photoStatistics.totalPhotos)",
                icon: "photo.fill"
            )
            
            StatCard(
                title: "Collections",
                value: "\(profile.collectionStatistics.totalCollections)",
                icon: "folder.fill"
            )
            
            StatCard(
                title: "Devices",
                value: "\(profile.trustedDevices.count)",
                icon: "iphone"
            )
        }
    }
    
    @ViewBuilder
    private func profileDetails(_ profile: ComprehensiveUserProfile) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Profile Information")
                .font(.headline)
                .fontWeight(.semibold)
            
            if viewModel.isEditing {
                profileEditForm
            } else {
                profileInfoDisplay(profile)
            }
        }
        .padding()
        .cornerRadius(16)
    }
    
    @ViewBuilder
    private func profileInfoDisplay(_ profile: ComprehensiveUserProfile) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            InfoRow(title: "First Name", value: profile.basicInfo.firstName ?? "Not set")
            InfoRow(title: "Last Name", value: profile.basicInfo.lastName ?? "Not set")
            InfoRow(title: "Date of Birth", value: profile.basicInfo.dateOfBirth ?? "Not set")
            InfoRow(title: "Privacy", value: profile.basicInfo.isPrivate ? "Private" : "Public")
            InfoRow(title: "Email Verified", value: profile.verificationStatus.isEmailVerified ? "Yes" : "No")
            InfoRow(title: "Member Since", value: formatDate(profile.timestamps.dateJoined))
        }
    }
    
    @ViewBuilder
    private var profileEditForm: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("First Name")
                    .font(.subheadline)
                    .fontWeight(.medium)
                TextField("First Name", text: $viewModel.editFirstName)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Last Name")
                    .font(.subheadline)
                    .fontWeight(.medium)
                TextField("Last Name", text: $viewModel.editLastName)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Bio")
                    .font(.subheadline)
                    .fontWeight(.medium)
                TextField("Tell us about yourself", text: $viewModel.editBio, axis: .vertical)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .lineLimit(3...6)
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Date of Birth")
                    .font(.subheadline)
                    .fontWeight(.medium)
                DatePicker("", selection: $viewModel.editDateOfBirth, displayedComponents: .date)
                    .datePickerStyle(CompactDatePickerStyle())
            }
            
            Toggle("Private Profile", isOn: $viewModel.editIsPrivate)
                .font(.subheadline)
        }
    }
    
    @ViewBuilder
    private func trustedDevices(_ profile: ComprehensiveUserProfile) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Trusted Devices")
                .font(.headline)
                .fontWeight(.semibold)
            
            if profile.trustedDevices.devices.isEmpty {
                Text("No trusted devices")
                    .foregroundColor(Color("textDefaultColor"))
                    .italic()
            } else {
                ForEach(profile.trustedDevices.devices, id: \.deviceToken) { device in
                    DeviceRow(device: device) {
                        viewModel.deleteTrustedDevice(device.deviceToken)
                    }
                }
            }
        }
        .padding()
        .cornerRadius(16)
    }
    
    @ViewBuilder
    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.5)
            Text("Loading profile...")
                .foregroundColor(Color("textDefaultColor"))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    @ViewBuilder
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "person.crop.circle.badge.exclamationmark")
                .font(.system(size: 60))
                .foregroundColor(Color("textDefaultColor"))
            
            Text("Profile Not Found")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Unable to load your profile. Please try again.")
                .foregroundColor(Color("textDefaultColor"))
                .multilineTextAlignment(.center)
            
            VStack(spacing: 12) {
                Button("Retry") {
                    viewModel.forceRefreshProfile()
                }
                .buttonStyle(.borderedProminent)
                
                if viewModel.isOfflineMode {
                    Button("Download Profile Picture") {
                        viewModel.forceDownloadProfilePicture()
                    }
                    .buttonStyle(.bordered)
                    .foregroundColor(.blue)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .navigationBarTrailing) {
            if viewModel.isEditing {
                HStack {
                    Button("Cancel") {
                        viewModel.cancelEditing()
                    }
                    
                    Button("Save") {
                        viewModel.saveProfile()
                    }
                    .disabled(!viewModel.hasUnsavedChanges)
                    .fontWeight(.semibold)
                }
            } else {
                Button("Edit") {
                    viewModel.startEditing()
                }
            }
        }
    }
    
    // MARK: - Helper Methods
    
    /// Create a ComprehensiveUserProfile from cached data for display
    private func createProfileFromCache(_ cached: CachedUserProfile) -> ComprehensiveUserProfile {
        print("📱 ProfileView: Creating profile from cache: \(cached.username)")
        
        return ComprehensiveUserProfile(
            userId: cached.id,
            basicInfo: BasicUserInfo(
                username: cached.username,
                email: nil,
                firstName: cached.firstName,
                lastName: cached.lastName,
                fullName: cached.fullName,
                dateOfBirth: nil,
                age: nil,
                bio: nil,
                isPrivate: cached.isPrivate
            ),
            profilePicture: ProfilePicture(
                url: cached.profilePictureURL,
                filename: cached.profilePictureFilename,
                isDefault: cached.isDefaultProfilePicture
            ),
            bannerPicture: nil,
            accountStatus: AccountStatus(
                isActive: cached.isActive,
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
                dateJoined: cached.dateJoined,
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
    }
    
    private func formatDate(_ dateString: String) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss'Z'"
        formatter.timeZone = TimeZone(abbreviation: "UTC")
        
        if let date = formatter.date(from: dateString) {
            let displayFormatter = DateFormatter()
            displayFormatter.dateStyle = .medium
            return displayFormatter.string(from: date)
        }
        
        return dateString
    }
}

// MARK: - Supporting Views

// MARK: - New Supporting Views

struct StatItem: View {
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(color)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
    }
}

struct PostGridItem: View {
    let post: Post
    
    var body: some View {
        NavigationLink(destination: PostDetailView(post: post)) {
            ZStack {
                if let imageUrl = post.coverImageUrl, !imageUrl.isEmpty {
                    CachedAsyncImage(url: imageUrl) { image in
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    } placeholder: {
                        ZStack {
                            Color.gray.opacity(0.3)
                            ProgressView()
                                .scaleEffect(0.8)
                        }
                    }
                    .frame(width: UIScreen.main.bounds.width / 3 - 4, height: UIScreen.main.bounds.width / 3 - 4)
                    .clipped()
                    .cornerRadius(4)
                } else {
                    // Placeholder when no image
                    ZStack {
                        Color.gray.opacity(0.3)
                        Image(systemName: "photo")
                            .foregroundColor(.gray)
                            .font(.title2)
                    }
                    .frame(width: UIScreen.main.bounds.width / 3 - 4, height: UIScreen.main.bounds.width / 3 - 4)
                    .cornerRadius(4)
                }
            }
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct PostDetailView: View {
    let post: Post
    
    var body: some View {
        Text("Post Detail")
            .navigationTitle("Post")
    }
}

struct CollectionRow: View {
    let collection: Collection
    
    var body: some View {
        HStack {
            Image(systemName: "folder.fill")
                .font(.title2)
                .foregroundColor(Color("primaryDefaultColor"))
            
            VStack(alignment: .leading, spacing: 4) {
                Text(collection.name)
                    .font(.headline)
                Text("\(collection.photoCount) photos")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            Spacer()
        }
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(8)
        .padding(.horizontal, 16)
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.accentColor)
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

struct InfoRow: View {
    let title: String
    let value: String
    
    var body: some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .frame(width: 100, alignment: .leading)
            
            Text(value)
                .font(.subheadline)
                .fontWeight(.medium)
            
            Spacer()
        }
    }
}

struct DeviceRow: View {
    let device: TrustedDevice
    let onDelete: () -> Void
    
    var body: some View {
        HStack {
            // Device icon
            Image(systemName: deviceIcon(for: device.deviceType))
                .font(.title2)
                .foregroundColor(.accentColor)
                .frame(width: 30)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(device.deviceType)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Text(device.deviceFamily)
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                if let location = device.location {
                    let locationText = formatLocation(location)
                    Text(locationText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else {
                    Text("Unknown location")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            Button(action: onDelete) {
                Image(systemName: "trash")
                    .foregroundColor(.red)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(8)
    }
    
    // MARK: - Helper Methods
    
    private func formatLocation(_ location: DeviceLocation) -> String {
        var parts: [String] = []
        
        // Extraire les valeurs non-nil et non-vides
        if let city = location.city, !city.isEmpty {
            parts.append(city)
        }
        
        if let region = location.region, !region.isEmpty {
            parts.append(region)
        }
        
        if let country = location.country, !country.isEmpty {
            parts.append(country)
        }
        
        // Retourner "Unknown location" si aucune information valide
        if parts.isEmpty {
            return "Unknown location"
        }
        
        // Joindre les parties avec des virgules
        return parts.joined(separator: ", ")
    }
    
    private func deviceIcon(for deviceType: String) -> String {
        let lowercasedType = deviceType.lowercased()
        
        switch lowercasedType {
        case "iphone", "mobile", "smartphone":
            return "iphone"
        case "ipad", "tablet":
            return "ipad"
        case "mac", "macbook", "imac", "macbook pro", "macbook air":
            return "laptopcomputer"
        case "windows", "pc", "desktop", "computer":
            return "desktopcomputer"
        case "linux", "ubuntu", "debian":
            return "terminal"
        case "android":
            return "smartphone"
        case "web", "browser":
            return "globe"
        default:
            return "desktopcomputer"
        }
    }
}

// MARK: - Preview

#Preview("Sample Profile") {
    ProfileView()
        .environmentObject(ProfileViewModel())
}

#Preview("Empty Profile") {
    ProfileView()
        .environmentObject(ProfileViewModel())
}

#Preview("Loading State") {
    ProfileView()
        .environmentObject(ProfileViewModel())
}

#Preview("Error State") {
    ProfileView()
        .environmentObject(ProfileViewModel())
}

#Preview("Profile with Data") {
    ProfileView()
        .environmentObject(ProfileViewModel())
}

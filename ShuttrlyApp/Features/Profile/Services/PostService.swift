//
//  PostService.swift
//  ShuttrlyApp
//
//  Created by Jules Antoine on 28/08/2025.
//

import Foundation
import Combine

// MARK: - Post Service
// Handles API calls related to posts

class PostService: ObservableObject {
    
    // MARK: - Properties
    
    private let networkManager = NetworkManager.shared
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Post Methods
    
    /// Fetch posts for a specific user
    func fetchUserPosts(username: String, page: Int = 1, pageSize: Int = 20) -> AnyPublisher<PostListResponse, NetworkError> {
        let endpoint = "/posts/user/\(username)/?page=\(page)&page_size=\(pageSize)"
        return networkManager.performRequest(
            endpoint: endpoint,
            responseType: PostListResponse.self
        )
    }
    
    /// Fetch current user's posts
    func fetchMyPosts(page: Int = 1, pageSize: Int = 20) -> AnyPublisher<PostListResponse, NetworkError> {
        // For now, we'll need to get the username from the profile
        // This is a placeholder - you may need to adjust based on your API
        return networkManager.performRequest(
            endpoint: "/posts/?page=\(page)&page_size=\(pageSize)",
            responseType: PostListResponse.self
        )
    }
}


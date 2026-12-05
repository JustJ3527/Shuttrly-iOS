//
//  Post.swift
//  ShuttrlyApp
//
//  Created by Jules Antoine on 28/08/2025.
//

import Foundation

// MARK: - Post Model
// Represents a social post from the API

struct Post: Codable, Identifiable {
    let id: Int
    let author: PostAuthor
    let title: String?
    let description: String?
    let tags: String?
    let postType: String
    let coverImageUrl: String?
    let visibility: String
    let isFeatured: Bool
    let likesCount: Int
    let commentsCount: Int
    let viewsCount: Int
    let sharesCount: Int
    let savesCount: Int
    let createdAt: String
    let updatedAt: String
    let publishedAt: String
    
    enum CodingKeys: String, CodingKey {
        case id
        case author
        case title
        case description
        case tags
        case postType = "post_type"
        case coverImageUrl = "cover_image_url"
        case visibility
        case isFeatured = "is_featured"
        case likesCount = "likes_count"
        case commentsCount = "comments_count"
        case viewsCount = "views_count"
        case sharesCount = "shares_count"
        case savesCount = "saves_count"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case publishedAt = "published_at"
    }
}

struct PostAuthor: Codable {
    let id: Int
    let username: String
    let profilePicture: String?
    
    enum CodingKeys: String, CodingKey {
        case id
        case username
        case profilePicture = "profile_picture"
    }
}

// MARK: - Post List Response

struct PostListResponse: Codable {
    let count: Int
    let next: String?
    let previous: String?
    let results: [Post]
}


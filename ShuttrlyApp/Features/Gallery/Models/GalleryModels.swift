//
//  GalleryModels.swift
//  ShuttrlyApp
//
//  Created by Jules Antoine on 28/08/2025.
//

import Foundation

// MARK: - Gallery Models
// This file provides all necessary model definitions for the Gallery feature

// MARK: - Photo Model
// Represents a single photo from the API

struct Photo: Codable, Identifiable, Hashable {
    let id: Int
    let title: String
    let thumbnailURL: String?
    let dominantColors: [String]
    let width: Int?
    let height: Int?
    let cameraMake: String?
    let cameraModel: String?
    let createdAt: String
    
    // MARK: - Coding Keys
    // Maps API field names to Swift property names
    
    enum CodingKeys: String, CodingKey {
        case id
        case title
        case thumbnailURL = "thumbnail_url"
        case dominantColors = "dominant_colors"
        case width
        case height
        case cameraMake = "camera_make"
        case cameraModel = "camera_model"
        case createdAt = "created_at"
    }
    
    // MARK: - Computed Properties
    
    /// Returns the aspect ratio of the photo
    var aspectRatio: Double {
        guard let width = width, let height = height, height > 0 else {
            return 1.0 // Default square aspect ratio
        }
        return Double(width) / Double(height)
    }
    
    /// Returns true if the photo is in landscape orientation
    var isLandscape: Bool {
        return aspectRatio > 1.0
    }
    
    /// Returns true if the photo is in portrait orientation
    var isPortrait: Bool {
        return aspectRatio < 1.0
    }
    
    /// Returns true if the photo is square
    var isSquare: Bool {
        return abs(aspectRatio - 1.0) < 0.1
    }
    
    /// Returns a formatted date string
    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSSSS'Z'"
        
        if let date = formatter.date(from: createdAt) {
            let displayFormatter = DateFormatter()
            displayFormatter.dateStyle = .medium
            displayFormatter.timeStyle = .short
            return displayFormatter.string(from: date)
        }
        
        return createdAt
    }
    
    /// Returns the primary dominant color for UI theming
    var primaryColor: String? {
        return dominantColors.first
    }
}

// MARK: - Photo List Response
// Represents the API response for photo lists

struct PhotoListResponse: Codable {
    let count: Int
    let next: String?
    let previous: String?
    let results: [Photo]
    
    enum CodingKeys: String, CodingKey {
        case count
        case next
        case previous
        case results
    }
}

// MARK: - Photo Detail Response
// Represents detailed photo information from the API

struct PhotoDetail: Codable, Identifiable {
    let id: Int
    let title: String
    let description: String?
    let tags: String?
    let thumbnailURL: String?
    let originalURL: String?
    let fileSize: Int?
    let fileExtension: String?
    let isRaw: Bool?
    let width: Int?
    let height: Int?
    let dominantColors: [String]
    let cameraMake: String?
    let cameraModel: String?
    let lensMake: String?
    let lensModel: String?
    let focalLength: String?
    let focalLength35mm: Int?
    let shutterSpeed: String?
    let aperture: String?
    let iso: Int?
    let exposureMode: String?
    let whiteBalance: String?
    let flash: String?
    let createdAt: String
    let updatedAt: String
    let latitude: Double?
    let longitude: Double?
    let dateTaken: String?
    
    enum CodingKeys: String, CodingKey {
        case id
        case title
        case description
        case tags
        case thumbnailURL = "thumbnail_url"
        case originalURL = "original_url"
        case fileSize = "file_size"
        case fileExtension = "file_extension"
        case isRaw = "is_raw"
        case width
        case height
        case dominantColors = "dominant_colors"
        case cameraMake = "camera_make"
        case cameraModel = "camera_model"
        case lensMake = "lens_make"
        case lensModel = "lens_model"
        case focalLength = "focal_length"
        case focalLength35mm = "focal_length_35mm"
        case shutterSpeed = "shutter_speed"
        case aperture
        case iso
        case exposureMode = "exposure_mode"
        case whiteBalance = "white_balance"
        case flash
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case latitude
        case longitude
        case dateTaken = "date_taken"
    }
    
    // MARK: - Computed Properties
    
    /// Returns the aspect ratio of the photo
    var aspectRatio: Double {
        guard let width = width, let height = height, height > 0 else {
            return 1.0
        }
        return Double(width) / Double(height)
    }
    
    /// Returns true if the photo has location data
    var hasLocation: Bool {
        return latitude != nil && longitude != nil
    }
    
    /// Returns formatted file size
    var formattedFileSize: String {
        guard let fileSize = fileSize else { return "Unknown size" }
        
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(fileSize))
    }
    
    /// Returns camera information as a single string
    var cameraInfo: String {
        var components: [String] = []
        
        if let make = cameraMake, !make.isEmpty {
            components.append(make)
        }
        if let model = cameraModel, !model.isEmpty {
            components.append(model)
        }
        
        return components.joined(separator: " ")
    }
    
    /// Returns lens information as a single string
    var lensInfo: String {
        var components: [String] = []
        
        if let make = lensMake, !make.isEmpty {
            components.append(make)
        }
        if let model = lensModel, !model.isEmpty {
            components.append(model)
        }
        
        return components.joined(separator: " ")
    }
    
    /// Returns exposure settings as a formatted string
    var exposureInfo: String {
        var components: [String] = []
        
        if let aperture = aperture, !aperture.isEmpty {
            components.append("f/\(aperture)")
        }
        if let shutterSpeed = shutterSpeed, !shutterSpeed.isEmpty {
            components.append("\(shutterSpeed)s")
        }
        if let iso = iso {
            components.append("ISO \(iso)")
        }
        
        return components.joined(separator: " • ")
    }
    
    /// Returns tags as an array
    var tagsArray: [String] {
        guard let tags = tags, !tags.isEmpty else { return [] }
        return tags.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespaces) }
    }
}

// MARK: - Photo Stats Response
// Represents photo statistics from the API

struct PhotoStats: Codable {
    let totalPhotos: Int
    let rawPhotos: Int
    let jpegPhotos: Int
    let cameraMakes: [CameraMake]
    let cameraModels: [CameraModel]
    let photosThisWeek: Int
    let photosThisMonth: Int
    let totalSizeBytes: Int
    let averageSizeBytes: Int
    let totalSizeMB: Double
    let averageSizeMB: Double
    
    enum CodingKeys: String, CodingKey {
        case totalPhotos = "total_photos"
        case rawPhotos = "raw_photos"
        case jpegPhotos = "jpeg_photos"
        case cameraMakes = "camera_makes"
        case cameraModels = "camera_models"
        case photosThisWeek = "photos_this_week"
        case photosThisMonth = "photos_this_month"
        case totalSizeBytes = "total_size_bytes"
        case averageSizeBytes = "average_size_bytes"
        case totalSizeMB = "total_size_mb"
        case averageSizeMB = "average_size_mb"
    }
    
    // MARK: - Computed Properties
    
    /// Returns camera makes as simple string array
    var cameraMakeNames: [String] {
        return cameraMakes.map { $0.cameraMake }
    }
    
    /// Returns camera models as simple string array
    var cameraModelNames: [String] {
        return cameraModels.map { $0.cameraModel }
    }
}

struct CameraMake: Codable {
    let cameraMake: String
    let count: Int
    
    enum CodingKeys: String, CodingKey {
        case cameraMake = "camera_make"
        case count
    }
}

struct CameraModel: Codable {
    let cameraModel: String
    let count: Int
    
    enum CodingKeys: String, CodingKey {
        case cameraModel = "camera_model"
        case count
    }
}

// MARK: - Tags Response

struct TagsResponse: Codable {
    let tags: [String]
    let count: Int
}

// MARK: - Sort Option Enum

enum SortOption: String, CaseIterable {
    case dateTakenDesc = "date_taken_desc"
    case dateTakenAsc = "date_taken_asc"
    case dateDesc = "date_desc"
    case dateAsc = "date_asc"
    
    var displayName: String {
        switch self {
        case .dateTakenDesc:
            return "Date Taken (Newest)"
        case .dateTakenAsc:
            return "Date Taken (Oldest)"
        case .dateDesc:
            return "Upload Date (Newest)"
        case .dateAsc:
            return "Upload Date (Oldest)"
        }
    }
}

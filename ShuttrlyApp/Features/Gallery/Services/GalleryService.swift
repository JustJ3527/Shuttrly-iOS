//
//  GalleryService.swift
//  ShuttrlyApp
//
//  Created by Jules Antoine on 28/08/2025.
//

import Foundation
import Combine

// MARK: - Gallery Service
// Handles all API calls related to photo gallery functionality

class GalleryService: ObservableObject {
    
    // MARK: - Properties
    
    private let networkManager = NetworkManager.shared
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Photo List Methods
    
    /// Fetch paginated photo list
    func fetchPhotos(page: Int = 1, pageSize: Int = 20) -> AnyPublisher<PhotoListResponse, NetworkError> {
        let endpoint = "\(AppConstants.API.Endpoints.photosList)?page=\(page)&page_size=\(pageSize)"
        return networkManager.performRequest(
            endpoint: endpoint,
            responseType: PhotoListResponse.self
        )
    }
    
    /// Fetch all photos without pagination
    func fetchAllPhotos() -> AnyPublisher<PhotoListResponse, NetworkError> {
        return networkManager.performRequest(
            endpoint: AppConstants.API.Endpoints.photosListAll,
            responseType: PhotoListResponse.self
        )
    }
    
    /// Fetch gallery with filters
    func fetchGallery(
        tags: String? = nil,
        cameraMake: String? = nil,
        cameraModel: String? = nil,
        dateFrom: String? = nil,
        dateTo: String? = nil,
        sortBy: String = "date_desc",
        page: Int = 1,
        pageSize: Int = 20
    ) -> AnyPublisher<PhotoListResponse, NetworkError> {
        
        var queryItems: [URLQueryItem] = []
        
        if let tags = tags, !tags.isEmpty {
            queryItems.append(URLQueryItem(name: "tags", value: tags))
        }
        if let cameraMake = cameraMake, !cameraMake.isEmpty {
            queryItems.append(URLQueryItem(name: "camera_make", value: cameraMake))
        }
        if let cameraModel = cameraModel, !cameraModel.isEmpty {
            queryItems.append(URLQueryItem(name: "camera_model", value: cameraModel))
        }
        if let dateFrom = dateFrom, !dateFrom.isEmpty {
            queryItems.append(URLQueryItem(name: "date_from", value: dateFrom))
        }
        if let dateTo = dateTo, !dateTo.isEmpty {
            queryItems.append(URLQueryItem(name: "date_to", value: dateTo))
        }
        
        queryItems.append(URLQueryItem(name: "sort_by", value: sortBy))
        queryItems.append(URLQueryItem(name: "page", value: String(page)))
        queryItems.append(URLQueryItem(name: "page_size", value: String(pageSize)))
        
        var components = URLComponents(string: "\(AppConstants.API.baseURL)\(AppConstants.API.Endpoints.gallery)")
        components?.queryItems = queryItems
        
        guard let url = components?.url else {
            return Fail(error: NetworkError.invalidURL).eraseToAnyPublisher()
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Add authorization header
        if let token = getStoredAccessToken() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        
        return networkManager.performCustomRequest(request)
            .decode(type: PhotoListResponse.self, decoder: JSONDecoder())
            .mapError { error in
                if let networkError = error as? NetworkError {
                    return networkError
                }
                return NetworkError.decodingError(error)
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Photo Detail Methods
    
    /// Fetch basic photo details
    func fetchPhotoDetail(photoId: Int) -> AnyPublisher<PhotoDetail, NetworkError> {
        let endpoint = "\(AppConstants.API.Endpoints.photoDetail)\(photoId)/"
        return networkManager.performRequest(
            endpoint: endpoint,
            responseType: PhotoDetail.self
        )
    }
    
    /// Fetch comprehensive photo details
    func fetchPhotoDetailFull(photoId: Int) -> AnyPublisher<[String: Any], NetworkError> {
        let endpoint = "\(AppConstants.API.Endpoints.photoDetailFull)\(photoId)/full/"
        
        return networkManager.performCustomRequest(
            createRequest(endpoint: endpoint, method: .GET)
        )
        .tryMap { data in
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                throw NetworkError.decodingError(NSError(domain: "JSONError", code: 0, userInfo: [NSLocalizedDescriptionKey: "Failed to parse JSON"]))
            }
            return json
        }
        .mapError { error in
            if let networkError = error as? NetworkError {
                return networkError
            }
            return NetworkError.decodingError(error)
        }
        .eraseToAnyPublisher()
    }
    
    // MARK: - Search Methods
    
    /// Search photos with query and filters
    func searchPhotos(
        query: String? = nil,
        tags: String? = nil,
        page: Int = 1,
        pageSize: Int = 20
    ) -> AnyPublisher<PhotoListResponse, NetworkError> {
        
        var queryItems: [URLQueryItem] = []
        
        if let query = query, !query.isEmpty {
            queryItems.append(URLQueryItem(name: "query", value: query))
        }
        if let tags = tags, !tags.isEmpty {
            queryItems.append(URLQueryItem(name: "tags", value: tags))
        }
        
        queryItems.append(URLQueryItem(name: "page", value: String(page)))
        queryItems.append(URLQueryItem(name: "page_size", value: String(pageSize)))
        
        var components = URLComponents(string: "\(AppConstants.API.baseURL)\(AppConstants.API.Endpoints.photoSearch)")
        components?.queryItems = queryItems
        
        guard let url = components?.url else {
            return Fail(error: NetworkError.invalidURL).eraseToAnyPublisher()
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Add authorization header
        if let token = getStoredAccessToken() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        
        return networkManager.performCustomRequest(request)
            .decode(type: PhotoListResponse.self, decoder: JSONDecoder())
            .mapError { error in
                if let networkError = error as? NetworkError {
                    return networkError
                }
                return NetworkError.decodingError(error)
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Stats Methods
    
    /// Fetch photo statistics
    func fetchPhotoStats() -> AnyPublisher<PhotoStats, NetworkError> {
        return networkManager.performRequest(
            endpoint: AppConstants.API.Endpoints.photoStats,
            responseType: PhotoStats.self
        )
    }
    
    /// Fetch available tags
    func fetchTags() -> AnyPublisher<TagsResponse, NetworkError> {
        return networkManager.performRequest(
            endpoint: AppConstants.API.Endpoints.tagsList,
            responseType: TagsResponse.self
        )
    }
    
    // MARK: - Photo Management Methods
    
    /// Delete a photo
    func deletePhoto(photoId: Int) -> AnyPublisher<Void, NetworkError> {
        let endpoint = "\(AppConstants.API.Endpoints.photoDelete)\(photoId)/delete/"
        
        return networkManager.performCustomRequest(
            createRequest(endpoint: endpoint, method: .DELETE)
        )
        .map { _ in () }
        .mapError { error in
            if let networkError = error as? NetworkError {
                return networkError
            }
            return NetworkError.decodingError(error)
        }
        .eraseToAnyPublisher()
    }
    
    // MARK: - Helper Methods
    
    private func createRequest(endpoint: String, method: HTTPMethod) -> URLRequest {
        guard let url = URL(string: "\(AppConstants.API.baseURL)\(endpoint)") else {
            fatalError("Invalid URL: \(AppConstants.API.baseURL)\(endpoint)")
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Add authorization header
        if let token = getStoredAccessToken() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        
        return request
    }
    
    private func getStoredAccessToken() -> String? {
        return UserDefaults.standard.string(forKey: AppConstants.StorageKeys.accessToken)
    }
}

// MARK: - Supporting Types
// TagsResponse is defined in GalleryModels.swift

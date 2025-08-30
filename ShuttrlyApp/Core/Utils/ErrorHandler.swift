//
//  ErrorHandler.swift
//  ShuttrlyApp
//
//  Created by Jules Antoine on 28/08/2025.
//

import Foundation

// MARK: - Error Handler
// Centralized error handling that translates Django API errors into user-friendly messages

class ErrorHandler {
    
    // MARK: - Singleton
    
    static let shared = ErrorHandler()
    
    private init() {}
    
    // MARK: - Public Methods
    
    /// Convert NetworkError to user-friendly error information
    func handleNetworkError(_ error: NetworkError) -> UserFriendlyError {
        switch error {
        case .apiError(let errorData):
            return parseDjangoAPIError(errorData)
        case .unauthorized:
            return UserFriendlyError(
                message: "Your session has expired. Please log in again.",
                type: .session,
                severity: .critical,
                shouldRetry: false
            )
        case .forbidden:
            return UserFriendlyError(
                message: "You don't have permission to perform this action.",
                type: .server,
                severity: .high,
                shouldRetry: false
            )
        case .notFound:
            return UserFriendlyError(
                message: "The requested resource was not found.",
                type: .server,
                severity: .medium,
                shouldRetry: false
            )
        case .validationError:
            return UserFriendlyError(
                message: "Please check your input and try again.",
                type: .validation,
                severity: .low,
                shouldRetry: true
            )
        case .serverError:
            return UserFriendlyError(
                message: "A server error occurred. Please try again later.",
                type: .server,
                severity: .high,
                shouldRetry: true
            )
        case .httpError(let code):
            return UserFriendlyError(
                message: "Server error (HTTP \(code)). Please try again later.",
                type: .server,
                severity: .high,
                shouldRetry: true
            )
        case .encodingError:
            return UserFriendlyError(
                message: "There was a problem preparing your request. Please try again.",
                type: .validation,
                severity: .medium,
                shouldRetry: true
            )
        case .decodingError:
            return UserFriendlyError(
                message: "There was a problem processing the server response. Please try again.",
                type: .server,
                severity: .medium,
                shouldRetry: true
            )
        case .invalidURL:
            return UserFriendlyError(
                message: "Invalid request URL. Please check your connection and try again.",
                type: .network,
                severity: .critical,
                shouldRetry: false
            )
        case .invalidResponse:
            return UserFriendlyError(
                message: "Invalid response from server. Please try again later.",
                type: .server,
                severity: .high,
                shouldRetry: true
            )
        }
    }
    
    // MARK: - Private Methods
    
    /// Parse Django API error response and convert to user-friendly error
    private func parseDjangoAPIError(_ errorData: [String: Any]) -> UserFriendlyError {
        print("🔍 Parsing Django API error: \(errorData)")
        
        // Extract error information
        guard let error = errorData["error"] as? [String: Any] else {
            return UserFriendlyError(
                message: "An unexpected error occurred. Please try again.",
                type: .server,
                severity: .high,
                shouldRetry: true
            )
        }
        
        let errorCode = error["code"] as? String ?? "UNKNOWN"
        let errorMessage = error["message"] as? String ?? "An error occurred"
        let errorType = error["type"] as? String ?? "authentication_error"
        
        print("   Code: \(errorCode)")
        print("   Message: \(errorMessage)")
        print("   Type: \(errorType)")
        
        // Map Django error codes to user-friendly messages and types
        let mappedError = mapDjangoErrorCode(errorCode, originalMessage: errorMessage)
        
        return UserFriendlyError(
            message: mappedError.message,
            type: mappedError.type,
            severity: mappedError.severity,
            shouldRetry: mappedError.shouldRetry,
            originalErrorCode: errorCode
        )
    }
    
    /// Map Django error codes to user-friendly information using centralized constants
    private func mapDjangoErrorCode(_ code: String, originalMessage: String) -> (message: String, type: AuthErrorConstants.ErrorType, severity: AuthErrorConstants.ErrorSeverity, shouldRetry: Bool) {
        
        // Use centralized error information from AuthErrorConstants
        let swiftCode = AuthErrorConstants.swiftCode(for: code)
        let errorInfo = AuthErrorConstants.errorInfo(for: swiftCode)
        
        // If we have a valid error code, use the centralized info
        if swiftCode != code {
            return errorInfo
        }
        
        // For unknown error codes, use original message and default values
        let message = originalMessage.isEmpty ? "An unexpected error occurred. Please try again." : originalMessage
        return (
            message: message,
            type: .server,
            severity: .high,
            shouldRetry: true
        )
    }
}

// MARK: - User-Friendly Error Model

struct UserFriendlyError {
    let message: String
    let type: AuthErrorConstants.ErrorType
    let severity: AuthErrorConstants.ErrorSeverity
    let shouldRetry: Bool
    let originalErrorCode: String?
    
    init(message: String, type: AuthErrorConstants.ErrorType, severity: AuthErrorConstants.ErrorSeverity, shouldRetry: Bool, originalErrorCode: String? = nil) {
        self.message = message
        self.type = type
        self.severity = severity
        self.shouldRetry = shouldRetry
        self.originalErrorCode = originalErrorCode
    }
}

//
//  SimpleErrorView.swift
//  ShuttrlyApp
//
//  Created by Jules Antoine on 28/08/2025.
//

import SwiftUI

// MARK: - Simple Error View
// Lightweight error display component for basic error messages

struct SimpleErrorView: View {
    
    // MARK: - Properties
    
    let message: String
    let errorType: AuthErrorConstants.ErrorType?
    let onDismiss: (() -> Void)?
    
    // Animation properties
    @State private var isVisible: Bool = false
    @State private var offset: CGFloat = -200
    
    // MARK: - Initialization
    
    init(message: String, errorType: AuthErrorConstants.ErrorType? = nil, onDismiss: (() -> Void)? = nil) {
        self.message = message
        self.errorType = errorType
        self.onDismiss = onDismiss
    }
    
    // MARK: - Body
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                // Error icon
                Image(systemName: iconName)
                    .font(.subheadline)
                    .foregroundColor(Color(colorName))
                
                // Error title based on type
                if let errorType = errorType {
                    Text(errorTypeTitle)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(Color(colorName))
                }
                
                Spacer()
                
                // Dismiss button if provided
                if let onDismiss = onDismiss {
                    Button(action: onDismiss) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            
            // Error message (full width for better readability)
            Text(message)
                .font(.subheadline)
                .foregroundColor(.primary)
                .multilineTextAlignment(.leading)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(colorName).opacity(0.1))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color(colorName).opacity(0.3), lineWidth: 1)
        )
        .offset(y: offset)
        .opacity(isVisible ? 1 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8, blendDuration: 0)) {
                offset = 0
                isVisible = true
            }
        }
        .onDisappear {
            withAnimation(.easeInOut(duration: 0.3)) {
                offset = -200
                isVisible = false
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8, blendDuration: 0)) {
                offset = 0
                isVisible = true
            }
        }
        .onDisappear {
            withAnimation(.easeInOut(duration: 0.3)) {
                offset = -200
                isVisible = false
            }
        }
    }
    
    // MARK: - Computed Properties
    
    /// Icon name based on error type
    private var iconName: String {
        guard let errorType = errorType else {
            return "exclamationmark.triangle"
        }
        
        switch errorType {
        case .login:
            return "exclamationmark.triangle"
        case .registration:
            return "person.badge.plus"
        case .twoFA:
            return "lock.shield"
        case .validation:
            return "checkmark.circle"
        case .network:
            return "wifi.slash"
        case .server:
            return "server.rack"
        case .session:
            return "clock.arrow.circlepath"
        }
    }
    
    /// Color name based on error type
    private var colorName: String {
        guard let errorType = errorType else {
            return "warningBackgroundColor"
        }
        
        let severity = AuthErrorConstants.ErrorSeverity(from: errorType)
        
        switch severity {
        case .low:
            return "primaryDefaultColor"
        case .medium:
            return "primaryDefaultColor"
        case .high:
            return "warningBackgroundColor"
        case .critical:
            return "warningBackgroundColor"
        }
    }
    
    /// Error type title for better UX
    private var errorTypeTitle: String {
        guard let errorType = errorType else {
            return "Error"
        }
        
        switch errorType {
        case .login:
            return "Login Error"
        case .registration:
            return "Registration Error"
        case .twoFA:
            return "Two-Factor Authentication"
        case .validation:
            return "Validation Error"
        case .network:
            return "Network Error"
        case .server:
            return "Server Error"
        case .session:
            return "Session Error"
        }
    }
}

// MARK: - Preview

#Preview {
    VStack(spacing: 16) {
        SimpleErrorView(
            message: "Invalid email or password",
            errorType: .login,
            onDismiss: { print("Dismissed") }
        )
        
        SimpleErrorView(
            message: "Username is already taken",
            errorType: .registration
        )
        
        SimpleErrorView(
            message: "Network connection error",
            errorType: .network
        )
        
        SimpleErrorView(
            message: "Generic error message"
        )
    }
    .padding()
    .background(Color("BackgroundColor"))
}

//
//  AnimatedErrorNotification.swift
//  ShuttrlyApp
//
//  Created by Jules Antoine on 28/08/2025.
//

import SwiftUI

// MARK: - Animated Error Notification
// Beautiful animated notification that slides down from the top

struct AnimatedErrorNotification: View {
    
    // MARK: - Properties
    
    let message: String
    let errorType: AuthErrorConstants.ErrorType?
    let onDismiss: (() -> Void)?
    
    // Animation properties - simplified
    @State private var offset: CGFloat = -300
    
    // Auto-dismiss timer
    @State private var autoDismissTimer: Timer?
    
    // MARK: - Initialization
    
    init(message: String, errorType: AuthErrorConstants.ErrorType? = nil, onDismiss: (() -> Void)? = nil) {
        self.message = message
        self.errorType = errorType
        self.onDismiss = onDismiss
    }
    
    // MARK: - Body
    
    var body: some View {
        VStack(spacing: 0) {
            // Main notification content
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    // Error icon
                    Image(systemName: iconName)
                        .font(.subheadline)
                        .foregroundColor(Color(colorName)) // Use error type color to match border and title
                    
                    // Error title
                    if let errorType = errorType {
                        Text(errorTypeTitle)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(Color(colorName)) // Use error type color to match border
                    }
                    
                    Spacer()
                    
                    // Dismiss button
                    if let onDismiss = onDismiss {
                        Button(action: {
                            dismissWithAnimation()
                        }) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.subheadline)
                                .foregroundColor(.primary) // Changed for better visibility on blur
                        }
                        .buttonStyle(PlainButtonStyle())

                    }
                }
                
                // Error message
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
                    .fill(Color(colorName).opacity(0.15)) // Base color with transparency
            )
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(.ultraThinMaterial) // Blur effect on top
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color(colorName).opacity(0.5), lineWidth: 1.5)
            )

        }
        .offset(y: offset)
        .onAppear {
            startAppearAnimation()
            startAutoDismissTimer()
        }
        .onDisappear {
            stopAutoDismissTimer()
        }
    }
    
    // MARK: - Animation Methods
    
    private func startAppearAnimation() {
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8, blendDuration: 0)) {
            offset = 0
        }
    }
    
    private func dismissWithAnimation() {
        withAnimation(.easeInOut(duration: 0.3)) {
            offset = -300
        }
        
        // Call onDismiss after animation
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            onDismiss?()
        }
    }
    
    private func startAutoDismissTimer() {
        // Auto-dismiss after 15 seconds if no manual dismiss (increased from 5 seconds)
        autoDismissTimer = Timer.scheduledTimer(withTimeInterval: 15.0, repeats: false) { _ in
            dismissWithAnimation()
        }
    }
    
    private func stopAutoDismissTimer() {
        autoDismissTimer?.invalidate()
        autoDismissTimer = nil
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
            return "warningBackgroundColor"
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
    VStack(spacing: 20) {
        // Test different error types to verify colors
        AnimatedErrorNotification(
            message: "No account found with this email/username. Please check your input or create a new account.",
            errorType: .login,
            onDismiss: { print("Dismissed") }
        )
        
        AnimatedErrorNotification(
            message: "Incorrect email/username or password. Please check your credentials and try again.",
            errorType: .login
        )
        
        AnimatedErrorNotification(
            message: "This username is already taken. Please choose a different username.",
            errorType: .registration
        )
        
        // Test validation error (should be blue)
        AnimatedErrorNotification(
            message: "Username must be 3-30 characters long and can only contain letters, numbers, and underscores.",
            errorType: .validation
        )
    }
    .padding()
    .background(Color("BackgroundColor"))
}

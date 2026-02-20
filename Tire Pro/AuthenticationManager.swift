//
//  AuthenticationManager.swift
//  Tire Pro
//
//  Created by Parminder Singh Sekhon on 2026-02-19.
//

import SwiftUI
import Combine
import LocalAuthentication

@MainActor
final class AuthenticationManager: ObservableObject {
    @Published var isAuthenticated = false
    @Published var authenticationError: String?
    
    // Settings stored in UserDefaults
    @AppStorage("requireAuthForCost") var requireAuthForCost = false
    @AppStorage("useBiometrics") var useBiometrics = true
    @AppStorage("userPIN") private var storedPIN: String = ""
    
    // Check if biometrics are available
    var biometricsAvailable: Bool {
        let context = LAContext()
        var error: NSError?
        return context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    }
    
    // Get biometric type name (Face ID or Touch ID)
    var biometricType: String {
        let context = LAContext()
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil) else {
            return "Biometrics"
        }
        
        switch context.biometryType {
        case .faceID:
            return "Face ID"
        case .touchID:
            return "Touch ID"
        case .opticID:
            return "Optic ID"
        default:
            return "Biometrics"
        }
    }
    
    // Check if PIN is set
    var hasPIN: Bool {
        !storedPIN.isEmpty
    }
    
    // Set or update PIN
    func setPIN(_ pin: String) {
        storedPIN = pin
    }
    
    // Clear PIN
    func clearPIN() {
        storedPIN = ""
    }
    
    // Verify PIN
    func verifyPIN(_ pin: String) -> Bool {
        return pin == storedPIN
    }
    
    // Authenticate with biometrics
    func authenticateWithBiometrics() async -> Bool {
        let context = LAContext()
        context.localizedCancelTitle = "Use PIN"
        
        do {
            let success = try await context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: "Authenticate to view cost information"
            )
            
            if success {
                isAuthenticated = true
                authenticationError = nil
            }
            return success
            
        } catch let error as LAError {
            authenticationError = handleLAError(error)
            return false
        } catch {
            authenticationError = "Authentication failed"
            return false
        }
    }
    
    // Authenticate with PIN
    func authenticateWithPIN(_ pin: String) -> Bool {
        let success = verifyPIN(pin)
        if success {
            isAuthenticated = true
            authenticationError = nil
        } else {
            authenticationError = "Incorrect PIN"
        }
        return success
    }
    
    // Main authentication method
    func authenticate() async -> Bool {
        // If authentication is not required, grant access
        guard requireAuthForCost else {
            isAuthenticated = true
            return true
        }
        
        // Try biometrics first if enabled and available
        if useBiometrics && biometricsAvailable {
            return await authenticateWithBiometrics()
        }
        
        // Otherwise, will need to show PIN entry
        return false
    }
    
    // Sign out
    func signOut() {
        isAuthenticated = false
    }
    
    // Handle LocalAuthentication errors
    private func handleLAError(_ error: LAError) -> String {
        switch error.code {
        case .authenticationFailed:
            return "Authentication failed. Please try again."
        case .userCancel:
            return "Authentication was cancelled."
        case .userFallback:
            return "Fallback authentication selected."
        case .biometryNotAvailable:
            return "\(biometricType) is not available."
        case .biometryNotEnrolled:
            return "\(biometricType) is not set up."
        case .biometryLockout:
            return "\(biometricType) is locked. Please use your device passcode."
        default:
            return "Authentication error: \(error.localizedDescription)"
        }
    }
}

//
//  CostVisibility.swift
//  Tire shop App new app
//
//  Created by Parminder Singh Sekhon on 2026-02-18.
//

import SwiftUI
import Combine

@MainActor
final class CostVisibility: ObservableObject {
    @Published var showCost: Bool = false
    @Published var showPINEntry: Bool = false
    
    private var authManager: AuthenticationManager?
    
    func setAuthManager(_ manager: AuthenticationManager) {
        self.authManager = manager
    }
    
    func toggle() async {
        guard let authManager = authManager else {
            showCost.toggle()
            return
        }
        
        // If turning OFF, just hide it
        if showCost {
            showCost = false
            // Sign out so authentication is required next time
            authManager.signOut()
            return
        }
        
        // If turning ON and auth is required
        if authManager.requireAuthForCost {
            // Always require fresh authentication - sign out first
            authManager.signOut()
            
            // Try biometric authentication
            if authManager.useBiometrics && authManager.biometricsAvailable {
                let success = await authManager.authenticate()
                if success {
                    showCost = true
                    return
                }
            }
            
            // Show PIN entry if biometrics failed or not available
            if authManager.hasPIN {
                showPINEntry = true
            } else {
                // No authentication method set up, just show
                showCost = true
            }
        } else {
            // No auth required
            showCost = true
        }
    }
    
    func toggleSync() {
        // Synchronous version for use in non-async contexts
        Task {
            await toggle()
        }
    }
}


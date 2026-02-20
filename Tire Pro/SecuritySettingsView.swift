//
//  SecuritySettingsView.swift
//  Tire Pro
//
//  Created by Parminder Singh Sekhon on 2026-02-19.
//

import SwiftUI

struct SecuritySettingsView: View {
    @EnvironmentObject var authManager: AuthenticationManager
    @State private var showPINSetup = false
    @State private var showChangePINAlert = false
    
    var body: some View {
        List {
            Section {
                Toggle("Require Authentication for Cost", isOn: $authManager.requireAuthForCost)
            } header: {
                Text("Cost Protection")
            } footer: {
                Text("When enabled, you'll need to authenticate to view cost information.")
            }
            
            if authManager.requireAuthForCost {
                Section("Authentication Methods") {
                    // Biometrics Toggle
                    if authManager.biometricsAvailable {
                        Toggle(authManager.biometricType, isOn: $authManager.useBiometrics)
                            .disabled(!authManager.hasPIN)
                        
                        if !authManager.hasPIN {
                            Text("Set up a PIN first to enable \(authManager.biometricType)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        HStack {
                            Image(systemName: "exclamationmark.triangle")
                                .foregroundStyle(.orange)
                            Text("Biometrics not available on this device")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    
                    // PIN Management
                    if authManager.hasPIN {
                        Button {
                            showChangePINAlert = true
                        } label: {
                            HStack {
                                Text("Change PIN")
                                Spacer()
                                Image(systemName: "lock.rotation")
                            }
                        }
                        
                        Button(role: .destructive) {
                            authManager.clearPIN()
                            authManager.useBiometrics = false
                        } label: {
                            HStack {
                                Text("Remove PIN")
                                Spacer()
                                Image(systemName: "trash")
                            }
                        }
                    } else {
                        Button {
                            showPINSetup = true
                        } label: {
                            HStack {
                                Text("Set Up PIN")
                                Spacer()
                                Image(systemName: "plus.circle")
                            }
                        }
                    }
                }
                
                Section {
                    Button {
                        authManager.signOut()
                    } label: {
                        HStack {
                            Text("Sign Out")
                            Spacer()
                            Image(systemName: "rectangle.portrait.and.arrow.right")
                        }
                    }
                } footer: {
                    Text("Sign out to lock cost information. You'll need to authenticate again to view it.")
                }
            }
        }
        .navigationTitle("Security")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPINSetup) {
            PINSetupView()
        }
        .alert("Change PIN", isPresented: $showChangePINAlert) {
            Button("Change", role: .none) {
                showPINSetup = true
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You'll be asked to create a new PIN.")
        }
    }
}

#Preview {
    NavigationStack {
        SecuritySettingsView()
            .environmentObject(AuthenticationManager())
    }
}

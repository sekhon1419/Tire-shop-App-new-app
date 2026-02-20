//
//  PINEntryView.swift
//  Tire Pro
//
//  Created by Parminder Singh Sekhon on 2026-02-19.
//

import SwiftUI

struct PINEntryView: View {
    @EnvironmentObject var authManager: AuthenticationManager
    @Environment(\.dismiss) private var dismiss
    
    @State private var pin: String = ""
    @State private var showError = false
    @FocusState private var isPINFocused: Bool
    
    let pinLength = 4
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 30) {
                Spacer()
                
                // Lock Icon
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(.blue)
                
                Text("Enter PIN")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                // PIN Dots Display
                HStack(spacing: 20) {
                    ForEach(0..<pinLength, id: \.self) { index in
                        Circle()
                            .fill(index < pin.count ? Color.blue : Color.gray.opacity(0.3))
                            .frame(width: 20, height: 20)
                    }
                }
                .padding()
                
                if showError {
                    Text(authManager.authenticationError ?? "Incorrect PIN")
                        .foregroundStyle(.red)
                        .font(.caption)
                }
                
                Spacer()
                
                // Number Pad
                VStack(spacing: 15) {
                    ForEach(0..<3) { row in
                        HStack(spacing: 15) {
                            ForEach(1..<4) { col in
                                let number = row * 3 + col
                                NumberButton(number: "\(number)") {
                                    addDigit("\(number)")
                                }
                            }
                        }
                    }
                    
                    // Bottom row: Delete, 0, Biometrics
                    HStack(spacing: 15) {
                        // Delete button
                        Button {
                            deleteDigit()
                        } label: {
                            Image(systemName: "delete.left.fill")
                                .font(.title2)
                                .frame(width: 80, height: 80)
                                .foregroundStyle(.primary)
                        }
                        
                        // Zero button
                        NumberButton(number: "0") {
                            addDigit("0")
                        }
                        
                        // Biometrics button
                        if authManager.biometricsAvailable && authManager.useBiometrics {
                            Button {
                                Task {
                                    let success = await authManager.authenticateWithBiometrics()
                                    if success {
                                        dismiss()
                                    } else {
                                        showError = true
                                    }
                                }
                            } label: {
                                Image(systemName: authManager.biometricType == "Face ID" ? "faceid" : "touchid")
                                    .font(.title2)
                                    .frame(width: 80, height: 80)
                                    .foregroundStyle(.blue)
                            }
                        } else {
                            Color.clear
                                .frame(width: 80, height: 80)
                        }
                    }
                }
                .padding()
                
                Spacer()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func addDigit(_ digit: String) {
        guard pin.count < pinLength else { return }
        pin += digit
        showError = false
        
        // Auto-verify when PIN is complete
        if pin.count == pinLength {
            verifyPIN()
        }
    }
    
    private func deleteDigit() {
        if !pin.isEmpty {
            pin.removeLast()
            showError = false
        }
    }
    
    private func verifyPIN() {
        let success = authManager.authenticateWithPIN(pin)
        if success {
            dismiss()
        } else {
            showError = true
            // Clear PIN after a delay
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                pin = ""
            }
        }
    }
}

// Number Button Component
struct NumberButton: View {
    let number: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(number)
                .font(.title)
                .fontWeight(.medium)
                .frame(width: 80, height: 80)
                .background(Color.gray.opacity(0.2))
                .clipShape(Circle())
        }
    }
}

#Preview {
    PINEntryView()
        .environmentObject(AuthenticationManager())
}

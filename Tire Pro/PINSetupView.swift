//
//  PINSetupView.swift
//  Tire Pro
//
//  Created by Parminder Singh Sekhon on 2026-02-19.
//

import SwiftUI

struct PINSetupView: View {
    @EnvironmentObject var authManager: AuthenticationManager
    @Environment(\.dismiss) private var dismiss
    
    @State private var pin: String = ""
    @State private var confirmPin: String = ""
    @State private var step: SetupStep = .enterPIN
    @State private var showError = false
    @State private var errorMessage = ""
    
    let pinLength = 4
    
    enum SetupStep {
        case enterPIN
        case confirmPIN
    }
    
    var currentPIN: Binding<String> {
        step == .enterPIN ? $pin : $confirmPin
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 30) {
                Spacer()
                
                // Lock Icon
                Image(systemName: step == .enterPIN ? "lock.shield" : "checkmark.shield")
                    .font(.system(size: 60))
                    .foregroundStyle(.blue)
                
                Text(step == .enterPIN ? "Create PIN" : "Confirm PIN")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text(step == .enterPIN ? "Enter a 4-digit PIN" : "Re-enter your PIN")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                
                // PIN Dots Display
                HStack(spacing: 20) {
                    ForEach(0..<pinLength, id: \.self) { index in
                        Circle()
                            .fill(index < currentPIN.wrappedValue.count ? Color.blue : Color.gray.opacity(0.3))
                            .frame(width: 20, height: 20)
                    }
                }
                .padding()
                
                if showError {
                    Text(errorMessage)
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
                    
                    // Bottom row: Empty, 0, Delete
                    HStack(spacing: 15) {
                        Color.clear
                            .frame(width: 80, height: 80)
                        
                        NumberButton(number: "0") {
                            addDigit("0")
                        }
                        
                        Button {
                            deleteDigit()
                        } label: {
                            Image(systemName: "delete.left.fill")
                                .font(.title2)
                                .frame(width: 80, height: 80)
                                .foregroundStyle(.primary)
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
        guard currentPIN.wrappedValue.count < pinLength else { return }
        currentPIN.wrappedValue += digit
        showError = false
        
        // Auto-proceed when PIN is complete
        if currentPIN.wrappedValue.count == pinLength {
            handleCompletePIN()
        }
    }
    
    private func deleteDigit() {
        if !currentPIN.wrappedValue.isEmpty {
            currentPIN.wrappedValue.removeLast()
            showError = false
        }
    }
    
    private func handleCompletePIN() {
        switch step {
        case .enterPIN:
            // Move to confirmation step
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                step = .confirmPIN
            }
            
        case .confirmPIN:
            // Verify PINs match
            if pin == confirmPin {
                authManager.setPIN(pin)
                dismiss()
            } else {
                showError = true
                errorMessage = "PINs don't match. Try again."
                
                // Reset to beginning after delay
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    pin = ""
                    confirmPin = ""
                    step = .enterPIN
                    showError = false
                }
            }
        }
    }
}

#Preview {
    PINSetupView()
        .environmentObject(AuthenticationManager())
}

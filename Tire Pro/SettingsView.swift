//
//  SettingsView.swift
//  TirePro
//
//  Created by Parminder Singh Sekhon on 2026-02-18.
//

import SwiftUI

struct SettingsView: View {
    // MARK: - Environment
    
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var store: TireStore
    @EnvironmentObject var authManager: AuthenticationManager
    @EnvironmentObject var costVisibility: CostVisibility
    
    // MARK: - State
    
    @State private var defaultProfitText = ""
    @State private var gstText = ""
    @State private var pstText = ""
    @State private var shopName = ""
    @State private var shopAddress = ""
    @State private var shopPhone = ""
    @State private var shopEmail = ""
    @State private var shopHours = ""
    @State private var shopLogoImage: UIImage? = nil
    @State private var showLogoPicker = false
    
    // MARK: - Body
    
    var body: some View {
        NavigationStack {
            Form {
                shopInfoSection
                securitySection
                pricingSection
                tipSection
            }
            .formStyle(.grouped)
            .scrollDismissesKeyboard(.immediately)
            .scrollContentBackground(.hidden)
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .fontWeight(.semibold)
                }
            }
            .toolbar {
                ToolbarItemGroup(placement: .bottomBar) {
                    Button {
                        Task {
                            await costVisibility.toggle()
                        }
                    } label: {
                        Label(costVisibility.showCost ? "Hide Profit" : "Show Profit",
                              systemImage: costVisibility.showCost ? "eye.slash" : "eye")
                    }
                    
                    Spacer()
                }
            }
            .sheet(isPresented: $costVisibility.showPINEntry) {
                PINEntryView()
                    .onDisappear {
                        if authManager.isAuthenticated {
                            costVisibility.showCost = true
                        }
                    }
            }
            .sheet(isPresented: $showLogoPicker) {
                ImagePicker(sourceType: .photoLibrary) { image in
                    shopLogoImage = image
                }
            }
            .onAppear(perform: loadSettings)
        }
    }
    
    // MARK: - View Components
    
    private var shopInfoSection: some View {
        Section("Shop Info") {
            TextField("Shop Name", text: $shopName)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()

            TextField("Address", text: $shopAddress, axis: .vertical)
                .lineLimit(1...3)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()

            TextField("Phone", text: $shopPhone)
                .keyboardType(.phonePad)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

            TextField("Email", text: $shopEmail)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            
            TextField("Hours (e.g., Mon–Fri 8–5, Sat 9–2)", text: $shopHours, axis: .vertical)
                .lineLimit(1...3)
                .textInputAutocapitalization(.sentences)
                .autocorrectionDisabled()

            VStack(alignment: .leading, spacing: 8) {
                Text("Shop Logo")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                HStack(spacing: 12) {
                    if let image = shopLogoImage {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 60, height: 60)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        Button("Change") { showLogoPicker = true }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        Button("Remove", role: .destructive) {
                            shopLogoImage = nil
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    } else {
                        Button {
                            showLogoPicker = true
                        } label: {
                            Label("Add Logo", systemImage: "photo")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
            }
        }
    }
    
    private var securitySection: some View {
        Section {
            NavigationLink {
                SecuritySettingsView()
                    .environmentObject(authManager)
            } label: {
                Label("Security", systemImage: "lock.shield")
            }
        }
    }
    
    private var pricingSection: some View {
        Section("Default Pricing") {
            if costVisibility.showCost {
                defaultProfitRow
            }
            gstRow
            pstRow
        }
    }
    
    private var defaultProfitRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            LabeledContent("Default Profit") {
                HStack(spacing: 6) {
                    Text("$")
                        .foregroundStyle(.secondary)
                    
                    SelectAllTextField(
                        text: $defaultProfitText,
                        placeholder: "25.00",
                        keyboardType: .decimalPad,
                        textAlignment: .right,
                        selectAllEveryFocus: true
                    ) { newValue in
                        defaultProfitText = sanitizeNumber(newValue)
                    }
                    .frame(maxWidth: 100)
                    .controlSize(.small)
                }
            }
            
            Text("Profit added per tire when no override is set.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
    
    private var gstRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            LabeledContent("GST") {
                HStack(spacing: 6) {
                    SelectAllTextField(
                        text: $gstText,
                        placeholder: "5",
                        keyboardType: .decimalPad,
                        textAlignment: .right,
                        selectAllEveryFocus: true
                    ) { newValue in
                        gstText = sanitizeNumber(newValue)
                    }
                    .frame(maxWidth: 90)
                    .controlSize(.small)
                    
                    Text("%")
                        .foregroundStyle(.secondary)
                }
            }
            
            Text("Goods and Services Tax rate.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
    
    private var pstRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            LabeledContent("PST") {
                HStack(spacing: 6) {
                    SelectAllTextField(
                        text: $pstText,
                        placeholder: "7",
                        keyboardType: .decimalPad,
                        textAlignment: .right,
                        selectAllEveryFocus: true
                    ) { newValue in
                        pstText = sanitizeNumber(newValue)
                    }
                    .frame(maxWidth: 90)
                    .controlSize(.small)
                    
                    Text("%")
                        .foregroundStyle(.secondary)
                }
            }
            
            Text("Provincial Sales Tax rate.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
    
    private var tipSection: some View {
        Section("Tip") {
            Text("You can override profit per tire when adding a tire.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
    
    // MARK: - Actions
    
    private func loadSettings() {
        defaultProfitText = formatMoney(store.settings.defaultProfitAmount)
        gstText = formatTrimmed(store.settings.gstPercent)
        pstText = formatTrimmed(store.settings.pstPercent)
        shopName = store.settings.shopName ?? ""
        shopAddress = store.settings.shopAddress ?? ""
        shopPhone = store.settings.shopPhone ?? ""
        shopEmail = store.settings.shopEmail ?? ""
        shopHours = store.settings.shopHours ?? ""
        if let data = store.settings.shopLogoData, let img = UIImage(data: data) {
            shopLogoImage = img
        } else {
            shopLogoImage = nil
        }
    }
    
    private func save() {
        let profit = clamp(parseNumber(defaultProfitText), min: 0, max: 500)
        let gst = clamp(parseNumber(gstText), min: 0, max: 50)
        let pst = clamp(parseNumber(pstText), min: 0, max: 50)
        
        store.settings.defaultProfitAmount = profit
        store.settings.gstPercent = gst
        store.settings.pstPercent = pst
        store.settings.shopName = shopName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : shopName
        store.settings.shopAddress = shopAddress.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : shopAddress
        store.settings.shopPhone = shopPhone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : shopPhone
        store.settings.shopEmail = shopEmail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : shopEmail
        store.settings.shopHours = shopHours.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : shopHours
        if let img = shopLogoImage, let data = img.jpegData(compressionQuality: 0.85) {
            store.settings.shopLogoData = data
        } else {
            store.settings.shopLogoData = nil
        }
        
        store.save()
        dismiss()
    }
    
    // MARK: - Helpers
    
    private func sanitizeNumber(_ text: String) -> String {
        text
            .replacingOccurrences(of: ",", with: ".")
            .replacingOccurrences(of: "%", with: "")
            .replacingOccurrences(of: "$", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private func parseNumber(_ text: String) -> Double {
        Double(sanitizeNumber(text)) ?? 0
    }
    
    private func clamp(_ value: Double, min: Double, max: Double) -> Double {
        Swift.min(Swift.max(value, min), max)
    }
    
    private func formatTrimmed(_ value: Double) -> String {
        if value == floor(value) {
            return String(Int(value))
        }
        return String(value)
    }
    
    private func formatMoney(_ value: Double) -> String {
        String(format: "%.2f", value)
    }
}


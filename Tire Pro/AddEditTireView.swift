//
//  AddEditTireView.swift
//  Tire Pro
//
//  Created by Parminder Singh Sekhon on 2026-02-18.
//

import SwiftUI
import PhotosUI

struct AddEditTireView: View {
    // MARK: - Environment
    
    @EnvironmentObject var store: TireStore
    @Environment(\.dismiss) private var dismiss
    
    // MARK: - Mode
    
    enum Mode {
        case add
        case edit(Tire)
    }
    
    let mode: Mode
    
    // MARK: - State
    
    @State private var tire = Tire(
        size: "",
        brand: "",
        type: .allSeason,
        cost: 0,
        profitOverride: nil,
        tireLevy: 0,
        shopSupplies: 0,
        applyGST: true,
        applyPST: true
    )
    
    @State private var costCents = 0
    @State private var profitCents = 0
    @State private var levyCents = 0
    @State private var suppliesText = "1"
    @State private var showCameraPicker = false
    @State private var selectedPhotoItem: PhotosPickerItem?
    
    // MARK: - Computed Properties
    
    private var title: String {
        switch mode {
        case .add: "Add Tire"
        case .edit: "Edit Tire"
        }
    }
    
    private var canSave: Bool {
        !tire.size.trimmingCharacters(in: .whitespaces).isEmpty
    }
    
    // MARK: - Body
    
    var body: some View {
        NavigationStack {
            List {
                tireInfoSection
                treadPhotoSection
                pricingSection
                taxOptionsSection
            }
            .listStyle(.insetGrouped)
            .scrollDismissesKeyboard(.immediately)
            .scrollContentBackground(.hidden)
            .background(backgroundGradient)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(!canSave)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .sheet(isPresented: $showCameraPicker) {
                CameraPicker(onImagePicked: handleCameraImage)
            }
            .onChange(of: selectedPhotoItem) { _, newValue in
                handlePhotoSelection(newValue)
            }
            .onAppear(perform: initialize)
        }
    }
    
    // MARK: - Sections
    
    private var tireInfoSection: some View {
        Section("Tire Information") {
            TextField("Size (e.g., 205/55R16)", text: $tire.size)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            
            TextField("Brand", text: $tire.brand)
                .autocorrectionDisabled()
            
            Picker("Type", selection: $tire.type) {
                ForEach(TireType.allCases, id: \.self) { type in
                    Label(type.rawValue, systemImage: type.systemImageName)
                        .tag(type)
                }
            }
            .pickerStyle(.menu)
        }
    }
    
    private var treadPhotoSection: some View {
        Section("Tread Photo") {
            if let imageData = tire.treadImageData,
               let uiImage = UIImage(data: imageData) {
                existingPhotoView(image: uiImage)
            } else {
                noPhotoView
            }
        }
    }
    
    private func existingPhotoView(image: UIImage) -> some View {
        VStack(spacing: 8) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxHeight: 150)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            
            HStack(spacing: 8) {
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button {
                        showCameraPicker = true
                    } label: {
                        Label("Take", systemImage: "camera")
                            .font(.caption)
                            .imageScale(.small)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
                
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Label("Choose", systemImage: "photo")
                        .font(.caption)
                        .imageScale(.small)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                
                Button(role: .destructive) {
                    withAnimation {
                        tire.treadImageData = nil
                    }
                } label: {
                    Label("Remove", systemImage: "trash")
                        .font(.caption)
                        .imageScale(.small)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(.vertical, 4)
    }
    
    private var noPhotoView: some View {
        HStack(spacing: 8) {
            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                Button {
                    showCameraPicker = true
                } label: {
                    Label("Take Photo", systemImage: "camera")
                        .font(.subheadline)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
            
            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                Label("Choose Photo", systemImage: "photo")
                    .font(.subheadline)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
    }
    
    private var pricingSection: some View {
        Section("Pricing") {
            priceRow(
                label: "Cost",
                cents: $costCents,
                placeholder: "Cost"
            ) { newCents in
                tire.cost = Double(newCents) / 100.0
            }
            
            priceRow(
                label: "Profit Override",
                cents: $profitCents,
                placeholder: "Profit"
            ) { newCents in
                let value = Double(newCents) / 100.0
                tire.profitOverride = value == 0 ? nil : value
            }
            
            priceRow(
                label: "Tire Levy",
                cents: $levyCents,
                placeholder: "Levy"
            ) { newCents in
                tire.tireLevy = Double(newCents) / 100.0
            }
            
            shopSuppliesRow
        }
    }
    
    private func priceRow(
        label: String,
        cents: Binding<Int>,
        placeholder: String,
        onCentsChange: @escaping (Int) -> Void
    ) -> some View {
        HStack {
            Text(label)
            Spacer()
            MoneyInputTextField(
                cents: cents,
                placeholder: placeholder,
                onCentsChange: onCentsChange
            )
            .frame(maxWidth: 150)
            .controlSize(.small)
        }
        .padding(.vertical, 2)
    }
    
    private var shopSuppliesRow: some View {
        HStack {
            Text("Shop Supply (%)")
            Spacer()
            SelectAllTextField(
                text: $suppliesText,
                placeholder: "1",
                keyboardType: .decimalPad,
                textAlignment: .right,
                selectAllEveryFocus: true
            ) { newValue in
                updateShopSupplies(newValue)
            }
            .frame(maxWidth: 100)
            .controlSize(.small)
        }
        .padding(.vertical, 2)
    }
    
    private var taxOptionsSection: some View {
        Section("Tax Options") {
            Toggle("Apply GST", isOn: $tire.applyGST)
            Toggle("Apply PST", isOn: $tire.applyPST)
        }
    }
    
    private var backgroundGradient: some View {
        LinearGradient(
            colors: [
                Color.black.opacity(0.9),
                Color.blue.opacity(0.35)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }
    
    // MARK: - Methods
    
    private func initialize() {
        if case .edit(let existingTire) = mode {
            tire = existingTire
        }
        syncFields()
    }
    
    private func syncFields() {
        costCents = Int((max(0, tire.cost) * 100.0).rounded())
        profitCents = Int((max(0, tire.profitOverride ?? 0) * 100.0).rounded())
        levyCents = Int((max(0, tire.tireLevy) * 100.0).rounded())
        
        if tire.shopSupplies > 0 {
            let base = max(0, tire.cost)
            let profit = max(0, tire.profitOverride ?? store.settings.defaultProfitAmount)
            let subTotal = base + profit
            
            if subTotal > 0 {
                let percent = (tire.shopSupplies / subTotal) * 100.0
                suppliesText = String(format: "%.1f", percent)
            } else {
                suppliesText = "1"
            }
        } else {
            suppliesText = "1"
        }
    }
    
    private func updateShopSupplies(_ newValue: String) {
        let cleaned = newValue.replacingOccurrences(of: ",", with: ".")
        let percent = max(0, Double(cleaned) ?? 0)
        let base = max(0, tire.cost)
        let profit = max(0, tire.profitOverride ?? store.settings.defaultProfitAmount)
        let subTotalBeforeFees = base + profit
        tire.shopSupplies = subTotalBeforeFees * (percent / 100.0)
    }
    
    private func handleCameraImage(_ image: UIImage) {
        if let imageData = image.jpegData(compressionQuality: 0.8) {
            withAnimation {
                tire.treadImageData = imageData
            }
        }
    }
    
    private func handlePhotoSelection(_ item: PhotosPickerItem?) {
        Task {
            if let data = try? await item?.loadTransferable(type: Data.self) {
                await MainActor.run {
                    withAnimation {
                        tire.treadImageData = data
                    }
                }
            }
        }
    }
    
    private func save() {
        guard canSave else { return }
        
        switch mode {
        case .add:
            store.addTire(tire)
        case .edit:
            store.updateTire(tire)
        }
        dismiss()
    }
}

// MARK: - Preview
#Preview("Add Mode") {
    NavigationStack {
        AddEditTireView(mode: .add)
            .environmentObject(TireStore())
    }
}

#Preview("Edit Mode") {
    NavigationStack {
        AddEditTireView(mode: .edit(.sample))
            .environmentObject(TireStore())
    }
}


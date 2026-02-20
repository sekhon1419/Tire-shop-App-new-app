//
//
//  TireDetailView.swift
//  Tire Pro
//
//  Created by Parminder Singh Sekhon on 2026-02-18.
//

import SwiftUI
import PhotosUI

struct TireDetailView: View {
    // MARK: - Environment
    
    @EnvironmentObject var store: TireStore
    @EnvironmentObject var costVisibility: CostVisibility
    @EnvironmentObject var authManager: AuthenticationManager
    
    // MARK: - Properties
    
    let tireID: UUID
    
    // MARK: - State
    
    @State private var costCents = 0
    @State private var profitCents = 0
    @State private var levyCents = 650
    @State private var suppliesText = "1"
    @State private var tireCount = 1
    @State private var isEditingCost = false
    @State private var isEditingProfit = false
    @State private var isEditingLevy = false
    @State private var showCameraPicker = false
    @State private var selectedPhotoItem: PhotosPickerItem?
    
    // MARK: - Computed Properties
    
    private var tire: Tire? {
        store.tires.first(where: { $0.id == tireID })
    }
    
    private var breakdown: PriceBreakdown {
        guard let tire = tire else {
            return PriceBreakdown(
                base: 0,
                profit: 0,
                subTotalBeforeFees: 0,
                fees: 0,
                subTotal: 0,
                tax: 0,
                total: 0
            )
        }
        return store.retailBreakdown(for: tire)
    }
    
    private var calculatedSuppliesAmount: String {
        guard let tire = tire else { return money(0) }
        
        let base = max(0, tire.cost)
        let profit = max(0, tire.profitOverride ?? store.settings.defaultProfitAmount)
        let subTotalBeforeFees = base + profit
        let percentVal = max(0, Double(suppliesText.replacingOccurrences(of: ",", with: ".")) ?? 1)
        
        return money(subTotalBeforeFees * (percentVal / 100.0))
    }
    
    private var gstAmount: Double {
        guard let tire = tire else { return 0 }
        return tire.applyGST ? breakdown.subTotal * (store.settings.gstPercent / 100.0) : 0
    }
    
    private var pstAmount: Double {
        guard let tire = tire else { return 0 }
        return tire.applyPST ? breakdown.subTotal * (store.settings.pstPercent / 100.0) : 0
    }
    
    // MARK: - View Sections
    
    @ViewBuilder
    private var costAndProfitSection: some View {
        Section("Cost & Profit") {
            HStack {
                Text("Cost")
                Spacer()
                MoneyInputTextField(
                    cents: $costCents,
                    placeholder: "Cost",
                    onCentsChange: updateCost,
                    onEditingChanged: { isEditingCost = $0 }
                )
                .frame(maxWidth: 150)
                .controlSize(.small)
            }
            .padding(.vertical, 2)
            
            HStack {
                Text("Profit")
                Spacer()
                MoneyInputTextField(
                    cents: $profitCents,
                    placeholder: "Profit",
                    onCentsChange: updateProfit,
                    onEditingChanged: { isEditingProfit = $0 }
                )
                .frame(maxWidth: 150)
                .controlSize(.small)
            }
            .padding(.vertical, 2)
        }
    }
    
    @ViewBuilder
    private var pricingSection: some View {
        Section("Pricing") {
            LabeledContent("Subtotal (before fees)", value: moneyTotal(breakdown.subTotalBeforeFees))
            LabeledContent("Levy", value: moneyTotal(max(0, tire?.tireLevy ?? 0)))
            LabeledContent("Shop Supplies", value: moneyTotal(max(0, tire?.shopSupplies ?? 0)))
            LabeledContent("GST", value: moneyTotal(gstAmount))
            LabeledContent("PST", value: moneyTotal(pstAmount))
            
            LabeledContent("Total") {
                Text(moneyTotal(breakdown.total))
                    .font(.headline)
            }
        }
    }
    
    @ViewBuilder
    private var feesAndTaxSection: some View {
        if let tire = tire {
            Section("Fees & Tax") {
            HStack {
                Text("Tire Levy")
                Spacer()
                MoneyInputTextField(
                    cents: $levyCents,
                    placeholder: "Levy",
                    onCentsChange: updateLevy,
                    onEditingChanged: { isEditingLevy = $0 }
                )
                .frame(maxWidth: 150)
                .controlSize(.small)
            }
            .padding(.vertical, 2)
            
            HStack {
                Text("Shop Supply (%)")
                Spacer()
                HStack(spacing: 8) {
                    SelectAllTextField(
                        text: $suppliesText,
                        placeholder: "Percent",
                        keyboardType: .decimalPad,
                        textAlignment: .right,
                        selectAllEveryFocus: true
                    ) { newValue in
                        updateShopSupplies(from: newValue)
                    }
                    .frame(maxWidth: 100)
                    .controlSize(.small)
                    
                    Text(calculatedSuppliesAmount)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 2)
            
            Toggle("Apply GST", isOn: Binding(
                get: { tire.applyGST },
                set: { updateTaxSetting(\.applyGST, value: $0) }
            ))
            .controlSize(.small)
            .padding(.vertical, 2)
            
            Toggle("Apply PST", isOn: Binding(
                get: { tire.applyPST },
                set: { updateTaxSetting(\.applyPST, value: $0) }
            ))
            .controlSize(.small)
            .padding(.vertical, 2)
        }
        }
    }
    
    // MARK: - Body
    
    var body: some View {
        List {
            if let tire = tire {

                Section("Tread Photo") {
                    if let imageData = tire.treadImageData,
                       let uiImage = UIImage(data: imageData) {
                        VStack(spacing: 10) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFit()
                                .frame(maxHeight: 200)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            
                            HStack(spacing: 10) {
                                // Camera option
                                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                                    Button {
                                        showCameraPicker = true
                                    } label: {
                                        Label("Take Photo", systemImage: "camera")
                                            .font(.caption)
                                            .imageScale(.small)
                                    }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                                }
                                
                                // Photo library option
                                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                                    Label("Choose", systemImage: "photo.on.rectangle.angled")
                                        .font(.caption)
                                        .imageScale(.small)
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                                
                                Button(role: .destructive) {
                                    var updatedTire = tire
                                    updatedTire.treadImageData = nil
                                    store.updateTire(updatedTire)
                                } label: {
                                    Label("Remove", systemImage: "trash")
                                        .font(.caption)
                                        .imageScale(.small)
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }
                        }
                        .padding(.vertical, 6)
                    } else {
                        VStack(spacing: 10) {
                            // Camera option
                            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                                Button {
                                    showCameraPicker = true
                                } label: {
                                    Label("Take Photo", systemImage: "camera")
                                        .font(.subheadline)
                                        .imageScale(.medium)
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.regular)
                            }
                            
                            // Photo library option
                            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                                Label("Choose from Library", systemImage: "photo.on.rectangle.angled")
                                    .font(.subheadline)
                                    .imageScale(.medium)
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.regular)
                        }
                    }
                }

                Section("Tire") {
                    LabeledContent("Size", value: tire.size)
                    LabeledContent("Brand", value: tire.brand.isEmpty ? "—" : tire.brand)
                    LabeledContent("Type", value: tire.type.rawValue)
                }

                Section("Quantity") {
                    TireCountStepper(count: $tireCount, min: 1, max: 8, step: 1, title: "Tires")
                }

                if costVisibility.showCost {
                    costAndProfitSection
                }

                pricingSection
                
                feesAndTaxSection

            } else {
                Text("Tire not found")
                    .foregroundColor(.secondary)
            }
        }
        .listStyle(.insetGrouped)
        .scrollDismissesKeyboard(.immediately)
        .scrollContentBackground(.hidden)
        .background(
            LinearGradient(
                colors: [
                    Color.black.opacity(0.9),
                    Color.blue.opacity(0.35)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
        )
        .onTapGesture { hideKeyboard() }
        .navigationTitle("Tire Detail")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showCameraPicker) {
            CameraPicker { image in
                if let imageData = image.jpegData(compressionQuality: 0.8),
                   var updatedTire = tire {
                    updatedTire.treadImageData = imageData
                    store.updateTire(updatedTire)
                }
            }
        }
        .onChange(of: selectedPhotoItem) { oldValue, newValue in
            Task {
                if let data = try? await newValue?.loadTransferable(type: Data.self),
                   var updatedTire = tire {
                    updatedTire.treadImageData = data
                    store.updateTire(updatedTire)
                }
            }
        }
        .toolbar {
            // Bottom toolbar with actions
            ToolbarItemGroup(placement: .bottomBar) {
                Button {
                    Task {
                        await costVisibility.toggle()
                    }
                } label: {
                    Label(costVisibility.showCost ? "Hide Cost" : "Show Cost",
                          systemImage: costVisibility.showCost ? "eye.slash" : "eye")
                }

                Spacer()

                Button {
                    printQuote()
                } label: {
                    Label("Share quote", systemImage: "square.and.arrow.up")
                }
                .accessibilityLabel("Share quote")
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
        .onAppear { syncFields() }
        .onChange(of: tire) { oldValue, newValue in
            // Fix B: do not overwrite state while user is actively editing money fields
            if isEditingCost || isEditingProfit || isEditingLevy {
                return
            }
            syncFields()
        }
    }

    // MARK: - Helper Methods
    
    private func money(_ value: Double) -> String {
        value.formatted(.currency(code: "CAD"))
    }
    
    private func moneyTotal(_ valuePerTire: Double) -> String {
        money(valuePerTire * Double(tireCount))
    }

    private func hideKeyboard() {
#if canImport(UIKit)
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
#endif
    }
    
    private func updateCost(_ newCents: Int) {
        guard var t = store.tires.first(where: { $0.id == tireID }) else { return }
        t.cost = Double(newCents) / 100.0
        store.updateTire(t)
    }
    
    private func updateProfit(_ newCents: Int) {
        guard var t = store.tires.first(where: { $0.id == tireID }) else { return }
        let defaultProfit = max(0, store.settings.defaultProfitAmount)
        
        // If user enters 0 or default value, revert to default
        if newCents == 0 || Double(newCents) / 100.0 == defaultProfit {
            t.profitOverride = nil
        } else {
            t.profitOverride = Double(newCents) / 100.0
        }
        store.updateTire(t)
    }
    
    private func updateLevy(_ newCents: Int) {
        guard var t = store.tires.first(where: { $0.id == tireID }) else { return }
        t.tireLevy = Double(newCents) / 100.0
        store.updateTire(t)
    }
    
    private func updateShopSupplies(from newValue: String) {
        let cleaned = newValue
            .replacingOccurrences(of: ",", with: ".")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard var t = store.tires.first(where: { $0.id == tireID }) else { return }
        
        let percent = max(0, Double(cleaned) ?? 1)
        let base = max(0, t.cost)
        let profit = max(0, t.profitOverride ?? store.settings.defaultProfitAmount)
        let subTotalBeforeFees = base + profit
        
        t.shopSupplies = subTotalBeforeFees * (percent / 100.0)
        store.updateTire(t)
    }
    
    private func updateTaxSetting(_ keyPath: WritableKeyPath<Tire, Bool>, value: Bool) {
        guard var t = tire else { return }
        t[keyPath: keyPath] = value
        store.updateTire(t)
    }

    private func printQuote() {
        guard let t = tire else { return }

        let qty = tireCount
        let b = store.retailBreakdown(for: t)

        let base = max(0, t.cost)
        let profitPerTire = max(0, t.profitOverride ?? store.settings.defaultProfitAmount)

        let levyPerTire = max(0, t.tireLevy)
        let suppliesPerTire = max(0, t.shopSupplies)

        let subtotalPerTire = b.subTotal
        let subtotalSet = subtotalPerTire * Double(qty)

        let gstTotal = t.applyGST ? subtotalSet * (store.settings.gstPercent / 100.0) : 0
        let pstTotal = t.applyPST ? subtotalSet * (store.settings.pstPercent / 100.0) : 0
        let total = subtotalSet + gstTotal + pstTotal

        let printCost: Double? = costVisibility.showCost ? base : nil
        let printProfit: Double? = costVisibility.showCost ? profitPerTire : nil

        InvoicePrintService.printQuote(
            shop: InvoicePrintService.ShopDetails(
                name: store.settings.shopName ?? "Clearbrook Auto Repair",
                address: store.settings.shopAddress,
                phone: store.settings.shopPhone,
                email: store.settings.shopEmail,
                hours: store.settings.shopHours,
                logo: (store.settings.shopLogoData.flatMap { UIImage(data: $0) })
            ),
            shopName: store.settings.shopName ?? "Clearbrook Auto Repair",
            title: "Tire Quote",
            tireSize: t.size,
            tireBrand: t.brand,
            tireType: t.type.rawValue,
            qty: qty,
            costPerTire: printCost,
            profitPerTire: printProfit,
            levyPerTire: levyPerTire,
            suppliesPerTire: suppliesPerTire,
            gstPercent: store.settings.gstPercent,
            pstPercent: store.settings.pstPercent,
            applyGST: t.applyGST,
            applyPST: t.applyPST,
            subtotalPerTire: subtotalPerTire,
            gstTotal: gstTotal,
            pstTotal: pstTotal,
            total: total
        )
    }

    private func syncFields() {
        guard let t = tire else { return }

        costCents = Int((max(0, t.cost) * 100.0).rounded())

        let levy = (t.tireLevy <= 0) ? 6.5 : max(0, t.tireLevy)
        levyCents = Int((levy * 100.0).rounded())

        // Show effective profit (override or default)
        let effectiveProfit = t.profitOverride ?? store.settings.defaultProfitAmount
        profitCents = Int((max(0, effectiveProfit) * 100.0).rounded())

        let base = max(0, t.cost)
        let profit = max(0, effectiveProfit)
        let subTotalBeforeFees = base + profit

        if subTotalBeforeFees > 0, t.shopSupplies > 0 {
            let percent = (t.shopSupplies / subTotalBeforeFees) * 100.0
            suppliesText = String(format: "%.1f", percent)
        } else {
            suppliesText = "1"
        }
    }
}



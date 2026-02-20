//
//  TireStore.swift
//  Tire Pro
//
//  Created by Parminder Singh Sekhon on 2026-02-19.
//

import Foundation
import SwiftUI
import Combine

@MainActor
final class TireStore: ObservableObject {

    // MARK: - Published State
    @Published var tires: [Tire] = []
    @Published var isLoading: Bool = false

    // Fixed $ default profit (not %)
    @Published var settings: PricingSettings = PricingSettings(
        defaultProfitAmount: 25,
        gstPercent: 5,
        pstPercent: 7,
        shopName: "Clearbrook Auto Repair",
        shopAddress: nil,
        shopPhone: nil,
        shopEmail: nil,
        shopHours: nil,
        shopLogoData: nil
    )

    // MARK: - Storage
    private let tiresKey = "tires.json"
    private let settingsKey = "settings.json"

    // MARK: - Init
    init() {
        load()
    }

    // MARK: - CRUD
    func addTire(_ tire: Tire) {
        tires.append(tire)
        save()
    }

    func updateTire(_ tire: Tire) {
        // Find matching tire by id
        guard let idx = tires.firstIndex(where: { $0.id == tire.id }) else { return }
        tires[idx] = tire
        save()
    }

    func deleteTires(at indexSet: IndexSet) {
        tires.remove(atOffsets: indexSet)
        save()
    }

    // MARK: - Pricing
    func retailBreakdown(for tire: Tire) -> PriceBreakdown {
        let base = max(0, tire.cost)

        // ✅ Fixed $ default profit instead of margin %
        let defaultProfit = max(0, settings.defaultProfitAmount)
        let profit = max(0, tire.profitOverride ?? defaultProfit)

        let subTotalBeforeFees = base + profit
        let fees = max(0, tire.tireLevy) + max(0, tire.shopSupplies)
        let subTotal = subTotalBeforeFees + fees

        let gst = tire.applyGST ? subTotal * (settings.gstPercent / 100.0) : 0
        let pst = tire.applyPST ? subTotal * (settings.pstPercent / 100.0) : 0
        let tax = gst + pst
        let total = subTotal + tax

        return PriceBreakdown(
            base: base,
            profit: profit,
            subTotalBeforeFees: subTotalBeforeFees,
            fees: fees,
            subTotal: subTotal,
            tax: tax,
            total: total
        )
    }

    // MARK: - Persistence
    func save() {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

            let tiresData = try encoder.encode(tires)
            try tiresData.write(
                to: fileURL(for: tiresKey),
                options: [.atomic, .completeFileProtection]
            )

            let settingsData = try encoder.encode(settings)
            try settingsData.write(
                to: fileURL(for: settingsKey),
                options: [.atomic, .completeFileProtection]
            )
        } catch {
            #if DEBUG
            print("Save error (tires/settings): \(error)")
            #endif
        }
    }

    private func load() {
        isLoading = true
        defer { isLoading = false }

        // Tires
        do {
            let tiresURL = fileURL(for: tiresKey)
            if FileManager.default.fileExists(atPath: tiresURL.path) {
                let data = try Data(contentsOf: tiresURL)
                tires = try JSONDecoder().decode([Tire].self, from: data)
            } else {
                seedDefaultTires()
            }
        } catch {
            #if DEBUG
            print("Load tires error (\(tiresKey)): \(error)")
            #endif
            seedDefaultTires()
        }

        // Settings
        do {
            let settingsURL = fileURL(for: settingsKey)
            if FileManager.default.fileExists(atPath: settingsURL.path) {
                let data = try Data(contentsOf: settingsURL)
                settings = try JSONDecoder().decode(PricingSettings.self, from: data)
            } else {
                settings = PricingSettings(defaultProfitAmount: 25, gstPercent: 5, pstPercent: 7, shopName: "Clearbrook Auto Repair", shopAddress: nil, shopPhone: nil, shopEmail: nil, shopHours: nil, shopLogoData: nil)
            }
        } catch {
            #if DEBUG
            print("Load settings error (\(settingsKey)): \(error)")
            #endif
            settings = PricingSettings(defaultProfitAmount: 25, gstPercent: 5, pstPercent: 7, shopName: "Clearbrook Auto Repair", shopAddress: nil, shopPhone: nil, shopEmail: nil, shopHours: nil, shopLogoData: nil)
        }
    }

    // MARK: - Helpers
    private func fileURL(for name: String) -> URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return dir.appendingPathComponent(name)
    }

    private func seedDefaultTires() {
        tires = [
            Tire(
                size: "205/55R16",
                brand: "AllSeason Co.",
                type: .allSeason,
                cost: 100,
                tireLevy: 0,
                shopSupplies: 0,
                applyGST: true,
                applyPST: true
            ),
            Tire(
                size: "225/45R17",
                brand: "Touring X",
                type: .allSeason,
                cost: 130,
                tireLevy: 0,
                shopSupplies: 0,
                applyGST: true,
                applyPST: true
            )
        ]
    }
}


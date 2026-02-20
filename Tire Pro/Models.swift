//
//  Models.swift
//  Tire shop App new app
//
//  Created by Parminder Singh Sekhon on 2026-02-18.
//

import Foundation

// MARK: - Pricing Settings

struct PricingSettings: Codable, Equatable {
    /// Fixed $ profit added per tire (when tire.profitOverride is nil)
    var defaultProfitAmount: Double
    /// Tax rates (percent)
    var gstPercent: Double
    var pstPercent: Double
    // Shop details (optional)
    var shopName: String? = "Clearbrook Auto Repair"
    var shopAddress: String? = nil
    var shopPhone: String? = nil
    var shopEmail: String? = nil
    var shopHours: String? = nil
    var shopLogoData: Data? = nil
}

extension PricingSettings {
    static let standardBC = PricingSettings(defaultProfitAmount: 25, gstPercent: 5, pstPercent: 7)
}

// MARK: - Price Breakdown

struct PriceBreakdown: Codable, Hashable {
    let base: Double
    let profit: Double
    let subTotalBeforeFees: Double
    let fees: Double
    let subTotal: Double
    let tax: Double
    let total: Double
}

extension PriceBreakdown {
    static let zero = PriceBreakdown(
        base: 0,
        profit: 0,
        subTotalBeforeFees: 0,
        fees: 0,
        subTotal: 0,
        tax: 0,
        total: 0
    )
}

// MARK: - Tire Model

enum TireType: String, Codable, CaseIterable, Equatable {
    case allSeason
    case allWeather
    case winter
    case summer
}

/// Conforms to Identifiable so SwiftUI can navigate and delete by stable id.
struct Tire: Codable, Hashable, Equatable, Identifiable {
    var id: UUID = UUID()
    var size: String
    var brand: String
    var type: TireType
    var cost: Double
    /// If set, use this profit instead of PricingSettings.defaultProfitAmount
    var profitOverride: Double?
    /// Environmental fee per tire
    var tireLevy: Double
    /// Shop supplies per tire
    var shopSupplies: Double
    /// Whether GST applies to this tire
    var applyGST: Bool
    /// Whether PST applies to this tire
    var applyPST: Bool
    /// Optional JPEG/PNG data of the tread image
    var treadImageData: Data?
}

// MARK: - Sample Tires (for previews)
extension Tire {
    static let sample = Tire(
        size: "205/55R16",
        brand: "All Season Co.",
        type: .allSeason,
        cost: 100,
        profitOverride: nil,
        tireLevy: 6.5,
        shopSupplies: 2,
        applyGST: true,
        applyPST: true,
        treadImageData: nil
    )

    static let sample2 = Tire(
        size: "225/45R17",
        brand: "Touring X",
        type: .allWeather,
        cost: 130,
        profitOverride: nil,
        tireLevy: 6.5,
        shopSupplies: 2,
        applyGST: true,
        applyPST: true,
        treadImageData: nil
    )
}


//
//  Tire.swift
//  Tire shop App new app
//
//  Created by Parminder Singh Sekhon on 2026-02-18.
//

import Foundation

enum TireType: String, CaseIterable, Identifiable {
    case allSeason = "All-Season"
    case allWeather = "All-Weather"
    case winter = "Winter"
    case summer = "Summer/Performance"

    var id: String { rawValue }
}

// MARK: - Codable Support with Migration
extension TireType: Codable {
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let rawValue = try container.decode(String.self)
        
        // Handle old values
        switch rawValue {
        case "All Season":
            self = .allSeason
        case "All Weather":
            self = .allWeather
        case "Winter":
            self = .winter
        case "Summer", "Summer/Performance":
            self = .summer
        // Handle new values
        case "All-Season":
            self = .allSeason
        case "All-Weather":
            self = .allWeather
        default:
            // Default to all-season if unknown
            self = .allSeason
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(self.rawValue)
    }
}

struct Tire: Identifiable, Codable, Equatable {
    var id: UUID = UUID()

    // Core info
    var size: String
    var brand: String
    var type: TireType = .allSeason

    // Pricing inputs (per tire)
    var cost: Double
    var profitOverride: Double? = nil
    var tireLevy: Double = 0
    var shopSupplies: Double = 0    // stored as per-tire flat amount; UI may derive from %

    // Tax flags
    var applyGST: Bool = true
    var applyPST: Bool = true

    /// Optional small image of tire tread pattern (stored as Data)
    var treadImageData: Data? = nil

    // Coding keys to keep JSON stable if needed
    enum CodingKeys: String, CodingKey {
        case id, size, brand, type, cost, profitOverride, tireLevy, shopSupplies, applyGST, applyPST, treadImageData
    }
}


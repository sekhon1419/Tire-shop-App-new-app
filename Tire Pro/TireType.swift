import Foundation

// Extend the TireType defined in Tire.swift with UI helpers.
// This avoids duplicate enum declarations and unifies cases used across the app.
extension TireType {
    var systemImageName: String {
        switch self {
        case .allSeason:
            return "aqi.medium"
        case .allWeather:
            return "cloud.sun"
        case .winter:
            return "snow"
        case .summer:
            return "sun.max"
        }
    }
    
    var displayName: String {
        rawValue
    }
}

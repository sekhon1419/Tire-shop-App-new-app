//
//  TireImporter.swift
//  Tire Pro
//
//  Created by Parminder Singh Sekhon on 2026-02-19.
//

import Foundation
import UniformTypeIdentifiers
import Combine

@MainActor
final class TireImporter: ObservableObject {
    @Published var importedTires: [Tire] = []
    @Published var errorMessage: String?
    @Published var isImporting: Bool = false
    
    /// Import tires from a CSV file (exported from Excel)
    /// Expected format: Size, Brand, Type, Cost, ProfitOverride, TireLevy, ShopSupplies, ApplyGST, ApplyPST
    func importFromCSV(url: URL) async -> Result<[Tire], ImportError> {
        isImporting = true
        defer { isImporting = false }
        
        do {
            // Read the file
            let content = try String(contentsOf: url, encoding: .utf8)
            
            // Split into lines
            let lines = content.components(separatedBy: .newlines)
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
            
            guard !lines.isEmpty else {
                return .failure(.emptyFile)
            }
            
            var tires: [Tire] = []
            var hasHeader = false
            
            // Check if first line is a header
            if let firstLine = lines.first?.lowercased(),
               firstLine.contains("size") || firstLine.contains("brand") || firstLine.contains("cost") {
                hasHeader = true
            }
            
            // Process data lines
            let dataLines = hasHeader ? Array(lines.dropFirst()) : lines
            
            for (index, line) in dataLines.enumerated() {
                do {
                    let tire = try parseLine(line)
                    tires.append(tire)
                } catch {
                    // Log error but continue with other lines
                    print("Error parsing line \(index + (hasHeader ? 2 : 1)): \(error)")
                }
            }
            
            guard !tires.isEmpty else {
                return .failure(.noValidData)
            }
            
            importedTires = tires
            return .success(tires)
            
        } catch {
            return .failure(.fileReadError(error.localizedDescription))
        }
    }
    
    /// Parse a single CSV line into a Tire object
    /// Format: Size, Brand, Type, Cost, ProfitOverride, TireLevy, ShopSupplies, ApplyGST, ApplyPST
    private func parseLine(_ line: String) throws -> Tire {
        let components = parseCSVLine(line)
        
        guard components.count >= 3 else {
            throw ImportError.invalidFormat("Line must have at least Size, Brand, and Type")
        }
        
        let size = components[0].trimmingCharacters(in: .whitespaces)
        let brand = components[1].trimmingCharacters(in: .whitespaces)
        
        // Parse tire type
        let typeString = components[2].trimmingCharacters(in: .whitespaces).lowercased()
        let type = parseTireType(typeString)
        
        // Parse cost (default to 0)
        let cost = components.count > 3 ? Double(components[3].trimmingCharacters(in: .whitespaces)) ?? 0 : 0
        
        // Parse profit override (optional)
        let profitOverride: Double? = {
            guard components.count > 4 else { return nil }
            let value = components[4].trimmingCharacters(in: .whitespaces)
            if value.isEmpty { return nil }
            return Double(value)
        }()
        
        // Parse tire levy (default to 0)
        let tireLevy = components.count > 5 ? Double(components[5].trimmingCharacters(in: .whitespaces)) ?? 0 : 0
        
        // Parse shop supplies (default to 0)
        let shopSupplies = components.count > 6 ? Double(components[6].trimmingCharacters(in: .whitespaces)) ?? 0 : 0
        
        // Parse GST flag (default to true)
        let applyGST = components.count > 7 ? parseBool(components[7].trimmingCharacters(in: .whitespaces)) : true
        
        // Parse PST flag (default to true)
        let applyPST = components.count > 8 ? parseBool(components[8].trimmingCharacters(in: .whitespaces)) : true
        
        return Tire(
            size: size,
            brand: brand,
            type: type,
            cost: cost,
            profitOverride: profitOverride,
            tireLevy: tireLevy,
            shopSupplies: shopSupplies,
            applyGST: applyGST,
            applyPST: applyPST,
            treadImageData: nil
        )
    }
    
    /// Parse a CSV line handling quoted values
    private func parseCSVLine(_ line: String) -> [String] {
        var components: [String] = []
        var currentComponent = ""
        var insideQuotes = false
        
        for char in line {
            if char == "\"" {
                insideQuotes.toggle()
            } else if char == "," && !insideQuotes {
                components.append(currentComponent)
                currentComponent = ""
            } else {
                currentComponent.append(char)
            }
        }
        
        // Add the last component
        components.append(currentComponent)
        
        return components
    }
    
    /// Parse tire type from string
    private func parseTireType(_ string: String) -> TireType {
        let normalized = string.lowercased()
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "-", with: "")
        
        if normalized.contains("allseason") || normalized == "as" {
            return .allSeason
        } else if normalized.contains("allweather") || normalized == "aw" {
            return .allWeather
        } else if normalized.contains("winter") || normalized.contains("snow") || normalized == "w" {
            return .winter
        } else {
            return .allSeason // Default
        }
    }
    
    /// Parse boolean from various string formats
    private func parseBool(_ string: String) -> Bool {
        let normalized = string.lowercased().trimmingCharacters(in: .whitespaces)
        return normalized == "true" || normalized == "yes" || normalized == "y" || normalized == "1"
    }
    
    /// Generate a sample CSV template
    static func generateTemplate() -> String {
        """
        Size,Brand,Type,Cost,ProfitOverride,TireLevy,ShopSupplies,ApplyGST,ApplyPST
        205/55R16,Michelin,All Season,120.00,25.00,6.50,2.00,true,true
        225/45R17,Bridgestone,Winter,150.00,,6.50,2.50,true,true
        235/60R18,Goodyear,All Weather,180.00,30.00,6.50,3.00,true,false
        """
    }
}

// MARK: - Import Error

enum ImportError: LocalizedError {
    case emptyFile
    case noValidData
    case invalidFormat(String)
    case fileReadError(String)
    
    var errorDescription: String? {
        switch self {
        case .emptyFile:
            return "The file is empty"
        case .noValidData:
            return "No valid tire data found in the file"
        case .invalidFormat(let detail):
            return "Invalid format: \(detail)"
        case .fileReadError(let detail):
            return "Error reading file: \(detail)"
        }
    }
}

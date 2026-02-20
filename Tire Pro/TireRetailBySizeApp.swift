//
//  TireRetailBySizeApp.swift
//  Tire shop App new app
//
//  Created by Parminder Singh Sekhon on 2026-02-18.
//

import SwiftUI

struct TireRetailBySizeApp: App {
    @StateObject private var store = TireStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
        }
    }
}


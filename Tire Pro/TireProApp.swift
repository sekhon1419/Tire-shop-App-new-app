//
//  TireProApp.swift
//  Tire Pro
//
//  Created by Parminder Singh Sekhon on 2026-02-18.
//

import SwiftUI

@main
struct TireProApp: App {
    // MARK: - State Objects
    
    @StateObject private var store = TireStore()
    @StateObject private var costVisibility = CostVisibility()
    @StateObject private var authManager = AuthenticationManager()
    
    init() {
        // Connect costVisibility with authManager
        Task { @MainActor in
            let cv = CostVisibility()
            let am = AuthenticationManager()
            cv.setAuthManager(am)
        }
    }
    
    // MARK: - Body
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(costVisibility)
                .environmentObject(authManager)
                .onAppear {
                    costVisibility.setAuthManager(authManager)
                }
        }
    }
}

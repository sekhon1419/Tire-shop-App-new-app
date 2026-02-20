//
//  ContentView.swift
//  Tire shop App new app
//

import SwiftUI
import UIKit   // ✅ must be at the top (because ShareSheet uses UIKit)

struct ContentView: View {
    @EnvironmentObject var store: TireStore
    @EnvironmentObject var costVisibility: CostVisibility
    @EnvironmentObject var authManager: AuthenticationManager
    @Environment(\.scenePhase) private var scenePhase

    @State private var searchText = ""
    @State private var showAdd = false
    @State private var showSettings = false
    @State private var showImport = false
    @FocusState private var isSearchFocused: Bool

    // Share sheet state
    @State private var shareSheetItems: [Any] = []
    @State private var showShareSheet = false

    private var filteredTires: [Tire] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return store.tires }

        return store.tires.filter { tire in
            tire.size.lowercased().contains(q) ||
            tire.brand.lowercased().contains(q) ||
            tire.type.rawValue.lowercased().contains(q)
        }
    }

    private func money(_ value: Double) -> String {
        value.formatted(.currency(code: "CAD"))
    }

    private func shareQuote(for tire: Tire) {
        let qty = 1
        let b = store.retailBreakdown(for: tire)

        let profitPerTire = max(0, tire.profitOverride ?? store.settings.defaultProfitAmount)
        let levyPerTire = max(0, tire.tireLevy)
        let suppliesPerTire = max(0, tire.shopSupplies)

        // b.subTotal is already (cost + profit + fees) per tire
        let subtotalPerTire = b.subTotal
        let subtotalSet = subtotalPerTire * Double(qty)

        let gstTotal = tire.applyGST ? subtotalSet * (store.settings.gstPercent / 100.0) : 0
        let pstTotal = tire.applyPST ? subtotalSet * (store.settings.pstPercent / 100.0) : 0
        let total = subtotalSet + gstTotal + pstTotal

        // Hide cost/profit if eye is OFF
        let costPerTire: Double? = costVisibility.showCost ? max(0, tire.cost) : nil
        let profitShare: Double? = costVisibility.showCost ? profitPerTire : nil

        guard let pdfURL = InvoicePrintService.quotePDFURL(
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
            tireSize: tire.size,
            tireBrand: tire.brand,
            tireType: tire.type.rawValue,
            qty: qty,
            costPerTire: costPerTire,
            profitPerTire: profitShare,
            levyPerTire: levyPerTire,
            suppliesPerTire: suppliesPerTire,
            gstPercent: store.settings.gstPercent,
            pstPercent: store.settings.pstPercent,
            applyGST: tire.applyGST,
            applyPST: tire.applyPST,
            subtotalPerTire: subtotalPerTire,
            gstTotal: gstTotal,
            pstTotal: pstTotal,
            total: total
        ) else { return }

        let summary = """
        Tire quote — \(store.settings.shopName ?? "Clearbrook Auto Repair")

        Size: \(tire.size)
        Brand: \(tire.brand.isEmpty ? "—" : tire.brand)
        Type: \(tire.type.rawValue)
        Quantity: \(qty)
        Total: \(money(total))
        """

        shareSheetItems = [pdfURL, summary]
        showShareSheet = true
    }

    var body: some View {
        NavigationStack {
            List {
                if filteredTires.isEmpty {
                    ContentUnavailableView(
                        "No tires found",
                        systemImage: "magnifyingglass",
                        description: Text("Try searching a size like 205/55R16.")
                    )
                    .listRowBackground(Color.clear)
                } else {
                    ForEach(filteredTires) { tire in
                        NavigationLink {
                            TireDetailView(tireID: tire.id)
                        } label: {
                            TireRow(tire: tire)
                        }
                        .listRowBackground(Color.blue.opacity(0.18).blendMode(.plusLighter))
                    }
                    .onDelete { indexSet in
                        let ids = indexSet.map { filteredTires[$0].id }
                        store.tires.removeAll { ids.contains($0.id) }
                        store.save()
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollDismissesKeyboard(.immediately)
            .scrollContentBackground(.hidden)
            .navigationTitle("Tire Retail")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showSettings = true } label: {
                        Image(systemName: "gearshape")
                    }
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showImport = true } label: {
                        Image(systemName: "square.and.arrow.down")
                    }
                    .accessibilityLabel("Import from Excel")
                }

                // Removed the share icon from the main toolbar
                ToolbarItemGroup(placement: .bottomBar) {
                    Button {
                        Task {
                            await costVisibility.toggle()
                        }
                    } label: {
                        Image(systemName: costVisibility.showCost ? "eye.slash" : "eye")
                            .frame(width: 36, height: 36)
                            .background(.ultraThinMaterial)
                            .clipShape(Circle())
                    }
                    .accessibilityLabel(costVisibility.showCost ? "Hide Cost" : "Show Cost")

                    Button { showAdd = true } label: {
                        Image(systemName: "plus.circle.fill")
                    }

                    Spacer()

                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(.secondary)

                        TextField("Search size (e.g., 205/55R16)", text: $searchText)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .submitLabel(.search)
                            .onSubmit { isSearchFocused = false }
                            .focused($isSearchFocused)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity)
                    .layoutPriority(1)
                    .background(
                        ZStack {
                            Rectangle().fill(.ultraThinMaterial)
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            Color.white.opacity(0.10),
                                            Color.white.opacity(0.02)
                                        ],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .blendMode(.plusLighter)
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.15), lineWidth: 0.5)
                                .blendMode(.overlay)
                        }
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .shadow(color: Color.black.opacity(0.25), radius: 10, x: 0, y: 4)
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(isSearchFocused ? Color.white.opacity(0.35) : Color.clear, lineWidth: 1)
                    )
                }
            }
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
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .background {
                    costVisibility.showCost = false
                }
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environmentObject(store)
                .environmentObject(costVisibility)
                .environmentObject(authManager)
        }
        .sheet(isPresented: $showAdd) {
            AddEditTireView(mode: .add)
                .environmentObject(store)
                .environmentObject(costVisibility)
        }
        .sheet(isPresented: $showImport) {
            ImportTireView()
                .environmentObject(store)
        }
        .sheet(isPresented: $showShareSheet) {
            ShareSheet(activityItems: shareSheetItems)
        }
        .sheet(isPresented: $costVisibility.showPINEntry) {
            PINEntryView()
                .environmentObject(authManager)
                .onDisappear {
                    if authManager.isAuthenticated {
                        costVisibility.showCost = true
                    }
                }
        }
    }
}

// MARK: - Row

private struct TireRow: View {
    @EnvironmentObject var store: TireStore
    @EnvironmentObject var costVisibility: CostVisibility
    let tire: Tire

    var body: some View {
        let breakdown = store.retailBreakdown(for: tire)

        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(tire.size).font(.headline)
                Text(tire.type.rawValue)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if !tire.brand.isEmpty {
                    Text(tire.brand)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(breakdown.total, format: .currency(code: "CAD"))
                    .font(.headline)

                if costVisibility.showCost {
                    Text("Cost \(tire.cost, format: .currency(code: "CAD"))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Share Sheet

struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]
    let applicationActivities: [UIActivity]? = nil

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: applicationActivities)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Previews

#Preview {
    ContentView()
        .environmentObject(TireStore())
        .environmentObject(CostVisibility())
}

#Preview {
    TireRow(tire: .sample)
        .environmentObject(TireStore())
        .environmentObject(CostVisibility())
}

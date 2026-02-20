//
//  ImportTireView.swift
//  Tire Pro
//
//  Created by Parminder Singh Sekhon on 2026-02-19.
//

import SwiftUI
import UniformTypeIdentifiers
import UIKit

struct ImportTireView: View {
    @EnvironmentObject var store: TireStore
    @Environment(\.dismiss) private var dismiss
    
    @StateObject private var importer = TireImporter()
    @State private var showFilePicker = false
    @State private var showPreview = false
    @State private var showSuccessAlert = false
    @State private var importCount = 0
    @State private var showDocumentExporter = false
    @State private var templateDocument: CSVDocument?
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Import from Excel", systemImage: "doc.text.fill")
                            .font(.headline)
                        
                        Text("You can import tire data from an Excel file exported as CSV format.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        
                        Button {
                            showFilePicker = true
                        } label: {
                            HStack {
                                Image(systemName: "square.and.arrow.down")
                                Text("Choose CSV File")
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .disabled(importer.isImporting)
                        
                        if importer.isImporting {
                            HStack {
                                ProgressView()
                                    .controlSize(.small)
                                Text("Importing...")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(.vertical, 8)
                }
                
                Section("CSV Format") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Required columns:")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            FormatRow(title: "Size", example: "205/55R16", required: true)
                            FormatRow(title: "Brand", example: "Michelin", required: true)
                            FormatRow(title: "Type", example: "All Season, Winter, All Weather", required: true)
                            FormatRow(title: "Cost", example: "120.00", required: false)
                            FormatRow(title: "ProfitOverride", example: "25.00 (or empty)", required: false)
                            FormatRow(title: "TireLevy", example: "6.50", required: false)
                            FormatRow(title: "ShopSupplies", example: "2.00", required: false)
                            FormatRow(title: "ApplyGST", example: "true/false", required: false)
                            FormatRow(title: "ApplyPST", example: "true/false", required: false)
                        }
                        .font(.caption)
                    }
                }
                
                Section("Export from Excel") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("How to export from Excel:")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        
                        VStack(alignment: .leading, spacing: 6) {
                            StepRow(number: 1, text: "Open your Excel file")
                            StepRow(number: 2, text: "Click File → Save As")
                            StepRow(number: 3, text: "Choose 'CSV UTF-8 (Comma delimited)'")
                            StepRow(number: 4, text: "Save and import here")
                        }
                        .font(.caption)
                    }
                }
                
                Section {
                    Button {
                        downloadTemplate()
                    } label: {
                        HStack {
                            Image(systemName: "arrow.down.doc")
                            Text("Download Sample Template")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
            }
            .listStyle(.insetGrouped)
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
            .navigationTitle("Import Tires")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        dismiss()
                    }
                }
            }
            .fileImporter(
                isPresented: $showFilePicker,
                allowedContentTypes: [.commaSeparatedText, .text, .plainText],
                allowsMultipleSelection: false
            ) { result in
                handleFileSelection(result)
            }
            .alert("Import Successful", isPresented: $showSuccessAlert) {
                Button("OK") {
                    dismiss()
                }
            } message: {
                Text("Successfully imported \(importCount) tire(s)")
            }
            .alert("Import Error", isPresented: .constant(importer.errorMessage != nil)) {
                Button("OK") {
                    importer.errorMessage = nil
                }
            } message: {
                if let error = importer.errorMessage {
                    Text(error)
                }
            }
            .sheet(isPresented: $showPreview) {
                ImportPreviewView(
                    importer: importer,
                    onConfirm: {
                        confirmImport()
                    },
                    onCancel: {
                        showPreview = false
                        importer.importedTires = []
                    }
                )
                .environmentObject(store)
            }
            .fileExporter(
                isPresented: $showDocumentExporter,
                document: templateDocument,
                contentType: .commaSeparatedText,
                defaultFilename: "tire_import_template.csv"
            ) { result in
                switch result {
                case .success(let url):
                    print("Template saved to: \(url)")
                case .failure(let error):
                    importer.errorMessage = "Failed to save template: \(error.localizedDescription)"
                }
                templateDocument = nil
            }
        }
    }
    
    private func handleFileSelection(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            
            // Start accessing the security-scoped resource
            guard url.startAccessingSecurityScopedResource() else {
                importer.errorMessage = "Unable to access the file"
                return
            }
            
            defer { url.stopAccessingSecurityScopedResource() }
            
            Task {
                let result = await importer.importFromCSV(url: url)
                
                switch result {
                case .success(let tires):
                    if !tires.isEmpty {
                        showPreview = true
                    }
                case .failure(let error):
                    importer.errorMessage = error.localizedDescription
                }
            }
            
        case .failure(let error):
            importer.errorMessage = error.localizedDescription
        }
    }
    
    private func confirmImport() {
        // The tires are already in importer.importedTires with any images added
        for tire in importer.importedTires {
            store.addTire(tire)
        }
        
        importCount = importer.importedTires.count
        showPreview = false
        showSuccessAlert = true
    }
    
    private func downloadTemplate() {
        let template = TireImporter.generateTemplate()
        templateDocument = CSVDocument(content: template)
        showDocumentExporter = true
    }
}

// MARK: - Supporting Views

private struct FormatRow: View {
    let title: String
    let example: String
    let required: Bool
    
    var body: some View {
        HStack(alignment: .top) {
            Text(title)
                .fontWeight(.medium)
                .frame(width: 100, alignment: .leading)
            
            if required {
                Text("*")
                    .foregroundStyle(.red)
            }
            
            Text(example)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct StepRow: View {
    let number: Int
    let text: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text("\(number).")
                .fontWeight(.semibold)
                .foregroundStyle(.blue)
                .frame(width: 20, alignment: .leading)
            
            Text(text)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Preview View

struct ImportPreviewView: View {
    @EnvironmentObject var store: TireStore
    @Environment(\.dismiss) private var dismiss
    
    @ObservedObject var importer: TireImporter
    let onConfirm: () -> Void
    let onCancel: () -> Void
    
    @State private var showImagePicker = false
    @State private var selectedTireIndex: Int?
    @State private var imagePickerSource: UIImagePickerController.SourceType = .photoLibrary
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Found \(importer.importedTires.count) tire(s) to import")
                        .font(.headline)
                    
                    Text("Tap 'Add Tread Photo' to add pictures before importing")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Section("Preview") {
                    ForEach(Array(importer.importedTires.enumerated()), id: \.element.id) { index, tire in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(tire.size)
                                    .font(.headline)
                                Spacer()
                                Text(tire.cost, format: .currency(code: "CAD"))
                                    .font(.subheadline)
                            }
                            
                            HStack {
                                Text(tire.brand)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text(tire.type.rawValue)
                                    .font(.caption)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.blue.opacity(0.2))
                                    .clipShape(Capsule())
                            }
                            
                            // Tread image section
                            if let imageData = tire.treadImageData,
                               let uiImage = UIImage(data: imageData) {
                                HStack {
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 60, height: 60)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                    
                                    Text("Tread photo added")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    
                                    Spacer()
                                    
                                    Button("Change") {
                                        selectedTireIndex = index
                                        imagePickerSource = .photoLibrary
                                        showImagePicker = true
                                    }
                                    .font(.caption)
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                                }
                            } else {
                                HStack(spacing: 12) {
                                    Button {
                                        selectedTireIndex = index
                                        imagePickerSource = .camera
                                        showImagePicker = true
                                    } label: {
                                        Label("Take Photo", systemImage: "camera")
                                            .font(.caption)
                                    }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                                    
                                    Button {
                                        selectedTireIndex = index
                                        imagePickerSource = .photoLibrary
                                        showImagePicker = true
                                    } label: {
                                        Label("Add Photo", systemImage: "photo")
                                            .font(.caption)
                                    }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .listStyle(.insetGrouped)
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
            .navigationTitle("Import Preview")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Import All") {
                        onConfirm()
                    }
                    .fontWeight(.semibold)
                }
                
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        onCancel()
                    }
                }
            }
            .sheet(isPresented: $showImagePicker) {
                ImagePicker(sourceType: imagePickerSource) { image in
                    if let index = selectedTireIndex,
                       let imageData = image.jpegData(compressionQuality: 0.8) {
                        importer.importedTires[index].treadImageData = imageData
                    }
                }
            }
        }
    }
}

// MARK: - CSV Document

struct CSVDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.commaSeparatedText] }
    
    var content: String
    
    init(content: String) {
        self.content = content
    }
    
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents,
              let string = String(data: data, encoding: .utf8)
        else {
            throw CocoaError(.fileReadCorruptFile)
        }
        content = string
    }
    
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let data = content.data(using: .utf8)!
        return .init(regularFileWithContents: data)
    }
}

// MARK: - Previews

#Preview {
    ImportTireView()
        .environmentObject(TireStore())
}

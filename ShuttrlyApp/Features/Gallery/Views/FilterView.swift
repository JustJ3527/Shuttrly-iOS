//
//  FilterView.swift
//  ShuttrlyApp
//
//  Created by Jules Antoine on 28/08/2025.
//

import SwiftUI
import Foundation

// MARK: - Filter View
// Allows users to filter photos by various criteria

struct FilterView: View {
    
    // MARK: - Properties
    
    @Binding var selectedTags: [String]
    @Binding var selectedCameraMake: String?
    @Binding var selectedCameraModel: String?
    @Binding var sortBy: SortOption
    
    let availableTags: [String]
    let availableCameraMakes: [String]
    let availableCameraModels: [String]
    let onApply: () -> Void
    
    @Environment(\.dismiss) private var dismiss
    @State private var tempSelectedTags: [String] = []
    @State private var tempSelectedCameraMake: String?
    @State private var tempSelectedCameraModel: String?
    @State private var tempSortBy: SortOption = .dateDesc
    
    // MARK: - Body
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    headerView
                    
                    // Sort section
                    sortSection
                    
                    // Tags section
                    if !availableTags.isEmpty {
                        tagsSection
                    }
                    
                    // Camera section
                    cameraSection
                    
                    // Bottom padding
                    Spacer(minLength: 20)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
            }
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(.accentColor)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Apply") {
                        applyFilters()
                    }
                    .fontWeight(.semibold)
                    .foregroundColor(.accentColor)
                }
            }
            .appBackground()
        }
        .onAppear {
            setupTempValues()
            // Force reload camera lists when filter view appears
            // This will be handled by the parent view
        }
    }
    
    // MARK: - Header View
    
    private var headerView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Filter & Sort")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.primary)
            
            Text("Customize your photo gallery view")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    // MARK: - Sort Section
    
    private var sortSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "arrow.up.arrow.down")
                    .foregroundColor(.accentColor)
                    .font(.title3)
                
                Text("Sort By")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
            }
            
            Picker("Sort Option", selection: $tempSortBy) {
                ForEach(SortOption.allCases, id: \.self) { option in
                    Text(option.displayName).tag(option)
                }
            }
            .pickerStyle(.segmented)
        }
        .padding(20)
        .modifier(LiquidGlassModifier())
    }
    
    // MARK: - Tags Section
    
    private var tagsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "tag")
                    .foregroundColor(.accentColor)
                    .font(.title3)
                
                Text("Tags")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                if !tempSelectedTags.isEmpty {
                    Text("\(tempSelectedTags.count) selected")
                        .font(.caption)
                        .foregroundColor(.accentColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.accentColor.opacity(0.1))
                        .cornerRadius(8)
                }
            }
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                ForEach(availableTags, id: \.self) { tag in
                    TagChip(
                        tag: tag,
                        isSelected: tempSelectedTags.contains(tag),
                        onTap: {
                            toggleTag(tag)
                        }
                    )
                }
            }
        }
        .padding(20)
        .modifier(LiquidGlassModifier())
    }
    
    // MARK: - Camera Section
    
    private var cameraSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Image(systemName: "camera")
                    .foregroundColor(.accentColor)
                    .font(.title3)
                
                Text("Camera")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
            }
            
            // Camera Make
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Camera Make")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)
                    
                    Spacer()
                    
                    if tempSelectedCameraMake != nil {
                        Text("1 selected")
                            .font(.caption)
                            .foregroundColor(.accentColor)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.accentColor.opacity(0.1))
                            .cornerRadius(6)
                    }
                }
                
                if availableCameraMakes.isEmpty {
                    HStack {
                        Image(systemName: "info.circle")
                            .foregroundColor(.secondary)
                            .font(.caption)
                        Text("No camera makes available")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 8)
                } else {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                        ForEach(availableCameraMakes, id: \.self) { make in
                            CameraFilterTag(
                                text: make,
                                isSelected: tempSelectedCameraMake == make,
                                onTap: {
                                    tempSelectedCameraMake = tempSelectedCameraMake == make ? nil : make
                                }
                            )
                        }
                    }
                }
            }
            
            Divider()
                .background(Color.secondary.opacity(0.3))
            
            // Camera Model
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Camera Model")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)
                    
                    Spacer()
                    
                    if tempSelectedCameraModel != nil {
                        Text("1 selected")
                            .font(.caption)
                            .foregroundColor(.accentColor)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.accentColor.opacity(0.1))
                            .cornerRadius(6)
                    }
                }
                
                if availableCameraModels.isEmpty {
                    HStack {
                        Image(systemName: "info.circle")
                            .foregroundColor(.secondary)
                            .font(.caption)
                        Text("No camera models available")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 8)
                } else {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                        ForEach(availableCameraModels, id: \.self) { model in
                            CameraFilterTag(
                                text: model,
                                isSelected: tempSelectedCameraModel == model,
                                onTap: {
                                    tempSelectedCameraModel = tempSelectedCameraModel == model ? nil : model
                                }
                            )
                        }
                    }
                }
            }
        }
        .padding(20)
        .modifier(LiquidGlassModifier())
    }
    
    // MARK: - Private Methods
    
    private func setupTempValues() {
        tempSelectedTags = selectedTags
        tempSelectedCameraMake = selectedCameraMake
        tempSelectedCameraModel = selectedCameraModel
        tempSortBy = sortBy
    }
    
    private func toggleTag(_ tag: String) {
        if tempSelectedTags.contains(tag) {
            tempSelectedTags.removeAll { $0 == tag }
        } else {
            tempSelectedTags.append(tag)
        }
    }
    
    private func applyFilters() {
        selectedTags = tempSelectedTags
        selectedCameraMake = tempSelectedCameraMake
        selectedCameraModel = tempSelectedCameraModel
        sortBy = tempSortBy
        
        onApply()
        dismiss()
    }
}

// MARK: - Tag Chip Component

struct TagChip: View {
    let tag: String
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 4) {
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.caption2)
                        .fontWeight(.bold)
                }
                
                Text(tag.hasPrefix("#") ? tag : "#\(tag)")
                    .font(.caption)
                    .fontWeight(.medium)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(isSelected ? Color.accentColor : Color(UIColor.systemGray5))
                    .shadow(
                        color: isSelected ? Color.accentColor.opacity(0.3) : Color.clear,
                        radius: isSelected ? 4 : 0,
                        x: 0,
                        y: isSelected ? 2 : 0
                    )
            )
            .foregroundColor(isSelected ? .white : .primary)
            .scaleEffect(isSelected ? 1.05 : 1.0)
            .animation(.easeInOut(duration: 0.2), value: isSelected)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Camera Filter Tag

struct CameraFilterTag: View {
    let text: String
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 4) {
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.caption2)
                        .fontWeight(.bold)
                }
                
                Text(text)
                    .font(.caption)
                    .fontWeight(.medium)
                    .lineLimit(1)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(isSelected ? Color.accentColor : Color(UIColor.systemGray5))
                    .shadow(
                        color: isSelected ? Color.accentColor.opacity(0.3) : Color.clear,
                        radius: isSelected ? 4 : 0,
                        x: 0,
                        y: isSelected ? 2 : 0
                    )
            )
            .foregroundColor(isSelected ? .white : .primary)
            .scaleEffect(isSelected ? 1.05 : 1.0)
            .animation(.easeInOut(duration: 0.2), value: isSelected)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Preview

#Preview {
    FilterView(
        selectedTags: .constant([]),
        selectedCameraMake: .constant(nil),
        selectedCameraModel: .constant(nil),
        sortBy: .constant(.dateDesc),
        availableTags: ["nature", "portrait", "landscape", "street", "macro"],
        availableCameraMakes: ["Canon", "Nikon", "Sony"],
        availableCameraModels: ["EOS R5", "D850", "A7R IV"],
        onApply: {}
    )
}

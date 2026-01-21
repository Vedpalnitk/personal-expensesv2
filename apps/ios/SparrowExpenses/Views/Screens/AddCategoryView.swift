//
//  AddCategoryView.swift
//  SparrowExpenses
//

import SwiftUI
import SwiftData

struct AddCategoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var selectedIcon = "folder"
    @State private var selectedColor = Color.blue

    private let icons = [
        "folder", "cart", "car", "house", "fork.knife",
        "cup.and.saucer", "gift", "heart", "star", "airplane",
        "tram", "bus", "medical.thermometer", "pills", "cross.case",
        "book", "graduationcap", "music.note", "gamecontroller", "tv",
        "film", "ticket", "figure.run", "dumbbell", "sportscourt"
    ]

    private let colors: [Color] = [
        .blue, .purple, .pink, .red, .orange,
        .yellow, .green, .mint, .teal, .cyan,
        .indigo, .brown
    ]

    private var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Category Name", text: $name)
                }

                Section("Icon") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 16) {
                        ForEach(icons, id: \.self) { icon in
                            Image(systemName: icon)
                                .font(DesignTokensV6.Typography.title2)
                                .frame(width: 44, height: 44)
                                .background(
                                    selectedIcon == icon ? selectedColor.opacity(0.2) : Color.clear,
                                    in: RoundedRectangle(cornerRadius: 10)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(selectedIcon == icon ? selectedColor : .clear, lineWidth: 2)
                                )
                                .onTapGesture {
                                    selectedIcon = icon
                                }
                        }
                    }
                    .padding(.vertical, 8)
                }

                Section("Color") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                        ForEach(colors, id: \.self) { color in
                            Circle()
                                .fill(color)
                                .frame(width: 36, height: 36)
                                .overlay(
                                    Circle()
                                        .stroke(Color.primary, lineWidth: selectedColor == color ? 3 : 0)
                                        .padding(2)
                                )
                                .onTapGesture {
                                    selectedColor = color
                                }
                        }
                    }
                    .padding(.vertical, 8)
                }

                Section {
                    HStack {
                        Spacer()
                        Label(name.isEmpty ? "Category" : name, systemImage: selectedIcon)
                            .font(DesignTokensV6.Typography.headline)
                            .foregroundStyle(selectedColor)
                        Spacer()
                    }
                } header: {
                    Text("Preview")
                }
            }
            .navigationTitle("New Category")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveCategory()
                    }
                    .fontWeight(.light)
                    .disabled(!isValid)
                }
            }
        }
    }

    private func saveCategory() {
        let hexColor = selectedColor.toHex() ?? "007AFF"
        let category = Category(
            name: name.trimmingCharacters(in: .whitespaces),
            icon: selectedIcon,
            colorHex: hexColor
        )
        modelContext.insert(category)
        dismiss()
    }
}

#Preview {
    AddCategoryView()
        .modelContainer(for: Category.self, inMemory: true)
}

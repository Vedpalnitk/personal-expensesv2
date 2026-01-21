//
//  EditCategoryView.swift
//  SparrowExpenses
//

import SwiftUI
import SwiftData

struct EditCategoryView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var category: Category

    @State private var name: String
    @State private var selectedIcon: String
    @State private var selectedColor: Color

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

    init(category: Category) {
        self.category = category
        _name = State(initialValue: category.name)
        _selectedIcon = State(initialValue: category.icon)
        _selectedColor = State(initialValue: category.color)
    }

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

                Section("Statistics") {
                    LabeledContent("Total Expenses", value: "\(category.expenses.count)")
                    LabeledContent("Total Amount", value: category.totalExpenses.asCurrency)
                }
            }
            .navigationTitle("Edit Category")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveChanges()
                    }
                    .fontWeight(.light)
                    .disabled(!isValid)
                }
            }
        }
    }

    private func saveChanges() {
        category.name = name.trimmingCharacters(in: .whitespaces)
        category.icon = selectedIcon
        category.colorHex = selectedColor.toHex() ?? "007AFF"
        dismiss()
    }
}

#Preview {
    let category = Category(name: "Food", icon: "fork.knife", colorHex: "FF6B6B")
    return EditCategoryView(category: category)
        .modelContainer(for: Category.self, inMemory: true)
}

//
//  DataService.swift
//  SparrowExpenses
//

import Foundation
import SwiftData

struct DataService {
    static let defaultCategories: [(name: String, icon: String, color: String)] = [
        ("Food & Dining", "fork.knife", "FF6B6B"),
        ("Transportation", "car.fill", "4ECDC4"),
        ("Shopping", "cart.fill", "45B7D1"),
        ("Entertainment", "tv.fill", "96CEB4"),
        ("Bills & Utilities", "bolt.fill", "FFEAA7"),
        ("Healthcare", "cross.case.fill", "DDA0DD"),
        ("Travel", "airplane", "74B9FF"),
        ("Education", "book.fill", "A29BFE"),
        ("Groceries", "basket.fill", "55EFC4"),
        ("Other", "ellipsis.circle.fill", "636E72")
    ]

    static func seedDefaultCategories(in context: ModelContext) {
        // Check if categories already exist
        let descriptor = FetchDescriptor<Category>()

        do {
            let existingCategories = try context.fetch(descriptor)
            if !existingCategories.isEmpty {
                return // Categories already seeded
            }

            for categoryData in defaultCategories {
                let category = Category(
                    name: categoryData.name,
                    icon: categoryData.icon,
                    colorHex: categoryData.color
                )
                context.insert(category)
            }
        } catch {
            print("Error seeding categories: \(error)")
        }
    }
}

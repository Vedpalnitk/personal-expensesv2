//
//  ThemeMode.swift
//  SparrowExpenses
//

import Foundation

enum ThemeMode: String {
    case dark
    case night
}

enum ThemeModeStore {
    static let key = "appearance"

    static func current() -> ThemeMode {
        sanitized(UserDefaults.standard.string(forKey: key))
    }

    static func sanitized(_ value: String?) -> ThemeMode {
        switch value {
        case ThemeMode.night.rawValue:
            return .night
        case ThemeMode.dark.rawValue:
            fallthrough
        default:
            return .dark
        }
    }
}

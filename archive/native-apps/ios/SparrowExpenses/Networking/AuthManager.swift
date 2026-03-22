//
//  AuthManager.swift
//  SparrowExpenses
//
//  Manages authentication state and secure token storage
//

import Foundation
import Security
import SwiftUI
import Combine

@MainActor
class AuthManager: ObservableObject {
    static let shared = AuthManager()

    @Published var isAuthenticated = false
    @Published var currentUser: User?
    @Published var activeFolio: Folio?

    private init() {
        // Check if we have a stored token on init
        isAuthenticated = token != nil
    }

    // MARK: - Token Management

    var token: String? {
        get { KeychainHelper.get(key: Config.sessionTokenKey) }
        set {
            if let value = newValue {
                KeychainHelper.save(key: Config.sessionTokenKey, value: value)
                isAuthenticated = true
            } else {
                KeychainHelper.delete(key: Config.sessionTokenKey)
                isAuthenticated = false
                currentUser = nil
                activeFolio = nil
            }
        }
    }

    // MARK: - Session Management

    func setSession(user: User, folio: Folio?, token: String) {
        self.token = token
        self.currentUser = user
        self.activeFolio = folio
        self.isAuthenticated = true
    }

    func clearSession() {
        token = nil
        currentUser = nil
        activeFolio = nil
        isAuthenticated = false
    }

    func updateUser(_ user: User) {
        self.currentUser = user
    }

    func updateFolio(_ folio: Folio?) {
        self.activeFolio = folio
    }
}

// MARK: - Keychain Helper

private enum KeychainHelper {
    static func save(key: String, value: String) {
        guard let data = value.data(using: .utf8) else {
            print("⚠️ Keychain: Failed to convert value to data")
            return
        }

        // Delete any existing item
        delete(key: key)

        // Add new item
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        let status = SecItemAdd(query as CFDictionary, nil)
        if status == errSecSuccess {
            print("✅ Keychain: Saved token successfully")
        } else {
            print("❌ Keychain: Failed to save token, status: \(status)")
            // Fallback to UserDefaults for simulator
            UserDefaults.standard.set(value, forKey: key)
            print("📦 UserDefaults: Saved token as fallback")
        }
    }

    static func get(key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        if status == errSecSuccess,
           let data = result as? Data,
           let string = String(data: data, encoding: .utf8) {
            print("✅ Keychain: Retrieved token")
            return string
        }

        // Fallback to UserDefaults
        if let fallback = UserDefaults.standard.string(forKey: key) {
            print("📦 UserDefaults: Retrieved token from fallback")
            return fallback
        }

        print("⚠️ Keychain: No token found, status: \(status)")
        return nil
    }

    static func delete(key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]

        SecItemDelete(query as CFDictionary)
        UserDefaults.standard.removeObject(forKey: key)
    }
}

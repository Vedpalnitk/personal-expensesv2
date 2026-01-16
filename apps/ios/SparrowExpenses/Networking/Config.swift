//
//  Config.swift
//  SparrowExpenses
//
//  Environment configuration for API endpoints
//

import Foundation

enum AppEnvironment {
    case development
    case production

    var apiBaseURL: String {
        switch self {
        case .development:
            // Local Next.js server
            return "http://localhost:5001/api"
        case .production:
            // Production API URL - update when deployed
            return "https://api.sparrowexpenses.com/api"
        }
    }

    var webBaseURL: String {
        switch self {
        case .development:
            return "http://localhost:5001"
        case .production:
            return "https://sparrowexpenses.com"
        }
    }
}

enum Config {
    #if DEBUG
    static let environment: AppEnvironment = .development
    #else
    static let environment: AppEnvironment = .production
    #endif

    static var apiBaseURL: String {
        environment.apiBaseURL
    }

    static var webBaseURL: String {
        environment.webBaseURL
    }

    // Request timeout in seconds
    static let requestTimeout: TimeInterval = 30

    // Session token key for Keychain
    static let sessionTokenKey = "sparrow_session_token"

    // User defaults keys
    static let userDefaultsActivefolioKey = "active_folio_id"
}

//
//  APIError.swift
//  SparrowExpenses
//
//  API error types and handling
//

import Foundation

/// API error response from server
struct APIErrorResponse: Codable {
    let error: String
    let details: [String: String]?
}

/// Application API errors
enum APIError: LocalizedError {
    case invalidURL
    case invalidResponse
    case decodingError(Error)
    case encodingError(Error)
    case unauthorized
    case forbidden
    case notFound
    case serverError(String)
    case networkError(Error)
    case unknown(Int)
    case noData
    case sessionExpired

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL"
        case .invalidResponse:
            return "Invalid response from server"
        case .decodingError(let error):
            return "Failed to decode response: \(error.localizedDescription)"
        case .encodingError(let error):
            return "Failed to encode request: \(error.localizedDescription)"
        case .unauthorized:
            return "Please log in to continue"
        case .forbidden:
            return "You don't have permission to perform this action"
        case .notFound:
            return "Resource not found"
        case .serverError(let message):
            return message
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .unknown(let statusCode):
            return "Unknown error (status code: \(statusCode))"
        case .noData:
            return "No data received from server"
        case .sessionExpired:
            return "Your session has expired. Please log in again"
        }
    }

    var isAuthError: Bool {
        switch self {
        case .unauthorized, .sessionExpired:
            return true
        default:
            return false
        }
    }
}

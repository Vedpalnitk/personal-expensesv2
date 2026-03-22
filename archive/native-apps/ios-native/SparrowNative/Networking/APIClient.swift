import Foundation

enum APIClientError: LocalizedError {
    case invalidURL
    case requestFailed(statusCode: Int, message: String?)
    case decodingFailed(message: String?)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid server URL."
        case .requestFailed(_, let message), .decodingFailed(let message):
            return message
        }
    }
}

private struct APIErrorResponse: Decodable {
    let error: String?
}

struct APIClient {
    private let session: URLSession
    private let config: APIConfig

    init(config: APIConfig = .default, session: URLSession = .shared) {
        self.config = config
        self.session = session
    }

    func send<T: Decodable>(_ request: APIRequest, token: String? = nil, decode type: T.Type) async throws -> T {
        var components = URLComponents(url: config.baseURL, resolvingAgainstBaseURL: false)
        components?.path = request.path
        components?.queryItems = request.queryItems.isEmpty ? nil : request.queryItems

        guard let url = components?.url else {
            throw APIClientError.invalidURL
        }

        var urlRequest = URLRequest(url: url, timeoutInterval: config.requestTimeout)
        urlRequest.httpMethod = request.method
        urlRequest.httpBody = request.body
        urlRequest.setValue("application/json", forHTTPHeaderField: "Accept")

        if request.body != nil {
            urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        if let token {
            urlRequest.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        request.headers.forEach { key, value in
            urlRequest.setValue(value, forHTTPHeaderField: key)
        }

        let (data, response) = try await session.data(for: urlRequest)

        guard let http = response as? HTTPURLResponse else {
            throw APIClientError.requestFailed(statusCode: -1, message: "Invalid server response.")
        }

        guard (200...299).contains(http.statusCode) else {
            let message = (try? JSONDecoder().decode(APIErrorResponse.self, from: data).error)
                ?? HTTPURLResponse.localizedString(forStatusCode: http.statusCode).capitalized
            throw APIClientError.requestFailed(statusCode: http.statusCode, message: message)
        }

        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            throw APIClientError.decodingFailed(message: "Unable to read server response.")
        }
    }
}

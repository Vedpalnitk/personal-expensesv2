import Foundation

enum APIClientError: Error {
    case invalidURL
    case requestFailed(statusCode: Int)
    case decodingFailed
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
            throw APIClientError.requestFailed(statusCode: -1)
        }

        guard (200...299).contains(http.statusCode) else {
            throw APIClientError.requestFailed(statusCode: http.statusCode)
        }

        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            throw APIClientError.decodingFailed
        }
    }
}

import Foundation

struct APIConfig {
    var baseURL: URL
    var requestTimeout: TimeInterval

    static let `default` = APIConfig(
        baseURL: URL(string: "http://127.0.0.1:5001")!,
        requestTimeout: 30
    )
}

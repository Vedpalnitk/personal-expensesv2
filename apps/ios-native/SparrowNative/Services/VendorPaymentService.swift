import Foundation

struct VendorPaymentService {
    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    func fetchVendorPayments(token: String) async throws -> [VendorPaymentRecord] {
        let request = APIRequest(path: Endpoints.vendorPayments)
        let response = try await client.send(request, token: token, decode: VendorPaymentsResponse.self)
        return response.vendorPayments
    }
}

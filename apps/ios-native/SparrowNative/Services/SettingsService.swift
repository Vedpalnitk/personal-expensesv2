import Foundation

struct SettingsService {
    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    func fetchSettings(token: String) async throws -> SettingsMetadataResponse {
        let request = APIRequest(path: Endpoints.metadata)
        return try await client.send(request, token: token, decode: SettingsMetadataResponse.self)
    }

    func saveCurrencies(token: String, primary: String, secondary: String?) async throws {
        let body = try JSONEncoder().encode(
            CurrencySettingsPayload(
                primaryCurrency: primary,
                secondaryCurrency: secondary,
                setupCurrencyConfirmed: true
            )
        )
        let request = APIRequest(path: Endpoints.metadata, method: "POST", body: body)
        _ = try await client.send(request, token: token, decode: SettingsMutationResponse.self)
    }

    func saveSelectedCategories(token: String, ids: [String]) async throws {
        let body = try JSONEncoder().encode(CategorySelectionPayload(selectedCategoryIds: ids))
        let request = APIRequest(path: Endpoints.metadata, method: "POST", body: body)
        _ = try await client.send(request, token: token, decode: SettingsMutationResponse.self)
    }

    func createCategory(
        token: String,
        name: String,
        kind: CategoryKind,
        group: String? = nil
    ) async throws -> MetadataCategory {
        let body = try JSONEncoder().encode(CreateCategoryPayload(name: name, kind: kind, group: group))
        let request = APIRequest(path: Endpoints.metadataCategories, method: "POST", body: body)
        let response = try await client.send(request, token: token, decode: CategoryMutationResponse.self)
        return response.category
    }

    func renameCategory(token: String, id: String, name: String) async throws -> MetadataCategory {
        let body = try JSONEncoder().encode(RenameCategoryPayload(id: id, name: name))
        let request = APIRequest(path: Endpoints.metadataCategories, method: "PUT", body: body)
        let response = try await client.send(request, token: token, decode: CategoryMutationResponse.self)
        return response.category
    }
}

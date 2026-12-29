import Foundation
import SwiftDevTools

protocol PostAPIService: Sendable {
    func fetchPosts() async throws -> [Post]
}

struct PostAPIServiceImpl: PostAPIService {
    private let transport: any NetworkTransport

    init(transport: any NetworkTransport = SwiftDevToolsNetwork.shared) {
        self.transport = transport
    }

    init(configuration: URLSessionConfiguration) {
        self.init(transport: SwiftDevToolsNetwork.makeTransport(configuration: configuration))
    }

    func fetchPosts() async throws -> [Post] {
        guard let url = URL(string: "https://jsonplaceholder.typicode.com/posts") else {
            throw APIError.invalidURL
        }

        let (data, response) = try await transport.data(from: url)
        guard let response = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        guard (200...299).contains(response.statusCode) else {
            throw APIError.httpStatus(response.statusCode)
        }

        return try JSONDecoder().decode([Post].self, from: data)
    }
}

private enum APIError: LocalizedError, Sendable {
    case invalidURL
    case invalidResponse
    case httpStatus(Int)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "The request URL is invalid."
        case .invalidResponse:
            return "The server returned an invalid response."
        case .httpStatus(let statusCode):
            return "The server returned HTTP status " + String(statusCode) + "."
        }
    }
}

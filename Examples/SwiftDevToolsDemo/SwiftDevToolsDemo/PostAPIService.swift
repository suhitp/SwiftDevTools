// PostAPIService.swift
import Foundation

protocol PostAPIService {
    func fetchPosts() async throws -> [Post]
}

struct PostAPIServiceImpl: PostAPIService {
    func fetchPosts() async throws -> [Post] {
        let url = URL(string: "https://jsonplaceholder.typicode.com/posts")!
        let (data, _) = try await URLSession.shared.data(from: url)
        return try JSONDecoder().decode([Post].self, from: data)
    }
}

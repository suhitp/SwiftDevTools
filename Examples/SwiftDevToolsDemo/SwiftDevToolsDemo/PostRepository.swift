// PostRepository.swift
import Foundation

protocol PostRepository: Sendable {
    func fetchPosts() async throws -> [Post]
}

struct PostRepositoryImpl: PostRepository {
    private let service: PostAPIService

    init(service: PostAPIService = PostAPIServiceImpl()) {
        self.service = service
    }

    func fetchPosts() async throws -> [Post] {
        try await service.fetchPosts()
    }
}

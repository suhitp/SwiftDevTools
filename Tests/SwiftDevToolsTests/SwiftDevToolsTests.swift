import Foundation
import Testing
@testable import SwiftDevTools
#if DEBUG
import Pulse
#endif

/// Only this test may touch the app-wide provider: settings lock after first use.
@Test func enableAppliesSessionConfiguration() async throws {
    SwiftDevTools.enable(sessionConfiguration: StubProtocol.configuration)

    let (data, _) = try await SwiftDevToolsNetwork.shared.data(from: URL(string: "https://enable.test")!)

    #expect(String(decoding: data, as: UTF8.self) == "stub")
}

@Test func settingsAfterFirstTransportAreIgnored() async throws {
    let provider = NetworkTransportProvider()
    provider.configure(loggingMode: .explicit, sessionConfiguration: StubProtocol.configuration)
    _ = provider.sharedTransport()

    #expect(provider.configure(loggingMode: .explicit, sessionConfiguration: .ephemeral))
    #expect(!provider.configure(loggingMode: .automatic, sessionConfiguration: .ephemeral))

    let (data, _) = try await provider.makeTransport().data(from: URL(string: "https://locked.test")!)
    #expect(String(decoding: data, as: UTF8.self) == "stub")
}

@Test func logMessageIsEvaluatedOnlyWhenLoggingIsOn() {
    var evaluations = 0
    func message() -> String {
        evaluations += 1
        return "message"
    }

    SwiftDevTools.log(message(), level: .error)

    #expect(evaluations == (SwiftDevTools.isEnabled ? 1 : 0))
}

#if DEBUG
@MainActor
@Test func sensitiveHeadersAreRedactedByDefault() async throws {
    let task = try await loggedTask(redactedHeaders: SwiftDevTools.defaultRedactedHeaders)

    let sent = try #require(task.originalRequest?.headers["Authorization"])
    let received = try #require(task.response?.headers["Set-Cookie"])
    #expect(!sent.contains("secret"))
    #expect(!received.contains("secret"))
}

@MainActor
@Test func redactionCanBeTurnedOff() async throws {
    let task = try await loggedTask(redactedHeaders: [])

    #expect(task.originalRequest?.headers["Authorization"] == "Bearer secret-token")
}

/// Sends one request through an explicit transport and returns what Pulse stored.
@MainActor
private func loggedTask(redactedHeaders: Set<String>) async throws -> NetworkTaskEntity {
    // The store outlives a test run, so each request needs its own host.
    let host = "\(UUID().uuidString.lowercased()).test"
    let provider = NetworkTransportProvider()
    provider.configure(
        loggingMode: .explicit,
        sessionConfiguration: StubProtocol.configuration,
        redactedHeaders: redactedHeaders
    )
    var request = URLRequest(url: URL(string: "https://\(host)")!)
    request.setValue("Bearer secret-token", forHTTPHeaderField: "Authorization")
    _ = try await provider.sharedTransport().data(for: request)

    // Pulse writes to its store in the background.
    for _ in 0..<50 {
        if let task = try LoggerStore.shared.tasks().first(where: { $0.url?.contains(host) == true }),
           task.response != nil {
            return task
        }
        try await Task.sleep(for: .milliseconds(100))
    }
    return try #require(nil as NetworkTaskEntity?, "Pulse stored no request for \(host)")
}
#endif

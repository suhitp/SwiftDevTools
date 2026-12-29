import Foundation
import Testing
import SwiftDevTools
#if DEBUG
import Pulse

/// Covers the SDK transport and a delegate-based session built by other code,
/// and checks that calling `enable` twice does not undo Pulse's swizzle.
@MainActor
@Test func automaticModeLogsAndRedacts() async throws {
    SwiftDevTools.enable(networkLogging: .automatic, sessionConfiguration: StubProtocol.configuration)
    SwiftDevTools.enable(networkLogging: .automatic, sessionConfiguration: StubProtocol.configuration)

    // The store outlives a test run, so each run needs its own hosts.
    let run = UUID().uuidString.lowercased()
    let sdkURL = URL(string: "https://sdk-\(run).test")!
    let otherURL = URL(string: "https://other-\(run).test")!

    var request = URLRequest(url: sdkURL)
    request.setValue("Bearer secret-token", forHTTPHeaderField: "Authorization")
    let (data, _) = try await SwiftDevToolsNetwork.shared.data(for: request)
    #expect(String(decoding: data, as: UTF8.self) == "stub")

    await withCheckedContinuation { continuation in
        let delegate = Completion { continuation.resume() }
        URLSession(configuration: StubProtocol.configuration, delegate: delegate, delegateQueue: nil)
            .dataTask(with: otherURL)
            .resume()
    }

    // Pulse writes to its store in the background.
    var tasks: [NetworkTaskEntity] = []
    for _ in 0..<50 where tasks.filter({ $0.response != nil }).count < 2 {
        try await Task.sleep(for: .milliseconds(100))
        tasks = try LoggerStore.shared.tasks().filter { $0.url?.contains(run) == true }
    }

    // One finished entry per request: nothing missing, pending or duplicated.
    #expect(tasks.count == 2)
    #expect(tasks.allSatisfy { $0.response != nil })
    let sdk = try #require(tasks.first { $0.url?.contains("sdk-") == true })
    #expect(sdk.responseBodySize == 4)
    let sent = try #require(sdk.originalRequest?.headers["Authorization"])
    #expect(!sent.contains("secret"))
}

private final class Completion: NSObject, URLSessionDataDelegate {
    private let done: @Sendable () -> Void

    init(_ done: @escaping @Sendable () -> Void) {
        self.done = done
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) {
        done()
    }
}
#endif

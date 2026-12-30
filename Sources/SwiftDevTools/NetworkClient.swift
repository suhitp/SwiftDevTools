import Foundation
import os

#if DEBUG
import Pulse
#endif

/// A concurrency-safe abstraction for request/response networking.
///
/// API and repository layers should depend on this protocol instead of a
/// concrete `URLSession` or Pulse type. SwiftDevTools supplies a default
/// implementation, while applications can inject their own implementation in
/// tests or when using another networking stack.
public protocol NetworkClient: Sendable {
    /// Loads a response for the supplied request.
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
}

public extension NetworkClient {
    /// Loads a response for a URL using a default request.
    func data(from url: URL) async throws -> (Data, URLResponse) {
        try await data(for: URLRequest(url: url))
    }
}

/// Adapts Foundation's URLSession to ``NetworkClient``.
///
/// With the default initializer, Debug builds use Pulse's explicit proxy and
/// Release builds use Foundation directly.
public struct URLSessionNetworkClient: NetworkClient, Sendable {
    #if DEBUG
    private enum Session: @unchecked Sendable {
        case pulse(URLSessionProxy)
        case foundation(URLSession)
    }

    private let session: Session
    #else
    private let session: URLSession
    #endif

    /// Creates a client using the SDK's currently configured logging mode.
    public init(configuration: URLSessionConfiguration = .default) {
        self = SwiftDevToolsNetwork.provider.makeClient(configuration: configuration)
    }

    /// Creates a client around an existing Foundation session.
    ///
    /// Pulse captures this session only if it was created after automatic
    /// registration and uses delegate-based tasks, which `data(for:)` here does
    /// not. Use the configuration initializer for reliable logging.
    public init(session: URLSession) {
        #if DEBUG
        self.session = .foundation(session)
        #else
        self.session = session
        #endif
    }

    init(configuration: URLSessionConfiguration, logger: ClientLogger) {
        let configuration = configuration.copy() as! URLSessionConfiguration
        #if DEBUG
        session = .pulse(URLSessionProxy(configuration: configuration, logger: logger))
        #else
        session = URLSession(configuration: configuration)
        #endif
    }

    public func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        #if DEBUG
        switch session {
        case .pulse(let session):
            return try await session.data(for: request, delegate: nil)
        case .foundation(let session):
            return try await session.data(for: request)
        }
        #else
        try await session.data(for: request)
        #endif
    }
}

#if DEBUG
typealias ClientLogger = NetworkLogger

extension NetworkLogger {
    static func redacting(_ headers: Set<String>) -> NetworkLogger {
        NetworkLogger { $0.sensitiveHeaders = headers }
    }
}
#else
struct ClientLogger: Sendable {
    static func redacting(_: Set<String>) -> ClientLogger { ClientLogger() }
}
#endif

/// Provides the app-scoped client used by default SDK clients.
public enum SwiftDevToolsNetwork {
    /// The lazily created, app-scoped client.
    ///
    /// Configure SwiftDevTools before first access when a non-default
    /// ``URLSessionConfiguration`` or logging mode is required.
    public static var shared: any NetworkClient {
        provider.sharedClient()
    }

    /// Creates an additional client with the current SDK logging mode.
    ///
    /// - parameter configuration: Defaults to the one passed to
    ///   ``SwiftDevTools/enable(networkLogging:sessionConfiguration:redactedHeaders:)``.
    public static func makeClient(
        configuration: URLSessionConfiguration? = nil
    ) -> any NetworkClient {
        provider.makeClient(configuration: configuration)
    }

    static func configure(
        loggingMode: NetworkLoggingMode,
        sessionConfiguration: URLSessionConfiguration,
        redactedHeaders: Set<String>
    ) -> Bool {
        provider.configure(
            loggingMode: loggingMode,
            sessionConfiguration: sessionConfiguration,
            redactedHeaders: redactedHeaders
        )
    }

    static let provider = NetworkClientProvider()
}

/// Holds the settings and the shared client. Internal so tests can use a
/// fresh instance.
final class NetworkClientProvider: Sendable {
    private struct State: Sendable {
        var loggingMode: NetworkLoggingMode = .explicit
        var sessionConfiguration = URLSessionConfiguration.default
        var logger = ClientLogger.redacting(SwiftDevTools.defaultRedactedHeaders)
        var sharedClient: URLSessionNetworkClient?
        var isLocked = false
    }

    private let state = OSAllocatedUnfairLock(initialState: State())

    /// Used by the SDK's clients and automatic registration, so both redact
    /// the same headers.
    var logger: ClientLogger {
        state.withLock { $0.logger }
    }

    /// Returns `false` when the logging mode can no longer be changed.
    @discardableResult
    func configure(
        loggingMode: NetworkLoggingMode,
        sessionConfiguration: URLSessionConfiguration,
        redactedHeaders: Set<String> = SwiftDevTools.defaultRedactedHeaders
    ) -> Bool {
        state.withLock { state in
            guard !state.isLocked else {
                NSLog(
                    "SwiftDevTools: settings are ignored once a client exists or automatic logging is on"
                )
                return state.loggingMode == loggingMode
            }

            state.loggingMode = loggingMode
            state.sessionConfiguration = sessionConfiguration.copy() as! URLSessionConfiguration
            state.logger = .redacting(redactedHeaders)
            // Automatic registration keeps this logger, so it must not change.
            state.isLocked = loggingMode == .automatic
            return true
        }
    }

    func sharedClient() -> URLSessionNetworkClient {
        state.withLock { state in
            if let sharedClient = state.sharedClient {
                return sharedClient
            }

            state.isLocked = true
            let sharedClient = URLSessionNetworkClient(
                configuration: state.sessionConfiguration,
                logger: state.logger
            )
            state.sharedClient = sharedClient
            return sharedClient
        }
    }

    func makeClient(
        configuration: URLSessionConfiguration? = nil
    ) -> URLSessionNetworkClient {
        state.withLock { state in
            state.isLocked = true
            return URLSessionNetworkClient(
                configuration: configuration ?? state.sessionConfiguration,
                logger: state.logger
            )
        }
    }
}

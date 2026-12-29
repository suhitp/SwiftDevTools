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
public protocol NetworkTransport: Sendable {
    /// Loads a response for the supplied request.
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
}

public extension NetworkTransport {
    /// Loads a response for a URL using a default request.
    func data(from url: URL) async throws -> (Data, URLResponse) {
        try await data(for: URLRequest(url: url))
    }
}

/// Adapts Foundation's URLSession to ``NetworkTransport``.
///
/// With the default initializer, Debug builds use Pulse's explicit proxy and
/// Release builds use Foundation directly.
public struct URLSessionNetworkTransport: NetworkTransport, Sendable {
    #if DEBUG
    private enum Session: @unchecked Sendable {
        case pulse(URLSessionProxy)
        case foundation(URLSession)
    }

    private let session: Session
    #else
    private let session: URLSession
    #endif

    /// Creates a transport using the SDK's currently configured logging mode.
    public init(configuration: URLSessionConfiguration = .default) {
        self = SwiftDevToolsNetwork.provider.makeTransport(configuration: configuration)
    }

    /// Creates a transport around an existing Foundation session.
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

    init(configuration: URLSessionConfiguration, logger: TransportLogger) {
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
typealias TransportLogger = NetworkLogger

extension NetworkLogger {
    static func redacting(_ headers: Set<String>) -> NetworkLogger {
        NetworkLogger { $0.sensitiveHeaders = headers }
    }
}
#else
struct TransportLogger: Sendable {
    static func redacting(_: Set<String>) -> TransportLogger { TransportLogger() }
}
#endif

/// Provides the app-scoped transport used by default SDK clients.
public enum SwiftDevToolsNetwork {
    /// The lazily created, app-scoped transport.
    ///
    /// Configure SwiftDevTools before first access when a non-default
    /// ``URLSessionConfiguration`` or logging mode is required.
    public static var shared: any NetworkTransport {
        provider.sharedTransport()
    }

    /// Creates an additional transport with the current SDK logging mode.
    ///
    /// - parameter configuration: Defaults to the one passed to
    ///   ``SwiftDevTools/enable(networkLogging:sessionConfiguration:redactedHeaders:)``.
    public static func makeTransport(
        configuration: URLSessionConfiguration? = nil
    ) -> any NetworkTransport {
        provider.makeTransport(configuration: configuration)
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

    static let provider = NetworkTransportProvider()
}

/// Holds the settings and the shared transport. Internal so tests can use a
/// fresh instance.
final class NetworkTransportProvider: Sendable {
    private struct State: Sendable {
        var loggingMode: NetworkLoggingMode = .explicit
        var sessionConfiguration = URLSessionConfiguration.default
        var logger = TransportLogger.redacting(SwiftDevTools.defaultRedactedHeaders)
        var sharedTransport: URLSessionNetworkTransport?
        var isLocked = false
    }

    private let state = OSAllocatedUnfairLock(initialState: State())

    /// Used by the SDK's transports and automatic registration, so both redact
    /// the same headers.
    var logger: TransportLogger {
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
                    "SwiftDevTools: settings are ignored once a transport exists or automatic logging is on"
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

    func sharedTransport() -> URLSessionNetworkTransport {
        state.withLock { state in
            if let sharedTransport = state.sharedTransport {
                return sharedTransport
            }

            state.isLocked = true
            let sharedTransport = URLSessionNetworkTransport(
                configuration: state.sessionConfiguration,
                logger: state.logger
            )
            state.sharedTransport = sharedTransport
            return sharedTransport
        }
    }

    func makeTransport(
        configuration: URLSessionConfiguration? = nil
    ) -> URLSessionNetworkTransport {
        state.withLock { state in
            state.isLocked = true
            return URLSessionNetworkTransport(
                configuration: configuration ?? state.sessionConfiguration,
                logger: state.logger
            )
        }
    }
}

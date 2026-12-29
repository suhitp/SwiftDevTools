import Foundation
@_exported import Inject

#if DEBUG
import Pulse
#endif

/// Selects how Pulse captures network requests.
public enum NetworkLoggingMode: Sendable, Equatable {
    /// Use the SDK's explicit ``URLSessionNetworkTransport``.
    case explicit

    /// Swizzle Foundation's delegate-based URLSession initializer.
    ///
    /// Other code's `async` and completion-handler requests appear in the log
    /// as pending, because Pulse learns of completion only through delegates.
    /// Use this when the networking library creates the URLSession and the
    /// application cannot inject a ``NetworkTransport``.
    case automatic
}

/// Severity of a message stored with ``SwiftDevTools/log(_:level:label:file:function:line:)``.
public enum LogLevel: Sendable {
    case debug, info, warning, error

    #if DEBUG
    var pulseLevel: LoggerStore.Level {
        switch self {
        case .debug: .debug
        case .info: .info
        case .warning: .warning
        case .error: .error
        }
    }
    #endif
}

/// One-line Debug setup for SwiftDevTools.
///
/// Call `SwiftDevTools.enable()` from your `@main` App init (or SceneDelegate).
/// It initializes Pulse and the SDK's default network transport. In Release,
/// logging is off; the session configuration you pass still applies.
public enum SwiftDevTools {

    /// Headers whose values are hidden in Pulse logs unless you pass your own set.
    public static let defaultRedactedHeaders: Set<String> = [
        "Authorization", "Proxy-Authorization", "Cookie", "Set-Cookie"
    ]

    /// Configures SwiftDevTools before the app creates its services.
    ///
    /// The session is created lazily by ``SwiftDevToolsNetwork/shared``. This
    /// lets applications customize the Foundation configuration without
    /// constructing or passing a URLSession through their API layer. Call it
    /// before the first transport is created; later settings are ignored.
    ///
    /// - parameters:
    ///   - networkLogging: How Pulse captures requests. Debug only.
    ///   - sessionConfiguration: Applies in Debug and Release.
    ///   - redactedHeaders: Header names (case-insensitive) to hide in logs.
    ///     Pass an empty set to see every value while debugging.
    public static func enable(
        networkLogging: NetworkLoggingMode = .explicit,
        sessionConfiguration: URLSessionConfiguration = .default,
        redactedHeaders: Set<String> = defaultRedactedHeaders
    ) {
        let isModeAccepted = SwiftDevToolsNetwork.configure(
            loggingMode: networkLogging,
            sessionConfiguration: sessionConfiguration,
            redactedHeaders: redactedHeaders
        )
        #if DEBUG
        _ = LoggerStore.shared
        if networkLogging == .automatic && isModeAccepted {
            // Passing a logger also stops a second call from undoing the swizzle.
            URLSessionProxyDelegate.enableAutomaticRegistration(
                logger: SwiftDevToolsNetwork.provider.logger
            )
        }
        #else
        _ = isModeAccepted
        #endif
    }

    /// Stores a message in the local Pulse log store. A no-op in Release, where
    /// `message` is not evaluated.
    ///
    /// This is intentionally separate from `OSLog`: Pulse keeps its own
    /// persistent store that is rendered by `DebugConsoleButton`.
    public static func log(
        _ message: @autoclosure () -> String,
        level: LogLevel = .debug,
        label: String = "SwiftDevTools",
        file: String = #fileID,
        function: String = #function,
        line: UInt = #line
    ) {
        #if DEBUG
        LoggerStore.shared.storeMessage(
            label: label,
            level: level.pulseLevel,
            message: message(),
            file: file,
            function: function,
            line: line
        )
        #endif
    }

    #if DEBUG
    public static var isEnabled: Bool { true }
    #else
    public static var isEnabled: Bool { false }
    #endif
}

#if os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
import SwiftUI
import PulseUI

/// A Debug-only button that presents the Pulse console (network + logs).
///
/// Drop it into any debug menu, settings screen, or overlay:
/// ```swift
/// #if DEBUG
/// DebugConsoleButton()
/// #endif
/// ```
public struct DebugConsoleButton: View {
    @State private var showConsole = false

    public init() {}

    public var body: some View {
        #if DEBUG
        Button("View Logs") {
            SwiftDevTools.log("Opening Pulse console", label: "Pulse")
            showConsole = true
        }
        .sheet(isPresented: $showConsole) {
            NavigationStack {
                ConsoleView()
            }
        }
        #else
        EmptyView()
        #endif
    }
}
#endif

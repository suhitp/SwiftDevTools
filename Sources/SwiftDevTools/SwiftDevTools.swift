#if DEBUG
@_exported import Inject
import Pulse

/// One-line Debug setup for SwiftDevTools.
///
/// Call `DevTools.enable()` from your `@main` App init (or SceneDelegate).
/// Everything compiles to a no-op in Release.
public enum DevTools {
    public static func enable() {
        URLSessionProxyDelegate.enableAutomaticRegistration()
    }

    public static var isEnabled: Bool { true }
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
        Button("View Logs") { showConsole = true }
            .sheet(isPresented: $showConsole) {
                ConsoleView()
            }
    }
}
#endif
#else
/// Release no-op so call sites don't need `#if DEBUG` guards.
public enum DevTools {
    public static func enable() {}
    public static var isEnabled: Bool { false }
}
#endif

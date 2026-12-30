# Changelog

## 0.3.0 - 2026-12-31

### Added
- `NetworkClient`, `URLSessionNetworkClient` and `SwiftDevToolsNetwork`: requests that
  Pulse logs in Debug.
- `SwiftDevTools.enable(networkLogging:sessionConfiguration:redactedHeaders:)`.
  Authorization and cookie headers are redacted by default.
- `SwiftDevTools.log(_:level:label:)`.
- Package tests, `Scripts/verify.sh`, `AGENTS.md` and a CI workflow.

### Changed
- `enable()` no longer swizzles `URLSession` by default. To keep logging requests
  from sessions your code creates, use `enable(networkLogging: .automatic)`, which
  records responses for delegate-based tasks only.
- `Inject` is re-exported, so `import SwiftDevTools` is enough.

### Fixed
- The demo's requests now appear in Pulse.
- The bootstrap script downloads InjectionNext from a URL that exists.

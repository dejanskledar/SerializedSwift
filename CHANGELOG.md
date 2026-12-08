# Changelog

## 1.0.0 (2026-12-08)

The Swift 6 release. It keeps the property-wrapper API, but some behaviour changes, so check the **Breaking changes** below before you upgrade.

### Breaking changes

- **Swift 6 is required.** The package uses `swift-tools-version:6.0` and the Swift 6 language mode. Minimum platforms are now iOS 15, macOS 12, tvOS 15, watchOS 8 and visionOS 1.
- **`nil` values are no longer encoded as `null`** ([#2](https://github.com/dejanskledar/SerializedSwift/issues/2)). The key is left out instead, which matches synthesized `Codable`.
- **Required properties throw instead of crashing.** A non-optional property without a default value now throws `DecodingError.keyNotFound` (or the underlying `typeMismatch` / `valueNotFound`) when its value is missing or invalid. Before, decoding succeeded and the app crashed later, on first access.
- **CocoaPods is no longer supported.** CocoaPods trunk became read-only on 2 December 2026, so new versions can only be installed with Swift Package Manager. Version 0.2.0 stays available on CocoaPods.
- `Transformable` requirements are now `throws`. Existing non-throwing implementations still compile, but code that calls them through a generic `T: Transformable` needs `try`.

### Added

- `Sendable` support: `@Serialized` and the transformable wrappers are `Sendable` when their value is, so `struct` models can be `Sendable`. The wrappers' storage is lock-protected.
- Default values with assignment syntax: `@Serialized var score: Int = 0` (same as `@Serialized(default: 0)`).
- `default:` for `@SerializedTransformable`, used when the value is missing or the transformer returns `nil` or throws.
- `@StrictSerializedTransformable` and `StrictTransformable` for non-optional transformed properties, based on the proposal in [#4](https://github.com/dejanskledar/SerializedSwift/pull/4) by @hex2f.
- `key` and `alternateKey` are now public on the wrappers.
- DocC documentation, GitHub Actions CI on macOS and Linux.

### Changed

- Tests moved to Swift Testing and grew from 10 to 45, covering encoding, error cases, inheritance, decoder strategies, transformers and concurrency.
- Clearer precondition message when a required property is read before it has a value.

### Removed

- `SerializedSwift.podspec`, `LinuxMain.swift` and `XCTestManifests.swift`.

### Known limitations

- The wrappers are classes, so copying a `struct` model shares the property storage between the copies. Version 2.0 will add an `@Serializable` macro that removes this limitation.

## 0.2.0

- `@Serialized` supports both optional and non-optional properties.

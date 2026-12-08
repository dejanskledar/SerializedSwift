# SerializedSwift

[![CI](https://github.com/dejanskledar/SerializedSwift/actions/workflows/ci.yml/badge.svg)](https://github.com/dejanskledar/SerializedSwift/actions/workflows/ci.yml)
[![Swift 6](https://img.shields.io/badge/Swift-6-orange.svg)](https://swift.org)
[![Swift Package Manager](https://img.shields.io/badge/SwiftPM-compatible-brightgreen.svg)](https://swift.org/package-manager)
![Platforms](https://img.shields.io/badge/platforms-iOS%20|%20macOS%20|%20tvOS%20|%20watchOS%20|%20visionOS%20|%20Linux-brightgreen.svg)

GSON-inspired JSON decoding and encoding for Swift, using property wrappers.

- No hand-written `init(from:)`, `encode(to:)` or `CodingKeys`
- Custom keys and alternate (fallback) keys
- Default values when a key is missing or invalid
- Clear errors for required values instead of crashes
- Custom transformers, for optional and non-optional values
- Works with inheritance and composition
- Swift 6 ready: `Sendable` models and strict concurrency

```swift
import SerializedSwift

struct User: Serializable, Sendable {
    @Serialized
    var name: String                      // required: decoding throws if missing

    @Serialized("globalId")
    var id: String?                       // custom key

    @Serialized(alternateKey: "mobileNumber")
    var phoneNumber: String?              // tries "phoneNumber", then "mobileNumber"

    @Serialized
    var score: Int = 0                    // default value
}

let user = try JSONDecoder().decode(User.self, from: data)
```

## Installation

Add the package to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/dejanskledar/SerializedSwift.git", from: "1.0.0"),
]
```

and add `"SerializedSwift"` to your target's dependencies. In Xcode, use **File › Add Package Dependencies…** with the same URL.

CocoaPods: version 0.2.0 is still available as `pod 'SerializedSwift'`, but newer versions are SwiftPM only, because CocoaPods trunk became read-only in December 2026.

## Requirements

- Swift 6.0+ (Xcode 16+)
- iOS 15+, macOS 12+, tvOS 15+, watchOS 8+, visionOS 1+, or Linux

## Usage

### Models

Adopt `Serializable` (or only `SerializableDecodable` / `SerializableEncodable`) and mark properties with `@Serialized`. Structs work as they are; classes need a `required init()`.

```swift
class User: Serializable {
    @Serialized var name: String
    @Serialized("globalId") var id: String?
    @Serialized(alternateKey: "mobileNumber") var phoneNumber: String?
    @Serialized(default: 0) var score: Int

    required init() {}
}
```

### Decoding rules

| Property | Missing key or `null` | Wrong type |
| --- | --- | --- |
| Optional (`String?`) | `nil` | `nil` |
| With default (`Int = 0`) | default | default |
| Required (`String`) | throws `DecodingError.keyNotFound` / `valueNotFound` | throws `DecodingError.typeMismatch` |

The primary key (or the property name) is tried first, then `alternateKey`. When encoding, the primary key is used and `nil` values are left out.

### Inheritance

Superclass properties are decoded and encoded too.

```swift
class PowerUser: User {
    @Serialized var powerName: String?
    @Serialized var credit: Int = 0
}
```

### Composition

Nested models, arrays and dictionaries work, including plain `Codable` types.

```swift
struct ChatRoom: Serializable {
    @Serialized var admin: PowerUser?
    @Serialized var users: [User] = []
}
```

### Transformers

Use `@SerializedTransformable` to convert between a JSON value and a model value. The transformer works with optionals; returning `nil` (or throwing) means "no value", and the `default:` is used if there is one.

```swift
enum ISODate: Transformable {
    static func transformFromJSON(value: String?) -> Date? {
        value.flatMap { try? Date($0, strategy: .iso8601) }
    }

    static func transformToJSON(value: Date?) -> String? {
        value?.formatted(.iso8601)
    }
}

struct User: Serializable {
    @SerializedTransformable<ISODate>
    var birthDate: Date?
}
```

For non-optional values, use `@StrictSerializedTransformable` with a `StrictTransformable`. Without a default, the property is required, and decoding throws if the value is missing or the transformer throws.

```swift
enum UnixDate: StrictTransformable {
    static func transformFromJSON(value: Double) -> Date { Date(timeIntervalSince1970: value) }
    static func transformToJSON(value: Date) -> Double { value.timeIntervalSince1970 }
}

struct Event: Serializable {
    @StrictSerializedTransformable<UnixDate>
    var createdAt: Date
}
```

### Concurrency

The wrappers are `Sendable` when their value is, so `struct` models can be marked `Sendable` and passed between tasks and actors. Their storage is lock-protected.

The wrappers are classes, so copies of a `struct` model share their property storage. Avoid mutating a copy if you still use the original. A macro-based API that removes this limitation is planned for 2.0.

## Migrating from 0.2

See [CHANGELOG.md](CHANGELOG.md). In short: `nil` values are no longer encoded as `null`, required properties throw instead of crashing, and Swift 6 / iOS 15 are now the minimum.

## Contributing

Issues and pull requests are welcome. Run the tests with `swift test`.

## License

MIT. See [LICENSE](LICENSE).

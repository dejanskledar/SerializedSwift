//
//  Serialized.swift
//  SerializedSwift
//
//  Created by Dejan Skledar on 07/09/2020.
//

/// A model that can be both decoded and encoded through its `@Serialized` properties.
public typealias Serializable = SerializableEncodable & SerializableDecodable

/// Marks a property of a `Serializable` model for decoding and encoding.
///
/// ```swift
/// struct User: Serializable {
///     @Serialized var name: String                         // key "name", required
///     @Serialized("globalId") var id: String?              // custom key
///     @Serialized(alternateKey: "mobile") var phone: String?
///     @Serialized var score: Int = 0                       // default value
/// }
/// ```
///
/// Decoding rules:
/// - The primary key (or the property name) is tried first, then `alternateKey`.
/// - An optional property, or one with a default value, never fails decoding: a missing or invalid value keeps `nil` or the default.
/// - A required property (non-optional, no default) throws a `DecodingError` when its value is missing or invalid.
///
/// When encoding, `nil` values are left out of the output.
@propertyWrapper
public final class Serialized<T> {
    /// The key used for decoding and encoding. When `nil`, the property name is used.
    public let key: String?
    /// A second key that is tried when decoding with `key` finds no valid value.
    public let alternateKey: String?

    private let storage: Locked<T?>

    public var wrappedValue: T {
        get {
            guard let value = storage.current else {
                preconditionFailure(
                    "@Serialized property \(key.map { "with key \"\($0)\" " } ?? "")was read before it had a value. "
                        + "Make it optional, give it a default value, or decode the model first."
                )
            }
            return value
        }
        set {
            storage.set(newValue)
        }
    }

    /// Creates a serialized property.
    /// - Parameters:
    ///   - key: The coding key. If `nil` (or not passed), the property name is used.
    ///   - alternateKey: A fallback key, tried when the primary key has no valid value.
    ///   - value: The value used when the payload has no valid value for the property.
    public init(_ key: String? = nil, alternateKey: String? = nil, default value: T? = nil) {
        self.key = key
        self.alternateKey = alternateKey
        self.storage = Locked(value ?? initialNilValue(of: T.self))
    }

    /// Creates a serialized property with a default value, written as `@Serialized var score: Int = 0`.
    public init(wrappedValue: T, _ key: String? = nil, alternateKey: String? = nil) {
        self.key = key
        self.alternateKey = alternateKey
        self.storage = Locked(wrappedValue)
    }
}

extension Serialized: @unchecked Sendable where T: Sendable {}

extension Serialized: EncodableProperty where T: Encodable {

    /// Encodes the value under `key` (or the property name). `nil` values are skipped.
    public func encodeValue(from container: inout EncodeContainer, propertyName: String) throws {
        guard let value = storage.current, !isNilOptional(value) else { return }
        try container.encode(value, forKey: SerializedCodingKeys(key: key ?? propertyName))
    }
}

extension Serialized: DecodableProperty where T: Decodable {

    /// Decodes the value from `key` (or the property name), falling back to `alternateKey`.
    /// - Throws: A `DecodingError` only for required properties (non-optional, without a default value).
    public func decodeValue(from container: DecodeContainer, propertyName: String) throws {
        let keys = codingKeys(key: key, alternateKey: alternateKey, propertyName: propertyName)
        var firstError: (any Error)?

        for codingKey in keys {
            do {
                if let value = try container.decodeIfPresent(T.self, forKey: codingKey) {
                    storage.set(value)
                    return
                }
            } catch {
                firstError = firstError ?? error
            }
        }

        // Optional properties and properties with a default value keep what they have.
        guard !storage.current.hasValue else { return }
        throw firstError ?? missingValueError(keys, in: container)
    }
}

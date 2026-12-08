//
//  StrictSerializedTransformable.swift
//  SerializedSwift
//
//  Based on the proposal in https://github.com/dejanskledar/SerializedSwift/pull/4
//

/// Marks a non-optional property that is converted from and to its JSON form by a `StrictTransformable` type.
///
/// ```swift
/// enum UnixDate: StrictTransformable {
///     static func transformFromJSON(value: Double) -> Date { Date(timeIntervalSince1970: value) }
///     static func transformToJSON(value: Date) -> Double { value.timeIntervalSince1970 }
/// }
///
/// struct Event: Serializable {
///     @StrictSerializedTransformable<UnixDate>
///     var createdAt: Date
/// }
/// ```
///
/// Without a default value the property is required: decoding throws when the value is missing,
/// has the wrong type, or the transformer throws. With a default value, those cases keep the default.
@propertyWrapper
public final class StrictSerializedTransformable<T: StrictTransformable> {
    public let key: String?
    public let alternateKey: String?
    private let storage: Locked<T.To?>

    public var wrappedValue: T.To {
        get {
            guard let value = storage.current else {
                preconditionFailure(
                    "@StrictSerializedTransformable property \(key.map { "with key \"\($0)\" " } ?? "")was read before it had a value. "
                        + "Give it a default value, or decode the model first."
                )
            }
            return value
        }
        set {
            storage.set(newValue)
        }
    }

    /// Creates a strict transformable property.
    /// - Parameters:
    ///   - key: The coding key. If `nil` (or not passed), the property name is used.
    ///   - alternateKey: A fallback key, tried when the primary key has no valid value.
    ///   - value: The value used when the payload has no valid value. Without it, the property is required.
    public init(_ key: String? = nil, alternateKey: String? = nil, default value: T.To? = nil) {
        self.key = key
        self.alternateKey = alternateKey
        self.storage = Locked(value)
    }

    /// Creates a strict transformable property with a default value, written as `@StrictSerializedTransformable<T> var x: Date = .now`.
    public convenience init(wrappedValue: T.To, _ key: String? = nil, alternateKey: String? = nil) {
        self.init(key, alternateKey: alternateKey, default: wrappedValue)
    }
}

extension StrictSerializedTransformable: @unchecked Sendable where T.To: Sendable {}

extension StrictSerializedTransformable: EncodableProperty where T.From: Encodable {

    /// Transforms the value to its JSON form and encodes it.
    public func encodeValue(from container: inout EncodeContainer, propertyName: String) throws {
        guard let value = storage.current else { return }
        try container.encode(T.transformToJSON(value: value), forKey: SerializedCodingKeys(key: key ?? propertyName))
    }
}

extension StrictSerializedTransformable: DecodableProperty where T.From: Decodable {

    /// Decodes the JSON value as `T.From` and transforms it to `T.To`.
    /// - Throws: A `DecodingError` (or the transformer's error) when the property has no default value.
    public func decodeValue(from container: DecodeContainer, propertyName: String) throws {
        let keys = codingKeys(key: key, alternateKey: alternateKey, propertyName: propertyName)
        var firstError: (any Error)?

        for codingKey in keys {
            do {
                if let jsonValue = try container.decodeIfPresent(T.From.self, forKey: codingKey) {
                    storage.set(try T.transformFromJSON(value: jsonValue))
                    return
                }
            } catch {
                firstError = firstError ?? error
            }
        }

        guard !storage.current.hasValue else { return }
        throw firstError ?? missingValueError(keys, in: container)
    }
}

//
//  SerializedTransformable.swift
//  SerializedSwift
//
//  Created by Dejan Skledar on 08/09/2020.
//

/// Marks an optional property that is converted from and to its JSON form by a `Transformable` type.
///
/// ```swift
/// enum StringToInt: Transformable {
///     static func transformFromJSON(value: String?) -> Int? { value.flatMap(Int.init) }
///     static func transformToJSON(value: Int?) -> String? { value?.description }
/// }
///
/// struct User: Serializable {
///     @SerializedTransformable<StringToInt>("age", default: 0)
///     var age: Int?
/// }
/// ```
///
/// When the key is missing, `transformFromJSON(value: nil)` is called, so a transformer can supply its own value.
/// When the transformer returns `nil` or throws, the default value (if any) is used.
/// When encoding, `nil` results are left out of the output.
@propertyWrapper
public final class SerializedTransformable<T: Transformable> {
    public let key: String?
    public let alternateKey: String?
    private let defaultValue: T.To?
    private let storage: Locked<T.To?>

    public var wrappedValue: T.To? {
        get { storage.current }
        set { storage.set(newValue) }
    }

    /// Creates a transformable property.
    /// - Parameters:
    ///   - key: The coding key. If `nil` (or not passed), the property name is used.
    ///   - alternateKey: A fallback key, tried when the primary key has no valid value.
    ///   - value: The value used when the payload has no value or the transformer returns `nil`.
    public init(_ key: String? = nil, alternateKey: String? = nil, default value: T.To? = nil) {
        self.key = key
        self.alternateKey = alternateKey
        self.defaultValue = value
        self.storage = Locked(value)
    }

    /// Creates a transformable property with a default value, written as `@SerializedTransformable<T> var x: Int? = 0`.
    public convenience init(wrappedValue: T.To?, _ key: String? = nil, alternateKey: String? = nil) {
        self.init(key, alternateKey: alternateKey, default: wrappedValue)
    }
}

extension SerializedTransformable: @unchecked Sendable where T.To: Sendable {}

extension SerializedTransformable: EncodableProperty where T.From: Encodable {

    /// Transforms the value to its JSON form and encodes it. `nil` results are skipped.
    public func encodeValue(from container: inout EncodeContainer, propertyName: String) throws {
        guard let jsonValue = try T.transformToJSON(value: wrappedValue) else { return }
        try container.encode(jsonValue, forKey: SerializedCodingKeys(key: key ?? propertyName))
    }
}

extension SerializedTransformable: DecodableProperty where T.From: Decodable {

    /// Decodes the JSON value as `T.From` and transforms it to `T.To`. Never throws.
    public func decodeValue(from container: DecodeContainer, propertyName: String) throws {
        let keys = codingKeys(key: key, alternateKey: alternateKey, propertyName: propertyName)

        var jsonValue: T.From?
        for codingKey in keys {
            if let value = try? container.decodeIfPresent(T.From.self, forKey: codingKey) {
                jsonValue = value
                break
            }
        }

        let transformed = (try? T.transformFromJSON(value: jsonValue)) ?? nil
        storage.set(transformed ?? defaultValue)
    }
}

//
//  OptionalSupport.swift
//  SerializedSwift
//

/// Lets the wrappers detect at runtime whether their generic `T` is itself an `Optional`.
protocol _OptionalType {
    static var _none: Self { get }
}

extension Optional: _OptionalType {
    static var _none: Self { nil }
}

/// Returns `.some(nil)` when `T` is an `Optional` type, and `nil` otherwise.
///
/// Used so that `@Serialized var name: String?` starts out holding `nil` (a valid value),
/// while `@Serialized var name: String` starts out holding no value at all.
func initialNilValue<T>(of type: T.Type) -> T? {
    guard let optionalType = type as? any _OptionalType.Type else { return nil }
    return optionalType._none as? T
}

/// Returns `true` when `value` is an `Optional` holding `nil`.
func isNilOptional(_ value: Any) -> Bool {
    let mirror = Mirror(reflecting: value)
    return mirror.displayStyle == .optional && mirror.children.isEmpty
}

extension Optional {
    var hasValue: Bool {
        if case .some = self { return true }
        return false
    }
}

/// The coding keys to try, in order: the primary key (or property name), then the alternate key.
func codingKeys(key: String?, alternateKey: String?, propertyName: String) -> [SerializedCodingKeys] {
    var keys = [SerializedCodingKeys(key: key ?? propertyName)]
    if let alternateKey {
        keys.append(SerializedCodingKeys(key: alternateKey))
    }
    return keys
}

/// The error thrown when a required property (non-optional, without a default value) has no value in the payload.
func missingValueError(
    _ keys: [SerializedCodingKeys],
    in container: KeyedDecodingContainer<SerializedCodingKeys>
) -> DecodingError {
    let names = keys.map { "\"\($0.stringValue)\"" }.joined(separator: " or ")
    return DecodingError.keyNotFound(
        keys[0],
        DecodingError.Context(
            codingPath: container.codingPath,
            debugDescription: "No value found for key \(names), and the property is not optional and has no default value."
        )
    )
}

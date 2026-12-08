//
//  SerializableDecodable.swift
//  SerializedSwift
//
//  Created by Dejan Skledar on 05/09/2020.
//

/// Adopt `SerializableDecodable` to decode a model from the properties marked with
/// `@Serialized`, `@SerializedTransformable` or `@StrictSerializedTransformable`.
///
/// Properties of superclasses are decoded too.
public protocol SerializableDecodable: Decodable {
    init()
    func decode(from decoder: any Decoder) throws
}

public extension SerializableDecodable {

    /// Decodes every serialized property of this model and of all its superclasses.
    /// - Parameter decoder: The decoder to read from.
    /// - Throws: A `DecodingError` when a required property (non-optional, without a default value) is missing or invalid.
    func decode(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: SerializedCodingKeys.self)

        var mirror: Mirror? = Mirror(reflecting: self)
        while let current = mirror {
            for child in current.children {
                guard let property = child.value as? any DecodableProperty else { continue }
                try property.decodeValue(from: container, propertyName: propertyName(for: child.label))
            }
            mirror = current.superclassMirror
        }
    }

    init(from decoder: any Decoder) throws {
        self.init()
        try decode(from: decoder)
    }
}

/// Property wrapper storage is named `_name`; the property itself is `name`.
func propertyName(for label: String?) -> String {
    guard let label else { return "" }
    return label.hasPrefix("_") ? String(label.dropFirst()) : label
}

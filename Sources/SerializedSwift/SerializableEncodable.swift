//
//  SerializableEncodable.swift
//  SerializedSwift
//
//  Created by Dejan Skledar on 05/09/2020.
//

/// Adopt `SerializableEncodable` to encode a model from the properties marked with
/// `@Serialized`, `@SerializedTransformable` or `@StrictSerializedTransformable`.
///
/// Properties of superclasses are encoded too. `nil` values are left out of the output.
public protocol SerializableEncodable: Encodable {}

public extension SerializableEncodable {

    /// Encodes every serialized property of this model and of all its superclasses.
    /// - Parameter encoder: The encoder to write to.
    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: SerializedCodingKeys.self)

        var mirror: Mirror? = Mirror(reflecting: self)
        while let current = mirror {
            for child in current.children {
                guard let property = child.value as? any EncodableProperty else { continue }
                try property.encodeValue(from: &container, propertyName: propertyName(for: child.label))
            }
            mirror = current.superclassMirror
        }
    }
}

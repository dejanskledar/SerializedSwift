//
//  DecodableProperty.swift
//  SerializedSwift
//
//  Created by Dejan Skledar on 05/09/2020.
//

/// A property wrapper that can decode its own value. Implemented by `Serialized` and the transformable wrappers.
public protocol DecodableProperty {
    typealias DecodeContainer = KeyedDecodingContainer<SerializedCodingKeys>

    /// Decodes the wrapped value from `container`.
    /// - Parameters:
    ///   - container: The keyed container of the enclosing model.
    ///   - propertyName: The name of the wrapped property, used as the key when no explicit key was given.
    func decodeValue(from container: DecodeContainer, propertyName: String) throws
}

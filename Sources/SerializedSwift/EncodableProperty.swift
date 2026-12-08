//
//  EncodableProperty.swift
//  SerializedSwift
//
//  Created by Dejan Skledar on 05/09/2020.
//

/// A property wrapper that can encode its own value. Implemented by `Serialized` and the transformable wrappers.
public protocol EncodableProperty {
    typealias EncodeContainer = KeyedEncodingContainer<SerializedCodingKeys>

    /// Encodes the wrapped value into `container`.
    /// - Parameters:
    ///   - container: The keyed container of the enclosing model.
    ///   - propertyName: The name of the wrapped property, used as the key when no explicit key was given.
    func encodeValue(from container: inout EncodeContainer, propertyName: String) throws
}

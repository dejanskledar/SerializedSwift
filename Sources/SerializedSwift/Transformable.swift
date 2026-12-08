//
//  Transformable.swift
//  SerializedSwift
//
//  Created by Dejan Skledar on 05/09/2020.
//

/// A transformer between a JSON value (`From`) and a model value (`To`), used by `@SerializedTransformable`.
///
/// Both directions work with optionals. Returning `nil` (or throwing) means "no value".
public typealias Transformable = TransformableFromJSON & TransformableToJSON

/// The decoding half of `Transformable`.
public protocol TransformableFromJSON {
    associatedtype From
    associatedtype To

    static func transformFromJSON(value: From?) throws -> To?
}

/// The encoding half of `Transformable`.
public protocol TransformableToJSON {
    associatedtype From
    associatedtype To

    static func transformToJSON(value: To?) throws -> From?
}

/// A transformer between a JSON value (`From`) and a model value (`To`) for non-optional properties,
/// used by `@StrictSerializedTransformable`.
public typealias StrictTransformable = StrictTransformableFromJSON & StrictTransformableToJSON

/// The decoding half of `StrictTransformable`. Throw when the JSON value can't be transformed.
public protocol StrictTransformableFromJSON {
    associatedtype From
    associatedtype To

    static func transformFromJSON(value: From) throws -> To
}

/// The encoding half of `StrictTransformable`.
public protocol StrictTransformableToJSON {
    associatedtype From
    associatedtype To

    static func transformToJSON(value: To) throws -> From
}

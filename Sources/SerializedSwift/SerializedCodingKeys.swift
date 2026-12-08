//
//  SerializedCodingKeys.swift
//  SerializedSwift
//
//  Created by Dejan Skledar on 05/09/2020.
//

/// A dynamic coding key, built from a property name or the key passed to a property wrapper.
public struct SerializedCodingKeys: CodingKey, Hashable, Sendable {
    public var stringValue: String
    public var intValue: Int?

    public init(key: String) {
        stringValue = key
    }

    public init?(stringValue: String) {
        self.stringValue = stringValue
    }

    public init?(intValue: Int) {
        self.intValue = intValue
        self.stringValue = String(intValue)
    }
}

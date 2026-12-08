//
//  Locked.swift
//  SerializedSwift
//

import Foundation

/// A minimal lock-protected box used by the property wrappers.
///
/// The wrappers are reference types (decoding mutates them through `Mirror`),
/// so their storage is guarded to make them safe to share across concurrency domains.
final class Locked<Value> {
    private let lock = NSLock()
    private var value: Value

    init(_ value: Value) {
        self.value = value
    }

    func withLock<Result>(_ body: (inout Value) throws -> Result) rethrows -> Result {
        lock.lock()
        defer { lock.unlock() }
        return try body(&value)
    }

    var current: Value {
        withLock { $0 }
    }

    func set(_ newValue: Value) {
        withLock { $0 = newValue }
    }
}

extension Locked: @unchecked Sendable where Value: Sendable {}

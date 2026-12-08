# ``SerializedSwift``

GSON-inspired JSON decoding and encoding for Swift, using property wrappers.

## Overview

Adopt ``Serializable`` and mark properties with ``Serialized``. SerializedSwift then decodes and encodes the model for you, with custom keys, alternate keys, default values and transformers, and without a hand-written `init(from:)`, `encode(to:)` or `CodingKeys`.

```swift
struct User: Serializable, Sendable {
    @Serialized var name: String
    @Serialized("globalId") var id: String?
    @Serialized(alternateKey: "mobileNumber") var phoneNumber: String?
    @Serialized var score: Int = 0
}
```

### Decoding rules

- An optional property, or one with a default value, never fails decoding. A missing, `null` or invalid value leaves `nil` or the default.
- A required property (non-optional, without a default) throws a `DecodingError` when its value is missing or invalid.
- The primary key (or the property name) is tried first, then the alternate key.

When encoding, the primary key is used and `nil` values are left out.

## Topics

### Models

- ``Serializable``
- ``SerializableDecodable``
- ``SerializableEncodable``

### Properties

- ``Serialized``
- ``SerializedTransformable``
- ``StrictSerializedTransformable``

### Transformers

- ``Transformable``
- ``TransformableFromJSON``
- ``TransformableToJSON``
- ``StrictTransformable``
- ``StrictTransformableFromJSON``
- ``StrictTransformableToJSON``

### Building blocks

- ``DecodableProperty``
- ``EncodableProperty``
- ``SerializedCodingKeys``

import Foundation
import Testing
import SerializedSwift

enum StringToNumber: Transformable {
    static func transformFromJSON(value: String?) -> Int? {
        Int(value ?? "")
    }

    static func transformToJSON(value: Int?) -> String? {
        value?.description
    }
}

enum ThrowingStringToNumber: Transformable {
    struct Invalid: Error {}

    static func transformFromJSON(value: String?) throws -> Int? {
        guard let value else { return nil }
        guard let number = Int(value) else { throw Invalid() }
        return number
    }

    static func transformToJSON(value: Int?) -> String? {
        value?.description
    }
}

enum UnixDate: StrictTransformable {
    static func transformFromJSON(value: Double) -> Date {
        Date(timeIntervalSince1970: value)
    }

    static func transformToJSON(value: Date) -> Double {
        value.timeIntervalSince1970
    }
}

enum IntToString: StrictTransformable {
    struct Invalid: Error {}

    static func transformFromJSON(value: Int) throws -> String {
        guard value >= 0 else { throw Invalid() }
        return String(value)
    }

    static func transformToJSON(value: String) throws -> Int {
        guard let number = Int(value) else { throw Invalid() }
        return number
    }
}

@Suite("SerializedTransformable")
struct SerializedTransformableTests {

    final class User: Serializable {
        @SerializedTransformable<StringToNumber>("height") var height: Int?
        @SerializedTransformable<StringToNumber>("age") var age: Int?
        @SerializedTransformable<StringToNumber>("weight") var weight: Int?
        required init() {}
    }

    @Test func transformsAndRoundTrips() throws {
        let user = try decode(User.self, from: #"{ "age": "22", "weight": "80", "height": "asd" }"#)
        #expect(user.age == 22)
        #expect(user.weight == 80)
        #expect(user.height == nil)

        let copy = try roundTrip(user)
        #expect(copy.age == 22)
        #expect(copy.weight == 80)
        #expect(copy.height == nil)
    }

    @Test func nilResultsAreOmittedWhenEncoding() throws {
        let user = try decode(User.self, from: #"{ "age": "22", "height": "asd" }"#)
        let object = try encodeToObject(user)
        #expect(object["age"] as? String == "22")
        #expect(object.keys.contains("height") == false)
        #expect(object.keys.contains("weight") == false)
    }

    struct WithDefaults: Serializable {
        @SerializedTransformable<StringToNumber>(default: 1) var level: Int?
        @SerializedTransformable<StringToNumber>("lvl", alternateKey: "level_value") var alt: Int?
        @SerializedTransformable<ThrowingStringToNumber> var strict: Int? = -1
    }

    @Test func defaultIsUsedWhenMissingOrUntransformable() throws {
        let missing = try decode(WithDefaults.self, from: "{}")
        #expect(missing.level == 1)
        #expect(missing.strict == -1)

        let invalid = try decode(WithDefaults.self, from: #"{ "level": "x", "strict": "x" }"#)
        #expect(invalid.level == 1)
        #expect(invalid.strict == -1)

        let valid = try decode(WithDefaults.self, from: #"{ "level": "4", "strict": "5" }"#)
        #expect(valid.level == 4)
        #expect(valid.strict == 5)
    }

    @Test func alternateKey() throws {
        #expect(try decode(WithDefaults.self, from: #"{ "level_value": "9" }"#).alt == 9)
        #expect(try decode(WithDefaults.self, from: #"{ "lvl": "1", "level_value": "9" }"#).alt == 1)
    }
}

@Suite("StrictSerializedTransformable")
struct StrictSerializedTransformableTests {

    struct Event: Serializable {
        @StrictSerializedTransformable<UnixDate> var createdAt: Date
        @StrictSerializedTransformable<IntToString>("id", alternateKey: "legacy_id") var id: String
        @StrictSerializedTransformable<IntToString> var count: String = "0"
    }

    @Test func decodesNonOptionalValues() throws {
        let event = try decode(Event.self, from: #"{ "createdAt": 0, "id": 42, "count": 3 }"#)
        #expect(event.createdAt == Date(timeIntervalSince1970: 0))
        #expect(event.id == "42")
        #expect(event.count == "3")

        let copy = try roundTrip(event)
        #expect(copy.createdAt == event.createdAt)
        #expect(copy.id == "42")
        #expect(copy.count == "3")
    }

    @Test func encodesTheJSONForm() throws {
        let event = try decode(Event.self, from: #"{ "createdAt": 10, "legacy_id": 7 }"#)
        let object = try encodeToObject(event)
        #expect(object["createdAt"] as? Double == 10)
        #expect(object["id"] as? Int == 7)
        #expect(object["count"] as? Int == 0)
    }

    @Test func missingRequiredValueThrows() {
        #expect(throws: DecodingError.self) {
            try decode(Event.self, from: #"{ "id": 1 }"#)
        }
    }

    @Test func transformerErrorIsThrownForRequiredValues() {
        #expect(throws: IntToString.Invalid.self) {
            try decode(Event.self, from: #"{ "createdAt": 0, "id": -1 }"#)
        }
    }

    @Test func transformerErrorFallsBackToDefault() throws {
        let event = try decode(Event.self, from: #"{ "createdAt": 0, "id": 1, "count": -5 }"#)
        #expect(event.count == "0")
    }

    @Test func encodingErrorsArePropagated() throws {
        let event = try decode(Event.self, from: #"{ "createdAt": 0, "id": 1 }"#)
        event.id = "not a number"
        #expect(throws: IntToString.Invalid.self) {
            try JSONEncoder().encode(event)
        }
    }
}

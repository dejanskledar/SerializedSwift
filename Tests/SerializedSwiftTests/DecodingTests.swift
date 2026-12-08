import Foundation
import Testing
import SerializedSwift

@Suite("Decoding")
struct DecodingTests {

    final class User: Serializable {
        @Serialized(default: "No name")
        var surname: String?

        @Serialized("home_address")
        var address: String

        @Serialized("phone_number")
        var phoneNumber: String?

        @Serialized(alternateKey: "authorization")
        var token: String

        required init() {}
    }

    @Test func basicDecodeAndRoundTrip() throws {
        let json = """
            {
                "surname": "Dejan",
                "home_address": "Slovenia",
                "phone_number": "+386 30 123 456",
                "authorization": "Bearer jyQ84iajndfjdkfbn9342938jf"
            }
            """
        let user = try decode(User.self, from: json)
        #expect(user.surname == "Dejan")
        #expect(user.address == "Slovenia")
        #expect(user.phoneNumber == "+386 30 123 456")
        #expect(user.token == "Bearer jyQ84iajndfjdkfbn9342938jf")

        let copy = try roundTrip(user)
        #expect(copy.surname == "Dejan")
        #expect(copy.address == "Slovenia")
        #expect(copy.phoneNumber == "+386 30 123 456")
        #expect(copy.token == "Bearer jyQ84iajndfjdkfbn9342938jf")
    }

    struct Profile: Serializable {
        @Serialized var name: String
        @Serialized var nickname: String?
        @Serialized var score: Int = 0
        @Serialized(default: ["swift"]) var tags: [String]
    }

    @Test func structModelsWithDefaults() throws {
        let profile = try decode(Profile.self, from: #"{ "name": "Ana" }"#)
        #expect(profile.name == "Ana")
        #expect(profile.nickname == nil)
        #expect(profile.score == 0)
        #expect(profile.tags == ["swift"])
    }

    @Test func explicitNullKeepsNilOrDefault() throws {
        let profile = try decode(Profile.self, from: #"{ "name": "Ana", "nickname": null, "score": null }"#)
        #expect(profile.nickname == nil)
        #expect(profile.score == 0)
    }

    @Test func wrongTypeFallsBackToDefaultOrNil() throws {
        let profile = try decode(Profile.self, from: #"{ "name": "Ana", "nickname": 42, "score": "high", "tags": "x" }"#)
        #expect(profile.nickname == nil)
        #expect(profile.score == 0)
        #expect(profile.tags == ["swift"])
    }

    @Test func missingRequiredValueThrowsKeyNotFound() throws {
        let error = #expect(throws: DecodingError.self) {
            try decode(Profile.self, from: #"{ "nickname": "A" }"#)
        }
        guard case .keyNotFound(let key, _) = error else {
            Issue.record("Expected keyNotFound, got \(String(describing: error))")
            return
        }
        #expect(key.stringValue == "name")
    }

    @Test func nullRequiredValueThrows() {
        #expect(throws: DecodingError.self) {
            try decode(Profile.self, from: #"{ "name": null }"#)
        }
    }

    @Test func wrongTypeForRequiredValueThrowsTypeMismatch() throws {
        let error = #expect(throws: DecodingError.self) {
            try decode(Profile.self, from: #"{ "name": 12 }"#)
        }
        guard case .typeMismatch = error else {
            Issue.record("Expected typeMismatch, got \(String(describing: error))")
            return
        }
    }

    @Test func requiredValueThatIsMissingEverywhereNamesBothKeys() throws {
        struct Model: Serializable {
            @Serialized("id", alternateKey: "uuid") var id: String
        }
        let error = #expect(throws: DecodingError.self) {
            try decode(Model.self, from: "{}")
        }
        guard case .keyNotFound(_, let context) = error else {
            Issue.record("Expected keyNotFound")
            return
        }
        #expect(context.debugDescription.contains("\"id\""))
        #expect(context.debugDescription.contains("\"uuid\""))
    }

    @Test func requiredErrorIncludesNestedCodingPath() throws {
        struct Child: Serializable { @Serialized var name: String }
        struct Parent: Serializable { @Serialized var child: Child }

        let error = #expect(throws: DecodingError.self) {
            try decode(Parent.self, from: #"{ "child": {} }"#)
        }
        guard case .keyNotFound(_, let context) = error else {
            Issue.record("Expected keyNotFound")
            return
        }
        #expect(context.codingPath.map(\.stringValue) == ["child"])
    }

    @Test func dictionaries() throws {
        final class Foo: Serializable {
            @Serialized var bar: [String: String]
            required init() {}
        }
        let foo = try decode(Foo.self, from: #"{ "bar": { "abc": "123", "def": "456", "ghi": "789" } }"#)
        #expect(foo.bar == ["abc": "123", "def": "456", "ghi": "789"])
        #expect(try roundTrip(foo).bar == foo.bar)
    }

    @Test func arrays() throws {
        final class Foo: Serializable {
            @Serialized var foo: [String]
            @Serialized var bar: [Int]?
            @Serialized(default: []) var gor: [Int]
            required init() {}
        }
        let object = try decode(Foo.self, from: #"{ "foo": ["A", "B", "C"], "bar": [2, 5, 8, 0], "gor": "Wrong" }"#)
        #expect(object.foo == ["A", "B", "C"])
        #expect(object.bar == [2, 5, 8, 0])
        #expect(object.gor == [])

        let copy = try roundTrip(object)
        #expect(copy.foo == ["A", "B", "C"])
        #expect(copy.bar == [2, 5, 8, 0])
        #expect(copy.gor == [])
    }

    enum Role: String, Codable, Sendable {
        case admin, member
    }

    @Test func rawRepresentableEnums() throws {
        struct Member: Serializable {
            @Serialized var role: Role
            @Serialized var fallbackRole: Role = .member
        }
        let member = try decode(Member.self, from: #"{ "role": "admin", "fallbackRole": "owner" }"#)
        #expect(member.role == .admin)
        #expect(member.fallbackRole == .member)
    }

    @Test func foundationTypesUseDecoderStrategies() throws {
        struct Event: Serializable {
            @Serialized var date: Date
            @Serialized var url: URL?
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let event = try decode(Event.self, from: #"{ "date": "2026-12-08T09:00:00Z", "url": "https://swift.org" }"#, decoder: decoder)
        #expect(event.date == Date(timeIntervalSince1970: 1796720400))
        #expect(event.url == URL(string: "https://swift.org"))
    }

    @Test func convertFromSnakeCaseWorksWithPropertyNames() throws {
        struct Person: Serializable {
            @Serialized var firstName: String
            @Serialized var lastName: String?
        }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let person = try decode(Person.self, from: #"{ "first_name": "Ana", "last_name": "Novak" }"#, decoder: decoder)
        #expect(person.firstName == "Ana")
        #expect(person.lastName == "Novak")
    }

    @Test func decodingIntoTopLevelArray() throws {
        let profiles = try decode([Profile].self, from: #"[{ "name": "A" }, { "name": "B", "score": 3 }]"#)
        #expect(profiles.map(\.name) == ["A", "B"])
        #expect(profiles.map(\.score) == [0, 3])
    }
}

import Testing
import SerializedSwift

@Suite("Keys and alternate keys")
struct KeyTests {

    final class User: Serializable {
        @Serialized(alternateKey: "full_name")
        var name: String?

        @Serialized(alternateKey: "town", default: "")
        var post: String?

        @Serialized("points", alternateKey: "streak", default: 0)
        var score: Int

        required init() {}
    }

    @Test func alternateKeyIsUsedWhenPrimaryIsMissing() throws {
        let user = try decode(User.self, from: #"{ "full_name": "Foo Bar", "town": "Maribor", "streak": 10 }"#)
        #expect(user.name == "Foo Bar")
        #expect(user.post == "Maribor")
        #expect(user.score == 10)

        let copy = try roundTrip(user)
        #expect(copy.name == "Foo Bar")
        #expect(copy.post == "Maribor")
        #expect(copy.score == 10)
    }

    @Test func primaryKeyWinsWhenBothArePresent() throws {
        let user = try decode(User.self, from: #"{ "full_name": "Foo Bar", "name": "Foo" }"#)
        #expect(user.name == "Foo")
    }

    @Test func alternateKeyIsUsedWhenPrimaryHasWrongType() throws {
        let user = try decode(User.self, from: #"{ "points": "many", "streak": 7 }"#)
        #expect(user.score == 7)
    }

    @Test func alternateKeyIsUsedWhenPrimaryIsNull() throws {
        let user = try decode(User.self, from: #"{ "name": null, "full_name": "Alt" }"#)
        #expect(user.name == "Alt")
    }

    @Test func encodingUsesPrimaryKey() throws {
        let user = try decode(User.self, from: #"{ "full_name": "Foo", "streak": 2 }"#)
        let object = try encodeToObject(user)
        #expect(object["name"] as? String == "Foo")
        #expect(object["points"] as? Int == 2)
        #expect(object["full_name"] == nil)
        #expect(object["streak"] == nil)
    }

    @Test func requiredValueFromAlternateKey() throws {
        struct Model: Serializable {
            @Serialized("id", alternateKey: "uuid") var id: String
        }
        #expect(try decode(Model.self, from: #"{ "uuid": "abc" }"#).id == "abc")
    }
}

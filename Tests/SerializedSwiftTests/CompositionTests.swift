import Testing
import SerializedSwift

@Suite("Inheritance and composition")
struct CompositionTests {

    class Foo: Serializable {
        @Serialized var foo: String?
        required init() {}
    }

    class Bar: Foo {
        @Serialized("bar") var bar: String?
        @Serialized var boo: String?
        required init() {}
    }

    final class Baz: Bar {
        @Serialized var baz: Int = 0
        required init() {}
    }

    @Test func inheritance() throws {
        let object = try decode(Bar.self, from: #"{ "foo": "Foo is in superclass!", "bar": "Bar is in subclass!" }"#)
        #expect(object.foo == "Foo is in superclass!")
        #expect(object.bar == "Bar is in subclass!")
        #expect(object.boo == nil)

        let copy = try roundTrip(object)
        #expect(copy.foo == "Foo is in superclass!")
        #expect(copy.bar == "Bar is in subclass!")
        #expect(copy.boo == nil)
    }

    @Test func threeLevelInheritance() throws {
        let object = try decode(Baz.self, from: #"{ "foo": "1", "bar": "2", "boo": "3", "baz": 4 }"#)
        #expect([object.foo, object.bar, object.boo] == ["1", "2", "3"])
        #expect(object.baz == 4)

        let encoded = try encodeToObject(object)
        #expect(encoded.keys.sorted() == ["bar", "baz", "boo", "foo"])
    }

    final class Node: Serializable {
        @Serialized var fooBar: String?
        required init() {}
    }

    final class Tree: Serializable {
        @Serialized var foo: String?
        @Serialized var bar: Node?
        @Serialized(default: []) var allBars: [Tree]
        @Serialized var sumBars: [Tree]?
        @Serialized var byName: [String: Node] = [:]
        required init() {}
    }

    @Test func composition() throws {
        let json = """
            {
                "foo": "Basic foo!",
                "bar": { "fooBar": "Bar for foo!" },
                "allBars": [{ "foo": "child" }],
                "byName": { "a": { "fooBar": "A" } }
            }
            """
        let object = try decode(Tree.self, from: json)
        #expect(object.foo == "Basic foo!")
        #expect(object.bar?.fooBar == "Bar for foo!")
        #expect(object.allBars.map(\.foo) == ["child"])
        #expect(object.sumBars == nil)
        #expect(object.byName["a"]?.fooBar == "A")

        let copy = try roundTrip(object)
        #expect(copy.foo == "Basic foo!")
        #expect(copy.bar?.fooBar == "Bar for foo!")
        #expect(copy.allBars.map(\.foo) == ["child"])
        #expect(copy.sumBars == nil)
        #expect(copy.byName["a"]?.fooBar == "A")
    }

    final class Plain: Codable {
        var fooBar: String?
    }

    final class Mixed: Serializable {
        @Serialized var foo: String
        @Serialized var bar: Plain
        required init() {}
    }

    @Test func plainCodableTypesCanBeNested() throws {
        let object = try decode(Mixed.self, from: #"{ "foo": "Basic foo!", "bar": { "fooBar": "Bar for foo!" } }"#)
        #expect(object.foo == "Basic foo!")
        #expect(object.bar.fooBar == "Bar for foo!")

        let copy = try roundTrip(object)
        #expect(copy.foo == "Basic foo!")
        #expect(copy.bar.fooBar == "Bar for foo!")
    }

    @Test func decodableOnlyAndEncodableOnlyModels() throws {
        struct Incoming: SerializableDecodable { @Serialized var id: Int }
        final class Outgoing: SerializableEncodable {
            @Serialized var id: Int = 5
        }
        #expect(try decode(Incoming.self, from: #"{ "id": 3 }"#).id == 3)
        #expect(try encodeToObject(Outgoing())["id"] as? Int == 5)
    }
}

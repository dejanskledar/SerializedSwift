import Testing
import SerializedSwift

@Suite("Encoding")
struct EncodingTests {

    public final class ProductInput: Serializable {
        @Serialized public var query: String?
        @Serialized("page_size") public var pageSize: Int = 20
        required public init() {}
    }

    // https://github.com/dejanskledar/SerializedSwift/issues/2
    @Test func nilOptionalsAreOmitted() throws {
        let object = try encodeToObject(ProductInput())
        #expect(object.keys.contains("query") == false)
        #expect(object["page_size"] as? Int == 20)
    }

    @Test func setValuesAreEncodedUnderTheirKeys() throws {
        let input = ProductInput()
        input.query = "shoes"
        input.pageSize = 50
        let object = try encodeToObject(input)
        #expect(object["query"] as? String == "shoes")
        #expect(object["page_size"] as? Int == 50)
    }

    @Test func settingBackToNilOmitsTheKeyAgain() throws {
        let input = ProductInput()
        input.query = "shoes"
        input.query = nil
        #expect(try encodeToObject(input).keys.contains("query") == false)
    }

    @Test func requiredValueThatWasNeverSetIsSkipped() throws {
        struct Model: Serializable {
            @Serialized var name: String
            @Serialized var other: Int = 1
        }
        let object = try encodeToObject(Model())
        #expect(object.keys.sorted() == ["other"])
    }

    @Test func nestedModelsAreEncoded() throws {
        struct Child: Serializable { @Serialized var name: String? }
        struct Parent: Serializable {
            @Serialized var child: Child?
            @Serialized var children: [Child] = []
        }
        let parent = try decode(Parent.self, from: #"{ "child": { "name": "A" }, "children": [{ "name": "B" }, {}] }"#)
        let object = try encodeToObject(parent)
        #expect((object["child"] as? [String: Any])?["name"] as? String == "A")
        let children = object["children"] as? [[String: Any]]
        #expect(children?.count == 2)
        #expect(children?.last?.isEmpty == true)
    }
}

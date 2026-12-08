import Testing
import SerializedSwift

/// These tests mostly check at compile time: the package builds in the Swift 6 language mode,
/// so a model that is not really `Sendable` would fail to compile here.
@Suite("Concurrency")
struct ConcurrencyTests {

    struct Article: Serializable, Sendable {
        @Serialized var title: String
        @Serialized var tags: [String] = []
        @SerializedTransformable<StringToNumber> var views: Int?
        @StrictSerializedTransformable<IntToString> var id: String
    }

    actor Library {
        private var articles: [Article] = []

        func add(_ article: Article) {
            articles.append(article)
        }

        var titles: [String] { articles.map(\.title) }
    }

    @Test func modelsCanCrossActorBoundaries() async throws {
        let library = Library()
        let article = try decode(Article.self, from: #"{ "title": "Swift 6", "views": "10", "id": 1 }"#)
        await library.add(article)
        #expect(await library.titles == ["Swift 6"])
    }

    @Test func modelsCanBeDecodedConcurrently() async throws {
        let titles = try await withThrowingTaskGroup(of: String.self) { group in
            for index in 0..<50 {
                group.addTask {
                    try decode(Article.self, from: #"{ "title": "\#(index)", "id": \#(index) }"#).title
                }
            }
            return try await group.reduce(into: []) { $0.append($1) }
        }
        #expect(Set(titles).count == 50)
    }

    @Test func sharedModelCanBeReadAndWrittenFromManyTasks() async {
        // Classes need `@unchecked Sendable` because the wrapper's backing storage is a `var`;
        // the wrapper itself is lock-protected, so concurrent reads and writes are safe.
        final class Counter: Serializable, @unchecked Sendable {
            @Serialized var value: Int = 0
            required init() {}
        }
        let counter = Counter()
        await withTaskGroup(of: Void.self) { group in
            for index in 0..<100 {
                group.addTask {
                    counter.value = index
                    _ = counter.value
                }
            }
        }
        #expect((0..<100).contains(counter.value))
    }

    @Test func structCopiesAreIndependent() throws {
        let original = try decode(Article.self, from: #"{ "title": "A", "id": 1 }"#)
        let copy = original // a struct copy; the setter below should not affect `original`
        copy.title = "B"
        withKnownIssue("Property wrappers are classes, so struct copies share storage. The @Serializable macro in 2.0 fixes this.") {
            #expect(original.title == "A")
        }
    }
}

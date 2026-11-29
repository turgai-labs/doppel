import Doppel
import DoppelRuntime
import Testing

/// Closures an object's code made, as the host holds them: read from what it holds or works out,
/// and called, each running in the object as a call in its code does.
@Suite("The host holds an object's closures and calls them")
struct HeldFunctionsTests {
    static let code = """
        enum Item {
            case text(String)
            case button(String, action: () -> Void)
        }

        actor Counter {
            var count = 0
            var step: (Int) -> Int = { $0 + 1 }

            var items: [Item] {
                [.text("\\(count) coffees"), .button("Order") { self.count += 1 }]
            }
        }
        """

    func counter() async throws -> LiveActor {
        try await LiveActor(
            type: "Counter", in: "Counter.swift", of: [.init(name: "Counter.swift", code: Self.code)],
            module: "counter", host: RecordingHost())
    }

    @Test func aClosureWorkedOutIsCalledInItsObject() async throws {
        let counter = try await counter()
        guard case .array(let items) = try await counter.value(of: "items"),
            case .function(let order)? = items.last?["button"]?["action"]
        else {
            Issue.record("no button's action in what it works out")
            return
        }
        #expect(items.first == .object([("text", .object([("_0", .string("0 coffees"))]))]))
        #expect(try await order.call() == .null)
        #expect(try await order.call() == .null)
        #expect(try await counter.read("count") == .int(2))
    }

    @Test func aClosureItHoldsTakesWhatItsTypeSays() async throws {
        let counter = try await counter()
        guard case .function(let step) = try await counter.value(of: "step") else {
            Issue.record("its step isn't a function")
            return
        }
        #expect(step.parameters == [.int])
        #expect(try await step.call([.int(4)]) == .int(5))
        // The same closure, read again, is the same function.
        #expect(try await counter.value(of: "step") == .function(step))
        await #expect(throws: Trap.self) { try await step.call([]) }
    }

    @Test func aClosureIsNoData() async throws {
        let counter = try await counter()
        await #expect(throws: Trap.self) { try await counter.read("items") }
        await #expect(throws: Trap.self) { try await counter.value(of: "items").portable() }
    }

    @Test func aClosureOfAnObjectLetGoOfIsNoLongerCalled() async throws {
        var counter: LiveActor? = try await counter()
        guard case .function(let step)? = try await counter?.value(of: "step") else {
            Issue.record("its step isn't a function")
            return
        }
        counter = nil
        await #expect(throws: Trap.self) { try await step.call([.int(1)]) }
    }
}

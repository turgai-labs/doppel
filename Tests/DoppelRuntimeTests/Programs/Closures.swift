enum Piece {
    case text(String)
    case button(String, action: () -> Void)
    case row(String, [Piece])
}

struct Handler {
    var name: String
    var run: (Int) -> Int
}

actor Program {
    var count = 0
    var items = ["milk", "eggs"]
    var stored: () -> Void = {}
    var handlers: [Handler] = []

    func remove(_ item: String) { items.removeAll { $0 == item } }

    var layout: [Piece] {
        items.map { item in .row(item, [.text(item), .button("Delete", action: { self.remove(item) })]) }
    }

    func twice(_ work: () -> Void) {
        work()
        work()
    }

    func adder(_ by: Int) -> (Int) -> Int { { $0 + by } }

    func press(_ path: [String], in pieces: [Piece]) {
        guard let first = path.first else { return }
        for piece in pieces {
            switch piece {
            case .row(let id, let inner) where id == first: press(Array(path.dropFirst()), in: inner)
            case .button(let label, let action) where label == first && path.count == 1: action()
            default: break
            }
        }
    }

    func run() {
        // Stored, then called later.
        stored = { self.count += 1 }
        stored()
        stored()
        print("stored", count)
        // Passed to a function of its own.
        twice { self.count += 10 }
        print("passed", count)
        // Returned, then kept in a struct.
        handlers.append(Handler(name: "add3", run: adder(3)))
        print("returned", handlers.map { $0.run(4) })
        // Captured local, changed by the closure.
        var local = 0
        let bump = { local += 5 }
        bump()
        print("captured", local)
        // Held in an enum case, found by where it is and called.
        press(["eggs", "Delete"], in: layout)
        print("pressed", items)
        // One `if` or `switch` as a closure's whole body is its value: of its first branch's type,
        // or of the type it's declared to give.
        let first = layout[0]
        print("if", { if case .row = first { "row" } else { "other" } }())
        print("else if", { if items.isEmpty { 0 } else if items.count == 1 { 1 } else { 2 } }())
        let size: (Int) -> String = { count in
            switch count {
            case 0: "none"
            case 1: "one"
            default: "many"
            }
        }
        print("switch", size(0), size(1), size(5))
        let nested: (Bool, Bool) -> Double = { a, b in if a { if b { 1 } else { 2 } } else { 3 } }
        print("nested", nested(true, false), nested(false, true))
    }
}

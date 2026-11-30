enum Piece {
    case button(String, action: () -> Void)
    case row(String, [Piece])
}

struct Tally {
    var total = 0
    var seen: [Int] = []

    mutating func add(_ values: [Int]) {
        for value in values {
            total += value
            seen.append(total)
        }
    }
}

actor Program {
    var picked = 0

    func pick(_ value: Int) { picked = value }

    var buttons: [Piece] {
        var pieces: [Piece] = []
        for value in 1...3 {
            pieces.append(.button("pick-\(value)", action: { self.pick(value) }))
        }
        return [.row("row", pieces)]
    }

    func press(_ label: String) {
        for piece in buttons {
            guard case .row(_, let inner) = piece else { continue }
            for button in inner {
                if case .button(let name, let action) = button, name == label { action() }
            }
        }
    }

    func firstOver(_ limit: Int, in values: [Int]) -> Int? {
        for value in values {
            let doubled = value * 2
            if doubled > limit { return doubled }
        }
        return nil
    }

    func run() {
        var values: [() -> Int] = []
        for value in 1...3 { values.append { value } }
        print("for value", values.map { $0() })

        var shared = 0
        var outside: [() -> Int] = []
        for value in 1...3 {
            shared = value
            outside.append { shared }
        }
        print("outside var", outside.map { $0() })

        var counters: [() -> Int] = []
        for start in [10, 20] {
            var count = start
            counters.append {
                count += 1
                return count
            }
        }
        print("var in body", counters.map { $0() }, counters.map { $0() })

        var whiles: [() -> Int] = []
        var index = 0
        while index < 3 {
            let at = index * 10
            whiles.append { at }
            index += 1
        }
        print("while", whiles.map { $0() })

        var iterator = ["a", "b", "c"].makeIterator()
        var letters: [() -> String] = []
        while let letter = iterator.next() { letters.append { letter } }
        print("while let", letters.map { $0() })

        var repeats: [() -> Int] = []
        var round = 0
        repeat {
            let now = round
            repeats.append { now + 100 }
            round += 1
        } while round < 3
        print("repeat", repeats.map { $0() })

        var pairs: [() -> String] = []
        for outer in 1...2 {
            for inner in ["x", "y"] { pairs.append { "\(outer)\(inner)" } }
        }
        print("nested", pairs.map { $0() })

        var evens: [() -> Int] = []
        for value in 1...6 where value % 2 == 0 { evens.append { value } }
        print("where", evens.map { $0() })

        var somes: [() -> Int] = []
        for case .some(let value) in [1, nil, 3] as [Int?] { somes.append { value } }
        print("for case", somes.map { $0() })

        var order: [String] = []
        for value in 1...3 {
            defer { order.append("end \(value)") }
            if value == 2 { continue }
            order.append("body \(value)")
        }
        print("defer", order)

        var stopped: [() -> Int] = []
        for value in 1...5 {
            if value == 4 { break }
            stopped.append { value }
        }
        print("break", stopped.map { $0() })
        print("return", firstOver(5, in: [1, 2, 3, 4]) ?? -1)

        var counted = 0
        var walk = [5, 6, 7].makeIterator()
        while let value = walk.next() { counted += value }
        print("iterator", counted)

        var tally = Tally()
        tally.add([1, 2, 3])
        print("mutating", tally.total, tally.seen)

        press("pick-1")
        print("pressed pick-1", picked)
        press("pick-2")
        print("pressed pick-2", picked)
    }
}

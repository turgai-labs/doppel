public import Doppel

/// A value as the host holds it: what `Portable` holds, and closures. A closure isn't data: it
/// can't be sent or kept as JSON, only held and called.
public enum DoppelValue: Equatable, CustomStringConvertible {
    case null
    case bool(Bool)
    case int(Int)
    case double(Double)
    case string(String)
    case array([DoppelValue])
    /// An object's members, in order.
    case object([(String, DoppelValue)])
    /// Another object, by what the host refers to it as.
    case reference(ObjectHandle)
    /// A closure the object's code made.
    case function(DoppelFunction)

    /// `portable`, held.
    public init(_ portable: Portable) {
        switch portable {
        case .null: self = .null
        case .bool(let value): self = .bool(value)
        case .int(let value): self = .int(value)
        case .double(let value): self = .double(value)
        case .string(let value): self = .string(value)
        case .array(let values): self = .array(values.map(DoppelValue.init))
        case .object(let members): self = .object(members.map { ($0.0, DoppelValue($0.1)) })
        case .reference(let handle): self = .reference(handle)
        }
    }

    /// It as data: refused when it holds a closure, which can't be sent.
    public func portable() throws -> Portable {
        switch self {
        case .null: .null
        case .bool(let value): .bool(value)
        case .int(let value): .int(value)
        case .double(let value): .double(value)
        case .string(let value): .string(value)
        case .array(let values): .array(try values.map { try $0.portable() })
        case .object(let members): .object(try members.map { ($0.0, try $0.1.portable()) })
        case .reference(let handle): .reference(handle)
        case .function: throw Trap(message: "a function can't be sent to another object")
        }
    }

    public subscript(member: String) -> DoppelValue? {
        guard case .object(let members) = self else { return nil }
        return members.first { $0.0 == member }?.1
    }

    public static func == (lhs: DoppelValue, rhs: DoppelValue) -> Bool {
        switch (lhs, rhs) {
        case (.null, .null): true
        case (.bool(let a), .bool(let b)): a == b
        case (.int(let a), .int(let b)): a == b
        case (.double(let a), .double(let b)): a == b
        case (.int(let a), .double(let b)), (.double(let b), .int(let a)): Double(a) == b
        case (.string(let a), .string(let b)): a == b
        case (.array(let a), .array(let b)): a == b
        case (.object(let a), .object(let b)):
            a.count == b.count && a.allSatisfy { member in b.contains { $0.0 == member.0 && $0.1 == member.1 } }
        case (.reference(let a), .reference(let b)): a == b
        case (.function(let a), .function(let b)): a == b
        default: false
        }
    }

    public var description: String {
        switch self {
        case .null: "null"
        case .bool(let value): "\(value)"
        case .int(let value): "\(value)"
        case .double(let value): "\(value)"
        case .string(let value): "\"\(value)\""
        case .array(let values): "[\(values.map(\.description).joined(separator: ", "))]"
        case .object(let members): "{\(members.map { "\"\($0.0)\": \($0.1)" }.joined(separator: ", "))}"
        case .reference(let handle): "<\(handle.reference)>"
        case .function(let function): "\(function)"
        }
    }
}

/// A closure an object's code made, as the host holds it: called, it runs in that object as a
/// call in its code does, on whoever owns the object. Held, it's kept; let go of, it's gone. The
/// same closure, read twice, is the same function.
public final class DoppelFunction: Hashable, CustomStringConvertible {
    /// What it takes, as its code's type says, when it says.
    public let parameters: [SwiftType]?
    /// What it gives.
    public let result: SwiftType
    let function: FunctionValue
    /// What runs it: gone once the object is let go of, as when it starts again with new code.
    private weak var evaluator: Evaluator?

    init(_ function: FunctionValue, type: SwiftType, of evaluator: Evaluator) {
        self.function = function
        self.evaluator = evaluator
        if case .function(let parameters, let result, _) = type.unwrapped {
            self.parameters = parameters
            self.result = result
        } else {
            self.parameters = nil
            self.result = .dynamic
        }
    }

    /// It called with `arguments`, each read as its parameter's type; what it gives, as `Codable`
    /// writes it. Refused when they aren't what it takes, or its object is no longer running.
    public func call(_ arguments: [Portable] = []) async throws -> Portable {
        guard let evaluator else { throw Trap(message: "the object this function is from is no longer running") }
        guard arguments.count == function.closure.parameters else {
            throw Trap(message: "this function takes \(function.closure.parameters) arguments, not \(arguments.count)")
        }
        var values: [Value] = []
        for (index, argument) in arguments.enumerated() {
            values.append(try await evaluator.value(argument, as: parameters?[index] ?? .dynamic))
        }
        return try evaluator.portable(try await evaluator.call(function, values), as: result)
    }

    public static func == (lhs: DoppelFunction, rhs: DoppelFunction) -> Bool { lhs.function === rhs.function }

    public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(function)) }

    public var description: String {
        "(\((parameters ?? []).map(\.description).joined(separator: ", "))) -> \(result)"
    }
}

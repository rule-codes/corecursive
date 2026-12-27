import Corecursive
import Corecursive_Macro
import Functor_Base_Macro
import SwiftParser
import SwiftSyntax
import Testing

@FunctorBase
@Corecursive
private indirect enum Versioned {
    case current
    case next(Versioned)
    @available(*, unavailable) case removed
}

@FunctorBase
@Corecursive
private enum Impossible {}

@FunctorBase
@Corecursive
private indirect enum Upcoming {
    case current
    case next(Upcoming)
    @available(macOS 99, iOS 99, tvOS 99, watchOS 99, visionOS 99, *)
    case future
}

@FunctorBase
@Corecursive
private enum Removed {
    @available(*, unavailable) case only
}

private enum XML {
    struct Node {}
}

@FunctorBase
@Corecursive
private indirect enum Node {
    case text(XML.Node)
    case child(Node)
}

@FunctorBase
@Corecursive
private indirect enum Labeled {
    case end
    case link(`var`: Labeled, `Self`: Int, `self`: Int, `_`: Int)
}

@Corecursive
private indirect enum Shadowed<Base> {
    case element(Int)
    case next(Shadowed<Base>)

    enum Base<Recursive> {
        case element(Int)
        case next(Recursive)
    }
}

public enum Exported {}

extension Exported {
    @FunctorBase
    @Corecursive
    public indirect enum Natural {
        case zero
        case successor(Natural)
    }
}

extension `Derivation Tests` {
    static func expansion(memberOf source: String) -> String {
        let file = Parser.parse(source: source)
        guard let context = file.statements.first?.item.as(ExtensionDeclSyntax.self),
            let declaration = context.memberBlock.members.first?.decl.as(EnumDeclSyntax.self)
        else { return "" }
        return Derivation.expansion(of: declaration, in: [Syntax(context)]).map(\.description).joined(separator: "\n")
    }

    @Suite
    struct `Corecursive repairs` {
        @Test
        func `an unavailable case is left out of embed`() {
            guard case .current = Versioned.embed(.current) else {
                Issue.record("Expected the current case")
                return
            }
        }

        @Test
        func `a case that a platform introduces later is made behind its availability`() {
            let expansion = `Derivation Tests`.expansion("enum T { case z\n @available(macOS 99, *) case future }")
            #expect(
                expansion == """
                    static func embed(_ base: Self.Base<Self>) -> Self {
                        switch base {
                    case .z: return .z
                    case .future:
                    if #available(macOS 99, *) {
                        return .future
                    } else {
                        fatalError("the case future is not available on this system")
                    }
                    }
                    }
                    """,
                "\(expansion)"
            )
        }

        @Test
        func `an enum with a case introduced later embeds its other cases`() {
            guard case .next(.current) = Upcoming.embed(.next(.current)) else {
                Issue.record("Expected the next case")
                return
            }
        }

        @Test
        func `an enum without a case gets no switch`() {
            let expansion = `Derivation Tests`.expansion("enum T {}")
            #expect(!expansion.contains("switch"), "\(expansion)")
        }

        @Test
        func `a member of a public extension gets a public embed`() {
            let expansion = `Derivation Tests`.expansion(memberOf: "public extension NS { indirect enum T { case z\n case s(T) } }")
            #expect(expansion.contains("public static func embed"), "\(expansion)")
        }

        @Test
        func `a payload of another type that shares the enum's name is passed on`() {
            guard case .text = Node.embed(.text(XML.Node())) else {
                Issue.record("Expected the payload")
                return
            }
        }

        @Test
        func `labels that are keywords are passed on`() {
            guard case .link(var: .end, Self: 1, self: 2, `_`: 3) = Labeled.embed(.link(var: .end, Self: 1, self: 2, `_`: 3))
            else {
                Issue.record("Expected the labels")
                return
            }
        }

        @Test
        func `a type parameter named Base does not hide the base layer`() {
            guard case .element(1) = Shadowed<Int>.embed(.element(1)) else {
                Issue.record("Expected the element")
                return
            }
        }

        @Test
        func `a noncopyable enum is refused with a diagnostic of its own`() {
            let expansion = `Derivation Tests`.expansion("enum T: ~Copyable { case z }")
            #expect(expansion.contains("#error"), "\(expansion)")
        }

        @Test
        func `a member of a public extension embeds`() {
            guard case .zero = Exported.Natural.embed(.zero) else {
                Issue.record("Expected zero")
                return
            }
        }
    }
}

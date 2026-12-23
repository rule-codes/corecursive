import Corecursive
import Corecursive_Macro
import Functor_Base_Macro
import SwiftParser
import SwiftSyntax
import Testing

@FunctorBase
@Corecursive
private indirect enum Tree {
    case leaf
    case node(left: Tree, value: Int, right: Tree, label: String)
}

enum `Derivation Tests` {}

extension `Derivation Tests` {
    static func expansion(_ source: String) -> String {
        let file = Parser.parse(source: source)
        guard let declaration = file.statements.first?.item.as(EnumDeclSyntax.self) else { return "" }
        return Derivation.expansion(of: declaration).map(\.description).joined(separator: "\n")
    }

    @Suite
    struct `Corecursive derivation` {
        @Test
        func `embed passes the payloads in order and keeps their labels`() {
            let tree = Tree.embed(.node(left: .leaf, value: 7, right: .node(left: .leaf, value: 1, right: .leaf, label: "b"), label: "a"))
            guard case .node(left: .leaf, value: 7, right: .node(left: .leaf, value: 1, right: .leaf, label: "b"), label: "a") = tree else {
                Issue.record("Expected the payloads in order with their labels")
                return
            }
        }

        @Test
        func `Corecursive does not create the base functor`() {
            let expansion = `Derivation Tests`.expansion("indirect enum List { case end\n case cell(Int, List) }")
            #expect(expansion.contains("static func embed(_ base: Self.Base<Self>) -> Self"))
            #expect(!expansion.contains("enum Base"))
            #expect(!expansion.contains("typealias Base"))
        }

        @Test(
            arguments: [
                ("public", "public static func embed"),
                ("package", "package static func embed"),
                ("internal", "static func embed"),
                ("fileprivate", "static func embed"),
                ("private", "static func embed"),
            ]
        )
        func `embed is public or package with its enum and internal otherwise`(access: String, expected: String) {
            let expansion = `Derivation Tests`.expansion("\(access) indirect enum List { case end\n case cell(Int, List) }")
            #expect(expansion.trimmingPrefix(while: \.isWhitespace).hasPrefix(expected), "\(expansion)")
            #expect(!expansion.contains("#error"), "\(expansion)")
        }

        @Test(
            arguments: [
                "indirect enum List { case end\n case cell(Int, List?) }",
                "indirect enum List { case end\n case cells([List]) }",
                "indirect enum List { case end\n case pair((List, List)) }",
                "indirect enum List<Element> { case end\n case cell(Element, List<Int>) }",
                "indirect enum List<Element: Equatable> { case end\n case cell(Element, List<Element>) }",
                "indirect enum List<Element> where Element: Equatable { case end\n case cell(Element, List<Element>) }",
            ]
        )
        func `an enum that refers to itself other than directly is rejected`(source: String) {
            #expect(`Derivation Tests`.expansion(source).contains("#error"))
        }

        @Test(
            arguments: [
                "indirect enum List { case end\n case cell(Int, Self) }",
                "indirect enum List<Element> { case end\n case cell(Element, List<Element>) }",
            ]
        )
        func `an enum that refers to itself directly is accepted`(source: String) {
            #expect(!`Derivation Tests`.expansion(source).contains("#error"))
        }
    }
}

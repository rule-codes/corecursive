import Algebra_Shape_Syntax
public import SwiftSyntax
import SwiftSyntaxBuilder

public enum Derivation {}

extension Derivation {
    public static func expansion(
        of declaration: EnumDeclSyntax,
        in lexicalContext: [Syntax] = []
    ) -> [DeclSyntax] {
        do throws(Algebra.Shape.Failure) {
            try Algebra.Shape.Syntax.Recursion.validate(declaration, in: lexicalContext)
        } catch {
            return [parsed("#error(\(String(reflecting: String(describing: error))))")]
        }
        let access = Algebra.Shape.Syntax.Recursion.access(of: declaration, in: lexicalContext)
        let branches = Algebra.Shape.Syntax.Recursion.elements(of: declaration)
            .filter { !Algebra.Shape.Syntax.Recursion.isUnavailable($0) }
            .map(branch(for:))
        let body = branches.isEmpty ? "" : "switch base {\n\(branches.joined(separator: "\n"))\n}"

        return [
            parsed(
                """
                \(access)static func embed(_ base: Self.Base<Self>) -> Self {
                    \(body)
                }
                """
            )
        ]
    }

    private static func parsed(_ source: String) -> DeclSyntax { DeclSyntax(stringLiteral: source) }

    private static func branch(for element: EnumCaseElementSyntax) -> String {
        let parameters = Algebra.Shape.Syntax.Recursion.parameters(of: element)
        let arguments =
            parameters.isEmpty ? "" : "(\(Algebra.Shape.Syntax.Recursion.arguments(of: parameters)))"
        let pattern = "case \(parameters.isEmpty ? "" : "let ").\(element.name.text)\(arguments):"
        let result = "return .\(element.name.text)\(arguments)"
        let conditions = Algebra.Shape.Syntax.Recursion.conditions(of: element)
        guard !conditions.isEmpty else { return "\(pattern) \(result)" }
        return """
            \(pattern)
            if \(conditions.joined(separator: ", ")) {
                \(result)
            } else {
                fatalError("the case \(element.name.trimmedDescription.filter { $0 != "`" }) is not available on this system")
            }
            """
    }
}

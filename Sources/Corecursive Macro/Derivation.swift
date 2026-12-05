public import SwiftSyntax
import SwiftSyntaxBuilder
import Algebra_Shape_Macro_Support

public enum Derivation {}

extension Derivation {
    public static func expansion(of declaration: EnumDeclSyntax) -> [DeclSyntax] {
        do throws(Algebra.Shape.Failure) { try validate(declaration) } catch {
            return [
                DeclSyntax(
                    stringLiteral: "#error(\(String(reflecting: String(describing: error))))"
                )
            ]
        }
        let access = Algebra.Shape.Syntax.Recursion.access(of: declaration)
        let branches = Algebra.Shape.Syntax.Recursion.elements(of: declaration).map { element in
            let parameters = Algebra.Shape.Syntax.Recursion.parameters(of: element)
            guard !parameters.isEmpty else {
                return "case .\(element.name.text): return .\(element.name.text)"
            }
            return
                "case let .\(element.name.text)(\(Algebra.Shape.Syntax.Recursion.pattern(of: parameters))): return .\(element.name.text)(\(Algebra.Shape.Syntax.Recursion.arguments(of: parameters)))"
        }.joined(separator: "\n")

        return [
            """
            \(raw: access)static func embed(_ base: Base<Self>) -> Self {
                switch base {
                \(raw: branches)
                }
            }
            """
        ]
    }

    // WHY: Algebra Shape Macro Support throws untyped; it throws only Algebra.Shape.Failure.
    private static func validate(_ declaration: EnumDeclSyntax) throws(Algebra.Shape.Failure) {
        do { try Algebra.Shape.Syntax.Recursion.validate(declaration) } catch {
            throw (error as? Algebra.Shape.Failure) ?? Algebra.Shape.Failure(String(describing: error))
        }
    }
}

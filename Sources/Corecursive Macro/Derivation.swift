public import SwiftSyntax
import SwiftSyntaxBuilder
import Type_Algebra_Syntax

public enum Derivation {}

extension Derivation {
    public static func expansion(of declaration: EnumDeclSyntax) -> [DeclSyntax] {
        do throws(Type.Failure) { try validate(declaration) } catch {
            return [
                DeclSyntax(
                    stringLiteral: "#error(\(String(reflecting: String(describing: error))))"
                )
            ]
        }
        let access = Type.Syntax.Recursion.access(of: declaration)
        let branches = Type.Syntax.Recursion.elements(of: declaration).map { element in
            let parameters = Type.Syntax.Recursion.parameters(of: element)
            guard !parameters.isEmpty else {
                return "case .\(element.name.text): return .\(element.name.text)"
            }
            return
                "case let .\(element.name.text)(\(Type.Syntax.Recursion.pattern(of: parameters))): return .\(element.name.text)(\(Type.Syntax.Recursion.arguments(of: parameters)))"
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

    // WHY: Type Algebra Syntax throws untyped; it throws only Type.Failure.
    private static func validate(_ declaration: EnumDeclSyntax) throws(Type.Failure) {
        do { try Type.Syntax.Recursion.validate(declaration) } catch {
            throw (error as? Type.Failure) ?? Type.Failure(String(describing: error))
        }
    }
}

import Foundation

@main
enum TOTPTests {
    static func main() throws {
        try testRFC6238SHA1()
        try testSixDigits()
        try testURIParsing()
        try testInvalidSecret()
        print("✓ Todos os testes TOTP passaram")
    }

    private static func testRFC6238SHA1() throws {
        let account = TOTPAccount(
            issuer: "RFC",
            accountName: "SHA1",
            secret: "GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ", // gitleaks:allow — vetor público do RFC 6238
            algorithm: .sha1,
            digits: 8,
            period: 30
        )
        let code = try TOTPGenerator.code(for: account, at: Date(timeIntervalSince1970: 59))
        try expect(code == "94287082", "vetor SHA1 do RFC 6238")
    }

    private static func testSixDigits() throws {
        let account = TOTPAccount(
            issuer: "RFC",
            accountName: "6 dígitos",
            secret: "GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ" // gitleaks:allow — vetor público do RFC 6238
        )
        let code = try TOTPGenerator.code(for: account, at: Date(timeIntervalSince1970: 59))
        try expect(code == "287082", "truncamento para 6 dígitos")
    }

    private static func testURIParsing() throws {
        let uri = "otpauth://totp/Example:alice%40example.com?secret=JBSWY3DPEHPK3PXP&issuer=Example&algorithm=SHA256&digits=8&period=45"
        let account = try OTPAuthParser.account(from: uri)
        try expect(account.issuer == "Example", "issuer da URI")
        try expect(account.accountName == "alice@example.com", "conta da URI")
        try expect(account.algorithm == .sha256 && account.digits == 8 && account.period == 45, "parâmetros da URI")
    }

    private static func testInvalidSecret() throws {
        do {
            _ = try Base32.decode("INVALID!SECRET")
            throw TestFailure(message: "chave inválida foi aceita")
        } catch is TOTPError {
            // Resultado esperado.
        }
    }

    private static func expect(_ condition: @autoclosure () -> Bool, _ message: String) throws {
        if !condition() { throw TestFailure(message: "Falha em \(message)") }
    }

    private struct TestFailure: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }
}

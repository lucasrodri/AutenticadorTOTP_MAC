import Foundation

@main
enum QRImportTests {
    static func main() throws {
        guard CommandLine.arguments.count == 2 else {
            throw TestFailure(message: "Informe o caminho de uma imagem QR para o teste.")
        }
        let payload = try QRCodeReader.read(from: URL(fileURLWithPath: CommandLine.arguments[1]))
        let account = try OTPAuthParser.account(from: payload)
        guard account.issuer == "Teste", account.accountName == "usuario@example.com" else {
            throw TestFailure(message: "Os dados lidos do QR não correspondem ao esperado.")
        }
        print("✓ Importação real de imagem QR passou")
    }

    private struct TestFailure: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }
}

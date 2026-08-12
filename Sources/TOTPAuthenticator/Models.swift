import Foundation

enum TOTPAlgorithm: String, Codable, CaseIterable, Identifiable {
    case sha1 = "SHA1"
    case sha256 = "SHA256"
    case sha512 = "SHA512"

    var id: String { rawValue }
}

struct TOTPAccount: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var issuer: String
    var accountName: String
    var secret: String
    var algorithm: TOTPAlgorithm = .sha1
    var digits: Int = 6
    var period: Int = 30
    var createdAt: Date = Date()

    var title: String {
        issuer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? accountName : issuer
    }

    var subtitle: String {
        issuer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Código TOTP" : accountName
    }
}

enum TOTPError: LocalizedError {
    case invalidSecret
    case invalidURI
    case unsupportedType
    case invalidConfiguration
    case qrNotFound
    case unreadableImage
    case keychain(OSStatus)

    var errorDescription: String? {
        switch self {
        case .invalidSecret:
            return "A chave secreta não é Base32 válida."
        case .invalidURI:
            return "O conteúdo não é uma URI otpauth válida."
        case .unsupportedType:
            return "Somente tokens TOTP são compatíveis."
        case .invalidConfiguration:
            return "A quantidade de dígitos ou o período é inválido."
        case .qrNotFound:
            return "Nenhum QR Code legível foi encontrado nessa imagem."
        case .unreadableImage:
            return "Não foi possível abrir essa imagem."
        case .keychain(let status):
            return "O Chaves do macOS retornou o erro \(status)."
        }
    }
}

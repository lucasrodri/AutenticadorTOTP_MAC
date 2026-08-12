import Foundation

enum OTPAuthParser {
    static func account(from input: String) throws -> TOTPAccount {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.lowercased().hasPrefix("otpauth://") {
            return try parseURI(trimmed)
        }

        _ = try Base32.decode(trimmed)
        return TOTPAccount(issuer: "", accountName: "Minha conta", secret: Base32.normalized(trimmed))
    }

    private static func parseURI(_ value: String) throws -> TOTPAccount {
        guard let components = URLComponents(string: value),
              components.scheme?.lowercased() == "otpauth" else {
            throw TOTPError.invalidURI
        }
        guard components.host?.lowercased() == "totp" else {
            throw TOTPError.unsupportedType
        }

        var parameters: [String: String] = [:]
        for item in components.queryItems ?? [] {
            if let value = item.value {
                parameters[item.name.lowercased()] = value
            }
        }
        guard let rawSecret = parameters["secret"] else { throw TOTPError.invalidURI }
        _ = try Base32.decode(rawSecret)

        let decodedLabel = components.path
            .drop(while: { $0 == "/" })
            .removingPercentEncoding ?? String(components.path.dropFirst())
        let labelParts = decodedLabel.split(separator: ":", maxSplits: 1).map(String.init)
        let labelIssuer = labelParts.count > 1 ? labelParts[0] : ""
        let accountName = labelParts.count > 1 ? labelParts[1] : (labelParts.first ?? "Minha conta")
        let issuer = parameters["issuer"] ?? labelIssuer

        guard let algorithm = TOTPAlgorithm(rawValue: parameters["algorithm"]?.uppercased() ?? "SHA1") else {
            throw TOTPError.invalidConfiguration
        }
        let digits = Int(parameters["digits"] ?? "6") ?? 6
        let period = Int(parameters["period"] ?? "30") ?? 30
        guard digits == 6 || digits == 8, period > 0 else { throw TOTPError.invalidConfiguration }

        return TOTPAccount(
            issuer: issuer,
            accountName: accountName.isEmpty ? "Minha conta" : accountName,
            secret: Base32.normalized(rawSecret),
            algorithm: algorithm,
            digits: digits,
            period: period
        )
    }
}

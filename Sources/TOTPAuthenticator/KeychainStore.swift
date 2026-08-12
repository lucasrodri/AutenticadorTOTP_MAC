import Foundation
import Security

enum KeychainStore {
    private static let service = "com.lucasrc.TOTPAuthenticator"
    private static let account = "saved-accounts"

    static func load() throws -> [TOTPAccount] {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return [] }
        guard status == errSecSuccess, let data = result as? Data else {
            throw TOTPError.keychain(status)
        }
        return try JSONDecoder().decode([TOTPAccount].self, from: data)
    }

    static func save(_ accounts: [TOTPAccount]) throws {
        let data = try JSONEncoder().encode(accounts)
        let lookup: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        let changes: [String: Any] = [kSecValueData as String: data]
        let updateStatus = SecItemUpdate(lookup as CFDictionary, changes as CFDictionary)

        if updateStatus == errSecItemNotFound {
            var addition = lookup
            addition[kSecValueData as String] = data
            addition[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlocked
            let addStatus = SecItemAdd(addition as CFDictionary, nil)
            guard addStatus == errSecSuccess else { throw TOTPError.keychain(addStatus) }
        } else if updateStatus != errSecSuccess {
            throw TOTPError.keychain(updateStatus)
        }
    }
}

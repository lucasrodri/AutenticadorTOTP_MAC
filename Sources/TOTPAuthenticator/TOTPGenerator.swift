import Foundation

@_silgen_name("CCHmac")
private func CCHmac(
    _ algorithm: UInt32,
    _ key: UnsafeRawPointer?,
    _ keyLength: Int,
    _ data: UnsafeRawPointer?,
    _ dataLength: Int,
    _ output: UnsafeMutableRawPointer?
)

enum Base32 {
    private static let alphabet: [Character: UInt8] = {
        let symbols = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ234567")
        return Dictionary(uniqueKeysWithValues: symbols.enumerated().map { ($0.element, UInt8($0.offset)) })
    }()

    static func normalized(_ value: String) -> String {
        value.uppercased().filter { !$0.isWhitespace && $0 != "-" && $0 != "=" }
    }

    static func decode(_ value: String) throws -> Data {
        let input = normalized(value)
        guard !input.isEmpty else { throw TOTPError.invalidSecret }

        var buffer: UInt32 = 0
        var bitCount = 0
        var output = Data()

        for character in input {
            guard let digit = alphabet[character] else { throw TOTPError.invalidSecret }
            buffer = (buffer << 5) | UInt32(digit)
            bitCount += 5
            if bitCount >= 8 {
                bitCount -= 8
                output.append(UInt8((buffer >> UInt32(bitCount)) & 0xff))
                if bitCount == 0 {
                    buffer = 0
                } else {
                    buffer &= (1 << UInt32(bitCount)) - 1
                }
            }
        }

        guard !output.isEmpty else { throw TOTPError.invalidSecret }
        return output
    }
}

enum TOTPGenerator {
    static func code(for account: TOTPAccount, at date: Date = Date()) throws -> String {
        guard (account.digits == 6 || account.digits == 8), account.period > 0 else {
            throw TOTPError.invalidConfiguration
        }

        let secret = try Base32.decode(account.secret)
        var counter = UInt64(floor(date.timeIntervalSince1970 / Double(account.period))).bigEndian
        let message = withUnsafeBytes(of: &counter) { Data($0) }
        let configuration: (algorithm: UInt32, length: Int)
        switch account.algorithm {
        case .sha1: configuration = (0, 20)
        case .sha256: configuration = (2, 32)
        case .sha512: configuration = (4, 64)
        }

        var digest = [UInt8](repeating: 0, count: configuration.length)
        secret.withUnsafeBytes { keyBytes in
            message.withUnsafeBytes { messageBytes in
                digest.withUnsafeMutableBytes { outputBytes in
                    CCHmac(
                        configuration.algorithm,
                        keyBytes.baseAddress,
                        secret.count,
                        messageBytes.baseAddress,
                        message.count,
                        outputBytes.baseAddress
                    )
                }
            }
        }

        let offset = Int(digest[digest.count - 1] & 0x0f)
        let binary = (UInt32(digest[offset] & 0x7f) << 24)
            | (UInt32(digest[offset + 1]) << 16)
            | (UInt32(digest[offset + 2]) << 8)
            | UInt32(digest[offset + 3])
        let divisor = UInt32(pow(10.0, Double(account.digits)))
        return String(format: "%0*u", account.digits, binary % divisor)
    }

    static func secondsRemaining(for account: TOTPAccount, at date: Date = Date()) -> Int {
        let elapsed = Int(floor(date.timeIntervalSince1970)) % account.period
        return account.period - elapsed
    }
}

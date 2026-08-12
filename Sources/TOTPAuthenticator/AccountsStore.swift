import Foundation

@MainActor
final class AccountsStore: ObservableObject {
    @Published private(set) var accounts: [TOTPAccount] = []
    @Published var errorMessage: String?

    init() {
        do {
            accounts = try KeychainStore.load()
        } catch {
            errorMessage = "Não foi possível carregar suas contas: \(error.localizedDescription)"
        }
    }

    func add(_ account: TOTPAccount) {
        accounts.append(account)
        persist()
    }

    func delete(_ account: TOTPAccount) {
        accounts.removeAll { $0.id == account.id }
        persist()
    }

    private func persist() {
        do {
            try KeychainStore.save(accounts)
        } catch {
            errorMessage = "Não foi possível salvar no Chaves do macOS: \(error.localizedDescription)"
        }
    }
}

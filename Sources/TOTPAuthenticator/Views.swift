import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @ObservedObject var store: AccountsStore
    @State private var isAddingAccount = false

    private let columns = [GridItem(.adaptive(minimum: 300, maximum: 420), spacing: 18)]

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(nsColor: .windowBackgroundColor), Color.accentColor.opacity(0.055)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                header
                Divider().opacity(0.55)

                if store.accounts.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, alignment: .center, spacing: 18) {
                            ForEach(store.accounts) { account in
                                AccountCard(account: account) {
                                    store.delete(account)
                                }
                            }
                        }
                        .padding(24)
                    }
                }
            }
        }
        .sheet(isPresented: $isAddingAccount) {
            AddAccountView { account in
                store.add(account)
                isAddingAccount = false
            }
        }
        .alert("Algo deu errado", isPresented: Binding(
            get: { store.errorMessage != nil },
            set: { if !$0 { store.errorMessage = nil } }
        )) {
            Button("OK") { store.errorMessage = nil }
        } message: {
            Text(store.errorMessage ?? "Erro desconhecido")
        }
    }

    private var header: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.accentColor.gradient)
                Image(systemName: "key.viewfinder")
                    .font(.system(size: 25, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .frame(width: 48, height: 48)

            VStack(alignment: .leading, spacing: 2) {
                Text("Autenticador TOTP")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                Text("Seus códigos ficam somente neste Mac")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                isAddingAccount = true
            } label: {
                Label("Adicionar conta", systemImage: "plus")
                    .padding(.horizontal, 4)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .keyboardShortcut("n", modifiers: .command)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 18)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            ZStack {
                Circle().fill(Color.accentColor.opacity(0.1))
                Image(systemName: "qrcode.viewfinder")
                    .font(.system(size: 50, weight: .light))
                    .foregroundStyle(Color.accentColor)
            }
            .frame(width: 108, height: 108)

            Text("Nenhuma conta adicionada")
                .font(.title2.weight(.semibold))
            Text("Importe uma imagem com QR Code ou cole\na chave secreta fornecida pelo serviço.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .lineSpacing(3)
            Button("Adicionar primeira conta") {
                isAddingAccount = true
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct AccountCard: View {
    let account: TOTPAccount
    let onDelete: () -> Void
    @State private var copied = false
    @State private var confirmsDeletion = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { timeline in
            let code = (try? TOTPGenerator.code(for: account, at: timeline.date)) ?? "------"
            let seconds = TOTPGenerator.secondsRemaining(for: account, at: timeline.date)
            let progress = Double(seconds) / Double(account.period)

            VStack(alignment: .leading, spacing: 17) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(account.title)
                            .font(.headline)
                            .lineLimit(1)
                        Text(account.subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer()
                    Menu {
                        Button("Excluir conta", role: .destructive) {
                            confirmsDeletion = true
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                }

                Button {
                    copy(code)
                } label: {
                    HStack {
                        Text(display(code))
                            .font(.system(size: account.digits == 8 ? 37 : 44, weight: .semibold, design: .monospaced))
                            .tracking(2)
                            .foregroundStyle(.primary)
                        Spacer(minLength: 8)
                        Image(systemName: copied ? "checkmark.circle.fill" : "doc.on.doc")
                            .font(.title3)
                            .foregroundStyle(copied ? .green : Color.accentColor)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Copiar código")

                VStack(spacing: 7) {
                    ProgressView(value: progress)
                        .progressViewStyle(.linear)
                        .tint(seconds <= 5 ? .orange : Color.accentColor)
                    HStack {
                        Label(copied ? "Copiado" : "Clique no código para copiar", systemImage: copied ? "checkmark" : "hand.tap")
                        Spacer()
                        Text("\(seconds)s")
                            .monospacedDigit()
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
            .padding(19)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.primary.opacity(0.07), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.05), radius: 12, y: 5)
        }
        .alert("Excluir esta conta?", isPresented: $confirmsDeletion) {
            Button("Cancelar", role: .cancel) {}
            Button("Excluir", role: .destructive, action: onDelete)
        } message: {
            Text("A chave de \(account.title) será removida deste Mac. Essa ação não pode ser desfeita.")
        }
    }

    private func display(_ code: String) -> String {
        let split = account.digits == 8 ? 4 : 3
        guard code.count > split else { return code }
        let index = code.index(code.startIndex, offsetBy: split)
        return "\(code[..<index]) \(code[index...])"
    }

    private func copy(_ code: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(code, forType: .string)
        copied = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            copied = false
        }
    }
}

private struct AddAccountView: View {
    @Environment(\.dismiss) private var dismiss
    let onSave: (TOTPAccount) -> Void

    @State private var input = ""
    @State private var issuer = ""
    @State private var accountName = ""
    @State private var algorithm: TOTPAlgorithm = .sha1
    @State private var digits = 6
    @State private var period = 30
    @State private var revealsSecret = false
    @State private var selectedFile = ""
    @State private var errorMessage: String?
    @State private var showsAdvanced = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Adicionar conta")
                        .font(.title2.bold())
                    Text("Use um QR Code ou a chave fornecida pelo serviço")
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .symbolRenderingMode(.hierarchical)
                }
                .buttonStyle(.plain)
            }
            .padding(24)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Button {
                        chooseQRCode()
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: selectedFile.isEmpty ? "qrcode.viewfinder" : "checkmark.circle.fill")
                                .font(.system(size: 30))
                                .foregroundStyle(selectedFile.isEmpty ? Color.accentColor : .green)
                                .frame(width: 38)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(selectedFile.isEmpty ? "Escolher imagem com QR Code" : "QR Code importado")
                                    .fontWeight(.semibold)
                                Text(selectedFile.isEmpty ? "PNG, JPEG, HEIC ou captura de tela" : selectedFile)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundStyle(.tertiary)
                        }
                        .padding(15)
                        .background(Color.accentColor.opacity(0.07), in: RoundedRectangle(cornerRadius: 13))
                        .overlay {
                            RoundedRectangle(cornerRadius: 13).stroke(Color.accentColor.opacity(0.2))
                        }
                    }
                    .buttonStyle(.plain)

                    HStack {
                        Rectangle().fill(Color.secondary.opacity(0.2)).frame(height: 1)
                        Text("OU COLE A CHAVE / URI OTPAUTH")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .fixedSize()
                        Rectangle().fill(Color.secondary.opacity(0.2)).frame(height: 1)
                    }

                    VStack(alignment: .leading, spacing: 7) {
                        Text("Chave secreta")
                            .font(.subheadline.weight(.semibold))
                        HStack {
                            Group {
                                if revealsSecret {
                                    TextField("JBSWY3DPEHPK3PXP ou otpauth://…", text: $input)
                                } else {
                                    SecureField("JBSWY3DPEHPK3PXP ou otpauth://…", text: $input)
                                }
                            }
                            .textFieldStyle(.plain)
                            .font(.system(.body, design: .monospaced))

                            Button {
                                revealsSecret.toggle()
                            } label: {
                                Image(systemName: revealsSecret ? "eye.slash" : "eye")
                            }
                            .buttonStyle(.plain)
                            .help(revealsSecret ? "Ocultar chave" : "Mostrar chave")

                            Button("Colar") {
                                if let value = NSPasteboard.general.string(forType: .string) {
                                    input = value
                                    applyMetadataIfPossible(from: value)
                                }
                            }
                            .buttonStyle(.bordered)
                        }
                        .padding(10)
                        .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 9))
                        .overlay { RoundedRectangle(cornerRadius: 9).stroke(Color.secondary.opacity(0.25)) }
                    }

                    HStack(spacing: 14) {
                        field(title: "Serviço", placeholder: "Ex.: GitHub", text: $issuer)
                        field(title: "Conta", placeholder: "Ex.: voce@email.com", text: $accountName)
                    }

                    DisclosureGroup("Opções avançadas", isExpanded: $showsAdvanced) {
                        HStack(spacing: 16) {
                            Picker("Algoritmo", selection: $algorithm) {
                                ForEach(TOTPAlgorithm.allCases) { item in
                                    Text(item.rawValue).tag(item)
                                }
                            }
                            Picker("Dígitos", selection: $digits) {
                                Text("6").tag(6)
                                Text("8").tag(8)
                            }
                            Stepper("Período: \(period)s", value: $period, in: 5...120, step: 5)
                        }
                        .padding(.top, 10)
                    }

                    if let errorMessage {
                        Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                            .font(.callout)
                            .foregroundStyle(.red)
                    }
                }
                .padding(24)
            }

            Divider()

            HStack {
                Label("Salvo com segurança no Chaves do macOS", systemImage: "lock.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Cancelar") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Salvar conta") { save() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(18)
        }
        .frame(width: 620, height: 620)
        .onChange(of: input) { value in
            if value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased().hasPrefix("otpauth://") {
                applyMetadataIfPossible(from: value)
            }
        }
    }

    private func field(title: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title).font(.subheadline.weight(.semibold))
            TextField(placeholder, text: text)
                .textFieldStyle(.roundedBorder)
        }
        .frame(maxWidth: .infinity)
    }

    private func chooseQRCode() {
        let panel = NSOpenPanel()
        panel.title = "Escolha uma imagem com QR Code"
        panel.allowedContentTypes = [.png, .jpeg, .heic, .tiff, .gif]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        guard panel.runModal() == .OK, let url = panel.url else { return }

        do {
            let value = try QRCodeReader.read(from: url)
            input = value
            selectedFile = url.lastPathComponent
            applyMetadataIfPossible(from: value)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func applyMetadataIfPossible(from value: String) {
        guard let parsed = try? OTPAuthParser.account(from: value), value.lowercased().contains("otpauth://") else { return }
        issuer = parsed.issuer
        accountName = parsed.accountName
        algorithm = parsed.algorithm
        digits = parsed.digits
        period = parsed.period
        errorMessage = nil
    }

    private func save() {
        do {
            var parsed = try OTPAuthParser.account(from: input)
            parsed.issuer = issuer.trimmingCharacters(in: .whitespacesAndNewlines)
            let cleanName = accountName.trimmingCharacters(in: .whitespacesAndNewlines)
            if !cleanName.isEmpty { parsed.accountName = cleanName }
            parsed.algorithm = algorithm
            parsed.digits = digits
            parsed.period = period
            _ = try TOTPGenerator.code(for: parsed)
            onSave(parsed)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

# Autenticador TOTP para macOS

Aplicativo nativo e local para gerar códigos TOTP. Ele aceita:

- imagens de QR Code (`PNG`, `JPEG`, `HEIC`, `TIFF` ou `GIF`);
- URIs completas no formato `otpauth://totp/...`;
- chaves secretas em Base32;
- tokens com SHA-1, SHA-256 ou SHA-512, 6 ou 8 dígitos e período configurável.

As contas são armazenadas como um item protegido no **Chaves do macOS (Keychain)**. Nenhuma chave é enviada para a internet e o aplicativo não possui dependências externas.

## Criar o aplicativo

Abra o Terminal nesta pasta e execute:

```sh
chmod +x build.sh
./build.sh
```

O aplicativo será gerado em `dist/Autenticador TOTP.app`. Você pode abri-lo imediatamente ou arrastá-lo para `/Aplicativos`.

Requer macOS 13 ou mais recente. O script usa apenas as Command Line Tools da Apple e também executa testes baseados no RFC 6238 antes de criar o app.

## Uso

1. Clique em **Adicionar conta**.
2. Escolha uma imagem com QR Code ou cole a chave/URI `otpauth`.
3. Confira o serviço e o nome da conta e clique em **Salvar conta**.
4. Clique no código para copiá-lo.

Use o menu `…` de um cartão para remover uma conta. Excluir a única cópia de uma chave pode fazer você perder acesso ao serviço; mantenha os códigos de recuperação fornecidos por ele.

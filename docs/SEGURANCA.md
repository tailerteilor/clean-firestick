# Segurança: as proteções para não danificar o aparelho

## Camadas de proteção

1. **Só leitura primeiro.** O diagnóstico não altera nada.
2. **Desativar, não apagar.** `pm disable-user` só "desliga" o app; o arquivo continua no sistema e volta com `pm enable`.
   Apps instalados pelo usuário podem ser desinstalados, mas o APK é copiado antes para `~/.clean-firestick/backups/apks/`.
3. **Lista de proteção** (`catalogo/nunca-mexer.txt`): tela inicial, configurações, controle remoto/bluetooth, conta Amazon,
   teclado, Appstore, rede/Wi-Fi, webview, instalador, permissão de VPN, bibliotecas compartilhadas e o próprio Tailscale.
4. **Um grupo por vez + teste automático.** Depois de cada grupo: volta à tela inicial, confere se o launcher está na tela
   e se houve travamento. Se algo falhar, reativa o grupo e para.
5. **Backup de configurações** antes de cada rodada (`~/.clean-firestick/backups/antes-*`).
6. **Internet nunca depende do projeto:**
   - "VPN sempre ativa" do Tailscale fica com **bloqueio desligado**: se a VPN cair, a TV usa a internet normal.
   - O projeto **não usa DNS privado no Fire Stick** (após queda de energia ele pode deixar a TV sem internet) e se recusa a reaplicá-lo.
7. **ADB sempre ligado.** Nenhum script desliga a depuração pela rede (`adb usb`/`tcpip` são proibidos), então você
   nunca perde o acesso por causa do projeto.

## O que pode dar errado e como voltar

| Situação | Como voltar |
|---|---|
| Um app parou de funcionar | `./scripts/desfazer.sh --pacote <pacote>` |
| Quero tudo como antes | `./scripts/desfazer.sh --tudo` (e `--reinstalar <pacote>` para apps desinstalados) |
| TV sem internet em todos os apps | Provável DNS privado ligado: `adb shell settings put global private_dns_mode off` pela rede local |
| Perdi a autorização ADB | Ligue a "Depuração ADB" de novo e rode `00-conectar.sh` |
| Pior caso | **Restauração de fábrica** pela TV (Configurações → Minha Fire TV → Redefinir). Apaga tudo, mas o aparelho volta ao original. Nada neste projeto mexe no sistema de forma que impeça isso. |

## Credenciais

- `~/.android/adbkey` é a "chave" que a TV autorizou. Quem tiver o arquivo e alcançar a TV pela rede pode controlá-la.
  Guarde-a como uma senha; o `servidor/enviar.sh` copia só para o **seu** servidor.
- A porta ADB (5555) **nunca** deve ser exposta na internet. Use o Tailscale. Opcionalmente, crie uma ACL no Tailscale
  permitindo só o seu servidor/computador acessar a porta 5555 do Fire Stick.

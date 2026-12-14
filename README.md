<div align="center">

# 🧹📺 Clean Fire Stick

**Deixe o Fire TV Stick mais leve, sem propaganda e com manutenção a distância — sem root e com proteções para não danificar o aparelho.**

Feito para a TV dos pais e avós: quando o app trava, você resolve de onde estiver.

![Fire OS](https://img.shields.io/badge/Fire%20OS-5%20a%208-FF9900?logo=amazon&logoColor=white)
![Sem root](https://img.shields.io/badge/root-n%C3%A3o%20precisa-2ea44f)
![Reversível](https://img.shields.io/badge/tudo-revers%C3%ADvel-2ea44f)
![Guiado por IA](https://img.shields.io/badge/guiado%20por-IA-8A2BE2)
![Licença MIT](https://img.shields.io/badge/licen%C3%A7a-MIT-blue)

</div>

---

## 🚀 Comece aqui: copie e cole no seu assistente de IA

> [!TIP]
> **Você não precisa saber programar.** Abra um assistente de IA que tenha acesso ao terminal do seu computador
> (Claude Code, Cursor, Copilot Agent, Codex…), clique no botão de copiar do quadro abaixo e cole lá.

```text
Clone o repositório https://github.com/tailerteilor/clean-firestick e siga o AGENTS.md
para limpar e configurar o meu Fire TV Stick.
Peça minha autorização antes de qualquer alteração e me guie passo a passo
sempre que eu precisar fazer algo na TV.
```

A IA cuida de toda a parte técnica e **só chama você para um clique na TV ou para autorizar uma etapa**.
O resto desta página é para quem quer entender como funciona ou fazer à mão.

---

## ✨ O que ele faz

| | |
|---|---|
| 🔍 **Diagnóstico** | Mostra modelo, memória, disco, quais apps são realmente usados e o que está pesando. Só lê, não muda nada. |
| 🧹 **Limpeza** | Desativa propaganda, rastreamento, tutoriais e serviços inúteis da Amazon e desinstala apps esquecidos. **Mais memória livre = menos apps travando.** |
| 🌍 **Acesso remoto** *(opcional)* | Com o [Tailscale](https://tailscale.com) (grátis), você reinicia apps, instala atualizações e vê a tela da TV **de qualquer lugar**. |
| 🛡️ **Filtro de DNS** *(opcional)* | Quer bloquear propaganda e atualizações com [NextDNS](https://nextdns.io) ou AdGuard? Configure **no roteador**, nunca no Fire Stick ([por quê](#-perguntas-frequentes)). |
| ♻️ **Persistência** *(opcional)* | Uma verificação diária confere se tudo continua como você deixou e reaplica sozinha o que uma atualização tiver desfeito. |
| ↩️ **Desfazer** | Tudo tem backup e volta com um comando. |

> 🤖 **Como a IA trabalha:** ela segue as regras do [`AGENTS.md`](AGENTS.md): primeiro só lê o aparelho, depois mostra um
> menu do que dá para limpar, pede o seu "sim" antes de cada etapa e sabe desfazer tudo.

---

## 🧭 Primeiro: você tem um servidor? (não é obrigatório!)

```mermaid
flowchart LR
    TV["📺 Fire Stick<br/>(casa dos pais)"]
    PC["💻 Seu computador"]
    SRV["🖥️ Servidor sempre ligado<br/>(VPS, Raspberry Pi…)"]
    TV <-- "mesmo Wi-Fi ou Tailscale" --> PC
    TV <-. "Tailscale (opcional)" .-> SRV
    SRV -. "1x por dia: confere e corrige" .-> TV
```

Existem **três níveis**. Escolha o seu, todos usam os mesmos scripts:

| Nível | Precisa de | Você ganha |
|---|---|---|
| **1. Só limpeza** | Um computador no **mesmo Wi-Fi** da TV | Fire Stick limpo e mais leve |
| **2. + Acesso remoto** | Tailscale na TV e no seu computador (grátis) | Manutenção **de qualquer lugar**, sem ir até a TV |
| **3. + Servidor** | Um Linux **sempre ligado** com Tailscale (VPS, Raspberry Pi, mini PC) | Verificação **automática diária**: se uma atualização da Amazon reativar algo, o servidor desfaz sozinho |

> **Para que serve o servidor (VPS) com Tailscale?** Só duas coisas: **(1)** ter uma máquina sempre disponível para acessar a TV remotamente e **(2)** verificar todo dia se as configurações continuam aplicadas. **Não tem servidor? Sem problema**: os níveis 1 e 2 funcionam só com o seu computador, e a verificação pode ser feita à mão (`scripts/garantir-estado.sh`) de vez em quando ou depois de uma atualização da TV.

---

## 🛠️ Fazendo à mão

### 1. Preparar o computador

| Sistema | Instalar |
|---|---|
| **Windows** | [Git for Windows](https://git-scm.com/download/win) (use o **Git Bash**) e, no terminal: `winget install Google.PlatformTools` |
| **macOS** | `brew install android-platform-tools` |
| **Linux** | `sudo apt install adb` |
| *Opcional* | [scrcpy](https://github.com/Genymobile/scrcpy) para ver e controlar a tela da TV pelo computador |

### 2. Liberar o acesso na TV (uma vez só)

1. **Configurações → Minha Fire TV → Sobre**. Se **não existir** "Opções do desenvolvedor" no menu anterior, clique **7 vezes** no nome do aparelho até aparecer "Você agora é um desenvolvedor".
2. **Configurações → Minha Fire TV → Opções do desenvolvedor → Depuração ADB: LIGADA**.
3. Anote o IP: **Configurações → Minha Fire TV → Sobre → Rede** (ex.: `192.168.0.50`).

### 3. Rodar, na ordem

```bash
git clone https://github.com/tailerteilor/clean-firestick.git && cd clean-firestick

FIRETV=192.168.0.50 ./scripts/00-conectar.sh   # na TV: "Sempre permitir deste computador" → OK
./scripts/01-diagnostico.sh                     # só lê: gera o relatório
./scripts/02-limpar.sh                          # menu: você escolhe o que desativar/desinstalar
./scripts/03-tailscale.sh                       # (nível 2) acesso remoto
./servidor/enviar.sh usuario@servidor           # (nível 3) verificação diária automática
```

Quer só ver o que aconteceria? `./scripts/02-limpar.sh --todas --simular`

### 4. Dia a dia

| Problema | Comando |
|---|---|
| "O app travou" | `./scripts/firetv.sh reiniciar-app <pacote>` |
| Ver o que está na tela | `./scripts/firetv.sh ver` (scrcpy) ou `print` |
| Tudo lento | `./scripts/firetv.sh status` e depois `reboot` |
| Instalar/atualizar app | `./scripts/firetv.sh instalar app.apk` (mantém logins) |
| Por que o app fecha? | `./scripts/firetv.sh crash` |
| Conferir se algo voltou | `./scripts/garantir-estado.sh` |
| Desfazer | `./scripts/desfazer.sh --listar`, `--pacote X` ou `--tudo` |

---

## 🛡️ Por que é seguro

- **Nada de root, nada de apagar o sistema.** Apps da Amazon são só **desativados** (voltam com um comando). Só apps que *você* instalou são desinstalados, e o APK é guardado antes.
- **Lista de proteção:** [`catalogo/nunca-mexer.txt`](catalogo/nunca-mexer.txt) impede tocar na tela inicial, no controle remoto, na conta Amazon, no teclado, na Appstore, na internet e em bibliotecas compartilhadas.
- **Um grupo por vez, com teste:** depois de cada grupo o script volta à tela inicial e confere se há travamentos. Se algo der errado, **reativa o grupo sozinho e para**.
- **Backup antes de tudo** em `~/.clean-firestick/backups/`.
- **A internet da TV nunca depende do Tailscale:** a "VPN sempre ativa" fica **sem bloqueio**.
- Detalhes em [`docs/SEGURANCA.md`](docs/SEGURANCA.md).

## 📟 Funciona no meu modelo?

O diagnóstico detecta sozinho. Resumo (detalhes em [`docs/VERSOES.md`](docs/VERSOES.md)):

| Fire OS | Android | Limpeza | Acesso remoto (Tailscale) |
|---|---|---|---|
| 5.x | 5.1 | ✅ | ❌ |
| 6.x | 7.1 | ✅ | ❌ |
| 7.x | 9 | ✅ **testado** | ✅ |
| 8.x | 11 | ✅ | ✅ |
| Vega OS | — | ❌ não roda apps Android, fora do escopo | |

## ❓ Perguntas frequentes

<details><summary><b>Uma atualização da Amazon vai desfazer tudo?</b></summary>

Às vezes reativa alguns apps. Reiniciar **não** desfaz nada. Por isso existe o `garantir-estado.sh`, que confere e reaplica (sozinho, 1x por dia, se você tiver servidor).
</details>

<details><summary><b>Dá para bloquear as atualizações do Fire OS?</b></summary>

Sem root, não completamente: o serviço principal de atualização é protegido pela Amazon. Dá para **desativar a instalação forçada** (categoria `atualizacao-forcada`) e **filtrar no DNS do roteador** os endereços de atualização. Mantenha um backup dos APKs importantes.
</details>

<details><summary><b>Vou perder o acesso remoto se a TV reiniciar ou faltar luz?</b></summary>

Não. O Tailscale fica como "VPN sempre ativa" e volta sozinho ao ligar. Só some se a TV ficar sem internet ou fora da tomada.
</details>

<details><summary><b>Por que não configurar o NextDNS/AdGuard direto no Fire Stick?</b></summary>

Testamos e **não recomendamos**. O "DNS privado" do Android usa conexão criptografada, que depende do relógio certo.
O Fire Stick não tem bateria de relógio: depois de uma **queda de energia** ele liga com a hora errada, a conexão com o DNS
falha e, sem DNS, ele não consegue acertar a hora. Resultado: **a TV fica sem internet em todos os apps** até alguém mexer.
No **roteador** esse problema não existe e o filtro vale para a casa toda.
</details>

<details><summary><b>Preciso pagar alguma coisa?</b></summary>

Não. O plano gratuito do Tailscale é suficiente. Servidor é opcional: um Raspberry Pi em casa ou o plano gratuito de nuvens como a Oracle Cloud servem.
</details>

<details><summary><b>Isso ajuda a usar apps de IPTV pirata?</b></summary>

Não é o objetivo e o projeto não contorna bloqueios de apps específicos. O foco é desempenho, privacidade e manutenção a distância do **seu** aparelho.
</details>

---

<div align="center">

Projeto independente, **sem vínculo com a Amazon**. "Fire TV" é marca da Amazon.com, Inc.
Use por sua conta e risco. Tudo é reversível, mas nenhum software é livre de imprevistos.

Licença [MIT](LICENSE)

</div>

#!/usr/bin/env bash
# 03-tailscale.sh — instala o Tailscale OFICIAL no Fire Stick e o deixa sempre ligado.
# Requer Android 8+ (Fire OS 7 ou mais novo). O usuário só precisa fazer o login (QR code no celular).
#
# Etapas: baixa APK de pkgs.tailscale.com + confere SHA-256 → instala → abre o app →
#         (usuário: "Get Started", OK na permissão de VPN, escaneia QR) → espera o IP 100.x →
#         tira o app da economia de energia e liga "VPN sempre ativa" SEM bloqueio
#         (se a VPN cair, a TV continua com internet).
source "$(dirname "$0")/lib.sh"
conectar
S=$(sdk)
[ "$S" -ge 26 ] || { erro "Este aparelho tem Android SDK $S. O Tailscale exige 26+ (Fire OS 7+). Pule esta etapa."; exit 3; }
PKG=com.tailscale.ipn

if instalado $PKG; then
  ok "Tailscale já instalado."
else
  passo "Baixando o Tailscale oficial"
  D=$(mktemp -d); NOME=$(curl -fsSL https://pkgs.tailscale.com/stable/ | grep -oE 'tailscale-android-universal-[0-9.]+\.apk' | sort -uV | tail -1)
  [ -n "$NOME" ] || { erro "Não achei o APK em pkgs.tailscale.com/stable"; exit 1; }
  curl -fsSL -o "$D/ts.apk" "https://pkgs.tailscale.com/stable/$NOME"
  ESP=$(curl -fsSL "https://pkgs.tailscale.com/stable/$NOME.sha256" | awk '{print $1}')
  OBT=$( (sha256sum "$D/ts.apk" 2>/dev/null || shasum -a 256 "$D/ts.apk") | awk '{print $1}')
  [ "$ESP" = "$OBT" ] || { erro "Checksum NÃO confere — abortado por segurança."; exit 1; }
  ok "$NOME baixado, SHA-256 conferido"
  timeout 300 adb -s "$T" install -r "$(lp "$D/ts.apk")" | tail -1; rm -rf "$D"
  instalado $PKG || { erro "Instalação falhou."; exit 1; }
  ok "Tailscale instalado"
fi

if ! A ip -4 addr | grep -q 'inet 100\.'; then
  passo "Abrindo o Tailscale na TV"
  A am start -n $PKG/.MainActivity >/dev/null
  cat <<'EOF'
  Na TV (ou o agente de IA faz por você olhando prints com ./scripts/tela.sh):
   1. Aperte "Get Started" (ou "Connect").
   2. Na janela "Solicitação de conexão" (permissão de VPN), aperte OK.
   3. Aparece um QR code: escaneie com o celular e entre na SUA conta Tailscale
      (ou digite o código mostrado em login.tailscale.com/admin → Machines → Add device).
  Esperando o login (até 10 min)...
EOF
  for _ in $(seq 1 120); do A ip -4 addr | grep -q 'inet 100\.' && break; sleep 5; done
fi
IP=$(A ip -4 addr | grep -oE 'inet 100\.[0-9.]+' | cut -d' ' -f2)
[ -n "$IP" ] || { erro "Login não concluído. Rode este script de novo quando terminar."; exit 1; }
ok "Tailscale conectado. IP do Fire Stick: $IP"
grep -v '^FIRETV_TS=' "$CF_DIR/config" 2>/dev/null > "$CF_DIR/config.tmp"; echo "FIRETV_TS=$IP" >> "$CF_DIR/config.tmp"; mv "$CF_DIR/config.tmp" "$CF_DIR/config"

passo "Deixando o Tailscale sempre ativo"
B="$CF_DIR/backups/vpn-antes-$(date +%Y%m%d-%H%M%S).txt"
{ echo "always_on_vpn_app=$(A settings get secure always_on_vpn_app)"; echo "always_on_vpn_lockdown=$(A settings get secure always_on_vpn_lockdown)"; } > "$B"
A cmd deviceidle whitelist +$PKG >/dev/null
A cmd appops set $PKG RUN_IN_BACKGROUND allow >/dev/null
A settings put secure always_on_vpn_app $PKG
A settings put secure always_on_vpn_lockdown 0          # NUNCA 1: com 1, se a VPN cair a TV fica sem internet
estado_add "setting secure always_on_vpn_app $PKG"
estado_add "setting secure always_on_vpn_lockdown 0"
A input keyevent KEYCODE_HOME
ok "Pronto. Backup anterior em $B"
cat <<EOF

  Falta só um clique seu no painel do Tailscale (login.tailscale.com/admin → Machines):
   • no Fire Stick, menu "…" → "Disable key expiry"  (senão ele sai da rede em 180 dias)

  Acesso remoto: de qualquer computador com Tailscale na mesma conta:
     FIRETV=$IP ./scripts/00-conectar.sh
EOF
log "tailscale ok $IP"

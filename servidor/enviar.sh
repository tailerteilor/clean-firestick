#!/usr/bin/env bash
# servidor/enviar.sh — roda no SEU COMPUTADOR. Copia o projeto, o estado salvo e a chave ADB
# (já autorizada pela TV, assim ninguém precisa apertar nada na TV) para o servidor e instala.
# Uso: ./servidor/enviar.sh usuario@servidor [caminho/da/chave_ssh]
# Pré-requisito: o Fire Stick já com Tailscale (scripts/03-tailscale.sh).
set -euo pipefail
cd "$(dirname "$0")/.."
DEST="${1:?uso: $0 usuario@servidor [chave_ssh]}"
KEY=(); [ -n "${2:-}" ] && KEY=(-i "$2")
CF="$HOME/.clean-firestick"
[ -f "$CF/config" ] && . "$CF/config"      # 03-tailscale.sh grava FIRETV_TS=100.x.y.z aqui
IP="${FIRETV_TS:-}"
[ -n "$IP" ] || { read -r -p "IP Tailscale (100.x.y.z) do Fire Stick: " IP; }

mkdir -p servidor/_envio
echo "FIRETV=$IP:5555" > servidor/_envio/config
[ -f "$CF/estado.conf" ] && cp "$CF/estado.conf" servidor/_envio/
cp ~/.android/adbkey ~/.android/adbkey.pub servidor/_envio/
trap 'rm -rf servidor/_envio' EXIT

ssh "${KEY[@]}" "$DEST" 'mkdir -p ~/clean-firestick'
tar czf - --exclude=.git . | ssh "${KEY[@]}" "$DEST" 'tar xzf - -C ~/clean-firestick'
ssh "${KEY[@]}" "$DEST" 'bash ~/clean-firestick/servidor/instalar.sh'

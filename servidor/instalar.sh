#!/usr/bin/env bash
# servidor/instalar.sh — roda NO SERVIDOR (VPS, Raspberry Pi, mini PC… qualquer Linux sempre ligado com Tailscale).
# Instala adb, coloca a verificação diária (garantir-estado.sh) num timer do systemd e testa.
# Normalmente é chamado por servidor/enviar.sh, que roda no seu computador.
set -euo pipefail
cd "$(dirname "$0")/.."
command -v tailscale >/dev/null || { echo "Instale o Tailscale no servidor primeiro: https://tailscale.com/download/linux"; exit 1; }
command -v adb >/dev/null || { sudo apt-get update -qq && sudo apt-get install -y -qq adb; }
chmod +x scripts/*.sh
mkdir -p ~/.android
if [ -f servidor/_envio/adbkey ]; then   # chave ADB já autorizada pela TV (vinda do seu computador)
  install -m600 servidor/_envio/adbkey ~/.android/adbkey; install -m644 servidor/_envio/adbkey.pub ~/.android/adbkey.pub
  adb kill-server >/dev/null 2>&1 || true
fi
mkdir -p ~/.clean-firestick
[ -f servidor/_envio/config ] && cp servidor/_envio/config ~/.clean-firestick/config
[ -f servidor/_envio/estado.conf ] && cp servidor/_envio/estado.conf ~/.clean-firestick/estado.conf
rm -rf servidor/_envio

DIR=$(pwd)
sudo tee /etc/systemd/system/clean-firestick@.service >/dev/null <<EOF
[Unit]
Description=Clean Fire Stick - verificacao diaria
After=network-online.target tailscaled.service
[Service]
Type=oneshot
User=%i
ExecStart=$DIR/scripts/garantir-estado.sh
EOF
sudo tee /etc/systemd/system/clean-firestick@.timer >/dev/null <<'EOF'
[Unit]
Description=Clean Fire Stick - 1x por dia
[Timer]
OnCalendar=*-*-* 18:00:00
RandomizedDelaySec=5min
Persistent=true
[Install]
WantedBy=timers.target
EOF
sudo systemctl daemon-reload
sudo systemctl enable --now "clean-firestick@$USER.timer"
echo "== teste agora =="
scripts/garantir-estado.sh
echo
echo "Pronto. Histórico: journalctl -u clean-firestick@$USER"
echo "Horário: edite OnCalendar em /etc/systemd/system/clean-firestick@.timer"

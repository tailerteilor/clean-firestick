#!/usr/bin/env bash
# 04-dns.sh — usa um DNS com filtro (NextDNS) direto no Fire Stick (DNS privado, Android 9+).
# Serve para bloquear domínios de atualização/propaganda da Amazon pelo painel do NextDNS.
# Uso: ./scripts/04-dns.sh <ID-do-NextDNS>      ex.: ./scripts/04-dns.sh abc123
#      ./scripts/04-dns.sh --desligar
# Segurança: testa a internet logo após aplicar; se falhar, volta sozinho ao DNS anterior.
source "$(dirname "$0")/lib.sh"
conectar
S=$(sdk)
[ "$S" -ge 28 ] || { erro "DNS privado exige Android 9+ (SDK 28); este tem $S. Configure o NextDNS no roteador."; exit 3; }

if [ "${1:-}" = "--desligar" ]; then
  A settings put global private_dns_mode off
  estado_del "setting global private_dns_mode"; estado_del "setting global private_dns_specifier"
  ok "DNS privado desligado (TV volta ao DNS do roteador)."; log "dns desligado"; exit 0
fi

ID="${1:-}"
[[ "$ID" =~ ^[a-z0-9]{6}$ ]] || { erro "Informe o ID do NextDNS (6 letras/números, aba Setup do painel)."; exit 1; }
HOST="$ID.dns.nextdns.io"
MODO0=$(A settings get global private_dns_mode); HOST0=$(A settings get global private_dns_specifier)
echo "private_dns_mode=$MODO0 private_dns_specifier=$HOST0" > "$CF_DIR/backups/dns-antes-$(date +%Y%m%d-%H%M%S).txt"

passo "Aplicando DNS privado $HOST"
A settings put global private_dns_specifier "$HOST"
A settings put global private_dns_mode hostname
sleep 8
falhas=0
for h in www.google.com www.netflix.com api.amazon.com; do
  if A ping -c 1 -W 5 $h >/dev/null 2>&1; then ok "$h responde"; else aviso "$h NÃO responde"; falhas=$((falhas+1)); fi
done
if [ $falhas -gt 0 ]; then
  erro "A internet falhou com o novo DNS — revertendo."
  if [ "$MODO0" = hostname ]; then A settings put global private_dns_specifier "$HOST0"; else A settings put global private_dns_mode "${MODO0/null/off}"; fi
  exit 1
fi
estado_add "setting global private_dns_specifier $HOST"
estado_add "setting global private_dns_mode hostname"
ok "DNS ativo. A partir de agora as consultas da TV aparecem em Logs no painel do NextDNS."
cat <<'EOF'

  No painel do NextDNS → Denylist, sugestão inicial (atualizações do sistema):
     softwareupdates.amazon.com
     updates.amazon.com
  Depois de 1–2 dias, veja em Logs outros domínios com "ota", "update", "software".
  Cuidado: alguns domínios da Amazon também servem a Appstore e o Prime Video — bloqueie aos poucos.
  Desfazer: ./scripts/04-dns.sh --desligar
EOF
log "dns $HOST"

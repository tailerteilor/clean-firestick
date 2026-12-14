#!/usr/bin/env bash
# 00-conectar.sh — conecta ao Fire Stick, pede a autorização na TV (uma vez) e salva o IP.
# Uso: FIRETV=192.168.0.50 ./scripts/00-conectar.sh
#      ./scripts/00-conectar.sh --procurar      (lista aparelhos da rede local que já conversaram com o PC)
source "$(dirname "$0")/lib.sh"

if [ "${1:-}" = "--procurar" ]; then
  passo "Aparelhos vistos na rede (tabela ARP). Prefixos Amazon comuns aparecem como fabricante desconhecido;"
  echo "  o jeito mais fácil é ver o IP na TV: Configurações → Minha Fire TV → Sobre → Rede."
  arp -a 2>/dev/null | grep -vE 'ff-ff-ff|ff:ff:ff|224\.|239\.|255' ; exit 0
fi

conectar
ok "Conectado: $(modelo) — $(fireos) (Android SDK $(sdk))"
echo "FIRETV=$T" > "$CF_DIR/config"
ok "IP salvo em $CF_DIR/config — os próximos scripts não precisam mais do FIRETV=."
log "conectado $(modelo) $(fireos)"

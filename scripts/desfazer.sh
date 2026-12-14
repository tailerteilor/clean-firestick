#!/usr/bin/env bash
# desfazer.sh — reverte o que o Clean Fire Stick fez.
#   ./scripts/desfazer.sh --listar              mostra o que está no estado salvo
#   ./scripts/desfazer.sh --pacote com.x.y      reativa um app (e tira do estado)
#   ./scripts/desfazer.sh --reinstalar com.x.y  reinstala um app desinstalado a partir do backup do APK
#   ./scripts/desfazer.sh --tudo                reativa todos os apps desativados, desliga DNS privado
#                                               e a VPN sempre ativa (o Tailscale continua instalado)
source "$(dirname "$0")/lib.sh"
conectar
case "${1:-}" in
  --listar) cat "$ESTADO" 2>/dev/null || echo "(vazio)";;
  --pacote)
    p="${2:?pacote}"; estado_del "desativar $p"; A pm enable "$p"; ok "reativado: $p"; log "reativado $p";;
  --reinstalar)
    p="${2:?pacote}"; d="$CF_DIR/backups/apks/$p"; ls "$d"/*.apk >/dev/null 2>&1 || { erro "sem backup em $d"; exit 1; }
    n=$(ls "$d"/*.apk | wc -l)
    apks=(); for f in "$d"/*.apk; do apks+=("$(lp "$f")"); done
    if [ "$n" = 1 ]; then timeout 600 adb -s "$T" install -r "${apks[0]}"; else timeout 600 adb -s "$T" install-multiple -r "${apks[@]}"; fi;;
  --tudo)
    confirmar "Reativar TODOS os apps desativados e desligar DNS privado e VPN sempre ativa?" || exit 0
    grep '^desativar ' "$ESTADO" 2>/dev/null | awk '{print $2}' | while read -r p; do A pm enable "$p" >/dev/null && ok "reativado $p"; done
    A settings put global private_dns_mode off
    A settings delete secure always_on_vpn_app; A settings put secure always_on_vpn_lockdown 0
    mv "$ESTADO" "$ESTADO.desfeito-$(date +%Y%m%d-%H%M%S)" 2>/dev/null
    ok "Desfeito. (Desinstalados podem ser reinstalados com --reinstalar)"; log "desfazer tudo";;
  *) sed -n '2,7p' "$0"; exit 1;;
esac

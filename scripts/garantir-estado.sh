#!/usr/bin/env bash
# garantir-estado.sh — confere se o Fire Stick continua como deixamos e reaplica o que voltou.
# (Atualizações do Fire OS às vezes reativam apps.) Lê ~/.clean-firestick/estado.conf:
#     desativar <pacote>
#     setting <global|secure|system> <chave> <valor>
# Rode à mão (sem servidor) ou deixe um servidor sempre ligado rodando 1x por dia (vps/instalar.sh).
# Saída pensada para log: linhas OK / CORRIGIDO / OFFLINE.
source "$(dirname "$0")/lib.sh"

if [[ "$T" == 100.* ]] && command -v tailscale >/dev/null; then
  tailscale ping -c 1 --timeout 5s "${T%:*}" >/dev/null 2>&1 || { echo "OFFLINE: Fire Stick não responde no Tailscale (TV fora da tomada?)"; exit 0; }
fi
( conectar ) >/dev/null 2>&1 || { echo "OFFLINE: sem conexão ADB com $T"; exit 0; }

up=$(A cat /proc/uptime | awk '{print int($1/60)}')
mem=$(A grep MemAvailable /proc/meminfo | awk '{print int($2/1024)}')
disk=$(A df /data | awk 'NR==2{print $(NF-1)}')
crashes=$(timeout 30 adb -s "$T" logcat -d -b crash -t 300 2>/dev/null </dev/null | grep -c 'FATAL EXCEPTION')
echo "OK $(fireos) ligado_ha=${up}min mem_livre=${mem}MB disco=$disk crashes_recentes=$crashes"

[ -f "$ESTADO" ] || { echo "ESTADO: nenhum estado salvo ainda"; exit 0; }
HAB=$(A pm list packages -e | sed 's/package://')
n=0
while read -r tipo a b c; do
  case "$tipo" in
    desativar)
      critico "$a" && continue
      if grep -qx "$a" <<<"$HAB"; then
        r=$(A pm disable-user --user 0 "$a" | head -1); echo "CORRIGIDO: $a tinha voltado -> ${r:-erro}"; n=$((n+1)); fi ;;
    setting)
      [ "$b" = private_dns_mode ] && [ "$c" = hostname ] && { echo "IGNORADO: DNS privado não é reaplicado (risco de TV sem internet)"; continue; }
      atual=$(A settings get "$a" "$b")
      if [ "$atual" != "$c" ]; then A settings put "$a" "$b" "$c"; echo "CORRIGIDO: $a/$b era '$atual' -> '$c'"; n=$((n+1)); fi ;;
  esac
done < <(grep -vE '^\s*(#|$)' "$ESTADO")
[ $n -gt 0 ] && echo "ESTADO: $n item(ns) reaplicado(s)" || echo "ESTADO: tudo conforme"
log "garantir-estado: $n corrigidos"

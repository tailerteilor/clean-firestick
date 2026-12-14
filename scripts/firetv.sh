#!/usr/bin/env bash
# firetv.sh — manutenção do dia a dia (local ou remota via Tailscale). Só comandos seguros.
#   status              modelo, versão, memória, disco, app na tela
#   apps                apps instalados pelo usuário
#   abrir PACOTE        abre um app
#   reiniciar-app PACOTE   fecha e reabre um app travado
#   instalar X.apk      instala/atualiza mantendo dados e logins
#   inicio              volta para a tela inicial
#   reboot              reinicia o Fire Stick (~1–2 min)
#   print               salva um print da tela (apps com DRM saem pretos)
#   ver                 abre o scrcpy (ver e controlar a TV pelo computador)
#   crash               últimos travamentos de apps
#   logs [PACOTE]       últimas linhas de log
source "$(dirname "$0")/lib.sh"
conectar
abrir() {
  local act; act=$(A cmd package resolve-activity --brief -c android.intent.category.LEANBACK_LAUNCHER "$1" | tail -1)
  [[ "$act" == */* ]] || act=$(A cmd package resolve-activity --brief -c android.intent.category.LAUNCHER "$1" | tail -1)
  if [[ "$act" == */* ]]; then A am start -n "$act" >/dev/null; else A monkey -p "$1" 1 >/dev/null; fi
}
c="${1:-status}"; shift || true
case "$c" in
  status)
    echo "Modelo : $(modelo) — $(fireos) (SDK $(sdk))"
    echo "Ligado : $(A cat /proc/uptime | awk '{printf "%d min", $1/60}')"
    echo "Memória: $(A grep MemAvailable /proc/meminfo | awk '{print int($2/1024)" MB livres"}')"
    echo "Disco  : $(A df -h /data | awk 'NR==2{print $5" usado, "$4" livre"}')"
    echo "Na tela: $(A dumpsys window | grep -m1 mCurrentFocus | sed 's/.* u0 //;s/}//')";;
  apps)    A pm list packages -3 | sed 's/package://' | sort;;
  abrir)   abrir "${1:?pacote}";;
  reiniciar-app) A am force-stop "${1:?pacote}"; sleep 1; abrir "$1"; ok "reaberto: $1";;
  instalar) [ -f "${1:-}" ] || { erro "uso: $0 instalar arquivo.apk"; exit 1; }; timeout 600 adb -s "$T" install -r "$(lp "$1")";;
  inicio)  A input keyevent KEYCODE_HOME;;
  reboot)  timeout 20 adb -s "$T" reboot; ok "reiniciando… volte em 1–2 min";;
  print)   f="print-$(date +%Y%m%d-%H%M%S).png"; timeout 30 adb -s "$T" exec-out screencap -p > "$f"; ok "salvo: $f";;
  ver)     scrcpy -s "$T" --max-size 1280 --video-bit-rate 2M --no-audio;;
  crash)   timeout 30 adb -s "$T" logcat -d -b crash | tail -150;;
  logs)    if [ -n "${1:-}" ]; then pid=$(A pidof "$1"); [ -n "$pid" ] && timeout 30 adb -s "$T" logcat -d --pid="$pid" | tail -300 || echo "$1 não está rodando"; else timeout 30 adb -s "$T" logcat -d | tail -300; fi;;
  *) sed -n '2,14p' "$0"; exit 1;;
esac

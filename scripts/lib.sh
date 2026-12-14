#!/usr/bin/env bash
# lib.sh — funções comuns a todos os scripts. Não execute direto: use `source`.
#
# Configuração (opcional) em ~/.clean-firestick/config:
#   FIRETV=192.168.0.50:5555     # IP do Fire Stick na rede local OU IP 100.x do Tailscale
# Também aceita a variável de ambiente FIRETV=... na linha de comando.

export MSYS_NO_PATHCONV=1          # Git Bash (Windows): não converter caminhos como /data
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RAIZ="$(dirname "$AQUI")"
CF_DIR="${CLEANFS_DIR:-$HOME/.clean-firestick}"
mkdir -p "$CF_DIR/backups"
ESTADO="$CF_DIR/estado.conf"
[ -f "$CF_DIR/config" ] && . "$CF_DIR/config"
T="${FIRETV:-}"
[ -n "$T" ] && case "$T" in *:*) ;; *) T="$T:5555";; esac

# ---------- saída colorida ----------
ok()    { printf '\033[32m✔ %s\033[0m\n' "$*"; }
aviso() { printf '\033[33m⚠ %s\033[0m\n' "$*"; }
erro()  { printf '\033[31m✖ %s\033[0m\n' "$*" >&2; }
passo() { printf '\n\033[1;36m▶ %s\033[0m\n' "$*"; }
log()   { echo "$(date '+%F %T') $*" >> "$CF_DIR/historico.log"; }

# ---------- caminhos locais ----------
# lp <caminho>  -> caminho que o adb entende. No Git Bash (Windows) o adb.exe não aceita /c/... nem /tmp/...
#                 (e MSYS_NO_PATHCONV=1 desliga a conversão automática), então converte com cygpath.
lp() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else echo "$1"; fi; }

# ---------- ADB ----------
# A <cmd...>  -> roda no shell do Fire Stick. stdin fechado (não engole loops), sem \r.
A() { timeout 40 adb -s "$T" shell "$@" </dev/null 2>/dev/null | tr -d '\r'; }
estado_adb() { timeout 10 adb devices 2>/dev/null | awk -v t="$T" '$1==t{print $2}'; }

conectar() {
  [ -n "$T" ] || { erro "Não sei o IP do Fire Stick. Rode: FIRETV=192.168.x.x ./scripts/00-conectar.sh"; exit 1; }
  command -v adb >/dev/null || { erro "adb não encontrado. Veja a seção 'Preparar o computador' do README."; exit 1; }
  [ "$(estado_adb)" = device ] && return 0
  local i st
  for i in 1 2 3; do
    timeout 10 adb disconnect "$T" >/dev/null 2>&1
    timeout 15 adb connect "$T" >/dev/null 2>&1
    sleep 2; st=$(estado_adb)
    [ "$st" = device ] && return 0
    if [ "$st" = unauthorized ]; then
      aviso "Olhe a TV: apareceu 'Permitir depuração USB?'. Marque 'Sempre permitir deste computador' e aperte OK."
      for _ in $(seq 1 30); do sleep 2; [ "$(estado_adb)" = device ] && { ok "Autorizado."; return 0; }; done
      erro "A TV não autorizou em 60 s. Rode de novo para o aviso reaparecer."; exit 2
    fi
    # conexão "presa" (comum após o Fire Stick reiniciar): reinicia o servidor adb
    [ "$i" = 2 ] && { adb kill-server >/dev/null 2>&1; pkill -9 -x adb 2>/dev/null; sleep 2; }
  done
  erro "Não conectei em $T. Confira: TV ligada? Mesmo Wi-Fi (ou Tailscale ligado)? Depuração ADB ligada?"
  exit 1
}

# ---------- informações do aparelho ----------
sdk()       { A getprop ro.build.version.sdk; }
fireos()    { A getprop ro.build.version.name; }
modelo()    { A getprop ro.product.model; }
home_pkg()  {   # pacote da tela inicial (launcher), com fallback para o padrão da Amazon
  local h; h=$(A cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME | tail -1 | cut -d/ -f1)
  case "$h" in *.*) echo "$h";; *) echo com.amazon.tv.launcher;; esac
}
habilitado() { A pm list packages -e | sed 's/package://' | grep -qx "$1"; }
instalado()  { A pm list packages    | sed 's/package://' | grep -qx "$1"; }

# ---------- segurança ----------
# critico <pacote>  -> verdadeiro se o pacote está em catalogo/nunca-mexer.txt (regex por linha)
critico() {
  local pat
  while read -r pat; do [[ "$1" =~ ^${pat}$ ]] && return 0; done < <(grep -vE '^\s*(#|$)' "$RAIZ/catalogo/nunca-mexer.txt")
  return 1
}

# tela_ok -> volta à Home e confirma: launcher em foco e nenhum crash novo desde o último `A logcat -c`
tela_ok() {
  local h foco crashes; h=$(home_pkg)
  A input keyevent KEYCODE_HOME; sleep 6
  foco=$(A dumpsys window | grep -m1 mCurrentFocus)
  crashes=$(timeout 30 adb -s "$T" logcat -d -b crash 2>/dev/null </dev/null | grep -c 'FATAL EXCEPTION')
  [[ "$foco" == *"$h"* ]] && [ "${crashes:-0}" -eq 0 ]
}

# ---------- perguntas ----------
# confirmar "pergunta"  -> pede s/N. Com SIM=1 no ambiente, responde sim (modo agente/automático).
confirmar() {
  [ "${SIM:-0}" = 1 ] && { echo "$1 [s/N] s (automático)"; return 0; }
  local r; read -r -p "$1 [s/N] " r; [[ "$r" =~ ^[sSyY] ]]
}

# ---------- estado desejado (lido por garantir-estado.sh) ----------
estado_add() {   # estado_add "desativar com.x"  |  estado_add "setting global chave valor"
  touch "$ESTADO"
  local chave; chave=$(awk '{print $1,$2,$3}' <<<"$1")
  case "$1" in setting*) grep -v "^$chave " "$ESTADO" > "$ESTADO.tmp"; mv "$ESTADO.tmp" "$ESTADO";; esac
  grep -qxF "$1" "$ESTADO" || echo "$1" >> "$ESTADO"
}
# estado_del "desativar com.x" | estado_del "setting global chave"  -> remove a linha exata ou que comece com "<arg> "
estado_del() {
  [ -f "$ESTADO" ] || return 0
  awk -v a="$1" '$0!=a && index($0, a" ")!=1' "$ESTADO" > "$ESTADO.tmp" && mv "$ESTADO.tmp" "$ESTADO"
}

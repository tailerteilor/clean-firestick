#!/usr/bin/env bash
# 02-limpar.sh — desativa apps de sistema indesejados (por categoria) e desinstala apps do usuário escolhidos.
#
# Sem opções: MENU interativo (pergunta tudo).
# Opções (para uso por agentes de IA, depois de o usuário aprovar):
#   --categorias propaganda,rastreamento   categorias do catalogo/categorias.tsv (ou --todas)
#   --candidatos pkg1,pkg2                 pacotes de sistema NÃO catalogados aprovados pelo usuário
#   --desinstalar pkg1,pkg2                apps do usuário a desinstalar (com backup do APK antes)
#   --ajustes                              desliga prévias automáticas de vídeo e envio de dados de uso
#   --simular                              mostra o que faria, sem alterar nada
#
# Segurança: backup antes; nunca toca catalogo/nunca-mexer.txt; um grupo por vez; após cada grupo
# confere a tela inicial e travamentos — se algo der errado, reativa o grupo e para.
# Tudo o que for desativado entra em ~/.clean-firestick/estado.conf (usado por garantir-estado.sh).
source "$(dirname "$0")/lib.sh"

CATS=""; CAND=""; DESINST=""; AJUSTES=0; SIMULAR=0; INTERATIVO=1
while [ $# -gt 0 ]; do
  case "$1" in
    --categorias) CATS="$2"; shift; INTERATIVO=0;;
    --todas)      CATS="__todas__"; INTERATIVO=0;;
    --candidatos) CAND="$2"; shift; INTERATIVO=0;;
    --desinstalar) DESINST="$2"; shift; INTERATIVO=0;;
    --ajustes)    AJUSTES=1; INTERATIVO=0;;
    --simular)    SIMULAR=1;;
    *) sed -n '2,15p' "$0"; exit 1;;
  esac; shift
done

conectar
HOME_PKG=$(home_pkg)
HAB=$(A pm list packages -e | sed 's/package://')
DATA=$(date +%Y%m%d-%H%M%S)
LOGD="$CF_DIR/desativados-$DATA.log"

# ---------- backup ----------
if [ "$SIMULAR" = 0 ]; then
  B="$CF_DIR/backups/antes-$DATA"; mkdir -p "$B"
  A pm list packages -d > "$B/desativados.txt"
  A pm list packages -3 > "$B/apps-usuario.txt"
  for ns in global secure system; do A settings list $ns > "$B/settings-$ns.txt"; done
  ok "Backup da situação atual em $B"
fi

desativar_grupo() {
  local nome=$1; shift; local feitos=() p r
  passo "Grupo: $nome"
  [ "$SIMULAR" = 1 ] || { A logcat -c; A logcat -b crash -c; }
  for p in "$@"; do
    critico "$p" && { aviso "ignorado (lista nunca-mexer): $p"; continue; }
    grep -qx "$p" <<<"$HAB" || continue
    [ "$SIMULAR" = 1 ] && { echo "  (simulação) desativaria $p"; continue; }
    r=$(A pm disable-user --user 0 "$p" 2>&1 | head -1)
    case "$r" in
      *disabled-user*) ok "desativado: $p"; feitos+=("$p"); echo "$p" >> "$LOGD";;
      *rotected*)      aviso "protegido pela Amazon (só com root): $p";;
      *)               aviso "não desativou $p: ${r:-sem resposta}";;
    esac
  done
  [ ${#feitos[@]} = 0 ] && return 0
  if tela_ok; then
    ok "tela inicial ($HOME_PKG) normal, sem travamentos"
    for p in "${feitos[@]}"; do estado_add "desativar $p"; done; log "desativado grupo $nome: ${feitos[*]}"
  else
    erro "Algo estranho depois do grupo '$nome'. Reativando o grupo e parando por segurança."
    for p in "${feitos[@]}"; do A pm enable "$p" >/dev/null; sed -i "/^$p\$/d" "$LOGD"; done
    log "REVERTIDO grupo $nome"; exit 1
  fi
}

# ---------- categorias presentes ----------
declare -A GRUPO; ORDEM=()
while IFS=$'\t' read -r cat pkg _ _; do
  [[ "$cat" =~ ^# || -z "$cat" ]] && continue
  grep -qx "$pkg" <<<"$HAB" || continue
  [ -z "${GRUPO[$cat]:-}" ] && ORDEM+=("$cat")
  GRUPO[$cat]="${GRUPO[$cat]:-} $pkg"
done < "$RAIZ/catalogo/categorias.tsv"

if [ "$INTERATIVO" = 1 ]; then
  passo "Categorias encontradas neste aparelho (ainda ativas)"
  i=1; for c in "${ORDEM[@]}"; do
    perde=$(awk -F'\t' -v c="$c" '$1==c{print $4; exit}' "$RAIZ/catalogo/categorias.tsv")
    printf "  %d) %-20s %2d app(s)  — perde: %s\n" $i "$c" $(wc -w <<<"${GRUPO[$c]}") "$perde"; i=$((i+1))
  done
  [ ${#ORDEM[@]} = 0 ] && ok "Nada do catálogo ativo. Aparelho já limpo."
  if [ ${#ORDEM[@]} -gt 0 ]; then
    read -r -p "Quais desativar? (números separados por espaço, 't' = todas, Enter = nenhuma): " esc
    [ "$esc" = t ] && CATS="__todas__" || for n in $esc; do CATS="$CATS,${ORDEM[$((n-1))]}"; done
  fi
fi

for c in "${ORDEM[@]}"; do
  if [ "$CATS" = "__todas__" ] || [[ ",$CATS," == *",$c,"* ]]; then desativar_grupo "$c" ${GRUPO[$c]}; fi
done

# ---------- candidatos não catalogados ----------
if [ "$INTERATIVO" = 1 ]; then
  CATP=$(cut -f2 "$RAIZ/catalogo/categorias.tsv")
  for p in $(grep -iE 'ads|advert|promo|shop|metric|logger|telemetry|analytics|tutorial|sneak|recommend|releasenote|upsell|survey' <<<"$HAB"); do
    grep -qx "$p" <<<"$CATP" && continue; critico "$p" && continue
    confirmar "Pacote NÃO testado: $p (nome sugere propaganda/métrica). Desativar? Se a tela quebrar, reverto sozinho." && CAND="$CAND,$p"
  done
fi
for p in ${CAND//,/ }; do desativar_grupo "candidato:$p" "$p"; done

# ---------- apps do usuário ----------
if [ "$INTERATIVO" = 1 ]; then
  passo "Apps instalados pelo usuário"
  mapfile -t APPS < <(A pm list packages -3 | sed 's/package://' | grep -vE '\.overlay\.|^com\.tailscale\.ipn$' | sort)
  i=1; for p in "${APPS[@]}"; do printf "  %2d) %s\n" $i "$p"; i=$((i+1)); done
  echo "  (o 01-diagnostico.sh mostra quanto cada um é usado)"
  read -r -p "Quais DESINSTALAR? (números, Enter = nenhum): " esc
  for n in $esc; do DESINST="$DESINST,${APPS[$((n-1))]}"; done
fi
for p in ${DESINST//,/ }; do
  [ "$p" = com.tailscale.ipn ] && { aviso "Tailscale não é removido por aqui."; continue; }
  critico "$p" && { aviso "ignorado (nunca-mexer): $p"; continue; }
  instalado "$p" || continue
  [ "$SIMULAR" = 1 ] && { echo "  (simulação) desinstalaria $p (com backup do APK)"; continue; }
  d="$CF_DIR/backups/apks/$p"; mkdir -p "$d"
  for f in $(A pm path "$p" | sed 's/package://'); do timeout 180 adb -s "$T" pull "$f" "$(lp "$d")/" >/dev/null 2>&1; done
  A dumpsys package "$p" | grep -m1 versionName | sed 's/.*=//' > "$d/versao.txt"
  # segurança: sem cópia do APK, não desinstala
  if ! ls "$d"/*.apk >/dev/null 2>&1; then erro "não consegui copiar o APK de $p — NÃO desinstalado"; continue; fi
  r=$(timeout 60 adb -s "$T" uninstall "$p" 2>&1 | tail -1)
  [ "$r" = Success ] && { ok "desinstalado: $p (APK guardado em $d)"; log "desinstalado $p"; } || aviso "não desinstalou $p: $r"
done

# ---------- ajustes ----------
if [ "$INTERATIVO" = 1 ]; then confirmar "Desligar prévias automáticas de vídeo na tela inicial e o envio de dados de uso?" && AJUSTES=1; fi
if [ "$AJUSTES" = 1 ]; then
  aplicar() { local ns=$1 k=$2 v=$3 atual; atual=$(A settings get $ns $k)
    [ "$atual" = null ] && { aviso "ajuste $k não existe nesta versão — pulado"; return; }
    [ "$SIMULAR" = 1 ] && { echo "  (simulação) $ns $k: $atual -> $v"; return; }
    A settings put $ns $k $v; estado_add "setting $ns $k $v"; ok "$k = $v"; }
  aplicar global com.amazon.tv.settings.featured_item_video_enabled 0
  aplicar secure USAGE_METRICS_UPLOAD_ENABLED 0
fi

echo
[ "$SIMULAR" = 1 ] && { ok "Simulação concluída. Nada foi alterado."; exit 0; }
ok "Concluído. Memória livre agora: $(A grep MemAvailable /proc/meminfo | awk '{print int($2/1024)" MB"}')"
[ -f "$LOGD" ] && echo "   Desativados nesta rodada: $LOGD   (desfazer: ./scripts/desfazer.sh)"

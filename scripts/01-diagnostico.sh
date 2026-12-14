#!/usr/bin/env bash
# 01-diagnostico.sh — SÓ LEITURA. Não altera nada no Fire Stick.
# Gera um relatório (Markdown) com: aparelho, memória, disco, apps instalados e uso,
# itens do catálogo encontrados, candidatos não catalogados e configurações atuais.
# Uso: ./scripts/01-diagnostico.sh        -> imprime e salva em ~/.clean-firestick/relatorio-AAAAMMDD-HHMM.md
source "$(dirname "$0")/lib.sh"
conectar
R="$CF_DIR/relatorio-$(date +%Y%m%d-%H%M).md"
S=$(sdk)

{
echo "# Diagnóstico do Fire Stick — $(date '+%F %H:%M')"
echo
echo "| Item | Valor |"; echo "|---|---|"
echo "| Modelo | $(modelo) |"
echo "| Sistema | $(fireos) (Android SDK $S) |"
echo "| Ligado há | $(A cat /proc/uptime | awk '{printf "%d min", $1/60}') |"
echo "| Memória | $(A "grep -E 'MemTotal|MemAvailable' /proc/meminfo" | awk '{printf "%s %d MB  ", $1, $2/1024}') |"
echo "| Disco /data | $(A df -h /data | awk 'NR==2{print $3" usados de "$2" ("$5")"}') |"
echo "| Tela inicial | $(home_pkg) |"
echo "| Tailscale | $(instalado com.tailscale.ipn && echo "instalado, IP: $(A ip -4 addr | grep -oE 'inet 100\.[0-9.]+' | cut -d' ' -f2)" || echo 'não instalado') |"
echo "| DNS privado | modo=$(A settings get global private_dns_mode) servidor=$(A settings get global private_dns_specifier) |"
echo "| VPN sempre ativa | app=$(A settings get secure always_on_vpn_app) bloqueio=$(A settings get secure always_on_vpn_lockdown) |"
echo
echo "## Compatibilidade"
[ "$S" -ge 26 ] && echo "- ✅ Tailscale (acesso remoto): compatível" || echo "- ❌ Tailscale: exige Android 8+ (SDK 26). Este aparelho só faz a limpeza local."
[ "$(A settings get global private_dns_mode)" = hostname ] && echo "- ⚠️ DNS privado LIGADO: após queda de energia pode deixar a TV sem internet. Recomendado desligar (filtro de DNS só no roteador)."
echo
echo "## Apps instalados pelo usuário (uso registrado pelo sistema)"
echo "| Pacote | Tempo em uso (último ano*) | Último uso | Atualizado em |"; echo "|---|---|---|---|"
USO=$(A dumpsys usagestats)
for p in $(A pm list packages -3 | sed 's/package://' | grep -v '\.overlay\.' | sort); do
  # maior totalTime entre os intervalos (diário/semanal/mensal/anual); formatos h:mm:ss ou mm:ss
  t=$(grep -E "package=$p totalTime" <<<"$USO" | sed -E 's/.*totalTime="?([0-9:]+)"?.*/\1/' |
      awk -F: '{m=(NF==3)?$1*60+$2:$1+0; if(m>x)x=m} END{if(x>=60)printf "%dh%02dmin",x/60,x%60; else printf "%dmin",x}')
  u=$(grep -E "package=$p totalTime" <<<"$USO" | grep -oE 'lastTime="?[0-9-]+ [0-9:]+' | sed 's/lastTime="\{0,1\}//' | sort | tail -1)
  d=$(A dumpsys package "$p" | grep -m1 lastUpdateTime | sed 's/.*=//')
  echo "| \`$p\` | ${t:-0min} | ${u:--} | ${d:-} |"
done
echo
echo "_* soma do último ano. Apps que continuam tocando com a TV desligada acumulam muitas horas._"
echo
echo "## Itens do catálogo presentes neste aparelho"
echo "| Categoria | Pacote | Situação | O que se perde |"; echo "|---|---|---|---|"
HAB=$(A pm list packages -e | sed 's/package://'); TODOS=$(A pm list packages | sed 's/package://')
while IFS=$'\t' read -r cat pkg desc perde; do
  [[ "$cat" =~ ^# || -z "$cat" ]] && continue
  grep -qx "$pkg" <<<"$TODOS" || continue
  grep -qx "$pkg" <<<"$HAB" && sit="ativo" || sit="já desativado"
  echo "| $cat | \`$pkg\` | $sit | $perde |"
done < "$RAIZ/catalogo/categorias.tsv"
echo
echo "## Candidatos NÃO catalogados (nome sugere propaganda/métrica/tutorial) — avaliar um a um"
CAT=$(cut -f2 "$RAIZ/catalogo/categorias.tsv")
n=0
for p in $(grep -iE 'ads|advert|promo|shop|metric|logger|telemetry|analytics|tutorial|sneak|recommend|releasenote|upsell|survey' <<<"$HAB"); do
  grep -qx "$p" <<<"$CAT" && continue; critico "$p" && continue
  echo "- \`$p\`"; n=$((n+1))
done
[ $n = 0 ] && echo "- nenhum"
echo
echo "## Processos que mais usam memória agora"
echo '```'; A dumpsys meminfo | sed -n '/Total PSS by process/,/Total PSS by OOM/p' | sed -n '2,16p'; echo '```'
} | tee "$R"
echo; ok "Relatório salvo em: $R  (nada foi alterado no aparelho)"
log "diagnostico $R"

#!/usr/bin/env bash
# tela.sh — ajuda o agente de IA a "ver" e operar a TV, poupando o usuário de usar o controle.
#   ./scripts/tela.sh print [arquivo.png]   salva um print (o agente abre a imagem e decide onde tocar)
#   ./scripts/tela.sh toque X Y             toca na coordenada (tela 1920x1080 na maioria dos modelos)
#   ./scripts/tela.sh tecla NOME            HOME, BACK, DPAD_CENTER, DPAD_UP/DOWN/LEFT/RIGHT, ENTER
#   ./scripts/tela.sh tamanho               resolução da tela
# Regra: tocar só em telas que o usuário pediu para operar; diálogos de permissão de segurança
# (VPN, depuração ADB) só com autorização explícita do usuário.
source "$(dirname "$0")/lib.sh"
conectar
case "${1:-}" in
  print)   f="${2:-tela-$(date +%H%M%S).png}"; timeout 30 adb -s "$T" exec-out screencap -p > "$f"; echo "$f";;
  toque)   A input tap "${2:?x}" "${3:?y}";;
  tecla)   A input keyevent "KEYCODE_${2:?nome}";;
  tamanho) A wm size;;
  *) sed -n '2,8p' "$0"; exit 1;;
esac

#!/usr/bin/env bash
# Confere o zip antes de publicar: uma pasta por addon com .toc de mesmo nome,
# LICENSE em cada uma, sem os áudios de voz e sem arquivos de teste.
set -euo pipefail

zip=$1
lista=$(unzip -Z1 "$zip")
erros=0
erro() { echo "::error::$1"; erros=1; }

for addon in MVSM-UI MVSM-UI_BGE MVSM-UI_Waypoint; do
  for arquivo in "$addon.toc" LICENSE; do
    grep -qxF "$addon/$arquivo" <<< "$lista" || erro "Falta $addon/$arquivo no pacote."
  done
done

sobra=$(cut -d/ -f1 <<< "$lista" | sort -u | grep -vxE 'MVSM-UI(_BGE|_Waypoint)?' || true)
[ -z "$sobra" ] || erro "Itens inesperados na raiz do pacote: $sobra"

proibidos=$(grep -iE '^MVSM-UI/Sounds/|(^|/)(testes?|tests?)/|\.(mp3|wav)$' <<< "$lista" || true)
[ -z "$proibidos" ] || erro "Arquivos que não podem ir no pacote: $proibidos"

# sem os áudios, o módulo de voz tem de sair desligado
if grep -q '^## X-Voices' <<< "$(unzip -p "$zip" MVSM-UI/MVSM-UI.toc)"; then
  erro "O campo X-Voices ficou no MVSM-UI.toc do pacote."
fi

[ "$erros" -eq 0 ] || exit 1
echo "Pacote certo: $(basename "$zip"), $(wc -l <<< "$lista") itens."

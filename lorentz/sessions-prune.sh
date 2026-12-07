#!/usr/bin/env bash
# Arquiva (move, nunca apaga) sessoes do jcode que poluem o /resume:
#   - workers do swarm (parent_id + is_debug) sem atividade ha N dias
#   - sessoes vazias (<= 1 mensagem) sem atividade ha 1 dia
#   - IDs passados explicitamente com --id
#   - logs de telemetria de RAM (~/.jcode/logs/memory/*.jsonl) com +30 dias:
#     estes sao APAGADOS (o jcode nao os rotaciona; scratch e logs principais
#     ja sao limpos pelo proprio jcode)
# Destino: ~/.jcode/sessions-arquivo/<data>/ (para desfazer, mova de volta).
# Sessoes salvas (saved=true), ativas (pid vivo) e a sessao atual nunca saem.
#
#   lorentz/sessions-prune.sh                 mostra o que seria arquivado
#   lorentz/sessions-prune.sh --aplicar       arquiva (e apaga logs velhos)
#   lorentz/sessions-prune.sh --dias 60       idade minima dos workers (padrao 30)
#   lorentz/sessions-prune.sh --id ID [...]   inclui sessoes especificas
set -euo pipefail

sessions="$HOME/.jcode/sessions"
arquivo="$HOME/.jcode/sessions-arquivo/$(date +%F)"
aplicar=0
dias=30
ids=()

while [ $# -gt 0 ]; do
  case "$1" in
    --aplicar) aplicar=1 ;;
    --dias) dias="$2"; shift ;;
    --id) ids+=("$2"); shift ;;
    -h|--help) sed -n '2,16p' "$0"; exit 0 ;;
    *) echo "argumento desconhecido: $1" >&2; exit 2 ;;
  esac
  shift
done

command -v jq >/dev/null || { echo "precisa de jq" >&2; exit 1; }
[ -d "$sessions" ] || { echo "sem $sessions" >&2; exit 1; }

agora=$(date +%s)
limite_worker=$((agora - dias * 86400))
limite_vazia=$((agora - 86400))
atual="${JCODE_SESSION_ID:-}"

declare -A explicit=()
for i in "${ids[@]}"; do explicit[$i]=1; done

escolhidas=()
for f in "$sessions"/session_*.json; do
  [ -e "$f" ] || continue
  # id, motivo-candidato, saved, last_pid, epoch da ultima atividade, titulo
  linha=$(jq -r '
    [ .id,
      (if (.parent_id != null and (.is_debug // false)) then "worker"
       elif ((.messages // []) | length) <= 1 then "vazia"
       else "-" end),
      ((.saved // false) | tostring),
      ((.last_pid // 0) | tostring),
      ((.last_active_at // .updated_at // .created_at // "1970-01-01T00:00:00Z")
        | sub("\\.[0-9]+"; "") | sub("[+-]00:00$"; "Z") | fromdateiso8601 | tostring),
      ((.title // "-") | gsub("[\t\n]"; " ") | .[0:50])
    ] | @tsv' "$f" 2>/dev/null) || continue
  IFS=$'\t' read -r id motivo saved pid quando titulo <<<"$linha"

  [ "$id" = "$atual" ] && continue
  [ "$saved" = "true" ] && continue
  if [ "$pid" != "0" ] && kill -0 "$pid" 2>/dev/null; then continue; fi

  if [ -n "${explicit[$id]:-}" ]; then
    motivo="pedido"
  elif [ "$motivo" = "worker" ] && [ "$quando" -lt "$limite_worker" ]; then
    :
  elif [ "$motivo" = "vazia" ] && [ "$quando" -lt "$limite_vazia" ]; then
    :
  else
    continue
  fi
  printf '%-7s %s  %s\n' "$motivo" "$id" "$titulo"
  escolhidas+=("$id")
done

echo "---"
echo "${#escolhidas[@]} sessao(oes) para arquivar"

memlogs="$HOME/.jcode/logs/memory"
velhos=()
if [ -d "$memlogs" ]; then
  while IFS= read -r -d '' l; do velhos+=("$l"); done \
    < <(find "$memlogs" -maxdepth 1 -type f -name '*.jsonl' -mtime +30 -print0)
fi
echo "${#velhos[@]} log(s) de memoria com +30 dias para apagar"

if [ "$aplicar" -eq 1 ] && [ "${#velhos[@]}" -gt 0 ]; then
  rm -f -- "${velhos[@]}"
  echo "logs de memoria antigos apagados"
fi

[ "${#escolhidas[@]}" -eq 0 ] && exit 0

if [ "$aplicar" -eq 0 ]; then
  echo "(simulacao; use --aplicar para mover para $arquivo)"
  exit 0
fi

mkdir -p "$arquivo"
for id in "${escolhidas[@]}"; do
  for arq in "$sessions/$id".*; do
    [ -e "$arq" ] && mv -n "$arq" "$arquivo/"
  done
done
echo "movidas para $arquivo"
echo "desfazer: mv $arquivo/* $sessions/"

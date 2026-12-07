#!/usr/bin/env bash
# jcode_lorentz :: cadastra os botoes do "Executar comando" do KDE Connect
# para todos os celulares pareados. Idempotente (sobrescreve a lista).
#
# No celular: KDE Connect -> computerwave -> "Executar comando".
set -euo pipefail
repo_root="$(cd "$(dirname "$0")/.." && pwd)"
cmd="$repo_root/lorentz/phone-cmd.sh"

json="$(jq -nc --arg c "$cmd" '{
  "lorentz-status": {name: "jcode: status",              command: ($c + " status")},
  "lorentz-sync":   {name: "jcode: sincronizar fork",    command: ($c + " sync")},
  "lorentz-build":  {name: "jcode: build (demorado)",    command: ($c + " build")}
}')"

# Formato QSettings (INI): o valor vai entre aspas, com \ e " escapados.
# Sem isso o Qt le as virgulas como lista e descarta as aspas do JSON.
esc="$(printf '%s' "$json" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g')"

shopt -s nullglob
n=0
for devdir in "$HOME"/.config/kdeconnect/*/; do
  [ -f "$devdir/kdeconnect_runcommand/config" ] || [ -d "$devdir/kdeconnect_runcommand" ] || continue
  printf '[General]\ncommands="@ByteArray(%s)"\n' "$esc" >"$devdir/kdeconnect_runcommand/config"
  n=$((n + 1))
done
echo "==> comandos gravados para $n dispositivo(s)"

# O daemon le a lista ao iniciar: reinicia para o celular receber os botoes.
svc="$(systemctl --user list-units --plain --no-legend 2>/dev/null | awk '/kdeconnect.*daemon/ {print $1}' | head -1 || true)"
if [ -n "$svc" ]; then
  systemctl --user restart "$svc"
else
  pkill -f 'kdeconnectd' || true
  sleep 1
  (setsid kdeconnectd >/dev/null 2>&1 &)
fi
sleep 4
kdeconnect-cli --refresh >/dev/null 2>&1 || true
echo "==> kdeconnectd reiniciado ${svc:+($svc)}"

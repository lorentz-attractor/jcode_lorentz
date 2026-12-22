#!/usr/bin/env bash
# =============================================================================
#  jcode_lorentz :: acoes disparadas pelo celular (KDE Connect "Executar comando")
# =============================================================================
#  O KDE Connect nao mostra a saida do comando, entao cada acao responde com um
#  ping no celular dizendo o resultado.
#
#  Uso: lorentz/phone-cmd.sh <acao>
#    status   versao do jcode, estado do fork, RAM e build em andamento
#    sync     lorentz/update.sh --no-build (merge do upstream + push no fork)
#    build    lorentz/build.sh dentro do tmux "build" (sobrevive ao SSH cair)
#
#  Os botoes sao cadastrados por lorentz/kdeconnect-setup.sh.
# =============================================================================
set -u
repo_root="$(cd "$(dirname "$0")/.." && pwd)"
self="$repo_root/lorentz/phone-cmd.sh"
cd "$repo_root" || exit 1
export PATH="/run/current-system/sw/bin:/etc/profiles/per-user/$USER/bin:$HOME/.local/bin:$PATH"
log="$HOME/.cache/lorentz-phone-cmd.log"
mkdir -p "$(dirname "$log")"

ping_phone() {
  local msg="$1" dev
  for dev in $(kdeconnect-cli -a --id-only 2>/dev/null); do
    kdeconnect-cli -d "$dev" --ping-msg "$msg" >/dev/null 2>&1
  done
  command -v notify-send >/dev/null 2>&1 && notify-send -a jcode "jcode (celular)" "$msg" 2>/dev/null
}

# Build iniciado fora do botao (jcode-sync.sh, update.sh, terminal).
build_externo() { pgrep -u "$(id -u)" -f "scripts/install_release\.sh" >/dev/null 2>&1; }

case "${1:-}" in
  status)
    ver="$("$HOME/.local/bin/jcode" --version 2>/dev/null | head -1)"
    git fetch -q upstream 2>/dev/null
    behind="$(git rev-list --count HEAD..upstream/master 2>/dev/null || echo '?')"
    dirty="$(git status --porcelain --untracked-files=no | wc -l)"
    ram="$(free -h | awk '/^Mem/ {print $3 "/" $2}')"
    build="parado"
    build_externo && build="rodando no computador"
    tmux has-session -t build 2>/dev/null && build="rodando (tmux build)"
    ping_phone "Status: ${ver:-jcode ?} | upstream +$behind commits | $dirty arquivo(s) alterado(s) | RAM $ram | build $build"
    ;;
  sync)
    if build_externo; then
      ping_phone "Build em andamento: o sync mudaria o codigo no meio. Tente quando terminar."
      exit 0
    fi
    ping_phone "Sincronizando fork com o upstream..."
    if lorentz/update.sh --no-build >"$log" 2>&1; then
      n="$(grep -oE '[0-9]+ commit\(s\) novos' "$log" | head -1)"
      ping_phone "Fork sincronizado: ${n:-ok}. Build pendente se houve commits novos."
    else
      ping_phone "Sync FALHOU: $(tail -3 "$log" | tr '\n' ' ' | cut -c1-200)"
    fi
    ;;
  build)
    if ! tmux has-session -t build 2>/dev/null && build_externo; then
      ping_phone "Ja existe um build rodando no computador. Espere terminar."
      exit 0
    fi
    if tmux has-session -t build 2>/dev/null; then
      ping_phone "Ja existe um build rodando (tmux build). Veja com: tmux a -t build"
      exit 0
    fi
    tmux new-session -d -s build \
      "exec '$self' _run"
    ping_phone "Build do jcode iniciado (2 jobs, demora). Acompanhe por SSH: tmux a -t build"
    ;;
  _run)  # roda dentro do tmux; pipefail para o tee nao esconder a falha do build
    set -o pipefail
    if lorentz/build.sh 2>&1 | tee "$log"; then "$self" _done ok; else "$self" _done erro; fi
    sleep 30
    ;;
  _done)
    if [ "${2:-}" = ok ]; then
      ping_phone "Build concluido: $("$HOME/.local/bin/jcode" --version 2>/dev/null | head -1). Reabra o jcode para usar."
    else
      ping_phone "Build FALHOU: $(tail -3 "$log" | tr '\n' ' ' | cut -c1-200)"
    fi
    ;;
  *)
    echo "uso: $0 status|sync|build" >&2
    exit 2
    ;;
esac

#!/usr/bin/env bash
# jcode_lorentz :: compila e instala o jcode com pouca RAM.
# Pode ser chamado de qualquer pasta (entra sozinho no repositorio).
#
# Uso: lorentz/build.sh [--lto] [jobs]     # padrao: --fast, 2 jobs em paralelo
#   ~/Projetos/jcode/lorentz/build.sh
#   ~/Projetos/jcode/lorentz/build.sh 1     # ainda mais leve, mais lento
#   ~/Projetos/jcode/lorentz/build.sh --lto # otimizado, bem mais demorado
set -euo pipefail
repo_root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$repo_root"

args=(--fast)
if [ "${1:-}" = "--lto" ]; then
  args=()
  shift
fi
jobs="${1:-2}"
bin="$HOME/.local/bin/jcode"
stamp="$(mktemp)"
trap 'rm -f "$stamp"' EXIT

echo "==> build do jcode em $repo_root com $jobs job(s) (${args[*]:---lto})"
echo "==> dica: pelo celular, rode dentro do tmux para nao morrer se o SSH cair"
rc=0
CARGO_BUILD_JOBS="$jobs" nix develop --command scripts/install_release.sh "${args[@]}" || rc=$?

# o build reescreve o Cargo.lock; descarta para nao travar o proximo update
git restore Cargo.lock 2>/dev/null || true

# O ultimo passo do instalador edita ~/.zshenv, ~/.bashrc etc. No home-manager
# eles sao somente leitura e o instalador sai com erro DEPOIS de instalar.
# So e falha de verdade se o binario instalado nao for mais novo que o inicio.
if [ "$rc" -ne 0 ]; then
  if [ "$bin" -nt "$stamp" ] && "$bin" --version >/dev/null 2>&1; then
    echo "==> aviso: binario instalado; so a edicao do PATH no shell falhou (home-manager)"
  else
    echo "==> BUILD FALHOU (codigo $rc)" >&2
    exit "$rc"
  fi
fi
"$bin" --version
echo "==> pronto. Sessoes abertas passam para a versao nova ao reiniciar o jcode."

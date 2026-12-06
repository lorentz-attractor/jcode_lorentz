#!/usr/bin/env bash
# jcode_lorentz :: compila e instala o jcode com pouca RAM.
# Pode ser chamado de qualquer pasta (entra sozinho no repositorio).
#
# Uso: lorentz/build.sh [jobs]     # padrao: 2 jobs em paralelo
#   ~/Projetos/jcode/lorentz/build.sh
#   ~/Projetos/jcode/lorentz/build.sh 1     # ainda mais leve, mais lento
set -euo pipefail
repo_root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$repo_root"

jobs="${1:-2}"
echo "==> build do jcode em $repo_root com $jobs job(s) (perfil --fast)"
echo "==> dica: pelo celular, rode dentro do tmux para nao morrer se o SSH cair"
CARGO_BUILD_JOBS="$jobs" nix develop --command scripts/install_release.sh --fast
"$HOME/.local/bin/jcode" --version || true
# o build reescreve o Cargo.lock; descarta para nao travar o proximo update
git restore Cargo.lock 2>/dev/null || true
echo "==> pronto. Sessoes abertas passam para a versao nova ao reiniciar o jcode."

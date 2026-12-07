---
name: nix-tools
description: Use ao precisar de qualquer programa que nao esta instalado (python, node, npm, gcc, make, ffmpeg, imagemagick, pandoc, shellcheck, go, java...) ou ao ver "command not found" neste PC NixOS (computerwave). Ensina nix shell / nix run / nix develop em vez de pip/npm/apt globais.
allowed-tools: bash, read
---

# nix-tools: programas sob demanda no NixOS (computerwave)

Este PC roda **NixOS**. Quase nada vem instalado globalmente, e `apt`, `dnf`,
`pip install --user`, `npm -g` e `sudo` NAO sao o caminho (sudo e bloqueado
pela trava do agente). Use o Nix para trazer o programa so para o comando.

## Ja instalado (nao precisa de Nix)

`git`, `gh`, `jq`, `curl`, `rg`, `fd`, `tmux`, `direnv`, `cargo`/`rustc`,
`latexmk`/`pdflatex` (texlive full), `matlab`, `kdeconnect-cli`, `notify-send`.

## NAO instalado (use Nix)

`python3`, `pip`, `node`, `npm`, `npx`, `gcc`/`cc`, `make`, `go`, `java`, `R`,
`magick`/`convert`, `ffmpeg`, `pandoc`, `shellcheck`, `just`, `uv`.

## Receitas

```bash
# Um comando com um programa (rapido: nixpkgs fica fixado no store local, ~1-5 s)
nix shell nixpkgs#python3 --command python3 script.py

# Varios programas juntos
nix shell nixpkgs#nodejs nixpkgs#pnpm --command sh -c 'pnpm install && pnpm build'

# Rodar o binario principal de um pacote direto
nix run nixpkgs#shellcheck -- lorentz/*.sh

# Python com bibliotecas (sem pip). Precisa ser assim: listar
# nixpkgs#python3Packages.X junto com nixpkgs#python3 NAO deixa o modulo importavel.
nix shell --impure --expr 'with import <nixpkgs> {}; python3.withPackages (p: [ p.numpy p.matplotlib ])' \
  --command python3 analise.py

# Projeto que tem flake.nix (ex.: ~/Projetos/jcode): ambiente completo do projeto
cd <projeto> && nix develop --command <comando>
```

## Regras

1. **Antes de concluir que algo falta**, rode `command -v <prog>`. Se faltar,
   use `nix shell nixpkgs#<pacote> --command ...`. Nao peca para instalar.
2. **Nome do pacote != nome do binario** as vezes. Comuns:
   `convert`/`magick` -> `imagemagick`; `node`/`npm` -> `nodejs`;
   `gcc`/`cc`/`make` -> `gcc` e `gnumake`; `pip` -> use `python3.withPackages`;
   `7z` -> `p7zip`; `dig` -> `dnsutils`. Na duvida: `nix search nixpkgs <termo>`
   (mais lento, so quando precisar).
3. **Varios comandos com a mesma ferramenta**: agrupe num unico
   `nix shell ... --command sh -c '...'` para nao pagar a inicializacao varias vezes.
4. **Projeto com `flake.nix`**: prefira `nix develop` (versoes certas do projeto).
   O `flake.nix` fica na raiz do projeto: rode a partir dela (ou `nix develop <caminho>`).
5. **Mudanca permanente** (instalar de vez, servicos, firewall): NAO edite /etc.
   Proponha a alteracao em `~/Projetos/nixos-config/nixos-config-IAM`
   (modulos em `modules/`, pacotes em `environment.systemPackages` ou no
   home-manager em `home/`) e peca ao usuario para rodar `nrs`
   (`sudo nixos-rebuild switch --flake ...#computerwave`).
6. **Builds pesados** (cargo, nix develop grande): a maquina tem 9,7 GB de RAM.
   Limite o paralelismo (`CARGO_BUILD_JOBS=2`, `make -j2`).
7. **Binarios baixados prontos** (fora do Nix) geralmente nao rodam no NixOS
   (falta de /lib64). Prefira o pacote do nixpkgs.

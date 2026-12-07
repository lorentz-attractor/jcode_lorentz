# Preferências gerais (vale em qualquer projeto)

Lido pelo jcode em toda sessão, inclusive nos workers do swarm. Regras de cada
projeto ficam no `AGENTS.md` da pasta dele e têm prioridade sobre estas.

## Comunicação
- Responder em português do Brasil, com explicações simples e diretas.
- Resumos curtos no fim; detalhes só se eu pedir.

## Máquina (NixOS, host `computerwave`, 9,7 GB de RAM)
- Nada de instalar programas globalmente (`pip install`, `npm -g`, `cargo install`, `nix-env`). Usar `nix shell nixpkgs#pacote -c comando`, `nix run` ou o `nix develop` do projeto (skill `nix-tools`).
- `sudo` e rebuild do sistema (`nrs`) são feitos por mim: só me diga o comando.
- A configuração do sistema fica em `~/Projetos/nixos-config/nixos-config-IAM` (flake, host `computerwave`).
- Builds e tarefas pesadas com pouca paralelização (ex.: `CARGO_BUILD_JOBS=2`); não rodar várias coisas pesadas ao mesmo tempo (MATLAB, builds, muitos workers).
- MATLAB R2026b local: skill `matlab`.

## Segurança
- Nunca ler, mostrar ou pedir senhas, chaves de API, tokens ou o cofre do KeePassXC.
- Perguntar antes de apagar arquivos, `git rm`, `git mv`, `git reset --hard`, `git clean` ou `push --force`.
- Ações irreversíveis ou externas (pagamentos, e-mails, mudar contas) só com a minha confirmação.
- Repositórios públicos: nada de dados pessoais ou sensíveis nos commits.

## Git
- Commits pequenos, com mensagem em português, conforme o trabalho avança.
- Nunca dar push para o jcode central (`1jehuang/jcode`); meu fork é `lorentz-attractor/jcode_lorentz`.

## Custos
- Swarm só com o modelo barato configurado (DeepSeek no DeepInfra); a assinatura Claude fica para a sessão principal.
- Evitar ler arquivos enormes ou gerados (`node_modules/`, `dist/`, `build/`, CSV grandes, logs): usar `head`, `wc -l` ou um resumo.

## Arquivos
- `~/.jcode/scratch/` é apagado pelo jcode após 7 dias: só para rascunho. Scripts e resultados que precisam durar vão para a pasta do projeto.

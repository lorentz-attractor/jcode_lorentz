# jcode_lorentz

Fork pessoal do [jcode](https://github.com/1jehuang/jcode), usado como motor de
programacao agentica para projetos pessoais, academicos e de trabalho.
A ideia e ir empilhando camadas (configuracao, hooks, skills, ferramentas) sem
brigar com o upstream.

> **O repositorio central `1jehuang/jcode` e SOMENTE LEITURA a partir daqui.**
> Contribuicoes vao por Pull Request aberto pelo navegador, a partir deste fork.

## Estrutura do fork

Tudo que e especifico do fork mora em `lorentz/` (e neste arquivo), para que os
merges do upstream quase nunca conflitem.

| Caminho | O que e |
|---|---|
| `FORK.md` | Este arquivo: o que mudou e por que |
| `lorentz/setup.sh` | Instala as travas de seguranca (idempotente) |
| `lorentz/update.sh` | Puxa o upstream, faz merge, push pro fork, ci-trim, compila e instala |
| `lorentz/build.sh` | So compila e instala, com pouca RAM (2 jobs) |
| `lorentz/test-guards.sh` | Testa todas as travas (roda local e no CI) |
| `lorentz/ci-trim.sh` | Desativa no GitHub os workflows pesados herdados do upstream |
| `lorentz/githooks/pre-push` | Hook git que bloqueia push pro jcode central |
| `lorentz/hooks/jcode-tool-policy` | Gate `pre_tool` do jcode: bloqueia o *agente* (upstream, credenciais, destrutivos) |
| `lorentz/hooks/jcode-turn-notify` | `turn_end`: avisa no celular (KDE Connect) e no desktop a cada turno (menos workers) |
| `lorentz/hooks/jcode-lint` | `post_tool_feedback`: shellcheck/nix/json nos arquivos editados, devolvido ao agente |
| `lorentz/phone-cmd.sh` | Acoes do celular (status, sync, build) que respondem com ping |
| `lorentz/sessions-prune.sh` | Arquiva (move) sessoes vazias e workers com +30 dias em `~/.jcode/sessions-arquivo/`; roda no `update.sh`. No `/resume`, a tecla `d` mostra/esconde workers |
| `lorentz/kdeconnect-setup.sh` | Cadastra os botoes do KDE Connect "Executar comando" |
| `lorentz/skills/` | Skills do fork (`nix-tools`, `matlab`), linkadas em `~/.jcode/skills` pelo `setup.sh` |
| `lorentz/AGENTS.global.md` | Preferencias gerais lidas em toda sessao (link `~/AGENTS.md`, criado pelo `setup.sh`) |
| `.github/workflows/lorentz-ci.yml` | CI enxuto (Linux): travas + fmt + check |
| `.gitignore` (secao final) | Arquivos sensiveis e pessoais |

## Travas contra push no jcode central

Cinco camadas independentes. Qualquer uma sozinha ja impede o push.

1. **`remote.upstream.pushurl = DISABLED`**: `git push upstream` nao tem destino.
2. **pre-push hook** (`core.hooksPath = lorentz/githooks`): bloqueia qualquer URL
   com `1jehuang/jcode` (https, ssh, maiusculas...) e o remote `upstream`, sem
   override. Push para fora de `lorentz-attractor/` exige
   `LORENTZ_ALLOW_FOREIGN_PUSH=1`.
3. **`pushInsteadOf` global** (`~/.gitconfig`): em *qualquer* clone da maquina,
   push para `1jehuang/jcode` vira `no-push://...` e falha.
4. **Gate `pre_tool` do jcode** (`~/.jcode/config.toml` -> `[hooks] pre_tool`):
   o agente nao consegue rodar `git push` pro upstream, `gh pr/issue/release/api`
   com escrita no `1jehuang`, nem desligar as travas. Leituras continuam livres.
5. **GitHub**: a conta `lorentz-attractor` nao tem permissao de push no upstream.

Verificar: `lorentz/test-guards.sh`. Reinstalar (clone novo): `lorentz/setup.sh`.

## Outras travas do agente (`jcode-tool-policy`)

- **Credenciais:** `~/.jcode/auth*`, arquivos OAuth, `~/.config/jcode/*.env|*.bak`,
  `*.kdbx`, pasta `Senhas/`, chaves SSH privadas, `/proc/*/environ`, `printenv`,
  `env`/`set` sozinhos e `$...KEY/TOKEN/SECRET/PASSWORD`. Vale para bash e
  para as ferramentas read/write/edit/apply_patch/agentgrep.
- **Destrutivos:** `rm`/`find -delete` so dentro de `~/Projetos/*`, `/tmp/*`,
  `~/.cache/*`, `~/.jcode/scratch/*`. Caminho dinamico (`$VAR`, `$(...)`) ou via
  `xargs` e bloqueado. Tambem: `sudo` e afins, `mkfs`, `dd of=/dev`, `shred`,
  escrita em `/etc` `/nix` `/boot` `/usr`.
- Bloqueio nao e erro: o agente recebe o motivo e pede ao usuario.

## Notificacoes

`jcode-turn-notify` avisa quando um turno termina (500 ms depois): notificacao
no desktop e ping no celular pareado pelo KDE Connect (mesma rede ou via
Tailscale, sem servidor externo). ntfy fica desligado; para religar, definir
`[safety] ntfy_topic` em `~/.jcode/config.toml`. Ajustes:
`LORENTZ_NOTIFY_MIN_SECS`, `LORENTZ_NOTIFY_TEXT=0`, `LORENTZ_NOTIFY_KDECONNECT=0`,
`LORENTZ_NOTIFY_OFF=1`.

## Atualizar

```bash
cd ~/Projetos/jcode && lorentz/update.sh          # merge + push + ci-trim + build + install
lorentz/update.sh --no-build                       # so sincroniza
lorentz/build.sh                                   # so compila (2 jobs, pouca RAM)
lorentz/update.sh --lto                            # build otimizado (mais lento)
lorentz/ci-trim.sh                                 # apos update: desliga workflows novos do upstream
```

No NixOS o build precisa do `nix develop` (o script ja faz isso). Leva ~45 min
nesta maquina no perfil `--fast` quando ha muitas mudancas.
Versoes antigas ficam em `~/.jcode/builds/versions/` para rollback.

## Onde customizar (do mais seguro ao mais invasivo)

1. **`~/.jcode/config.toml`**: providers, swarm, hooks, keybindings. Nao versionado.
2. **Hooks** (`docs/HOOKS.md`): scripts em `lorentz/hooks/`, ligados pelo config.
3. **Skills**: `~/.claude/skills/<nome>/SKILL.md`.
4. **MCP servers**: ferramentas externas.
5. **`AGENTS.md` por projeto**: instrucoes locais de cada repo.
6. **Codigo** (self-dev mode): registrar aqui embaixo cada mudanca.

## Mudancas no codigo em relacao ao upstream

| Data | Commit | Mudanca | Motivo |
|---|---|---|---|
| 2026-11-25 | `677ff185b` | `.gitignore`: secao de arquivos sensiveis | Seguranca |
| 2026-11-25 | `819d315c6` | `lorentz/` (setup, update, test-guards, ci-trim), `FORK.md`, travas de push | Infra do fork |
| 2026-11-25 | `51e4190bc` | `lorentz-ci.yml`: CI enxuto so Linux (fmt informativo em `85a228eb0`) | Menos e-mail de falha |
| 2026-11-26 | `9ee57c590` | DeepInfra no lugar da Together AI nas notas | Provider escolhido |
| 2026-12-01 | `ed787dbd9` | `jcode-tool-policy`: travas de credenciais e comandos destrutivos | Seguranca do agente |
| 2026-12-01 | `a3f0ad11a` | `jcode-turn-notify`: aviso de fim de turno | Acompanhar pelo celular |
| 2026-12-01 | `0c1149844` | Aviso tambem pelo KDE Connect; ntfy desligado em `47896cb1c` | Privacidade, sem servidor externo |
| 2026-12-01 | `5ef2044c0` | Aviso em todo turno, 500 ms depois | Acompanhar no ritmo do PC |
| 2026-12-01 | `2539479a4` | Workers do swarm nao avisam | Evitar spam de pings |
| 2026-12-01 | `b6fbd975f` | `lorentz/build.sh`: build com pouca RAM, de qualquer pasta | 9,7 GB de RAM |
| 2026-12-06 | `697f33064` | Trava libera leitura `git config CHAVE` | Falso positivo |
| 2026-12-06 | `ddf9e9cd4` | Swarm so com DeepSeek (DeepInfra) | Poupar o plano Claude |
| 2026-12-06 | (este) | `update.sh` restaura Cargo.lock, build leve e roda ci-trim | Update nao travar |
| 2026-12-06 | (este) | Skill `nix-tools` em `lorentz/skills/` | Agente usar nix shell no NixOS |
| 2026-12-07 | (este) | Skill `matlab` (MCP x `matlab -batch`, receitas testadas) | Agente rodar MATLAB/Simulink do TCC |
| 2026-12-06 | (este) | Botoes no KDE Connect (`phone-cmd.sh`, `kdeconnect-setup.sh`) | Status/sync/build pelo celular |
| 2026-12-06 | (este) | Hook `jcode-lint` + shellcheck no CI; scripts do fork limpos | Agente corrigir os proprios erros |
| 2026-12-07 | (este) | `sessions-prune.sh` + chamada no `update.sh` | `/resume` sem conversas soltas |
| 2026-12-07 | (este) | `~/AGENTS.md` global versionado; prune apaga logs de RAM +30 dias | Contexto comum a todas as sessoes |
| 2026-12-22 | (este) | `build.sh` tolera rc somente leitura (home-manager) e ganha `--lto`; `phone-cmd.sh` avisa falha de build e nao mistura sync com build | Botao do celular dizia "concluido" mesmo com erro |
| 2026-12-22 | (este) | Sonnet 5.6 em `ALL_CLAUDE_MODELS` (`jcode-provider-core/src/models.rs`); estrela de recomendado no Opus 5.6 (`RECOMMENDED_MODELS`, `inline_interactive.rs`) | Sem o cadastro, `default_model = claude-sonnet-5-6` abria sessoes no Opus 5.6. Remover quando o upstream cadastrar |

Fora do repo (`~/.jcode/config.toml`): hooks `pre_tool`, `turn_end` e
`post_tool_feedback`, swarm em
DeepSeek com no maximo 4 workers simultaneos, sessao principal padrao em Sonnet
(Opus via `/model` para implementar e coordenar agentes). No nixos-config:
`modules/desktop/remote-access.nix` (Tailscale + SSH so pela VPN, chave do celular).

## Notas

### Providers (Anthropic + DeepInfra)

- A conta Anthropic atual e **OAuth de assinatura** (Claude). Ela nao funciona
  atras de um gateway como o Bifrost, que precisa de **API key** do console.
  Manter a assinatura direto no jcode.
- Provider secundario escolhido: **DeepInfra** (perfil nativo `deepinfra`,
  chave em `~/.config/jcode/deepinfra.env`, fora do repo).
- Para o swarm usar um modelo DeepInfra, o nome precisa do prefixo do perfil,
  por exemplo `deepinfra:deepseek-ai/DeepSeek-V4-Pro`, e entrar igualzinho no
  `swarm_model_allowlist`.
- Gateway proprio (Bifrost, LiteLLM...): declarar como provider nomeado:

  ```toml
  [providers.bifrost]
  type = "openai-compatible"        # ou "anthropic-compatible"
  base_url = "http://localhost:8080/v1"
  api_key_env = "BIFROST_API_KEY"   # chave fica no ambiente, nunca no repo
  default_model = "<provedor>/<modelo>"   # formato de nome do Bifrost
  ```

### Swarm (`[agents]` no config)

| Chave | Valor atual | Efeito |
|---|---|---|
| `swarm_model` | `deepinfra:deepseek-ai/DeepSeek-V4.1-Flash-1017` | Modelo padrao dos workers (fora da assinatura Claude) |
| `swarm_model_selection` | `true` | Coordenador pode escolher o modelo do worker... |
| `swarm_model_allowlist` | so o DeepSeek | ...mas so entre estes (Claude fora, para poupar o plano) |
| `swarm_effort` | (unset = low) | Esforco de raciocinio dos workers |
| `swarm_root_effort` | (unset = low) | Esforco do coordenador em modo swarm |
| `swarm_spawn_mode` | `inline` | Workers aparecem como painel dentro da sessao (`alt+n`) |
| `swarm_max_concurrent_agents` | `4` | Teto de workers simultaneos (RAM e custo) |
| `swarm_stall_after_secs` | `600` | Worker parado 10 min e marcado como travado |
| `swarm_stall_nudge` | `false` | Se `true`, cutuca o worker travado automaticamente |

Arquitetura completa: `docs/SWARM_ARCHITECTURE.md`.

## Pendencias (para depois)

- **Modelos do swarm por tipo de tarefa.** Por ora so o DeepSeek V4.1 Flash
  (em teste). Depois: avaliar um coder mais forte no DeepInfra (DeepSeek-V4-Pro,
  Qwen3-Coder) para implementacao, mantendo o Flash para tarefas simples; somar
  ao `swarm_model_allowlist` e orientar o coordenador sobre quando usar cada um.
- **Teto de gastos no painel do DeepInfra** (feito pelo usuario).
- **Skill `tcc`**: so se workers do swarm precisarem de passos explicitos
  (compilar, conferir numeros com `REFERENCIA.md`, citacoes, sincronizar MATLAB).
  As regras ja chegam via `AGENTS.md` no `tcc_lorentz` (historico em `HISTORICO.md`).
- **Licenca MATLAB trial** vence em 04/01/2027 (renovar ou comprar).

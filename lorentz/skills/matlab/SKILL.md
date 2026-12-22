---
name: matlab
description: Use para rodar, testar ou depurar codigo MATLAB/Simulink neste PC (scripts .m, modelos .slx, figuras, simulacoes do TCC). Explica quando usar o servidor MCP do MATLAB e quando usar `matlab -batch`, e os cuidados do NixOS.
allowed-tools: bash, read, write, edit
---

# matlab: MATLAB R2026b no computerwave

MATLAB R2026b fica em `~/MATLAB/R2026b` e roda dentro de um ambiente FHS do
Nix (`matlab` no PATH ja e esse wrapper; `matlab-shell` entra no ambiente).
Licenca: **Trial gratuita, renovada pelo usuario** (2a renovacao valida ate
04/01/2027). Eventualmente sera preciso pagar uma licenca. Se aparecer erro de
licenca/ativacao, pare e avise o usuario que a trial provavelmente expirou
(nao tente contornar). Perto do vencimento, lembre-o de renovar.

## MCP ou -batch?

| Situacao | Use |
|---|---|
| jcode aberto em `~/Documentos/tcc_lorentz` | **MCP `matlab`** (ja configurado para essa pasta): sessao persistente, variaveis ficam no workspace entre chamadas |
| Qualquer outra pasta, ou MCP indisponivel | **`matlab -batch`** (abaixo) |
| Tarefa longa / varias execucoes seguidas | MCP (evita pagar a inicializacao toda vez) |

O MCP so aparece quando o jcode inicia com o diretorio exatamente igual a
`~/Documentos/tcc_lorentz` (entrada em `~/.claude.json`), ou em pastas com um
`.mcp.json` proprio (ex.: `~/Documentos/COBEP_artigo`). No NixOS o servidor
precisa rodar dentro do FHS: `command: matlab-shell`, `args: ["-c", "exec
~/.local/bin/matlab-mcp-server --matlab-root=... ..."]` e `timeout_secs: 900`
(a primeira chamada abre o MATLAB, ~60 s). Fora do FHS o MATLAB falha com
`libpam.so.0: cannot open shared object file` e a chamada so da timeout.
**Figuras pelo MCP travam o MATLAB** (COBEP, 20/12/2026: ate um plot simples com
exportgraphics, em modo desktop e nodesktop). Use o MCP para calculo e Simulink e
`matlab -batch` para figuras e `print -s` de diagramas. Para ver/conectar:
ferramenta `mcp` com `action: "list"` e depois `action: "connect", server: "matlab"`.
Ele abre o MATLAB na primeira chamada (sessao nova, modo desktop).

## Receitas com -batch

```bash
# Comando rapido (inicializacao ~5-10 s)
matlab -batch "disp(version)"

# Rodar um script da pasta atual (sem .m no nome)
cd <pasta> && matlab -batch "meu_script"

# Rodar com caminho e garantir codigo de saida != 0 em erro
matlab -batch "addpath(genpath('parametros')); try, PI_projeto; catch e, disp(getReport(e)); exit(1); end"

# Simulink: simular sem abrir janela. Os modelos usam variaveis do workspace
# (ex.: StopTime = T_sim), entao rode o script de parametros ANTES.
# Carregar o Simulink custa ~1-2 min na primeira vez.
matlab -batch "addpath('parametros'); PI_parametros; load_system('modelos/PI_sim'); out = sim('PI_sim'); disp(out.who)"

# Figura sem tela (headless): sempre salvar em arquivo
matlab -batch "f = figure('Visible','off'); plot(1:10); exportgraphics(f,'/tmp/fig.png','Resolution',200)"
```

## Regras

1. **Saida**: no `-batch` so o que for impresso aparece. Use `disp`, `fprintf`
   ou `getReport(e)` em erros. Figuras: `Visible','off'` + `exportgraphics`.
2. **Erros**: `-batch` sai com codigo 1 em erro nao tratado. Confira o exit code.
3. **Agrupe**: cada `matlab -batch` reinicia o MATLAB. Junte varios passos num
   unico comando ou num script temporario em `/tmp` em vez de varias chamadas.
4. **Avisos inofensivos**: "Unable to locate a personal folder for
   $documents/MATLAB" e o banner "Trial License" podem ser ignorados.
5. **RAM** (9,7 GB): Simulink chaveado com passo pequeno pesa. Evite rodar
   MATLAB em paralelo com build do jcode ou varios workers do swarm.
6. **Nao edite `.slx` como texto.** Altere modelos via API (`set_param`,
   `add_block`, `save_system`) ou peca ao usuario.
7. **TCC** (`~/Documentos/tcc_lorentz`): a fonte do MATLAB e
   `~/MATLAB-Drive/TCC_boost_interleaved/` (editar la); `matlab/` no repo e
   copia publica gerada por `scripts/sincroniza_matlab.sh`. Leia o `AGENTS.md`
   do projeto antes de mexer. Numeros mostrados devem bater com
   `matlab/REFERENCIA.md` e com o PDF.
8. **Python/numpy em vez de MATLAB** so se o usuario pedir; ai veja a skill
   `nix-tools`.
9. **Saida em segundo plano**: o jcode le linhas com `%` (ex.: `Mp = 0.11 %`)
   como eventos de progresso e elas somem da saida da tarefa. Em execucoes
   longas, grave com `diary('<arquivo>')` e leia o arquivo depois.
10. **`clear` nos scripts de parametros**: `PI_parametros` e `BS_parametros`
   comecam com `clear`. Num script que chama outros scripts, use funcoes locais
   (no fim do arquivo) em vez de variaveis ou handles definidos antes.

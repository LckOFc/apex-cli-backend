# APEX CLI

Agente de código no terminal (TUI em Ink) que fala com qualquer servidor compatível com a API da OpenAI: ChatBridge, Ollama, LM Studio, vLLM, OpenRouter, OpenAI ou um gateway próprio.

Este pacote é o **cliente**: ele instala a interface e o motor de ferramentas. O modelo e as chaves ficam onde o provider roda — você pode apontar o CLI de outro PC para um ChatBridge na sua máquina e não precisa copiar o harness inteiro para o PC de destino.

## Requisitos

- Node.js **22 ou superior** (o pacote já traz Ink, React e o catálogo embutidos; não precisa de Bun).

## Instalar

```bash
npm install -g apex-cli-backend
apex
```

O comando instalado é `apex`. Para testar sem instalar:

```bash
npx apex-cli-backend
```

Na primeira execução o APEX cria a pasta de configuração e escreve os harnesses (Light, Hard, Max). Sem `APEX_ACCOUNT_URL` definido, as contas são simuladas (locais): crie uma conta na tela inicial e escolha o modo.

## Binário standalone (sem Node)

macOS / Linux:

```bash
curl -fsSL https://raw.githubusercontent.com/LckOFc/apex-cli-backend/main/install.sh | bash
```

Windows (PowerShell):

```powershell
irm https://raw.githubusercontent.com/LckOFc/apex-cli-backend/main/install.ps1 | iex
```

O instalador baixa o binário do GitHub Release, confere o SHA-256 contra o `SHA256SUMS` do mesmo release, instala via staging com backup do binário anterior (`.bak`) e valida `--version` antes de concluir. Variáveis: `APEX_VERSION` (tag; padrão `latest`) e `APEX_INSTALL_DIR` (padrão `~/.local/bin` no macOS/Linux e `%LOCALAPPDATA%\apex\bin` no Windows).

- `apex update` atualiza o binário standalone (consulta o release, baixa pelo tag, confere o SHA-256 do mesmo tag e executa `--version` no binário baixado antes de trocar); `apex update --check` só mostra as versões. Instalação via npm atualiza com `npm i -g apex-cli-backend@latest`.
- `apex uninstall` remove o binário; `apex uninstall --purge --yes` remove também a pasta de configuração.
- `scripts/install-update-task.sh` (macOS/Linux) e `scripts/install-update-task.ps1` (Windows) agendam `apex update` diariamente. No Windows, `-ApexPath` aponta para uma instalação fora do padrão e `-Uninstall` remove a tarefa.
- No Windows, o update usa um worker PowerShell que espera o processo fechar (máximo 2 minutos), reconfere o SHA-256 do staging, troca o `.exe`, valida `--version` e restaura `.bak-<versão>` em falha; staging e script temporário são removidos. O instalador não altera o PATH quando o download ou a validação falha.

Os binários não têm assinatura criptográfica: a integridade vem do SHA-256 publicado no mesmo release do GitHub. Para atualização automática em máquina sensível, prefira `apex update` manual e confira o hash.

## Onde ficam os arquivos

| Sistema | Pasta |
|---|---|
| Windows | `%APPDATA%\apex` |
| macOS / Linux | `~/.config/apex` (ou `$XDG_CONFIG_HOME/apex`) |
| Qualquer um | `APEX_HOME` sobrescreve a pasta |

| Arquivo | O que é |
|---|---|
| `config.json` | tema e effort salvos |
| `providers.json` | providers e a rota de cada modo (light/hard/max) |
| `credentials.json` | chaves conectadas pelo `/connect` (modo 0600; nunca vai no providers.json) |
| `account.json` | sessão da conta (nunca guarda a senha) |
| `profiles/` | harness de cada modo (editável; o texto embutido vale se o arquivo não existir) |

## Apontar para um provider

Crie `providers.json` na pasta acima. Cada modo (`light`, `hard`, `max`) usa um provider e um modelo:

```json
{
  "providers": {
    "meu-servidor": {
      "name": "ChatBridge da minha máquina",
      "kind": "openai",
      "baseUrl": "http://192.168.0.10:8090/v1",
      "models": [{"id": "ds-coder-max", "context": 32000}]
    },
    "openrouter": {
      "name": "OpenRouter",
      "kind": "openai",
      "baseUrl": "https://openrouter.ai/api/v1",
      "apiKeyEnv": "OPENROUTER_API_KEY",
      "requiresKey": true,
      "models": [{"id": "deepseek/deepseek-chat", "context": 64000}]
    }
  },
  "modes": {
    "light": {"provider": "ollama", "model": "qwen2.5-coder:7b"},
    "hard": {"provider": "meu-servidor", "model": "ds-coder-max"},
    "max": {"provider": "openrouter", "model": "deepseek/deepseek-chat"}
  }
}
```

Regras de rede:

- `https://` em qualquer lugar.
- `http://` só é aceito em `localhost`/`127.0.0.1` **quando há chave**. Para um provider na rede local sem chave (ChatBridge padrão), `http://IP:8090/v1` funciona; com chave, use um túnel https.
- Chaves vão em variáveis de ambiente (`apiKeyEnv`) ou pelo `/connect <id>` dentro do APEX; o `providers.json` não aceita chave.
- `providers.example.json` (neste pacote) tem um exemplo copiável.

## Login pelo navegador (código)

O CLI pode entrar na conta por device authorization, sem digitar senha no terminal:

```bash
apex login
# ou: apex login --host https://apexia.live
```

1. O CLI mostra `Código: XXXX-XXXX` e abre `https://.../autorizar.html?codigo=...`.
2. Você entra na conta no site e autoriza o computador.
3. O CLI faz polling em `/auth/cli/poll`, recebe a sessão e salva em `account.json`.
4. Depois rode `apex`; ele entra no Max se a conta liberar Max.

`apex login --no-open` só imprime a URL; `--host` escolhe o servidor. O fluxo é o mesmo do botão de login do terminal no site novo; o antigo `apex --ativar <chave>` continua funcionando para chave de compra.

## Abrir direto no Max

O CLI abre direto no modo **Max** quando a conta salva libera Max; se não liberar, mostra a tela inicial normal.

Ordem de escolha: `--mode` > `APEX_DEFAULT_MODE` > `config.json` (`defaultMode`) > `max`.

```powershell
apex                      # abre em Max se a conta tiver Max
apex --mode hard          # abre direto em Hard (se liberado)
$env:APEX_DEFAULT_MODE="max"; apex
```

Para fixar no config:

```json
{"defaultMode": "max"}
```

## Anexos (print e arquivo)

Dentro da TUI, use:

```text
/anexar print.png
/anexar "C:\Users\voce\Desktop\print.png"
/anexar README.md
```

Também funciona arrastar/soltar uma imagem no terminal: o caminho colado vira anexo automaticamente.

- Imagens: PNG, JPG/JPEG, WEBP e GIF até 10 MB. Vão como `image_url` (data URL) no formato OpenAI; o modelo precisa aceitar visão.
- Arquivos de texto: até 1 MB; entram no prompt com o nome do arquivo.
- PDF não é aceito; exporte o print como PNG/JPG.
- No composer aparecem os chips numerados. Use `/desanexar 1` para remover um, ou `/limpar-anexos` para limpar todos.
- O anexo acompanha o próximo pedido; o histórico mostra os nomes enviados.

## Harness remoto (ajuste em tempo real)

O harness/profile pode ficar no servidor e ser atualizado sem rebuildar o exe:

```powershell
$env:APEX_HARNESS_URL="https://apexia.live/cli-harness"   # ou http://104.234.1.11/cli-harness
apex
```

- No boot, o CLI baixa `manifest.json` e os `.md` para `~/.config/apex/profiles` (ou `%APPDATA%\apex\profiles`).
- Dentro do APEX, `/reload` baixa de novo e aplica no próximo turno.
- O arquivo local vence o embutido; se o servidor cair, o embedded continua funcionando.
- O padrão, quando `APEX_ACCOUNT_URL` está definido, é `<servidor>/cli-harness`.

No VPS, edite:

```text
~/apex-server/apex-preview/site/cli-harness/max.md
~/apex-server/apex-preview/site/cli-harness/hard.md
~/apex-server/apex-preview/site/cli-harness/light.md
```

e rode `/reload` no CLI. Os tiers `*.compact.md`, `*.mid.md`, `*.mini.md` também são servidos.

## Uso não interativo

`-p` exige uma sessão salva — entre uma vez na TUI antes.

```bash
apex -p "explique este erro" --mode hard
cat erro.log | apex -p "o que quebrou?" --json
apex -p "rode os testes" --yes
```

`--json` emite um evento JSON por linha (para scripts e outros agentes).

## Variáveis úteis

`APEX_HOME`, `APEX_PROVIDERS`, `APEX_CREDENTIALS`, `APEX_ACCOUNT_FILE`, `APEX_BASE_URL`, `APEX_API_KEY`, `APEX_MODEL`, `APEX_TOOLS=0`, `APEX_SHELL`, `APEX_THEME`, `APEX_EFFORT`, `APEX_ACCOUNT_URL` (servidor de contas; ausente usa contas simuladas), `NO_COLOR`.

`apex --help` lista as opções e variáveis.

## Limitações conhecidas

- O pacote npm roda no Node; recursos do console do Windows que dependem de `bun:ffi` (captura de mouse no conhost) degradam para o comportamento padrão do terminal.
- O executável `.exe` continua sendo gerado com `bun run build --account-url https://...` para distribuição com contas reais.
- Para publicar uma nova versão: `npm version patch && npm publish` (o `prepack` refaz o bundle `bin/apex.js`; requer Bun na máquina de publicação).

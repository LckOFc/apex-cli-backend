# APEX CLI

Agente de código no terminal. Este repositório distribui o **binário standalone** (sem Node, sem npm) e o **tarball** do APEX CLI.

## Instalar em um comando

### Windows (PowerShell)

```powershell
irm https://raw.githubusercontent.com/LckOFc/apex-cli-backend/main/install.ps1 | iex
```

### macOS / Linux

```bash
curl -fsSL https://raw.githubusercontent.com/LckOFc/apex-cli-backend/main/install.sh | bash
```

O instalador detecta o SO/arquitetura, baixa o binário do release, confere o SHA256 e coloca o comando `apex` no PATH do usuário.

## Abrir a CLI

```bash
apex
```

Se o comando não aparecer na mesma sessão do terminal:

- Windows: feche e abra o PowerShell de novo, ou rode `%LOCALAPPDATA%\apex\bin\apex.exe`
- macOS/Linux: abra um terminal novo, ou rode `~/.local/bin/apex`

## Manutenção

```bash
apex status --json      # versão, instalação, conta e providers
apex update --check     # vê se há versão nova
apex update             # baixa, confere o SHA256 e troca o binário
apex uninstall          # remove o binário
apex uninstall --purge  # remove também a configuração (pede --yes)
apex connect env --host https://seu-servidor --key apx-...   # grava ~/.config/apex/env.sh
apex keys issue --email user@x --product apex-cli --modes light,hard --days 30 [--activate]
apex keys list
apex keys revoke <id>
apex admin accounts
apex admin activate --email user@x --modes light,hard,max
apex admin modes --email user@x --modes light   # define exatamente; modes vazio bloqueia
apex activate APX-XXXX-XXXX-XXXX               # resgata o código gerado no dashboard
```

`apex keys issue`, `apex admin` e `apex keys admin-list` exigem `APEX_ADMIN_TOKEN` no
servidor e no cliente. A chave `apx_...` aparece uma vez, é guardada por hash, tem
produto, modos, validade e revogação. O `apex keys list` mostra só o prefixo e os
metadados.

Não há checkout: a conta nasce sem nenhum produto e o dono ativa em `apex admin
activate` (ou emite a chave com `--activate`). O `--modes` vazio no `apex admin modes`
bloqueia tudo de novo.

O `apex connect env` escreve `OPENAI_BASE_URL`/`OPENAI_API_KEY` para qualquer cliente
OpenAI-compatible; ele faz backup do arquivo antes, tem `--dry-run` e `--uninstall`.

## Provider

Crie `providers.json` na pasta do APEX:

- Windows: `%APPDATA%\apex\providers.json`
- macOS/Linux: `~/.config/apex/providers.json`

Exemplo apontando para um ChatBridge na rede local:

```json
{
  "providers": {
    "chatbridge-lan": {
      "name": "ChatBridge da minha maquina",
      "kind": "openai",
      "baseUrl": "http://192.168.0.10:8090/v1",
      "models": [{"id": "nvidia/nemotron-3-ultra-550b-a55b", "context": 32000}]
    }
  },
  "modes": {
    "light": {"provider": "chatbridge-lan", "model": "nvidia/nemotron-3-ultra-550b-a55b"},
    "hard":  {"provider": "chatbridge-lan", "model": "nvidia/nemotron-3-ultra-550b-a55b"},
    "max":   {"provider": "chatbridge-lan", "model": "nvidia/nemotron-3-ultra-550b-a55b"}
  }
}
```

Chaves vão em variável de ambiente (`apiKeyEnv`) ou pelo `/connect` dentro da CLI; o `providers.json` nunca carrega chave.

## Conta neste build

Os binários deste release são builds de teste (`--dev`), com contas simuladas. Na primeira execução, entre com `max@apex.test` / `apex-max` ou crie uma conta local. Conta criada nasce **bloqueada**; no servidor de referência o dono ativa com `APEX_ADMIN_TOKEN=... apex admin activate --email ... --modes ...`. Para distribuição com contas reais, gere com `--account-url https://seu-servidor`.

## O que vem junto

- TUI completa, sessão, permissões e ferramentas locais: `read_file`, `write_file`, `edit_file`, `bash`, `glob`, `grep`, `skill`, `todo_write`.
- Harness Light/Hard/Max embutido no binário.
- Não inclui as 110 skills do Apex. Para habilitar, copie as raízes de skills e defina `APEX_SKILL_ROOTS`.

## Assets do release

| Alvo | Asset |
|---|---|
| Windows x64 | `apex-windows-x64.exe` |
| Windows ARM64 | `apex-windows-arm64.exe` |
| macOS Apple Silicon | `apex-darwin-arm64` |
| macOS Intel | `apex-darwin-x64` |
| Linux x64 | `apex-linux-x64` |
| Linux ARM64 | `apex-linux-arm64` |
| npm tarball | `apex-cli-backend-0.1.4.tgz` |
| Verificação | `SHA256SUMS` |

Links em [Releases](https://github.com/LckOFc/apex-cli-backend/releases).

## npm

Depois que o registry estiver liberado:

```bash
npm install -g apex-cli-backend
```

Ou sem registry:

```bash
# npm 12 bloqueia URL remota por padrão: baixe e instale do arquivo
curl -fL -o apex-cli-backend-0.1.4.tgz https://github.com/LckOFc/apex-cli-backend/releases/download/v0.1.4/apex-cli-backend-0.1.4.tgz
npm install -g ./apex-cli-backend-0.1.4.tgz
```

Se preferir a URL direta, o npm 12 exige `--allow-remote=all`:

```bash
npm install -g --allow-remote=all https://github.com/LckOFc/apex-cli-backend/releases/download/v0.1.4/apex-cli-backend-0.1.4.tgz
```

## Verificar integridade

```bash
curl -fL https://github.com/LckOFc/apex-cli-backend/releases/latest/download/SHA256SUMS -o SHA256SUMS
shasum -a 256 -c SHA256SUMS
```

Os binários não são assinados; SmartScreen/Gatekeeper podem pedir confirmação. Antivírus às vezes marca binário Bun como suspeito (falso positivo) — confira o SHA256.

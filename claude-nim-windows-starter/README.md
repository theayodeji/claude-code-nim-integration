# Claude Code + Codex → NVIDIA NIM (Windows starter kit)

This kit creates a local LiteLLM proxy and supplies client configuration snippets for Claude Code in VS Code and Codex.

## What users change

Only three things are intended to be edited:

1. **NVIDIA API key**: enter it when running `scripts\setup.ps1`. Do not paste it into any config file.
2. **Model IDs / aliases**: edit `config\nim.yaml` only if you want different models or your NVIDIA account exposes different IDs.
3. **Port**: keep `4000` unless it is already occupied. If changed, update both `scripts\start-nim.ps1` and the client snippets.

The package intentionally does not include real credentials.

## Requirements

- Windows 10/11 and PowerShell 5.1 or PowerShell 7
- `uv` / `uvx` installed and available on PATH
- NVIDIA NIM API key with access to the selected models
- Claude Code VS Code extension and/or Codex CLI

Install uv if needed:

```powershell
winget install --id astral-sh.uv -e
```

Open a new PowerShell window after installation.

## 1. Set up the proxy

Extract this ZIP somewhere convenient. In PowerShell, change into the extracted folder and run:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\scripts\setup.ps1
```

The script prompts for the NVIDIA API key using a masked secure-string prompt, stores it as a **Windows user environment variable**, and installs the LiteLLM YAML and launcher under:

`%USERPROFILE%\.config\litellm\`

The key is not written into the YAML or launcher. The setup script also configures the local dummy key for Codex as a user environment variable. This dummy key only authenticates to your local proxy.

Open a new PowerShell session after setup if you want other newly launched applications to inherit the variables.

## 2. Start LiteLLM

```powershell
& "$env:USERPROFILE\.config\litellm\start-nim.ps1"
```

Leave this terminal open while using either client. Stop the server with `Ctrl+C`.

The proxy binds to `127.0.0.1`, not all network interfaces.

## 3. Verify the proxy

Open a second PowerShell window and run:

```powershell
& ".\scripts\test-proxy.ps1"
```

A successful response should contain a model reply. If the direct NVIDIA test succeeds but the proxy test fails, inspect the LiteLLM terminal output.

## 4. Connect Claude Code in VS Code

Open VS Code → Command Palette → **Preferences: Open User Settings (JSON)**.

Merge the contents of `config\vscode-claude-code-settings.json` into your existing VS Code **User** settings. Do not replace unrelated settings.

This is a VS Code extension configuration. It does not set global Windows `ANTHROPIC_*` variables and does not reconfigure Claude Desktop's regular chat. Do not put these routing variables in `%USERPROFILE%\.claude\settings.json` if you want to keep other Claude Code surfaces separate: Claude Code settings files can be shared by the CLI, VS Code extension, and Desktop Code features.

Reload VS Code, open Claude Code, and run `/status`. Confirm the base URL points to `http://127.0.0.1:4000`.

## 5. Connect Codex (optional)

Codex uses a different client configuration. It can share the same LiteLLM process, but it does not use Claude Code's environment variables.

For project-only routing, create `.codex\config.toml` in the project root and merge the provider block from `config\codex-provider.toml`. Codex project configuration is applied only for trusted projects. This avoids changing the default provider for every Codex project.

The sample uses the OpenAI-compatible Chat Completions route (`wire_api = "chat"`). This is a compatibility route, not a guarantee that every Codex feature works through every third-party model. Validate your installed Codex version and test normal responses, file operations, and tool use. If your Codex build rejects the provider or requires the Responses API, do not assume this configuration is supported.

Restart Codex after changing the project config. If Codex does not recognize project config, consult the current Codex configuration documentation for your installed release.

## Model aliases included

| Alias | NVIDIA model ID |
|---|---|
| `nim-heavy` | `nvidia/nemotron-3-ultra-550b-a55b` |
| `nim-default` | `minimaxai/minimax-m3.1-flash` |
| `nim-fast` | `nvidia/nemotron-3.5-lightning-30b-a3b` |
| `nim-alt` | `nvidia/nemotron-3.5-super-vl-120b-a12b` |

These are routing aliases, not claims of equivalence to Anthropic's Opus, Sonnet, or Haiku models. Confirm model availability and inference access with your NVIDIA account.

## Temporary vs persistent environment variables

The setup script stores `NVIDIA_API_KEY` at Windows **User** scope so LiteLLM can read it in new sessions. This is the recommended default for a personal Windows account.

For a temporary-only setup, skip the persistent setup script's key-storage step and set the key in the same PowerShell window before launching LiteLLM:

```powershell
$env:NVIDIA_API_KEY = "YOUR_KEY"
```

This variable disappears when that PowerShell session closes. Avoid setting `ANTHROPIC_BASE_URL` or `ANTHROPIC_API_KEY` globally; the VS Code extension gets its routing values from VS Code settings instead.

Machine-wide environment variables are not recommended for this personal setup. They expose the variable to processes under other Windows accounts and require elevation.

## Security notes

- Never commit or share your NVIDIA API key.
- Do not expose the LiteLLM port to your LAN or the public internet.
- The local proxy key `sk-nim-local` is a local convenience credential, not a secret suitable for a public server.
- Keep the LiteLLM process running only while needed.
- If you use a different local port, update the launcher and both client configurations.
- Review model provider terms, usage limits, and data handling before sending private source code.

## Remove the setup

1. Stop LiteLLM with `Ctrl+C`.
2. Remove the NVIDIA routing block from VS Code User settings.
3. Remove the custom provider block from the project's `.codex/config.toml` if you added it.
4. Remove the persistent user environment variables:

```powershell
[Environment]::SetEnvironmentVariable("NVIDIA_API_KEY", $null, "User")
[Environment]::SetEnvironmentVariable("CODEX_NIM_API_KEY", $null, "User")
```

5. Delete `%USERPROFILE%\.config\litellm\` if you no longer need the files.

This does not cancel, change, or modify an Anthropic or OpenAI subscription.

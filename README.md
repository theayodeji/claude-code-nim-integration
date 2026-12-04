# Running Claude Code with NVIDIA NIM on Windows

A practical guide to running Claude Code through NVIDIA NIM models using a local LiteLLM proxy, without interfering with your normal Claude Desktop or Claude web subscription.

## 1. Download the starter kit

You don't need to create the configuration files manually.

- **[Download the starter kit ZIP](https://github.com/theayodeji/claude-code-nim-integration/raw/refs/heads/main/claude-nim-windows-starter-kit.zip)**
- [View the GitHub repository](https://github.com/theayodeji/claude-code-nim-integration)

Download and extract the ZIP to a convenient location.

The package contains:

```text
claude-nim-windows-starter/
├── README.md
├── config/
│   ├── nim.yaml
│   ├── vscode-claude-code-settings.json
│   ├── codex-provider.toml
│   └── .gitignore-snippet
└── scripts/
    ├── setup.ps1
    ├── start-nim.ps1
    └── test-proxy.ps1
```

The files provide the LiteLLM configuration, Windows setup script, proxy startup script, connectivity test and client configuration examples.

## 2. Prerequisites

You will need:

1. Windows 10 or Windows 11.
2. Visual Studio Code.
3. The Claude Code VS Code extension.
4. An NVIDIA API key.
5. PowerShell.
6. Internet connectivity for downloading packages and communicating with NVIDIA.

You will also need `uv`, which provides `uvx` for running LiteLLM without manually managing a Python installation.

Install uv using PowerShell:

```powershell
winget install --id=astral-sh.uv -e
```

Restart your terminal and verify:

```powershell
uv --version
uvx --version
```

Install Claude Code using its official installation instructions:

https://code.claude.com/docs/en/setup

Verify the installation:

```powershell
claude --version
```

You do not need to sign in to an Anthropic account to use the custom API configuration described here.

## 3. Get your NVIDIA API key

Visit:

https://build.nvidia.com/

Create an account, navigate to the model catalog and generate an API key.

Keep the key private. Do not commit it to GitHub, include it in configuration files or share it with other people.

## 4. Configure the environment

Extract the starter kit and open PowerShell in its root directory.

Run:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
```

This allows scripts to run in the current PowerShell session without changing the machine-wide execution policy.

Run the setup script:

```powershell
.\scripts\setup.ps1
```

The script will:

- Request your NVIDIA API key.
- Save it as a Windows user-level environment variable.
- Set up the LiteLLM configuration directory.
- Copy the configuration and startup scripts.
- Configure the local proxy authentication key for the optional Codex setup.

The NVIDIA key is stored in your Windows user environment, not in your Claude Desktop configuration.

To check that the key is available in a newly opened PowerShell session:

```powershell
$env:NVIDIA_API_KEY
```

Avoid printing or sharing the actual value in screenshots or logs.

### Environment variables: temporary versus permanent

There are three useful ways to configure environment variables.

**Temporary: current PowerShell session**

```powershell
$env:NVIDIA_API_KEY = "your-nvidia-api-key"
```

This disappears when the terminal session ends.

**Permanent: current Windows user**

```powershell
[Environment]::SetEnvironmentVariable(
    "NVIDIA_API_KEY",
    "your-nvidia-api-key",
    "User"
)
```

This persists across sessions for your Windows account.

**Permanent: entire machine**

```powershell
[Environment]::SetEnvironmentVariable(
    "NVIDIA_API_KEY",
    "your-nvidia-api-key",
    "Machine"
)
```

Machine-level variables affect all users and generally require administrator permissions. The starter kit uses user-level configuration, which is preferable for this setup.

Important: Environment variables already loaded by an application are not refreshed automatically. Restart VS Code and any terminal windows after changing persistent variables.

## 5. Understand the LiteLLM configuration

LiteLLM acts as a local gateway between Claude Code and NVIDIA NIM.

The architecture is:

```text
Claude Code
    |
    | Anthropic-compatible API
    v
Local LiteLLM Proxy
    |
    | OpenAI-compatible API
    v
NVIDIA NIM
    |
    v
Selected NVIDIA Model
```

Open `config/nim.yaml`.

The configuration defines model aliases rather than requiring you to enter long NVIDIA model IDs every time.

Example model mapping:

| Alias | NVIDIA model | Intended use |
|---|---|---|
| nim-heavy | nvidia/nemotron-3-ultra-550b-a55b | Complex reasoning and difficult tasks |
| nim-default | nvidia/nemotron-3.5-super-vl-120b-a12b | General coding |
| nim-fast | nvidia/nemotron-3.5-lightning-30b-a3b | Faster, lighter tasks |

You can add other models from your NVIDIA catalog, provided LiteLLM supports the relevant model and API features.

Your configuration should point to NVIDIA's NIM API endpoint:

```yaml
api_base: https://integrate.api.nvidia.com/v1/
```

A model entry follows this general structure:

```yaml
model_list:
  - model_name: nim-default
    litellm_params:
      model: openai/nvidia/nemotron-3.5-super-vl-120b-a12b
      api_base: https://integrate.api.nvidia.com/v1/
      api_key: os.environ/NVIDIA_API_KEY

litellm_settings:
  drop_params: true
  num_retries: 2

general_settings:
  master_key: sk-nim-local
```

Keep the complete model list supplied in the starter kit unless you deliberately want to modify it.

The `master_key` is the credential your local clients use to access LiteLLM. It is not your NVIDIA API key.

## 6. Start the local proxy

Open PowerShell in the extracted starter-kit directory.

Run:

```powershell
.\scripts\start-nim.ps1
```

The script starts LiteLLM on:

```text
http://127.0.0.1:4000
```

Keep this terminal running while using Claude Code.

To test the proxy, open another PowerShell window and run:

```powershell
.\scripts\test-proxy.ps1
```

You can also inspect the model list directly:

```powershell
Invoke-RestMethod `
  -Uri "http://127.0.0.1:4000/v1/models" `
  -Headers @{
    Authorization = "Bearer sk-nim-local"
  }
```

You should see the configured model aliases.

If this fails, check that the proxy is running, your NVIDIA key is available and the configuration points to the correct API endpoint.

## 7. Configure Claude Code in VS Code

This is where the project-level isolation happens.

The intention is to use the NVIDIA-backed configuration only in the projects where you enable it.

Open the project you want to use with NVIDIA models.

Create or edit:

```text
your-project/
└── .claude/
    └── settings.local.json
```

Add the environment configuration:

```json
{
  "env": {
    "ANTHROPIC_BASE_URL": "http://127.0.0.1:4000",
    "ANTHROPIC_AUTH_TOKEN": "sk-nim-local",
    "ANTHROPIC_API_KEY": "",
    "ANTHROPIC_DEFAULT_SONNET_MODEL": "nim-default",
    "ANTHROPIC_DEFAULT_OPUS_MODEL": "nim-heavy",
    "ANTHROPIC_DEFAULT_HAIKU_MODEL": "nim-fast",
    "CLAUDE_CODE_SUBAGENT_MODEL": "nim-fast"
  }
}
```

The empty `ANTHROPIC_API_KEY` prevents an inherited Anthropic API key from taking precedence over the custom authentication token.

The model variables map Claude Code's model aliases to your LiteLLM aliases.

### Configure VS Code

Open VS Code settings in JSON format.

Merge the following setting into your existing `.vscode/settings.json`:

```json
{
  "claudeCode.disableLoginPrompt": true
}
```

Do not overwrite your existing VS Code settings. Merge the property into the existing JSON object.

If your extension version uses a different setting for login prompts, follow its current extension documentation.

Restart VS Code and open the Claude Code panel.

Start a new session and test a simple request.

You should now be communicating with NVIDIA through your local LiteLLM proxy.

### Verify the connection

Check the Claude Code status using:

```text
/status
```

Confirm that the configured endpoint and model are being used.

You can also monitor the LiteLLM terminal for incoming requests.

### Why this does not affect Claude Desktop

The custom endpoint is configured at the project level.

Your normal Claude Desktop and Claude web sessions do not inherit these project settings.

Avoid placing `ANTHROPIC_BASE_URL` or the local proxy credentials in your global Windows environment if you want to preserve that separation.

## 8. Install Claude Code skills

Skills extend Claude Code with reusable instructions and workflows.

A skill is essentially a directory containing a `SKILL.md` file, with optional supporting resources such as scripts, templates and reference documents.

You can install skills at two levels.

### A. Project-level skills

Project-level skills are available only when Claude Code works in that project.

Create this directory:

```text
your-project/
└── .claude/
    └── skills/
        └── code-review/
            └── SKILL.md
```

Example `SKILL.md`:

```markdown
---
name: code-review
description: Review code for correctness, maintainability, security and performance.
---

# Code Review

When reviewing code:

1. Identify correctness issues.
2. Check error handling and edge cases.
3. Look for security problems.
4. Evaluate maintainability.
5. Identify performance concerns.
6. Provide actionable recommendations.

Do not modify files unless explicitly requested.
```

Claude Code automatically discovers skills in the project's `.claude/skills/` directory.

You can invoke a skill using its slash command:

```text
/code-review
```

### B. User-level skills

User-level skills are available across your projects.

On Windows, create skills under:

```text
%USERPROFILE%\.claude\skills\
```

For example:

```text
%USERPROFILE%\.claude\skills\
└── documentation/
    └── SKILL.md
```

You can create the directory with PowerShell:

```powershell
New-Item -ItemType Directory -Force `
  "$env:USERPROFILE\.claude\skills\documentation"
```

Then create the `SKILL.md` file inside it.

### C. Installing skills from GitHub

If a repository contains a skill you want to use:

1. Open the repository and inspect the skill's contents.
2. Identify the actual skill directory containing `SKILL.md`.
3. Copy that directory into either your project's `.claude/skills/` or your user-level `.claude/skills/` directory.
4. Restart the Claude Code session if the skill does not appear.

Do not blindly copy an entire repository into your skills directory. Some repositories contain several skills, scripts and unrelated files.

Also, inspect any scripts included with a skill before executing them.

Official documentation:

https://code.claude.com/docs/en/skills

## 9. Connect MCP servers

MCP stands for Model Context Protocol.

It allows Claude Code to connect to external tools and services through a standard interface.

While skills provide instructions and workflows, MCP servers provide capabilities such as:

- Accessing external services.
- Querying databases.
- Searching documentation.
- Interacting with development tools.
- Connecting to supported APIs.

Claude Code supports two common MCP connection types:

1. HTTP: Connect to a remote MCP server.
2. stdio: Launch a local MCP server as a subprocess.

### A. Project-level MCP servers

Project-level MCP servers are configured for an individual project.

Open PowerShell in the project directory and run:

```powershell
claude mcp add --transport http --scope project server-name https://example.com/mcp
```

Replace the example URL with the actual MCP server endpoint.

This creates a project-level MCP configuration.

Project-level server information is stored in:

```text
.mcp.json
```

This file can be committed to Git when appropriate, but avoid putting private API keys or credentials directly in it.

### B. User-level MCP servers

User-level MCP servers are available across your projects.

Use:

```powershell
claude mcp add --transport http --scope user server-name https://example.com/mcp
```

This is useful for MCP servers you want available everywhere rather than only in one project.

### C. Connect a local stdio MCP server

A stdio server runs locally as a subprocess.

For example, a package distributed through npm can be configured using:

```powershell
claude mcp add --transport stdio --scope user server-name -- npx -y package-name
```

Replace `package-name` with the actual package name of the MCP server you have reviewed.

The command after `--` is the process Claude Code launches.

### D. Pass environment variables to an MCP server

Some MCP servers require API keys.

You can supply environment variables when adding the server:

```powershell
claude mcp add --transport stdio --scope user `
  --env API_KEY=your-api-key `
  server-name -- npx -y package-name
```

For real credentials, avoid typing secrets into commands that may be saved in terminal history. Prefer a protected environment variable or the server's documented secure credential mechanism.

### E. Verify MCP connections

List configured servers:

```powershell
claude mcp list
```

Inspect a specific server:

```powershell
claude mcp get server-name
```

Inside Claude Code, use:

```text
/mcp
```

This opens the MCP server status and connection interface.

If a server requires OAuth authentication, follow its sign-in flow.

### F. Installing MCP servers from repositories

Before installing an MCP server:

1. Check the official repository.
2. Review the source code and package ownership.
3. Check what files, services and credentials it can access.
4. Read its installation and authentication instructions.
5. Only connect services and accounts you trust.

An MCP server can have access to tools and data beyond the current codebase. Treat it as software you are installing, not simply as a prompt extension.

Official documentation:

https://code.claude.com/docs/en/mcp

## 10. Optional: Use T3 Code instead of the VS Code interface

If you prefer a dedicated desktop interface, you can try T3 Code.

T3 Code provides an interface around existing coding agents. It drives your installed Claude Code rather than replacing the underlying Claude Code harness.

Repository:

https://github.com/pingdotgg/t3code

Website:

https://t3.codes/

Install Claude Code first and ensure the `claude` command works in PowerShell.

Then:

1. Install and launch T3 Code.
2. Open Settings.
3. Navigate to Providers.
4. Add a Claude instance.
5. Set the binary path to your Claude Code executable if it is not detected automatically.
6. Configure the environment variables for that provider.

Use the following configuration:

| Variable | Value |
|---|---|
| ANTHROPIC_BASE_URL | http://127.0.0.1:4000 |
| ANTHROPIC_AUTH_TOKEN | sk-nim-local |
| ANTHROPIC_API_KEY | Empty |
| ANTHROPIC_DEFAULT_SONNET_MODEL | nim-default |
| ANTHROPIC_DEFAULT_OPUS_MODEL | nim-heavy |
| ANTHROPIC_DEFAULT_HAIKU_MODEL | nim-fast |

Keep the proxy running while using T3 Code.

For stronger separation from your normal Claude Code configuration, configure a dedicated `CLAUDE_CONFIG_DIR` for this instance. This prevents its cached login and local configuration from being mixed with your default Claude Code profile.

T3 Code also supports Claude Code skills and MCP integrations because it drives the existing Claude Code installation.

Note that T3 Code's model picker and model aliases may require additional configuration. Verify that your custom LiteLLM aliases are selectable and that requests actually reach your proxy.

## 11. Optional: Configure Codex

The LiteLLM proxy also exposes an OpenAI-compatible API.

This means you can experiment with connecting Codex to the same local proxy using a separate configuration.

The starter kit includes:

```text
config/codex-provider.toml
```

A typical provider configuration looks like:

```toml
model = "nim-default"
model_provider = "local-litellm"

[model_providers.local-litellm]
name = "Local LiteLLM NVIDIA NIM"
base_url = "http://127.0.0.1:4000/v1"
wire_api = "chat"
env_key = "CODEX_NIM_API_KEY"
```

Configure the corresponding environment variable:

```powershell
[Environment]::SetEnvironmentVariable(
    "CODEX_NIM_API_KEY",
    "sk-nim-local",
    "User"
)
```

Place the provider configuration in the appropriate Codex configuration directory, or merge the provider block into your existing `config.toml`.

Restart Codex after making changes.

Important: Codex and Claude Code have different agent harnesses and API expectations. A working OpenAI-compatible endpoint does not guarantee every Codex feature will work with every model. Test the actual workflows you need.

## 12. Troubleshooting

### Proxy is not starting

Check:

```powershell
uvx --version
```

Confirm that `NVIDIA_API_KEY` is available in the current terminal.

Check whether port 4000 is already in use:

```powershell
Get-NetTCPConnection -LocalPort 4000 -State Listen
```

### Connection refused

Ensure the LiteLLM terminal is still running.

Confirm that the client is using:

```text
http://127.0.0.1:4000
```

### 401 Unauthorized

Check that the client token matches the LiteLLM `master_key`.

For this starter kit:

```text
sk-nim-local
```

### 404 Not Found

Check the NVIDIA API base URL and ensure the model ID exists in your NVIDIA catalog.

Use:

```text
https://integrate.api.nvidia.com/v1/
```

for the NVIDIA NIM endpoint.

### Model not found

Check that the alias used in Claude Code matches a `model_name` in your LiteLLM YAML file.

For example:

```text
nim-default
```

is not the same as:

```text
nvidia/nemotron-3.5-super-vl-120b-a12b
```

The first is your LiteLLM alias; the second is the upstream model ID.

### Claude Code keeps asking you to log in

Check that the local endpoint and authentication variables are being loaded by the Claude Code session.

Also check that no inherited Anthropic API key is overriding the custom token.

### Skills are not appearing

Confirm the directory structure:

```text
.claude/skills/skill-name/SKILL.md
```

Check that the skill has valid frontmatter and restart the Claude Code session.

### MCP server is disconnected

Run:

```powershell
claude mcp list
```

Then inspect the server configuration and its startup or authentication errors.

## 13. Final architecture

Your completed setup looks like this:

```text
Windows
│
├── VS Code
│   └── Claude Code Extension
│       ├── Project settings
│       ├── Skills
│       └── MCP servers
│
├── Optional T3 Code
│   └── Existing Claude Code installation
│
├── Local LiteLLM Proxy
│   └── localhost:4000
│       ├── nim-heavy
│       ├── nim-default
│       └── nim-fast
│
└── NVIDIA NIM
    └── Selected upstream models
```

Your normal Claude Desktop and Claude web subscription remain separate from this project-scoped configuration.

The key idea is that Claude Code remains the harness, LiteLLM handles model routing, and NVIDIA supplies the models.

You can change models, add skills, connect MCP servers and experiment with alternative interfaces without having to rebuild the entire setup.

Disclaimer

This project is an independent, community-provided integration. It is not affiliated with, endorsed by, or officially supported by Anthropic, NVIDIA, LiteLLM or any other third-party provider mentioned in this guide.

API usage and costs: The starter kit does not provide free or unlimited AI usage. You are responsible for your NVIDIA account, API consumption, applicable charges and compliance with NVIDIA's terms and usage limits.

Third-party services: Model availability, pricing, rate limits, API behaviour and service availability are controlled by their respective providers and may change without notice.

Credentials: You are responsible for protecting your API keys and other credentials. Never publish them in repositories, screenshots or shared configuration files.

Code and data: AI-generated output can be inaccurate or unsuitable for production. Review generated code, commands and changes before accepting or deploying them. Be mindful of the source code and other information you send to external AI services.

Scripts and configuration: Review the starter kit and its scripts before running them. Use the setup at your own discretion.

No warranty: This project is provided as-is, without guarantees of uninterrupted operation, compatibility with every model or complete feature parity with official Anthropic services.

By using this setup, you acknowledge that you are responsible for your accounts, API usage, credentials and the code or other data you choose to process.

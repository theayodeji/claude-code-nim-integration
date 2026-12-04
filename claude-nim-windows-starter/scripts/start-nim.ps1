$ErrorActionPreference = "Stop"

$ConfigPath = Join-Path $env:USERPROFILE ".config\litellm\nim.yaml"

if (-not $env:NVIDIA_API_KEY) {
    $env:NVIDIA_API_KEY = [Environment]::GetEnvironmentVariable("NVIDIA_API_KEY", "User")
}

if (-not $env:NVIDIA_API_KEY) {
    throw "NVIDIA_API_KEY is missing. Run setup.ps1 or set it temporarily in this PowerShell session."
}

if (-not (Test-Path $ConfigPath)) {
    throw "LiteLLM config not found: $ConfigPath"
}

$env:PYTHONUTF8 = "1"
Write-Host "Starting LiteLLM on http://127.0.0.1:4000"
Write-Host "Keep this window open. Press Ctrl+C to stop."
uvx --from litellm litellm --config $ConfigPath --host 127.0.0.1 --port 4000

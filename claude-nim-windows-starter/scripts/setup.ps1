$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$ConfigDir = Join-Path $env:USERPROFILE ".config\litellm"
$NimSource = Join-Path $Root "config\nim.yaml"
$StartSource = Join-Path $Root "scripts\start-nim.ps1"

if (-not (Get-Command uvx -ErrorAction SilentlyContinue)) {
    throw "uvx was not found. Install uv (winget install --id astral-sh.uv -e), open a new PowerShell window, and run setup again."
}

if (-not (Test-Path $NimSource)) {
    throw "Could not find config\nim.yaml in the extracted starter-kit folder."
}

New-Item -ItemType Directory -Force -Path $ConfigDir | Out-Null
Copy-Item $NimSource (Join-Path $ConfigDir "nim.yaml") -Force
Copy-Item $StartSource (Join-Path $ConfigDir "start-nim.ps1") -Force

Write-Host ""
Write-Host "Enter your NVIDIA NIM API key. It will be stored at Windows User scope."
$Secure = Read-Host "NVIDIA API key" -AsSecureString
$Ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($Secure)
try {
    $NvidiaKey = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($Ptr)
    if ([string]::IsNullOrWhiteSpace($NvidiaKey)) {
        throw "An empty NVIDIA API key was supplied."
    }
    [Environment]::SetEnvironmentVariable("NVIDIA_API_KEY", $NvidiaKey, "User")
    $env:NVIDIA_API_KEY = $NvidiaKey
}
finally {
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($Ptr)
    Remove-Variable NvidiaKey -ErrorAction SilentlyContinue
}

# Local-only credential used by Codex to authenticate to this proxy.
[Environment]::SetEnvironmentVariable("CODEX_NIM_API_KEY", "sk-nim-local", "User")
$env:CODEX_NIM_API_KEY = "sk-nim-local"

Write-Host ""
Write-Host "Starter files installed to $ConfigDir"
Write-Host "Next: start the proxy with:"
Write-Host '& "$env:USERPROFILE\.config\litellm\start-nim.ps1"'
Write-Host ""
Write-Host "The NVIDIA key was not written to a file."

$ErrorActionPreference = "Stop"

$Headers = @{
    Authorization = "Bearer sk-nim-local"
    "Content-Type" = "application/json"
}

$Body = @{
    model = "nim-default"
    messages = @(
        @{
            role = "user"
            content = "Reply with exactly: Local LiteLLM proxy works."
        }
    )
    max_tokens = 64
} | ConvertTo-Json -Depth 6

Write-Host "Testing http://127.0.0.1:4000/v1/chat/completions ..."
$Result = Invoke-RestMethod `
    -Uri "http://127.0.0.1:4000/v1/chat/completions" `
    -Method Post `
    -Headers $Headers `
    -Body $Body

$Result | ConvertTo-Json -Depth 10

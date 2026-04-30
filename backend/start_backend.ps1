param(
    [string]$HostAddress = "0.0.0.0",
    [int]$Port = 8000,
    [switch]$NoReload
)

$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$pythonExe = Join-Path $scriptDir ".venv\Scripts\python.exe"

if (-not (Test-Path $pythonExe)) {
    throw "Virtual environment not found at $pythonExe. Create it first with: python -m venv .venv"
}

Set-Location $scriptDir

Write-Host "Starting backend on http://$HostAddress`:$Port"
Write-Host "Health check: http://127.0.0.1:$Port/health"

$arguments = @("-m", "uvicorn", "app.main:app", "--host", $HostAddress, "--port", "$Port")
if (-not $NoReload) {
    $arguments += "--reload"
}

& $pythonExe @arguments

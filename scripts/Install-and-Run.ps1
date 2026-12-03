# Installs the Microsoft Visual C++ x64 runtime if needed, then starts the app.
$ErrorActionPreference = "Stop"
$runtimeInstaller = Join-Path $PSScriptRoot "vc_redist.x64.exe"
$app = Join-Path $PSScriptRoot "lbank_gold.exe"

if (-not (Test-Path $runtimeInstaller)) {
    throw "vc_redist.x64.exe is missing. Extract the complete ZIP package before running this script."
}
if (-not (Test-Path $app)) {
    throw "lbank_gold.exe is missing. Extract the complete ZIP package before running this script."
}

Write-Host "Checking/installing Microsoft Visual C++ Runtime (x64)..."
$process = Start-Process -FilePath $runtimeInstaller -ArgumentList "/install", "/quiet", "/norestart" -Wait -PassThru -Verb RunAs
if ($process.ExitCode -notin @(0, 1638, 3010)) {
    throw "Visual C++ Runtime installation failed with exit code $($process.ExitCode)."
}

Write-Host "Starting lbank_gold..."
Start-Process -FilePath $app -WorkingDirectory $PSScriptRoot

# ============================================================
# run_project.ps1 — Sanad Project Launcher
# Usage: Right-click → "Run with PowerShell"  OR  .\run_project.ps1
# ============================================================

$ErrorActionPreference = "Stop"

# ── Paths ────────────────────────────────────────────────────
$ProjectRoot  = $PSScriptRoot
$BackendDir   = Join-Path $ProjectRoot "backend"
$MobileDir    = Join-Path $ProjectRoot "mobile_app"
$FlutterBin   = "C:\scr\flutter\bin"

# ── 1. Temporarily add Flutter to PATH ───────────────────────
Write-Host "`n[1/4] Adding Flutter to PATH..." -ForegroundColor Cyan
$env:PATH = "$FlutterBin;$env:PATH"

# Verify flutter is reachable
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    Write-Error "Flutter not found at $FlutterBin — check the path and try again."
    exit 1
}
Write-Host "      Flutter OK: $(flutter --version --machine 2>$null | Select-String 'frameworkVersion' | ForEach-Object { $_ -replace '.*: "([^"]+)".*','$1' })" -ForegroundColor Green

# ── 2. Install Python dependencies ───────────────────────────
Write-Host "`n[2/4] Installing backend dependencies..." -ForegroundColor Cyan
Push-Location $BackendDir
pip install -r requirements.txt --quiet
if ($LASTEXITCODE -ne 0) { Write-Error "pip install failed."; exit 1 }
Pop-Location
Write-Host "      Dependencies OK" -ForegroundColor Green

# ── 3. Start FastAPI backend in a new window ─────────────────
Write-Host "`n[3/4] Starting FastAPI backend (http://127.0.0.1:8000)..." -ForegroundColor Cyan
$backendProcess = Start-Process powershell -ArgumentList `
    "-NoExit", "-Command", `
    "Set-Location '$BackendDir'; python -m uvicorn main:app --host 127.0.0.1 --port 8000 --reload" `
    -PassThru
Write-Host "      Backend PID: $($backendProcess.Id)" -ForegroundColor Green

# Give the server a moment to start
Start-Sleep -Seconds 3

# ── 4. Launch Flutter app on Chrome ──────────────────────────
Write-Host "`n[4/4] Launching Flutter app on Chrome..." -ForegroundColor Cyan
Push-Location $MobileDir

# Ensure pub dependencies are up to date
flutter pub get

# Run on Chrome (web)
flutter run -d chrome

Pop-Location

Write-Host "`n✅ Done. Close the backend window manually when finished." -ForegroundColor Green

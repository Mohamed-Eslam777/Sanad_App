# ================================================================
#  fix_chrome_launch.ps1  —  Fix "Failed to launch browser" error
#  Run from project root:  .\fix_chrome_launch.ps1
# ================================================================

$ErrorActionPreference = "SilentlyContinue"

Write-Host "`n[1/4] Killing all Chrome processes..." -ForegroundColor Cyan
Get-Process -Name "chrome" | Stop-Process -Force
Get-Process -Name "chrome_crashpad_handler" | Stop-Process -Force
Start-Sleep -Milliseconds 500
Write-Host "      Done." -ForegroundColor Green

Write-Host "`n[2/4] Cleaning Flutter tools temp lock files..." -ForegroundColor Cyan
$tempBase = "$env:LOCALAPPDATA\Temp"
Get-ChildItem $tempBase -Filter "flutter_tools*" | ForEach-Object {
    Remove-Item $_.FullName -Recurse -Force -ErrorAction SilentlyContinue
    Write-Host "      Removed: $($_.Name)" -ForegroundColor Gray
}
Write-Host "      Done." -ForegroundColor Green

Write-Host "`n[3/4] Setting CHROME_EXECUTABLE to avoid path-with-spaces issue..." -ForegroundColor Cyan
# Chrome lives in Program Files (has a space) — set the env var so Flutter quotes it correctly
$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (Test-Path $chromePath) {
    $env:CHROME_EXECUTABLE = $chromePath
    # Persist for the current user so future terminals pick it up
    [System.Environment]::SetEnvironmentVariable("CHROME_EXECUTABLE", $chromePath, "User")
    Write-Host "      CHROME_EXECUTABLE = $chromePath" -ForegroundColor Green
} else {
    Write-Host "      Chrome not found at default path — skipping." -ForegroundColor Yellow
    Write-Host "      Find your chrome.exe and run:" -ForegroundColor Yellow
    Write-Host '      $env:CHROME_EXECUTABLE = "C:\path\to\chrome.exe"' -ForegroundColor White
}

Write-Host "`n[4/4] Creating stable Chrome user-data-dir..." -ForegroundColor Cyan
$profileDir = "C:\sanad_chrome_profile"
if (-not (Test-Path $profileDir)) {
    New-Item -ItemType Directory -Path $profileDir -Force | Out-Null
    Write-Host "      Created: $profileDir" -ForegroundColor Green
} else {
    Write-Host "      Already exists: $profileDir" -ForegroundColor Green
}

Write-Host "`n================================================================" -ForegroundColor Cyan
Write-Host "  All done. Now run Flutter with one of these options:" -ForegroundColor White
Write-Host ""
Write-Host "  Option A — Direct Chrome launch (recommended):" -ForegroundColor Yellow
Write-Host '  cd taher-master\Sanad_Project-main\mobile_app' -ForegroundColor White
Write-Host '  flutter run -d chrome --web-port 5000 --web-browser-flag "--user-data-dir=C:\sanad_chrome_profile"' -ForegroundColor White
Write-Host ""
Write-Host "  Option B — Web server (open manually in any browser):" -ForegroundColor Yellow
Write-Host '  flutter run -d web-server --web-port 5000' -ForegroundColor White
Write-Host '  Then open: http://localhost:5000' -ForegroundColor White
Write-Host ""
Write-Host "  Option C — Use launch.json in VS Code/Kiro:" -ForegroundColor Yellow
Write-Host "  Press F5 and pick 'Sanad — Chrome (stable)'" -ForegroundColor White
Write-Host "================================================================`n" -ForegroundColor Cyan

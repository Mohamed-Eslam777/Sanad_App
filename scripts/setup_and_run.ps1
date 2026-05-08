# ================================================================
#  setup_and_run.ps1  —  Sanad Project  |  Fresh Windows Setup
#  Run from the project root:  .\setup_and_run.ps1
# ================================================================

$ErrorActionPreference = "Stop"

# ── Configurable paths ──────────────────────────────────────────
$FlutterBin  = "C:\scr\flutter\bin"
$PythonHint  = "C:\Python312"          # adjust if your Python lives elsewhere

$ProjectRoot = $PSScriptRoot
$BackendDir  = Join-Path $ProjectRoot "backend"
$MobileDir   = Join-Path $ProjectRoot "mobile_app"

# ================================================================
# HELPER FUNCTIONS
# ================================================================

function Write-Step($n, $msg) {
    Write-Host "`n[$n] $msg" -ForegroundColor Cyan
}

function Write-OK($msg) {
    Write-Host "    ✔  $msg" -ForegroundColor Green
}

function Write-Warn($msg) {
    Write-Host "    ⚠  $msg" -ForegroundColor Yellow
}

function Write-Fail($msg) {
    Write-Host "`n    ✘  $msg" -ForegroundColor Red
}

# Add a directory to the permanent System PATH (machine-level, no reboot needed)
function Add-ToSystemPath($dir) {
    $current = [System.Environment]::GetEnvironmentVariable("Path", "Machine")
    if ($current -notlike "*$dir*") {
        [System.Environment]::SetEnvironmentVariable(
            "Path", "$current;$dir", "Machine"
        )
        Write-OK "Added to System PATH: $dir"
    } else {
        Write-OK "Already in System PATH: $dir"
    }
    # Also update the current session immediately
    $env:PATH = "$dir;$env:PATH"
}

# ================================================================
# STEP 1 — FLUTTER PATH CHECK & PERMANENT REGISTRATION
# ================================================================
Write-Step "1/6" "Flutter SDK check  ($FlutterBin)"

if (-not (Test-Path $FlutterBin)) {
    Write-Fail "Flutter not found at $FlutterBin"
    Write-Host "       Please install Flutter or update `$FlutterBin in this script." -ForegroundColor Red
    exit 1
}

# Ensure it's in PATH for this session and permanently
$env:PATH = "$FlutterBin;$env:PATH"

try {
    Add-ToSystemPath $FlutterBin
} catch {
    Write-Warn "Could not write to System PATH (try running as Administrator)."
    Write-Warn "Flutter is available for this session only."
}

$flutterVer = flutter --version 2>&1 | Select-String "Flutter" | Select-Object -First 1
Write-OK $flutterVer

# ================================================================
# STEP 2 — PYTHON PATH CHECK & PERMANENT REGISTRATION
# ================================================================
Write-Step "2/6" "Python check"

$pythonCmd = Get-Command python -ErrorAction SilentlyContinue
if (-not $pythonCmd) {
    # Try the hint path
    $pythonExe = Join-Path $PythonHint "python.exe"
    if (Test-Path $pythonExe) {
        try {
            Add-ToSystemPath $PythonHint
            Add-ToSystemPath (Join-Path $PythonHint "Scripts")
        } catch {
            Write-Warn "Could not write to System PATH (try running as Administrator)."
        }
        $pythonCmd = Get-Command python -ErrorAction SilentlyContinue
    }
}

if (-not $pythonCmd) {
    Write-Fail "Python not found. Install Python 3.10+ from https://python.org"
    Write-Host "       Then re-run this script." -ForegroundColor Red
    exit 1
}

$pyVer = python --version 2>&1
Write-OK $pyVer

# ================================================================
# STEP 3 — BACKEND: VIRTUAL ENVIRONMENT + DEPENDENCIES
# ================================================================
Write-Step "3/6" "Backend virtual environment"

Push-Location $BackendDir

$venvPath = Join-Path $BackendDir "venv"

if (-not (Test-Path $venvPath)) {
    Write-Host "    Creating venv..." -ForegroundColor Gray
    python -m venv venv
    Write-OK "venv created at $venvPath"
} else {
    Write-OK "venv already exists — skipping creation"
}

# Activate venv for this session
$activateScript = Join-Path $venvPath "Scripts\Activate.ps1"
if (Test-Path $activateScript) {
    & $activateScript
    Write-OK "venv activated"
} else {
    Write-Fail "Could not find venv activation script at $activateScript"
    Pop-Location; exit 1
}

Write-Host "    Installing Python dependencies..." -ForegroundColor Gray
pip install -r requirements.txt --quiet --disable-pip-version-check
if ($LASTEXITCODE -ne 0) {
    Write-Fail "pip install failed — check requirements.txt"
    Pop-Location; exit 1
}
Write-OK "All Python dependencies installed"

Pop-Location

# ================================================================
# STEP 4 — BACKEND: VERIFY SECURITY FIXES IN main.py
# ================================================================
Write-Step "4/6" "Verifying backend security fixes"

$mainPy = Get-Content (Join-Path $BackendDir "main.py") -Raw

$checks = @{
    "asyncio imported at top"         = 'import asyncio'
    "load_dotenv() called"            = 'load_dotenv()'
    "UserPublic model present"        = 'class UserPublic'
    "Admin auth dependency present"   = 'get_current_admin'
    "Admin routes protected"          = 'Depends(get_current_admin)'
}

$allOk = $true
foreach ($label in $checks.Keys) {
    if ($mainPy -match [regex]::Escape($checks[$label])) {
        Write-OK $label
    } else {
        Write-Warn "MISSING: $label  →  $($checks[$label])"
        $allOk = $false
    }
}

if (-not $allOk) {
    Write-Warn "Some security checks failed — review main.py before going to production."
}

# ================================================================
# STEP 5 — FRONTEND: pub get + verify main.dart try-catch
# ================================================================
Write-Step "5/6" "Flutter frontend setup"

Push-Location $MobileDir

Write-Host "    Running flutter pub get..." -ForegroundColor Gray
flutter pub get
if ($LASTEXITCODE -ne 0) {
    Write-Fail "flutter pub get failed — check pubspec.yaml"
    Pop-Location; exit 1
}
Write-OK "Flutter packages fetched"

$mainDart = Get-Content (Join-Path $MobileDir "lib\main.dart") -Raw
if ($mainDart -match 'catch\s*\(e') {
    Write-OK "main.dart try-catch is present (safe against missing .env)"
} else {
    Write-Warn "main.dart is missing try-catch around AppConfig.initialize() — app may crash if .env is absent"
}

Pop-Location

# ================================================================
# STEP 6 — LAUNCH BACKEND + FLUTTER ON CHROME
# ================================================================
Write-Step "6/6" "Launching project"

# Activate venv path for the backend window
$venvPython = Join-Path $BackendDir "venv\Scripts\python.exe"

Write-Host "    Starting FastAPI backend in a new window..." -ForegroundColor Gray
$backendProcess = Start-Process powershell -ArgumentList @(
    "-NoExit",
    "-Command",
    "Set-Location '$BackendDir'; & '$venvPython' -m uvicorn main:app --host 127.0.0.1 --port 8000 --reload"
) -PassThru
Write-OK "Backend started  (PID $($backendProcess.Id))  →  http://127.0.0.1:8000"
Write-OK "API docs available at  →  http://127.0.0.1:8000/docs"

# Give uvicorn a moment to bind the port
Write-Host "    Waiting for backend to start..." -ForegroundColor Gray
Start-Sleep -Seconds 4

Write-Host "    Launching Flutter on Chrome..." -ForegroundColor Gray
Push-Location $MobileDir
flutter run -d chrome
Pop-Location

# ================================================================
Write-Host "`n✅  All done. Close the backend PowerShell window when finished.`n" -ForegroundColor Green

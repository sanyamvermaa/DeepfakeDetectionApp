<#
.SYNOPSIS
    Setup for the DeepFake Detection System on Windows.

.DESCRIPTION
    The Windows counterpart of scripts/setup.sh. Works from a fresh clone:

        git clone https://github.com/sanyamvermaa/DeepfakeDetectionApp.git
        cd DeepfakeDetectionApp
        .\scripts\setup.ps1

    Steps:
      1. check for conda (or Python 3.10)
      2. create/update the `deepfake` conda env from Backend\environment.yml
         (falls back to a venv + Backend\requirements.txt if conda is missing)
      3. copy .env.example to .env if .env does not exist
      4. download the GenConViT weights into Backend\weight\ with gdown
      5. print the commands to start and test the server

    IMPORTANT — Windows is best-effort. Backend\environment.yml pins Linux +
    CUDA 12.1 package builds, so `conda env create` usually cannot resolve it
    on Windows. dlib and face_recognition also need Visual Studio Build Tools
    plus CMake to build from pip. If this script cannot finish, use Docker
    instead (see README > Quick Start > Option B) — that is the supported
    Windows route.

.PARAMETER Check
    Only verify the environment, the weights and the .env file. Changes nothing.

.EXAMPLE
    .\scripts\setup.ps1
    .\scripts\setup.ps1 -Check

.NOTES
    If PowerShell refuses to run this script, allow local scripts for this
    session only:
        Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
#>

[CmdletBinding()]
param(
    [switch]$Check
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# ─── Constants ───────────────────────────────────────────────────────────────
$EnvName     = 'deepfake'
$WeightsUrl  = 'https://drive.google.com/drive/folders/1p3KVR46Gfp_3KVOChD4teS8buLBxTGRy'
$RequiredWeights = @('genconvit_ed_inference.pth', 'genconvit_vae_inference.pth')

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot  = Split-Path -Parent $ScriptDir
$WeightDir = Join-Path $RepoRoot 'Backend\weight'
$EnvYml    = Join-Path $RepoRoot 'Backend\environment.yml'
$ReqTxt    = Join-Path $RepoRoot 'Backend\requirements.txt'
$VenvDir   = Join-Path $RepoRoot '.venv'

$script:Failures = 0

# ─── Output helpers ──────────────────────────────────────────────────────────
function Write-Step { param([string]$Message) Write-Host "`n==> $Message" -ForegroundColor Cyan }
function Write-Ok   { param([string]$Message) Write-Host "    [ ok ] $Message" -ForegroundColor Green }
function Write-Warn { param([string]$Message) Write-Host "    [warn] $Message" -ForegroundColor Yellow }
function Write-Info { param([string]$Message) Write-Host "    $Message" }
function Write-Fail {
    param([string]$Message)
    Write-Host "    [fail] $Message" -ForegroundColor Red
    $script:Failures++
}
function Stop-WithError {
    param([string]$Message)
    Write-Host "`nERROR: $Message`n" -ForegroundColor Red
    exit 1
}

# ─── conda / interpreter discovery ───────────────────────────────────────────
$script:CondaBin = $null

function Find-Conda {
    $cmd = Get-Command conda -ErrorAction SilentlyContinue
    if ($cmd) { $script:CondaBin = $cmd.Source; return $true }

    $candidates = @(
        $env:CONDA_EXE,
        "$env:USERPROFILE\miniconda3\Scripts\conda.exe",
        "$env:USERPROFILE\anaconda3\Scripts\conda.exe",
        "$env:USERPROFILE\miniforge3\Scripts\conda.exe",
        "$env:LOCALAPPDATA\miniconda3\Scripts\conda.exe",
        "C:\ProgramData\miniconda3\Scripts\conda.exe",
        "C:\ProgramData\Anaconda3\Scripts\conda.exe"
    ) | Where-Object { $_ -and (Test-Path $_) }

    if ($candidates) { $script:CondaBin = $candidates[0]; return $true }
    return $false
}

function Test-CondaEnvExists {
    if (-not $script:CondaBin) { return $false }
    $envs = & $script:CondaBin env list 2>$null
    foreach ($line in $envs) {
        if ($line -match "^\s*$([regex]::Escape($EnvName))\s") { return $true }
    }
    return $false
}

function Get-ProjectPython {
    if (Test-CondaEnvExists) {
        $envs = & $script:CondaBin env list 2>$null
        foreach ($line in $envs) {
            if ($line -match "^\s*$([regex]::Escape($EnvName))\s+\*?\s*(.+)$") {
                $candidate = Join-Path $Matches[1].Trim() 'python.exe'
                if (Test-Path $candidate) { return $candidate }
            }
        }
    }
    $venvPy = Join-Path $VenvDir 'Scripts\python.exe'
    if (Test-Path $venvPy) { return $venvPy }
    return $null
}

function Find-Python310 {
    # The py launcher is the most reliable way to get an exact 3.10 on Windows.
    $py = Get-Command py -ErrorAction SilentlyContinue
    if ($py) {
        & py -3.10 --version *> $null
        if ($LASTEXITCODE -eq 0) { return @('py', '-3.10') }
    }
    $python = Get-Command python -ErrorAction SilentlyContinue
    if ($python) {
        $v = & python -c "import sys; print('%d.%d' % sys.version_info[:2])" 2>$null
        if ($v -eq '3.10') { return @('python') }
    }
    return $null
}

# ═══════════════════════════════════════════════════════════════════════════
#   a) Prerequisites
# ═══════════════════════════════════════════════════════════════════════════
function Invoke-PrereqCheck {
    Write-Step 'Step 1/5 - checking prerequisites'

    if (Find-Conda) {
        Write-Ok "conda found: $script:CondaBin ($(& $script:CondaBin --version 2>$null))"
    }
    else {
        Write-Warn 'conda not found - will fall back to Python 3.10 + pip'
        Write-Info 'Miniconda is strongly recommended on Windows (dlib and face_recognition'
        Write-Info 'are painful to build with pip): https://docs.conda.io/projects/miniconda/'

        $py310 = Find-Python310
        if ($py310) {
            Write-Ok "Python 3.10 found: $($py310 -join ' ')"
        }
        elseif ($Check) {
            Write-Fail 'Neither conda nor Python 3.10 is installed.'
            return
        }
        else {
            Stop-WithError @"
Neither conda nor Python 3.10 is installed.
       Install one of:
         - Miniconda (recommended): https://docs.conda.io/projects/miniconda/
         - Python 3.10:             https://www.python.org/downloads/release/python-31011/
       The project needs Python 3.10 exactly - timm 0.6.5 and torch 2.5.1
       are pinned against it.
"@
        }
    }

    if (Get-Command ffmpeg -ErrorAction SilentlyContinue) {
        Write-Ok 'ffmpeg found on PATH'
    }
    else {
        Write-Warn 'ffmpeg not on PATH - the conda env ships its own; a pip-only install'
        Write-Info 'needs it for audio extraction and yt-dlp merging (winget install ffmpeg)'
    }
}

# ═══════════════════════════════════════════════════════════════════════════
#   b) Environment
# ═══════════════════════════════════════════════════════════════════════════
function Initialize-ProjectEnvironment {
    Write-Step 'Step 2/5 - Python environment'

    if (-not (Test-Path $EnvYml)) { Stop-WithError "Missing $EnvYml - is this a complete clone?" }

    if ($script:CondaBin) {
        if (Test-CondaEnvExists) {
            Write-Info "conda env '$EnvName' exists - updating from environment.yml"
            & $script:CondaBin env update --name $EnvName --file $EnvYml --prune
            if ($LASTEXITCODE -ne 0) {
                Stop-WithError "conda env update failed. Try: conda env remove -n $EnvName, then rerun."
            }
            Write-Ok "conda env '$EnvName' updated"
        }
        else {
            Write-Info "Creating conda env '$EnvName' from environment.yml (this takes a while)"
            & $script:CondaBin env create --name $EnvName --file $EnvYml
            if ($LASTEXITCODE -ne 0) {
                Stop-WithError @"
conda env create failed.
       environment.yml pins Linux + CUDA 12.1 builds, which generally do NOT
       resolve on Windows. Use Docker instead - see README > Quick Start >
       Option B. That is the supported Windows route.
"@
            }
            Write-Ok "conda env '$EnvName' created"
        }
        Write-Info "Activate it with: conda activate $EnvName"
    }
    else {
        Write-Info 'No conda - creating a venv at .venv and installing Backend\requirements.txt'
        if (-not (Test-Path $ReqTxt)) { Stop-WithError "Missing $ReqTxt" }

        $py310 = Find-Python310
        if (-not $py310) { Stop-WithError 'Python 3.10 not found.' }

        if (-not (Test-Path $VenvDir)) {
            & $py310[0] @($py310[1..($py310.Length - 1)] + @('-m', 'venv', $VenvDir))
            if ($LASTEXITCODE -ne 0) { Stop-WithError "Failed to create venv at $VenvDir" }
            Write-Ok 'venv created at .venv'
        }
        else {
            Write-Ok 'venv already exists at .venv'
        }

        $venvPy = Join-Path $VenvDir 'Scripts\python.exe'
        & $venvPy -m pip install --upgrade pip | Out-Null
        Write-Info 'Installing requirements (torch wheels are large - be patient)'
        & $venvPy -m pip install -r $ReqTxt
        if ($LASTEXITCODE -ne 0) {
            Write-Warn 'pip install failed. The most likely causes:'
            Write-Info '  - torch==2.5.1+cu121 needs the PyTorch index:'
            Write-Info "      $venvPy -m pip install torch==2.5.1+cu121 torchvision==0.20.1+cu121 ``"
            Write-Info '          --index-url https://download.pytorch.org/whl/cu121'
            Write-Info '  - on a CPU-only machine use the plain CPU build:'
            Write-Info "      $venvPy -m pip install torch==2.5.1 torchvision==0.20.1"
            Write-Info '  - dlib/face_recognition need Visual Studio Build Tools + CMake.'
            Write-Info '    Install Miniconda and rerun, or use Docker instead.'
            Stop-WithError 'Environment setup incomplete - see the hints above.'
        }
        Write-Ok 'requirements installed into .venv'
        Write-Info 'Activate it with: .\.venv\Scripts\Activate.ps1'
    }
}

# ═══════════════════════════════════════════════════════════════════════════
#   c) .env
# ═══════════════════════════════════════════════════════════════════════════
function Initialize-EnvFile {
    Write-Step 'Step 3/5 - .env configuration file'

    $example = Join-Path $RepoRoot '.env.example'
    $target  = Join-Path $RepoRoot '.env'

    if (-not (Test-Path $example)) { Stop-WithError "Missing $example" }

    if (Test-Path $target) {
        Write-Ok '.env already exists - left untouched'
    }
    else {
        Copy-Item -Path $example -Destination $target
        Write-Ok 'Created .env from .env.example'
        Write-Info 'Edit it to add GEMINI_API_KEY if you want watermark detection.'
        Write-Info '.env is gitignored - never commit it.'
    }
}

# ═══════════════════════════════════════════════════════════════════════════
#   d) Weights
# ═══════════════════════════════════════════════════════════════════════════
function Test-Weights {
    $allOk = $true
    foreach ($w in $RequiredWeights) {
        $path = Join-Path $WeightDir $w
        if ((Test-Path $path) -and ((Get-Item $path).Length -gt 0)) {
            $mb = [math]::Round((Get-Item $path).Length / 1MB)
            Write-Ok "$w present ($mb MB)"
        }
        else {
            Write-Fail "$w is MISSING from Backend\weight\"
            $allOk = $false
        }
    }
    if (-not $allOk) { Write-Info "Get them from: $WeightsUrl" }
}

function Get-ModelWeights {
    Write-Step 'Step 4/5 - GenConViT model weights'

    if (-not (Test-Path $WeightDir)) { New-Item -ItemType Directory -Path $WeightDir -Force | Out-Null }

    $missing = @()
    foreach ($w in $RequiredWeights) {
        $path = Join-Path $WeightDir $w
        if ((Test-Path $path) -and ((Get-Item $path).Length -gt 0)) {
            $mb = [math]::Round((Get-Item $path).Length / 1MB)
            Write-Ok "$w already present ($mb MB) - skipping"
        }
        else { $missing += $w }
    }

    if ($missing.Count -eq 0) {
        Write-Ok 'All weights present - nothing to download'
        return
    }
    Write-Info "Missing: $($missing -join ', ')"

    $py = Get-ProjectPython
    $gdownReady = $false
    if ($py) {
        & $py -c 'import gdown' 2>$null
        if ($LASTEXITCODE -eq 0) { $gdownReady = $true }
        else {
            Write-Info 'Installing gdown into the project environment'
            & $py -m pip install --quiet gdown 2>$null | Out-Null
            if ($LASTEXITCODE -eq 0) { $gdownReady = $true }
        }
    }

    if (-not $gdownReady) {
        Write-Warn 'gdown is not available and could not be installed.'
        Write-Info 'Download the weights by hand into Backend\weight\ :'
        Write-Info "  $WeightsUrl"
        Write-Info 'Then rerun: .\scripts\setup.ps1 -Check'
        Write-Fail 'Weights not downloaded (gdown unavailable)'
        return
    }

    Write-Info 'Downloading the weights folder with gdown (~3 GB - this is the slow part)'
    Write-Info "Source: $WeightsUrl"
    Push-Location $WeightDir
    try {
        & $py -m gdown --folder $WeightsUrl --remaining-ok --continue -O .
        $gdownExit = $LASTEXITCODE
    }
    finally { Pop-Location }

    if ($gdownExit -ne 0) {
        Write-Warn 'gdown failed. Google Drive rate-limits large folder downloads.'
        Write-Info 'Download them by hand into Backend\weight\ :'
        Write-Info "  $WeightsUrl"
        Write-Fail 'Weight download failed'
        return
    }

    # gdown --folder may nest the files one directory deep; flatten if so.
    foreach ($w in $RequiredWeights) {
        $target = Join-Path $WeightDir $w
        if (-not (Test-Path $target)) {
            $found = Get-ChildItem -Path $WeightDir -Filter $w -Recurse -File -ErrorAction SilentlyContinue |
                     Select-Object -First 1
            if ($found) {
                Move-Item -Path $found.FullName -Destination $target
                Write-Info "Moved $w up into Backend\weight\"
            }
        }
    }

    Test-Weights
}

# ═══════════════════════════════════════════════════════════════════════════
#   e) Next steps
# ═══════════════════════════════════════════════════════════════════════════
function Show-NextSteps {
    Write-Step 'Step 5/5 - how to run it'

    $activate = if ($script:CondaBin) { "conda activate $EnvName" } else { '.\.venv\Scripts\Activate.ps1' }
    $backend  = Join-Path $RepoRoot 'Backend'

    Write-Host @"

Start the server

    $activate
    cd $backend
    python server.py

  or, equivalently:

    $activate
    cd $backend
    uvicorn server:app --host 0.0.0.0 --port 7860 --workers 1

  Always --workers 1: the GPU model is not multiprocess-safe.
  First start downloads the Wav2Vec2 audio model from HuggingFace (~360 MB)
  and loads ~3 GB of GenConViT weights, so give it a minute.

Test it (in a second terminal)

    curl.exe http://localhost:7860/health
    # or: Invoke-RestMethod http://localhost:7860/health

  Expected:

    {"status":"ok","models_loaded":true,...}

  Interactive API docs: http://localhost:7860/docs

Re-verify this setup at any time

    .\scripts\setup.ps1 -Check

"@
}

# ═══════════════════════════════════════════════════════════════════════════
#   -Check
# ═══════════════════════════════════════════════════════════════════════════
function Invoke-Check {
    Write-Host 'DeepFake Detection - environment check'
    Write-Info "Repo root: $RepoRoot"

    Invoke-PrereqCheck

    Write-Step 'Checking the Python environment'
    if ($script:CondaBin -and (Test-CondaEnvExists)) { Write-Ok "conda env '$EnvName' exists" }
    elseif (Test-Path (Join-Path $VenvDir 'Scripts\python.exe')) { Write-Ok 'venv exists at .venv' }
    else { Write-Fail "No '$EnvName' conda env and no .venv - run .\scripts\setup.ps1" }

    $py = Get-ProjectPython
    if ($py) {
        Write-Info "Interpreter: $py ($(& $py --version 2>&1))"
        foreach ($mod in @('fastapi', 'uvicorn', 'torch', 'timm', 'transformers', 'cv2',
                           'librosa', 'dotenv', 'yt_dlp', 'face_recognition')) {
            & $py -c "import $mod" 2>$null
            if ($LASTEXITCODE -eq 0) { Write-Ok "import $mod" }
            else { Write-Fail "import $mod - not installed in the project environment" }
        }
    }
    else { Write-Warn 'No project interpreter found; skipping import checks' }

    Write-Step 'Checking model weights'
    Test-Weights

    Write-Step 'Checking .env'
    $envPath = Join-Path $RepoRoot '.env'
    if (Test-Path $envPath) {
        Write-Ok ".env exists at $envPath"
        if ($py) {
            $snippet = @"
import sys
sys.path.insert(0, r'$(Join-Path $RepoRoot 'Backend')')
from config import Config
i = Config.env_file_loaded()
print('    [ ok ] config.py read .env (python-dotenv installed: %s, Gemini key set: %s, USE_GEMINI: %s)'
      % (i['dotenv_installed'], i['gemini_key_set'], i['use_gemini']))
Config.validate()
print('    [ ok ] Config.validate() passed')
"@
            $snippet | & $py -
            if ($LASTEXITCODE -ne 0) { Write-Fail 'Backend\config.py could not be imported or validated' }
        }
        else { Write-Warn 'No project interpreter - skipping the config.py import check' }
    }
    else {
        Write-Fail ".env is missing - run .\scripts\setup.ps1 or: Copy-Item .env.example .env"
    }

    Write-Host ''
    if ($script:Failures -eq 0) {
        Write-Host "All checks passed. The project is ready to run.`n" -ForegroundColor Green
        exit 0
    }
    Write-Host "$script:Failures check(s) failed. See the [fail] lines above.`n" -ForegroundColor Red
    exit 1
}

# ═══════════════════════════════════════════════════════════════════════════
#   main
# ═══════════════════════════════════════════════════════════════════════════
if ($Check) {
    Find-Conda | Out-Null
    Invoke-Check
}

Write-Host 'DeepFake Detection - setup'
Write-Info "Repo root: $RepoRoot"

Invoke-PrereqCheck
Initialize-ProjectEnvironment
Initialize-EnvFile
Get-ModelWeights
Show-NextSteps

if ($script:Failures -gt 0) {
    Write-Host "Setup finished with $script:Failures warning(s) - see the [fail] lines above.`n" -ForegroundColor Yellow
    exit 1
}
Write-Host "Setup complete.`n" -ForegroundColor Green

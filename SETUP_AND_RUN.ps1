$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $Root

Write-Host "===============================================" -ForegroundColor Cyan
Write-Host "  STUDIO AI - TAYYOR LOYIHA ISHGA TUSHIRUVCHI  " -ForegroundColor Cyan
Write-Host "===============================================" -ForegroundColor Cyan

function Find-PythonCmd {
    $candidates = @(
        @("py", "-3.12"),
        @("py", "-3.13"),
        @("py", "-3"),
        @("python"),
        @((Join-Path $env:WINDIR "py.exe"), "-3.12"),
        @((Join-Path $env:WINDIR "py.exe"), "-3.13"),
        @((Join-Path $env:LOCALAPPDATA "Programs\Python\Python312\python.exe")),
        @((Join-Path $env:LOCALAPPDATA "Programs\Python\Python313\python.exe")),
        @((Join-Path $env:ProgramFiles "Python312\python.exe")),
        @((Join-Path $env:ProgramFiles "Python313\python.exe")),
        @("C:\Python312\python.exe"),
        @("C:\Python313\python.exe")
    )
    foreach ($cand in $candidates) {
        try {
            $exe = $cand[0]
            if ($exe -match "[\\/]" -and -not (Test-Path -LiteralPath $exe)) {
                continue
            }
            $rest = if ($cand.Length -gt 1) { $cand[1..($cand.Length - 1)] } else { @() }
            $verOut = & $exe @rest --version 2>&1
            if ($LASTEXITCODE -eq 0 -and $verOut -match "Python 3\.1[23]") {
                & $exe @rest -c "import tkinter, venv" 2>$null
                if ($LASTEXITCODE -eq 0) {
                    return ,$cand
                }
            }
        } catch {
        }
    }
    return $null
}

function Install-Python312Auto {
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        Write-Host "Python 3.12 topilmadi, winget orqali avtomatik o'rnatilmoqda..." -ForegroundColor Yellow
        try {
            & winget install -e --id Python.Python.3.12 --accept-source-agreements --accept-package-agreements
        } catch {
            Write-Warning "winget orqali o'rnatish yakunlanmadi: $_"
        }
        $found = Find-PythonCmd
        if ($found) { return ,$found }
    }

    Write-Host "Python 3.12.8 rasmiy o'rnatuvchisi (python.org) yuklab olinmoqda..." -ForegroundColor Yellow
    $pyInstaller = Join-Path ([System.IO.Path]::GetTempPath()) "python-3.12.8-amd64.exe"
    $pyUrl = "https://www.python.org/ftp/python/3.12.8/python-3.12.8-amd64.exe"
    $prevProgress = $ProgressPreference
    $ProgressPreference = "SilentlyContinue"
    try {
        if (Get-Command curl.exe -ErrorAction SilentlyContinue) {
            & curl.exe -fL --retry 2 --connect-timeout 20 -o $pyInstaller $pyUrl
        }
        if (-not (Test-Path -LiteralPath $pyInstaller) -or ((Get-Item -LiteralPath $pyInstaller).Length -lt 10000000)) {
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            $wc = New-Object System.Net.WebClient
            try {
                $wc.DownloadFile($pyUrl, $pyInstaller)
            } finally {
                $wc.Dispose()
            }
        }
        Write-Host "Python 3.12.8 jim rejimda o'rnatilmoqda (Tcl/Tk va pip bilan)..." -ForegroundColor Yellow
        $proc = Start-Process -FilePath $pyInstaller -ArgumentList "/quiet", "InstallAllUsers=0", "PrependPath=1", "Include_tcltk=1", "Include_pip=1", "Include_launcher=1" -Wait -PassThru
        if ($proc.ExitCode -ne 0) {
            throw "Python 3.12.8 o'rnatuvchi xato kodi qaytardi: $($proc.ExitCode)"
        }
    } finally {
        $ProgressPreference = $prevProgress
        Remove-Item -LiteralPath $pyInstaller -Force -ErrorAction SilentlyContinue
    }
    $installedPy = Find-PythonCmd
    if ($installedPy) { return ,$installedPy }
    return $null
}

function Test-VenvReady([string]$PythonExe) {
    if (-not (Test-Path -LiteralPath $PythonExe)) {
        return $false
    }
    try {
        & $PythonExe -c "import wedding_editor, numpy, scipy, cv2, scenedetect, librosa, pydantic, lxml, PIL, imagehash, soundfile, typer, rich, yaml, cryptography, tkinter" 2>$null
        return ($LASTEXITCODE -eq 0)
    } catch {
        return $false
    }
}

function New-StudioAiShortcuts([string]$ProjectRoot, [string]$VenvPython, [string]$VenvPythonW) {
    $launchBat = Join-Path $ProjectRoot "STUDIO_AI_OCHISH.bat"
    $batContent = @"
@echo off
cd /d "%~dp0"
if exist "%~dp0.venv\Scripts\pythonw.exe" (
    start "" "%~dp0.venv\Scripts\pythonw.exe" -m wedding_editor gui
) else if exist "%~dp0.venv\Scripts\python.exe" (
    "%~dp0.venv\Scripts\python.exe" -m wedding_editor gui
) else (
    call "%~dp0SETUP_AND_RUN.bat"
)
"@
    [System.IO.File]::WriteAllText($launchBat, $batContent, (New-Object System.Text.UTF8Encoding($false)))

    $targetExe = if (Test-Path -LiteralPath $VenvPythonW) { $VenvPythonW } else { $VenvPython }
    $iconPath = Join-Path $ProjectRoot "installer\studio_ai.ico"
    $locations = @(
        ([Environment]::GetFolderPath("Desktop")),
        (Join-Path ([Environment]::GetFolderPath("Programs")) "Studio AI")
    )
    $wsh = New-Object -ComObject WScript.Shell
    foreach ($dir in $locations) {
        if (-not $dir) { continue }
        try {
            New-Item -ItemType Directory -Force -Path $dir | Out-Null
            $lnkPath = Join-Path $dir "Studio AI.lnk"
            $shortcut = $wsh.CreateShortcut($lnkPath)
            $shortcut.TargetPath = $targetExe
            $shortcut.Arguments = "-m wedding_editor gui"
            $shortcut.WorkingDirectory = $ProjectRoot
            $shortcut.Description = "Studio AI 1.0 - Karimov Production"
            if (Test-Path -LiteralPath $iconPath) {
                $shortcut.IconLocation = $iconPath
            } else {
                $shortcut.IconLocation = "$targetExe,0"
            }
            $shortcut.Save()
            Write-Host "Yorliq yaratildi: $lnkPath" -ForegroundColor Green
        } catch {
            Write-Warning "Yorliq yaratishda ogohlantirish ($dir): $_"
        }
    }
}

try {
    Write-Host "[1/6] Pinned FFmpeg va FFprobe tekshirilmoqda..." -ForegroundColor Yellow
    & (Join-Path $Root "installer\ensure_ffmpeg.ps1")
    if ($LASTEXITCODE -ne 0) {
        throw "FFmpeg tayyorlash xato bilan tugadi (exit code $LASTEXITCODE)."
    }

    $VenvPy = Join-Path $Root ".venv\Scripts\python.exe"
    $VenvPyW = Join-Path $Root ".venv\Scripts\pythonw.exe"
    $UvExe = Join-Path $Root "tools\uv\uv.exe"

    if (-not (Test-VenvReady $VenvPy)) {
        Write-Host "[2/6] Python 3.12 va kutubxonalar (.venv) tayyorlanmoqda..." -ForegroundColor Yellow
        if (Test-Path -LiteralPath $UvExe) {
            & $UvExe sync --no-dev
            if ($LASTEXITCODE -ne 0) { throw "uv sync xato bilan tugadi." }
        } else {
            if (-not (Test-Path -LiteralPath $VenvPy)) {
                $PyParts = Find-PythonCmd
                if (-not $PyParts) {
                    $PyParts = Install-Python312Auto
                }
                if (-not $PyParts) {
                    throw "Python 3.12 yoki 3.13 topilmadi (yoki Tcl/Tk o'rnatilmagan). https://www.python.org/downloads/windows/ dan Python 3.12 o'rnating."
                }
                $pyExe = $PyParts[0]
                $pyExtra = if ($PyParts.Length -gt 1) { $PyParts[1..($PyParts.Length - 1)] } else { @() }
                & $pyExe @pyExtra -m venv .venv
                if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $VenvPy)) {
                    throw "Virtual muhit (.venv) yaratib bo'lmadi."
                }
            }
            Write-Host "Kerakli Python kutubxonalari o'rnatilmoqda (birinchi marta 1-3 daqiqa davom etishi mumkin)..." -ForegroundColor Yellow
            & $VenvPy -m pip install --upgrade pip
            & $VenvPy -m pip install -e .
            if ($LASTEXITCODE -ne 0) {
                throw "Kutubxonalarni pip orqali o'rnatishda xatolik yuz berdi (internet yoki disk joyini tekshiring)."
            }
        }
        if (-not (Test-VenvReady $VenvPy)) {
            throw ".venv kutubxonalari to'liq o'rnatilmadi. Qayta urinib ko'ring."
        }
    } else {
        Write-Host "[2/6] Python muhiti (.venv) allaqachon tayyor." -ForegroundColor Green
    }

    Write-Host "[3/6] Adobe Premiere Pro paneli (CEP) o'rnatilmoqda..." -ForegroundColor Yellow
    try {
        & (Join-Path $Root "installer\install_cep_panel.ps1")
    } catch {
        Write-Warning "Premiere Pro panelini o'rnatishda ogohlantirish: $_"
    }

    Write-Host "[4/6] Ish stoliga 'Studio AI' yorlig'i yaratilmoqda..." -ForegroundColor Yellow
    New-StudioAiShortcuts -ProjectRoot $Root -VenvPython $VenvPy -VenvPythonW $VenvPyW

    Write-Host "[5/6] Loyiha tekshirilmoqda (studio-ai doctor)..." -ForegroundColor Yellow
    & $VenvPy -m wedding_editor doctor
    if ($LASTEXITCODE -ne 0) {
        throw "Diagnostika (doctor) jiddiy xato aniqladi. Yuqoridagi [X] qatorni tekshiring."
    }

    Write-Host ""
    Write-Host "[6/6] Studio AI desktop oynasi ishga tushirilmoqda..." -ForegroundColor Green
    & $VenvPy -m wedding_editor gui
    if ($LASTEXITCODE -ne 0) {
        throw "Studio AI oynasi xato bilan yopildi (exit code $LASTEXITCODE)."
    }
} catch {
    Write-Host ""
    Write-Host "===============================================" -ForegroundColor Red
    Write-Host "  [XATO] Studio AI ishga tushmadi:" -ForegroundColor Red
    Write-Host "  $_" -ForegroundColor Red
    Write-Host "===============================================" -ForegroundColor Red
    exit 1
}

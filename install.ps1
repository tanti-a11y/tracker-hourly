# Installer Shop Analytics Tracker. Jalankan lewat Install.bat.
# Aman dijalankan ulang untuk update: pengaturan, login Google, dan data CSV tidak ditimpa.
param(
    [string]$InstallDir = "$env:LOCALAPPDATA\ShopAnalyticsTracker",
    [switch]$NoShortcut,
    [switch]$NoAutostart,
    [switch]$NoLaunch
)
$ErrorActionPreference = 'Stop'
$AppName = 'Shop Analytics Tracker'
$Files = 'shop_analytics_app.py', 'shop_analytics_hourly.py', 'app_config.py', 'launcher.py',
         'requirements.txt', 'start_worker.bat', 'uninstall.ps1', 'Uninstall.bat'

function Find-Python {
    $candidates = @()
    $launcher = Get-Command py.exe -ErrorAction SilentlyContinue
    if ($launcher) { $candidates += $launcher.Source }
    $candidates += "$env:LOCALAPPDATA\Programs\Python\Launcher\py.exe"
    $candidates += Get-ChildItem "$env:LOCALAPPDATA\Programs\Python\Python3*\python.exe",
                                 "$env:ProgramFiles\Python3*\python.exe" -ErrorAction SilentlyContinue |
                   ForEach-Object { $_.FullName }
    foreach ($exe in $candidates) {
        if (-not (Test-Path $exe)) { continue }
        try {
            $found = & $exe -c "import sys; print(sys.executable if sys.version_info >= (3, 10) else '')"
            if ($LASTEXITCODE -eq 0 -and $found) { return $found }
        } catch {}
    }
    return $null
}

function Install-WithWinget($id, $label) {
    if (-not (Get-Command winget.exe -ErrorAction SilentlyContinue)) { return $false }
    Write-Host "Memasang $label ..."
    & winget install -e --id $id --accept-package-agreements --accept-source-agreements | Out-Host
    return ($LASTEXITCODE -eq 0)
}

foreach ($f in $Files) {
    if (-not (Test-Path (Join-Path $PSScriptRoot $f))) {
        throw "File $f tidak ada. Extract dulu seluruh isi ZIP, baru jalankan Install.bat."
    }
}

Write-Host "== $AppName =="
Write-Host "[1/5] Cek Python ..."
$python = Find-Python
if (-not $python) {
    Install-WithWinget 'Python.Python.3.12' 'Python 3.12' | Out-Null
    $python = Find-Python
}
if (-not $python) { throw "Python belum terpasang. Pasang dari https://www.python.org/downloads/ lalu ulangi." }

Write-Host "[2/5] Salin aplikasi ke $InstallDir ..."
New-Item -ItemType Directory -Force $InstallDir | Out-Null
$InstallDir = (Resolve-Path $InstallDir).Path

# hentikan panel/worker versi lama supaya file bisa diperbarui
$old = @(Get-CimInstance Win32_Process -Filter "Name like 'python%'" |
         Where-Object { $_.CommandLine -and $_.CommandLine.IndexOf("$InstallDir\", [StringComparison]::OrdinalIgnoreCase) -ge 0 })
$workerWasRunning = [bool]($old | Where-Object { $_.CommandLine -like '*shop_analytics_hourly.py*' })
$old | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

if ($PSScriptRoot -ne $InstallDir) {
    foreach ($f in $Files) { Copy-Item (Join-Path $PSScriptRoot $f) $InstallDir -Force }
    $oauth = Join-Path $PSScriptRoot 'oauth_client.json'
    if (Test-Path $oauth) { Copy-Item $oauth $InstallDir -Force }
    # ada di paket -IncludeLogin; tidak menimpa login/pengaturan yang sudah ada di laptop ini
    foreach ($f in 'authorized_user.json', 'config.json') {
        $source = Join-Path $PSScriptRoot $f
        if ((Test-Path $source) -and -not (Test-Path (Join-Path $InstallDir $f))) { Copy-Item $source $InstallDir }
    }
}
if (-not (Test-Path (Join-Path $InstallDir 'oauth_client.json'))) {
    Write-Warning "oauth_client.json tidak ada. Salin file itu ke $InstallDir supaya bisa kirim ke Google Sheet."
}

Write-Host "[3/5] Pasang komponen Python (perlu internet, beberapa menit) ..."
$venvPython = Join-Path $InstallDir '.venv\Scripts\python.exe'
if (-not (Test-Path $venvPython)) {
    & $python -m venv (Join-Path $InstallDir '.venv')
    if ($LASTEXITCODE -ne 0) { throw "Gagal membuat lingkungan Python." }
}
& $venvPython -m pip install --disable-pip-version-check -q -r (Join-Path $InstallDir 'requirements.txt')
if ($LASTEXITCODE -ne 0) { throw "Gagal memasang komponen. Cek koneksi internet lalu ulangi." }

Write-Host "[4/5] Cek Google Chrome ..."
$chrome = @("$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
            "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
            "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe") | Where-Object { Test-Path $_ }
if (-not $chrome) {
    if (-not (Install-WithWinget 'Google.Chrome' 'Google Chrome')) {
        Write-Warning "Chrome belum terpasang. Pasang dari https://www.google.com/chrome/"
    }
}

Write-Host "[5/5] Shortcut & autostart ..."
$pythonw = Join-Path $InstallDir '.venv\Scripts\pythonw.exe'
if (-not $NoShortcut) {
    $shell = New-Object -ComObject WScript.Shell
    foreach ($folder in [Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('Programs')) {
        $link = $shell.CreateShortcut((Join-Path $folder "$AppName.lnk"))
        $link.TargetPath = $pythonw
        $link.Arguments = '"' + (Join-Path $InstallDir 'launcher.py') + '"'
        $link.WorkingDirectory = $InstallDir
        $link.Save()
    }
}
$vbs = Join-Path ([Environment]::GetFolderPath('Startup')) 'tracker_hourly_worker.vbs'
$bat = Join-Path $InstallDir 'start_worker.bat'
if (-not $NoAutostart) {
    Set-Content $vbs -Encoding Unicode -Value "CreateObject(""WScript.Shell"").Run """"""$bat"""""", 0, False"
}
if ($workerWasRunning) {
    Start-Process $bat -WorkingDirectory $InstallDir -WindowStyle Hidden
    Write-Host "Worker dijalankan lagi."
}

Write-Host ""
Write-Host "Selesai. Buka lewat shortcut '$AppName' di desktop."
if (-not $NoLaunch) { Start-Process $pythonw -ArgumentList ('"' + (Join-Path $InstallDir 'launcher.py') + '"') }

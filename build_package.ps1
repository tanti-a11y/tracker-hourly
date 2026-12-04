# Buat ZIP untuk dibagikan ke laptop lain:  powershell -ExecutionPolicy Bypass -File build_package.ps1
# Hanya file di daftar ini yang ikut. secrets.toml, CSV, dan log TIDAK pernah ikut.
# Login Google (authorized_user.json) & config.json hanya ikut kalau memakai -IncludeLogin.
param(
    [switch]$NoOAuth,       # tanpa oauth_client.json
    [switch]$IncludeLogin   # sertakan login Google & Sheet tujuan laptop ini (penerima tidak perlu atur)
)
$ErrorActionPreference = 'Stop'
if ($NoOAuth -and $IncludeLogin) { throw "-NoOAuth dan -IncludeLogin tidak bisa dipakai bersamaan." }
$files = 'Install.bat', 'install.ps1', 'Uninstall.bat', 'uninstall.ps1', 'CARA PASANG.txt',
         'shop_analytics_app.py', 'shop_analytics_hourly.py', 'app_config.py', 'launcher.py',
         'requirements.txt', 'start_worker.bat'
if (-not $NoOAuth) { $files += 'oauth_client.json' }
if ($IncludeLogin) { $files += 'authorized_user.json', 'config.json' }

$paths = foreach ($f in $files) {
    $p = Join-Path $PSScriptRoot $f
    if (-not (Test-Path -LiteralPath $p)) { throw "File tidak ditemukan: $f" }
    $p
}
if ($IncludeLogin) {  # jangan sampai membagikan login yang sudah mati
    $check = "import sys`nfrom google.oauth2.credentials import Credentials`nfrom google.auth.transport.requests import Request`ntry: Credentials.from_authorized_user_file(sys.argv[1]).refresh(Request())`nexcept Exception as e: sys.exit(str(e))"
    $check | & py - (Join-Path $PSScriptRoot 'authorized_user.json')
    if ($LASTEXITCODE -ne 0) {
        throw "Login Google di laptop ini tidak bisa dipakai. Buka panel > Ganti akun Google > Simpan & tes koneksi, lalu ulangi."
    }
}
$dist = Join-Path $PSScriptRoot 'dist'
New-Item -ItemType Directory -Force $dist | Out-Null
$name = if ($IncludeLogin) { 'ShopAnalyticsTracker-dengan-login.zip' } else { 'ShopAnalyticsTracker.zip' }
$zip = Join-Path $dist $name
Compress-Archive -LiteralPath $paths -DestinationPath $zip -Force
Write-Host "Paket dibuat: $zip"
$files | ForEach-Object { Write-Host "  - $_" }
if ($IncludeLogin) {
    Write-Warning "ZIP berisi LOGIN GOOGLE kamu: siapa pun yang memegangnya bisa membuka, mengubah, dan menghapus isi Google Drive & Sheets akunmu."
} elseif (-not $NoOAuth) {
    Write-Warning "ZIP berisi oauth_client.json (kunci aplikasi Google). Bagikan hanya ke tim sendiri."
}

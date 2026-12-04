# Cabut shortcut & autostart, hentikan aplikasi. Folder aplikasi (data & login) tidak dihapus.
$AppName = 'Shop Analytics Tracker'
$dir = $PSScriptRoot
Get-CimInstance Win32_Process -Filter "Name like 'python%'" |
    Where-Object { $_.CommandLine -and $_.CommandLine.IndexOf("$dir\", [StringComparison]::OrdinalIgnoreCase) -ge 0 } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
$targets = @(
    (Join-Path ([Environment]::GetFolderPath('Desktop')) "$AppName.lnk"),
    (Join-Path ([Environment]::GetFolderPath('Programs')) "$AppName.lnk"),
    (Join-Path ([Environment]::GetFolderPath('Startup')) 'tracker_hourly_worker.vbs')
)
$targets | Where-Object { Test-Path $_ } | ForEach-Object { Remove-Item $_ -Force }
Write-Host "$AppName dicabut."
Write-Host "Data dan login masih ada di: $dir (hapus folder itu kalau sudah tidak diperlukan)."

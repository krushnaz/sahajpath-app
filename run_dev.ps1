# Runs the app on the connected Android phone/emulator against the local backend (port 4000).
# Usage (from sahajpath-app):  .\run_dev.ps1
# Start the backend first:     cd ..\sahajpath-backend; npm run start:dev
$ErrorActionPreference = 'Stop'
$adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
if (-not (Test-Path $adb)) { $adb = 'adb' }

# Phone's 127.0.0.1:4000 -> this PC's port 4000, through the USB cable.
& $adb reverse tcp:4000 tcp:4000 | Out-Null
Write-Host 'USB port forward ready: phone 127.0.0.1:4000 -> PC :4000'

flutter run @args

# Runs the app on the connected Android phone/emulator against the local backend (port 4000).
# Usage (from sahajpath-app):
#   .\run_dev.ps1          USB: phone 127.0.0.1:4000 -> PC :4000 via `adb reverse` (needs the cable / adb link)
#   .\run_dev.ps1 -Wifi    Wi-Fi: app calls http://<PC LAN IP>:4000 directly; survives unplugging USB.
#                          Phone and PC must be on the same Wi-Fi, and Windows Firewall must allow TCP 4000.
# Start the backend first:  cd ..\sahajpath-backend; npm run start:dev
param(
  [switch]$Wifi,
  [string]$HostIp,
  [Parameter(ValueFromRemainingArguments = $true)] [string[]]$FlutterArgs
)
$ErrorActionPreference = 'Stop'
$adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
if (-not (Test-Path $adb)) { $adb = 'adb' }

# A PC-side `adb forward tcp:4000` grabs 127.0.0.1:4000 on this PC and loops back to the phone,
# which makes every API call fail with "Connection closed before full header was received".
# Best-effort: ignore "no devices" / "listener not found" (PS 5.1 treats native stderr as an error).
try { & $adb forward --remove tcp:4000 2>&1 | Out-Null } catch { }

if ($Wifi) {
  if (-not $HostIp) {
    $HostIp = (Get-NetIPConfiguration |
      Where-Object { $_.IPv4DefaultGateway -and $_.NetAdapter.Status -eq 'Up' } |
      Select-Object -First 1).IPv4Address.IPAddress
  }
  if (-not $HostIp) { throw 'Could not detect this PC''s LAN IP. Pass it: .\run_dev.ps1 -Wifi -HostIp 192.168.x.x' }
  $apiBase = "http://${HostIp}:4000/api/v1"
  Write-Host "Wi-Fi mode: app -> $apiBase (set backend PUBLIC_API_BASE_URL to the same value)"
  flutter run "--dart-define=API_BASE_URL=$apiBase" @FlutterArgs
} else {
  & $adb reverse tcp:4000 tcp:4000 | Out-Null
  Write-Host 'USB port forward ready: phone 127.0.0.1:4000 -> PC :4000'
  flutter run @FlutterArgs
}

# Builds the Play Store release bundle (AAB) for com.sahajpathai.app.
#   .\tool\play\build_release.ps1 -ApiBaseUrl https://api.example.com/api/v1
# Optional: -Upload to push it to the internal testing track with the Play API afterwards.
param(
    [Parameter(Mandatory = $true)][string]$ApiBaseUrl,
    [switch]$Upload,
    [string]$Notes = '',
    [string]$Key = $env:PLAY_SERVICE_ACCOUNT_JSON
)
$ErrorActionPreference = 'Stop'
$app = Resolve-Path (Join-Path $PSScriptRoot '..\..')
Set-Location $app

if ($ApiBaseUrl -notmatch '^https://') { throw "ApiBaseUrl must be https:// (got $ApiBaseUrl). A release build cannot use the dev backend." }
if (-not (Test-Path 'android\key.properties')) { throw 'android\key.properties is missing: the build would be signed with the debug key, which Play rejects. See docs/play-store-release.md.' }

# Windows PowerShell 5.1 turns native stderr (Gradle/Flutter warnings) into errors under 'Stop':
# run native tools with 'Continue' and judge them by exit code only.
$ErrorActionPreference = 'Continue'
flutter build appbundle --release --dart-define=API_BASE_URL=$ApiBaseUrl --dart-define=USE_MOCK_DATA=false
if ($LASTEXITCODE -ne 0) { throw 'flutter build failed' }
$aab = 'build\app\outputs\bundle\release\app-release.aab'
Write-Host "Built $aab"

if ($Upload) {
    if (-not $Key) { throw 'Pass -Key <service account json> or set PLAY_SERVICE_ACCOUNT_JSON.' }
    node tool/play/play.mjs upload --key $Key --aab $aab --track internal --notes $(if ($Notes) { $Notes } else { 'Internal test build' })
    if ($LASTEXITCODE -ne 0) { throw 'upload failed' }
}

param(
  [string]$Testers = 'phamminhan.0107@gmail.com',
  [string]$Groups = '',
  [string]$ReleaseNotes = 'FinMan — Bản cập nhật mới',
  [switch]$SkipBuild
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
Set-Location $projectRoot

$env:JAVA_HOME = 'C:\Android\jdk-17'
$env:ANDROID_HOME = 'C:\Android\Sdk'
$env:PATH = "C:\flutter\bin;C:\Android\firebase;$env:PATH"

$appId = '1:822917060497:android:5f97593081fa68c734ac30'
$apkPath = Join-Path $projectRoot 'build\app\outputs\flutter-apk\app-release.apk'

if (-not $SkipBuild -or -not (Test-Path $apkPath)) {
  Write-Host '==> Building Release APK...' -ForegroundColor Cyan
  flutter build apk --release
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

$argsList = @(
  'appdistribution:distribute', $apkPath,
  '--app', $appId,
  '--release-notes', $ReleaseNotes
)
if ($Testers.Trim() -ne '') {
  $argsList += @('--testers', $Testers.Trim())
}
if ($Groups.Trim() -ne '') {
  $argsList += @('--groups', $Groups.Trim())
}

Write-Host '==> Uploading APK to Firebase App Distribution...' -ForegroundColor Green
firebase @argsList
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Write-Host '==> Done! Check your phone (Firebase App Tester / Email).' -ForegroundColor Green

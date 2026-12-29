param()
$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent $PSScriptRoot
$toolchain = Get-Content -Raw (Join-Path $repoRoot "toolchain.json") | ConvertFrom-Json
$reportDirectory = Join-Path $toolchain.cacheRoot "anymouse"

New-Item -ItemType Directory -Path $reportDirectory -Force | Out-Null
$reportPath = Join-Path $reportDirectory "flutter-update.json"
try {
  $manifest = Invoke-RestMethod -Uri $toolchain.flutter.manifestUrl -TimeoutSec 45
  $latest = $manifest.releases | Where-Object {
    $_.channel -eq "stable" -and
    $_.hash -eq $manifest.current_release.stable -and
    ($_.dart_sdk_arch -eq "x64" -or -not $_.dart_sdk_arch)
  } | Select-Object -First 1
  if (-not $latest) { throw "Official stable x64 entry not found." }
  $report = [ordered]@{
    checkedAt = (Get-Date).ToString("o")
    status = "ok"
    projectVersion = $toolchain.flutter.version
    latestStable = $latest.version
    dartVersion = $latest.dart_sdk_version
    updateAvailable = $latest.version -ne $toolchain.flutter.version
    manifest = $toolchain.flutter.manifestUrl
  }
} catch {
  $report = [ordered]@{
    checkedAt = (Get-Date).ToString("o")
    status = "error"
    error = $_.Exception.Message
  }
}
$report | ConvertTo-Json | Set-Content -LiteralPath $reportPath -Encoding UTF8
$report | ConvertTo-Json
if ($report.status -eq "error") { exit 1 }

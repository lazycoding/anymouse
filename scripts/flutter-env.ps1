param([string]$Version)
# Dot-source this file to select the project's pinned SDK in the current shell.
$toolchain = Get-Content -Raw (Join-Path (Split-Path -Parent $PSScriptRoot) "toolchain.json") |
  ConvertFrom-Json
if (-not $Version) { $Version = $toolchain.flutter.version }
if ($Version -notmatch '^\d+\.\d+\.\d+$') {
  throw "Expected a numbered Flutter stable version."
}
$sdkPath = Join-Path $toolchain.sdkRoot "flutter/$Version"
if (-not (Test-Path -LiteralPath (Join-Path $sdkPath "bin/flutter.bat"))) {
  throw "Pinned Flutter SDK is missing. Run scripts/flutter-sdk.ps1 -Action Install."
}
$env:FLUTTER_ROOT = $sdkPath
$env:PUB_CACHE = Join-Path $toolchain.cacheRoot "pub"
$env:TEMP = Join-Path $toolchain.cacheRoot "tmp"
$env:TMP = $env:TEMP
$env:Path = "$(Join-Path $sdkPath 'bin');$env:Path"

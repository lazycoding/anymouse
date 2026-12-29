param(
  [switch]$IncludeFlutter,
  [string]$FlutterVersion
)
$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent $PSScriptRoot

function Invoke-Checked {
  param([string]$Program, [string[]]$Arguments)
  & $Program @Arguments
  if ($LASTEXITCODE -ne 0) {
    throw "$Program failed with exit code $LASTEXITCODE"
  }
}

Push-Location $repoRoot
try {
  if ($IncludeFlutter) {
    . (Join-Path $PSScriptRoot "flutter-env.ps1") -Version $FlutterVersion
    $sdkInfo = & flutter --version --machine
    if ($LASTEXITCODE -ne 0) { throw "Flutter version query failed." }
    $actualVersion = ($sdkInfo | ConvertFrom-Json).frameworkVersion
    $expected = if ($FlutterVersion) { $FlutterVersion } else {
      (Get-Content -Raw (Join-Path $repoRoot "toolchain.json") |
        ConvertFrom-Json).flutter.version
    }
    if ($actualVersion -ne $expected) {
      throw "Flutter version mismatch. Expected $expected; got $actualVersion."
    }
  }
  Invoke-Checked cmake @("--preset", "native")
  Invoke-Checked cmake @("--build", "--preset", "native-debug")
  Invoke-Checked ctest @("--preset", "native-debug")
  if ($IncludeFlutter) {
    if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
      throw "Flutter SDK is not on PATH. Install/configure it, then retry."
    }
    Push-Location (Join-Path $repoRoot "packages/anymouse_platform")
    try {
      Invoke-Checked dart @("format", "--output=none", "--set-exit-if-changed", "lib", "test")
      Invoke-Checked flutter @("pub", "get")
      Invoke-Checked flutter @("analyze")
      Invoke-Checked flutter @("test")
    } finally {
      Pop-Location
    }
    Push-Location (Join-Path $repoRoot "apps/anymouse_desktop")
    try {
      Invoke-Checked dart @("format", "--output=none", "--set-exit-if-changed", "lib", "test")
      Invoke-Checked flutter @("pub", "get")
      Invoke-Checked flutter @("analyze")
      Invoke-Checked flutter @("test")
      Invoke-Checked flutter @("build", "windows", "--debug")
    } finally {
      Pop-Location
    }
  }
} finally {
  Pop-Location
}

param(
  [ValidateSet("Check", "Install")]
  [string]$Action = "Check",
  [string]$Version,
  [string]$SdkRoot,
  [string]$CacheRoot,
  [switch]$SetUserEnvironment
)
$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent $PSScriptRoot
$toolchain = Get-Content -Raw (Join-Path $repoRoot "toolchain.json") | ConvertFrom-Json
if (-not $SdkRoot) { $SdkRoot = $toolchain.sdkRoot }
if (-not $CacheRoot) { $CacheRoot = $toolchain.cacheRoot }

# Check always compares the project pin with the latest official stable.
# Install defaults to the project pin; -Version latest opts into a candidate.
$manifest = Invoke-RestMethod -Uri $toolchain.flutter.manifestUrl
$stable = @($manifest.releases | Where-Object {
  $_.channel -eq "stable" -and
  ($_.dart_sdk_arch -eq "x64" -or -not $_.dart_sdk_arch)
})
$latest = $stable | Where-Object {
  $_.hash -eq $manifest.current_release.stable
} | Select-Object -First 1
if (-not $latest) { throw "Official stable Windows x64 release not found." }
if ($Action -eq "Check") {
  [pscustomobject]@{
    ProjectVersion = $toolchain.flutter.version
    LatestStable = $latest.version
    DartVersion = $latest.dart_sdk_version
    ReleaseDate = $latest.release_date
    UpdateAvailable = $toolchain.flutter.version -ne $latest.version
    Manifest = $toolchain.flutter.manifestUrl
  } | Format-List
  return
}

if (-not $Version) { $Version = $toolchain.flutter.version }
if ($Version -eq "latest") { $Version = $latest.version }
if ($Version -notmatch '^\d+\.\d+\.\d+$') {
  throw "Only a numbered stable release or 'latest' is supported."
}
$release = $stable | Where-Object { $_.version -eq $Version } |
  Select-Object -First 1
if (-not $release -or $release.sha256 -notmatch '^[a-fA-F0-9]{64}$') {
  throw "Stable release or official SHA256 is missing: $Version"
}
if ($Version -eq $toolchain.flutter.version -and
    ($release.hash -ne $toolchain.flutter.revision -or
     $release.sha256 -ne $toolchain.flutter.sha256)) {
  throw "Official release does not match the committed project pin."
}

foreach ($root in @($SdkRoot, $CacheRoot)) {
  if (-not [IO.Path]::IsPathRooted($root) -or
      -not (Test-Path -LiteralPath $root -PathType Container)) {
    throw "SDK/cache parent must be an existing absolute directory: $root"
  }
}
$sdkParent = Join-Path $SdkRoot "flutter"
$sdkPath = Join-Path $sdkParent $Version
$downloadRoot = Join-Path $CacheRoot "downloads/flutter"
$engineCache = Join-Path $CacheRoot "flutter/$Version"
$pubCache = Join-Path $CacheRoot "pub"
$tempRoot = Join-Path $CacheRoot "tmp"
$flutter = Join-Path $sdkPath "bin/flutter.bat"
foreach ($directory in @($sdkParent, $downloadRoot, $pubCache, $tempRoot)) {
  New-Item -ItemType Directory -Path $directory -Force | Out-Null
}

if (-not (Test-Path -LiteralPath $flutter)) {
  # Never extract over an unfamiliar or interrupted installation.
  if (Test-Path -LiteralPath $sdkPath) {
    throw "Installation directory already exists without flutter.bat: $sdkPath"
  }
  $archiveName = [IO.Path]::GetFileName([string]$release.archive)
  $archivePath = Join-Path $downloadRoot $archiveName
  if (-not (Test-Path -LiteralPath $archivePath)) {
    $url = "$($manifest.base_url)/$($release.archive)"
    $partialPath = "$archivePath.$([Guid]::NewGuid().ToString('N')).partial"
    Write-Output "Downloading $url"
    & curl.exe --fail --location --retry 3 --output $partialPath $url
    if ($LASTEXITCODE -ne 0) {
      throw "Flutter SDK download failed. Partial file preserved: $partialPath"
    }
    $downloadHash = (Get-FileHash -LiteralPath $partialPath -Algorithm SHA256).Hash
    if ($downloadHash -ne $release.sha256) {
      throw "SHA256 mismatch. Download preserved: $partialPath"
    }
    Move-Item -LiteralPath $partialPath -Destination $archivePath
  }
  $actualHash = (Get-FileHash -LiteralPath $archivePath -Algorithm SHA256).Hash
  if ($actualHash -ne $release.sha256) {
    throw "SHA256 mismatch. Archive preserved for inspection: $archivePath"
  }
  New-Item -ItemType Directory -Path $sdkPath | Out-Null
  Write-Output "Extracting verified SDK to $sdkPath"
  & tar.exe -xf $archivePath -C $sdkPath --strip-components 1
  if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $flutter)) {
    throw "SDK extraction failed. Partial directory preserved: $sdkPath"
  }
  # Only move the freshly extracted SDK's own cache, never a pre-existing SDK.
  # A junction preserves Flutter's required bin/cache path and puts bytes on D:.
  $bundledCache = Join-Path $sdkPath "bin/cache"
  if (Test-Path -LiteralPath $engineCache) {
    throw "Refusing to overwrite an existing engine cache: $engineCache"
  }
  $cacheParent = Split-Path -Parent $engineCache
  New-Item -ItemType Directory -Path $cacheParent -Force | Out-Null
  if (Test-Path -LiteralPath $bundledCache) {
    $item = Get-Item -LiteralPath $bundledCache
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
      throw "Unexpected link in fresh SDK cache: $bundledCache"
    }
    Move-Item -LiteralPath $bundledCache -Destination $engineCache
  } else {
    New-Item -ItemType Directory -Path $engineCache | Out-Null
  }
  New-Item -ItemType Junction -Path $bundledCache -Target $engineCache |
    Out-Null
}

# Existing directories are accepted only when both the required cache link and
# SDK revision match this version. An interrupted install is never overwritten.
$cachePath = Join-Path $sdkPath "bin/cache"
if (-not (Test-Path -LiteralPath $cachePath)) {
  throw "Installation has no engine cache junction: $sdkPath"
}
$cacheLink = Get-Item -LiteralPath $cachePath
if ($cacheLink.LinkType -ne "Junction" -or
    [IO.Path]::GetFullPath([string]$cacheLink.Target[0]) -ne
    [IO.Path]::GetFullPath($engineCache)) {
  throw "SDK bin/cache must be a junction to $engineCache"
}
$installedRevision = & git -C $sdkPath rev-parse HEAD
if ($LASTEXITCODE -ne 0 -or $installedRevision -ne $release.hash) {
  throw "Installed SDK revision does not match the official release: $sdkPath"
}
$env:FLUTTER_ROOT = $sdkPath
$env:PUB_CACHE = $pubCache
$env:TEMP = $tempRoot
$env:TMP = $tempRoot
$env:Path = "$(Join-Path $sdkPath 'bin');$env:Path"
$versionOutput = & $flutter --version --machine
if ($LASTEXITCODE -ne 0) { throw "Installed SDK version check failed." }
$sdkInfo = $versionOutput | ConvertFrom-Json
if ($sdkInfo.frameworkVersion -ne $Version -or
    $sdkInfo.frameworkRevision -ne $release.hash) {
  throw "Installed Flutter version/revision differs from requested release."
}
if ($SetUserEnvironment) {
  [Environment]::SetEnvironmentVariable("FLUTTER_ROOT", $sdkPath, "User")
  [Environment]::SetEnvironmentVariable("PUB_CACHE", $pubCache, "User")
  $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
  $entries = @($userPath -split ";" | Where-Object { $_ })
  foreach ($entry in @((Join-Path $sdkPath "bin"), (Join-Path $pubCache "bin"))) {
    $entries = @($entry) + @($entries | Where-Object { $_ -ne $entry })
  }
  [Environment]::SetEnvironmentVariable("Path", ($entries -join ";"), "User")
}
$sdkInfo | Select-Object frameworkVersion, channel, dartSdkVersion |
  Format-List
Write-Output "SDK: $sdkPath"
Write-Output "Engine cache: $engineCache"
Write-Output "Pub cache: $pubCache"

# Rogue Mind release build (adapted from game-classic/tool/build_release.ps1).
# Always --release. Mode test by default. Live needs -Mode live AND env ADS_MODE=live AND env ALLOW_LIVE=YES.
# Usage: powershell -ExecutionPolicy Bypass -File tool\build_release.ps1 -Mode test [-Target appbundle|apk|both] [-VersionCode N]
param (
    [ValidateSet("test", "live", "off")]
    [string]$Mode = "test",

    [ValidateSet("apk", "appbundle", "both")]
    [string]$Target = "both",

    [int]$VersionCode = 0,

    [string]$VersionName = "",

    [switch]$SkipBuild = $false,

    [switch]$NoBump = $false
)

$ErrorActionPreference = "Stop"

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "  Rogue Mind Release Build Script" -ForegroundColor Cyan
Write-Host "  Target: $Target | Mode: $Mode" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

# Guard against accidental live ads (rule 1): both environment flags must be set together.
if ($Mode -eq "live") {
    if ($env:ADS_MODE -ne "live" -or $env:ALLOW_LIVE -ne "YES") {
        Write-Error "CRITICAL REJECTION: Mode 'live' requires env ADS_MODE=live AND ALLOW_LIVE=YES. Aborting build."
        exit 1
    }
    # The live ids live OUTSIDE the repo (the source guard below forbids the live publisher id inside it).
    $liveFile = Join-Path $env:USERPROFILE "keys\ads_live.local.json"
    if (-not (Test-Path $liveFile)) {
        Write-Error "CRITICAL REJECTION: $liveFile is missing. Aborting build."
        exit 1
    }
    $liveIds = Get-Content $liveFile -Raw | ConvertFrom-Json
    foreach ($k in "LIVE_APP_ID","LIVE_BANNER_ID","LIVE_INTERSTITIAL_ID","LIVE_REWARDED_ID","LIVE_REWARDED_INTERSTITIAL_ID") {
        if (-not $liveIds.$k) { Write-Error "CRITICAL REJECTION: $k missing in ads_live.local.json."; exit 1 }
    }
    $env:ORG_GRADLE_PROJECT_ADMOB_APP_ID = $liveIds.LIVE_APP_ID
}

$repoRoot = (Resolve-Path "$PSScriptRoot/..").Path
Set-Location $repoRoot
if (-not (Test-Path $env:JAVA_HOME) -and (Test-Path "C:\Program Files\Android\Android Studio\jbr")) {
    $env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"
    $env:PATH = "$env:JAVA_HOME\bin;$env:PATH"
}

# --- Source guard (D31): the live publisher id may appear only in the two guard files. ---
$guard = Get-Content (Join-Path $repoRoot "tool/ads_guard.json") -Raw | ConvertFrom-Json
$livePub = $guard.livePublisherId
$allowed = @("tool/verify_apk_ads.py", "tool/ads_guard.json")
$skip = '\\(\.git|\.dart_tool|build|\.gradle|\.idea|\.kotlin)\\'
$hits = Get-ChildItem -Path $repoRoot -Recurse -File -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -notmatch $skip -and $_.Length -lt 20MB } |
    Select-String -Pattern $livePub -SimpleMatch -List -ErrorAction SilentlyContinue |
    ForEach-Object { $_.Path.Substring($repoRoot.Length + 1).Replace('\', '/') } |
    Where-Object { $allowed -notcontains $_ }
if ($hits) {
    Write-Error "SOURCE GUARD FAILED: live publisher id found in: $($hits -join ', ')"
    exit 1
}
Write-Host "Source guard: live publisher id only in allowed files." -ForegroundColor Green

# --- Version (rule 11): tool/version.txt holds the last delivered versionCode. ---
$versionFile = Join-Path $repoRoot "tool/version.txt"
if ($VersionCode -le 0) {
    $last = [int](Get-Content $versionFile -Raw).Trim()
    $VersionCode = if ($NoBump) { $last } else { $last + 1 }
}
if ($VersionName -eq "") {
    $line = (Select-String -Path (Join-Path $repoRoot "pubspec.yaml") -Pattern '^version:\s*([0-9.]+)').Matches[0].Groups[1].Value
    $VersionName = $line
}
if ($Mode -ne "live") { $VersionName = "$VersionName-test" }
Write-Host "versionCode=$VersionCode versionName=$VersionName" -ForegroundColor Cyan

$targets = if ($Target -eq "both") { @("appbundle", "apk") } else { @($Target) }
$artifacts = @()

if (-not $SkipBuild) {
    # ARB generation and data validation run before every build once they exist (G2).
    if (Test-Path (Join-Path $repoRoot "tool/gen_arb.dart")) {
        & dart run tool/gen_arb.dart
        if ($LASTEXITCODE -ne 0) { Write-Error "gen_arb failed"; exit 1 }
        & flutter gen-l10n
        if ($LASTEXITCODE -ne 0) { Write-Error "flutter gen-l10n failed"; exit 1 }
    }
    if (Test-Path (Join-Path $repoRoot "tool/validate_data.dart")) {
        & dart run tool/validate_data.dart data
        if ($LASTEXITCODE -ne 0) { Write-Error "Data validator failed"; exit 1 }
    }
    # A16/D68: missing ARB key in any language or hard-coded UI text fails the build.
    if (Test-Path (Join-Path $repoRoot "tool/lint_l10n.dart")) {
        & dart run tool/lint_l10n.dart
        if ($LASTEXITCODE -ne 0) { Write-Error "l10n lint failed"; exit 1 }
    }

    $dartDefines = @()
    if ($Mode -eq "live") {
        Write-Host "WARNING: LIVE AD UNITS REQUESTED WITH EXPLICIT CONFIRMATION." -ForegroundColor Yellow
        $dartDefines += "--dart-define=ADS_MODE=live"
        $dartDefines += "--dart-define=ALLOW_LIVE=YES"
        $dartDefines += "--dart-define-from-file=$liveFile"
    } else {
        Write-Host "Building in STRICT TEST/OFF MODE (Live ad units locked out)." -ForegroundColor Green
        $dartDefines += "--dart-define=ADS_MODE=$Mode"
        $dartDefines += "--dart-define=ALLOW_LIVE=NO"
    }

    foreach ($t in $targets) {
        $buildArgs = @("build", $t, "--release", "--build-number=$VersionCode", "--build-name=$VersionName") + $dartDefines
        Write-Host "Executing: flutter $($buildArgs -join ' ')" -ForegroundColor Cyan
        & flutter @buildArgs
        if ($LASTEXITCODE -ne 0) {
            Write-Error "Flutter build failed with code $LASTEXITCODE."
            exit $LASTEXITCODE
        }
    }
}

foreach ($t in $targets) {
    if ($t -eq "apk") {
        $artifacts += Join-Path $repoRoot "build/app/outputs/flutter-apk/app-release.apk"
    } else {
        $artifacts += Join-Path $repoRoot "build/app/outputs/bundle/release/app-release.aab"
    }
}

$verifyScript = Join-Path $repoRoot "tool/verify_apk_ads.py"
foreach ($a in $artifacts) {
    if (-not (Test-Path $a)) {
        Write-Error "Expected build artifact not found at: $a"
        exit 1
    }
    Write-Host "`nVerifying: $a" -ForegroundColor Cyan
    & python $verifyScript $a --mode $Mode
    if ($LASTEXITCODE -ne 0) {
        Write-Error "SECURITY VERIFICATION FAILED! The artifact violated ad safety rules."
        exit 1
    }
}

if (-not $SkipBuild -and -not $NoBump) {
    Set-Content -Path $versionFile -Value "$VersionCode" -NoNewline
}

Write-Host "`n==========================================================" -ForegroundColor Cyan
Write-Host "  BUILD AND VERIFICATION COMPLETED SUCCESSFULLY ($VersionName / $VersionCode)" -ForegroundColor Green
Write-Host "==========================================================" -ForegroundColor Cyan
exit 0


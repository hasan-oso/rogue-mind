# G10e: frame timings of the world map on a real phone: PROFILE build (never release), scripted pinch/pan session of real
# pointer events through the gesture binding, several variants in one run (selected at launch by the route, no rebuild).
# A17: the phone is personal. This script INSTALLS a profile build, so it runs only after the owner has written
# «فحصتُ وأذنت بالتثبيت»; pass -InstallAuthorized to confirm that. It takes no screenshots.
# The phone must be UNLOCKED (the script waits up to 3 minutes). While it runs it sets "stay awake while on USB" and
# restores the previous value at the end; it installs the profile build (an installed release build with another
# signature must be removed first) and force-stops it afterwards.
# Output: build\perf_phone_<variant>.jsonl per variant (one json line per section) and the engine line (Impeller/Skia).
param([switch]$InstallAuthorized, [string]$Device = '', [switch]$SkipBuild, [string]$VariantList = '', [int]$BuildNumber = 0,
      [string[]]$Variants = @('sim=0&layers=tmd', 'sim=0&layers=md', 'sim=0&layers=td', 'sim=0&layers=tm', 'sim=0&shadow=0',
                              'sim=0&backdrop=0', 'sim=1&layers=tmd', 'sim=0&full=1', 'sim=1&full=1'))
if ($VariantList) { $Variants = $VariantList -split ';' }
if (-not $InstallAuthorized) { Write-Host 'Refusing to touch the phone (A17): pass -InstallAuthorized only after the owner wrote: فحصتُ وأذنت بالتثبيت'; exit 2 }
$devs = & adb devices | Select-String -Pattern '\tdevice$'
if (-not $devs) { Write-Host 'No device in adb devices.'; exit 3 }
if (-not $Device) { $Device = ($devs[0].ToString() -split '\s+')[0] }
New-Item -ItemType Directory -Force build | Out-Null
$build = [int]((Get-Content tool\version.txt | Select-Object -First 1).Trim())
$pkg = 'com.zirave.zerooversight'
if (-not $SkipBuild) {
    $bn = if ($BuildNumber -gt 0) { $BuildNumber } else { $build + 100 }
    & flutter build apk --profile "--build-number=$bn" --dart-define=PERF_PROBE=true
    if ($LASTEXITCODE -ne 0) { Write-Host 'profile build failed'; exit 4 }
}
& adb -s $Device install -r build\app\outputs\flutter-apk\app-profile.apk
if ($LASTEXITCODE -ne 0) { Write-Host 'install failed (a release build with another signature may be installed: uninstall it first)'; exit 5 }

$prevStay = (& adb -s $Device shell settings get global stay_on_while_plugged_in).Trim()
& adb -s $Device shell svc power stayon usb
& adb -s $Device shell input keyevent KEYCODE_WAKEUP
Write-Host 'Waiting for the phone to be unlocked (up to 3 minutes)...'
$unlocked = $false
for ($i = 0; $i -lt 90 -and -not $unlocked; $i++) {
    $t = (& adb -s $Device shell dumpsys trust) -join ' '
    if ($t -match 'deviceLocked=0') { $unlocked = $true } else { & adb -s $Device shell input keyevent KEYCODE_WAKEUP; Start-Sleep -Seconds 2 }
}
if (-not $unlocked) { Write-Host 'Phone still locked: unlock it and run again with -SkipBuild.'; & adb -s $Device shell settings put global stay_on_while_plugged_in $prevStay; exit 6 }

$all = @{}
$engine = ''
foreach ($v in $Variants) {
    $name = ($v -replace '[&=]', '_')
    $lc = "build\perf_phone_$name.log"
    & adb -s $Device logcat -c
    & adb -s $Device shell am start -S -W -n "$pkg/.MainActivity" --es route "'/perf?$v'" | Out-Null
    $found = $null
    for ($i = 0; $i -lt 60 -and -not $found; $i++) {
        Start-Sleep -Seconds 2
        & cmd /c "adb -s $Device logcat -d -s flutter:V > $lc" 2>$null
        $found = Select-String -Path $lc -Pattern 'PERF_PROBE_DONE' | Select-Object -Last 1
    }
    if (-not $engine) {
        $hit = Select-String -Path $lc -Pattern 'Impeller|Skia' | Select-Object -First 1
        if ($hit) { $engine = $hit.Line.Trim() }
    }
    if ($found) {
        $lines = Select-String -Path $lc -Pattern 'PERF_PROBE_RESULT (.*)$' | ForEach-Object { $_.Matches[0].Groups[1].Value }
        Set-Content -Path "build\perf_phone_$name.jsonl" -Value $lines -Encoding utf8
        Write-Host "done: $v ($($lines.Count) sections)"
    } else { Write-Host "No result for $v (see $lc)." }
    & adb -s $Device shell am force-stop $pkg
}
Write-Host "ENGINE: $engine"
& adb -s $Device shell settings put global stay_on_while_plugged_in $prevStay

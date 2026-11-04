# G10e: frame timings of the world map on a real phone (profile build, scripted pinch/pan session).
# Needs the owner's word «الهاتف موصول» first (CLAUDE.md rule 7): pass -PhoneConnected to confirm it.
# Output: the PERF_PROBE_RESULT json line, also written to build\perf_phone.json (quote it in docs/PERF.md).
param([switch]$PhoneConnected, [string]$Device = '')
if (-not $PhoneConnected) { Write-Host 'Refusing to touch a real device: pass -PhoneConnected after the owner says the phone is connected.'; exit 2 }
$devs = & adb devices | Select-String -Pattern '\tdevice$'
if (-not $devs) { Write-Host 'No device in adb devices.'; exit 3 }
if (-not $Device) { $Device = ($devs[0].ToString() -split '\s+')[0] }
New-Item -ItemType Directory -Force build | Out-Null
$log = 'build\perf_phone.log'
$p = Start-Process -FilePath 'flutter' -ArgumentList @('run', '--profile', '-d', $Device, '--dart-define=PERF_PROBE=true') -RedirectStandardOutput $log -NoNewWindow -PassThru
$found = $null
for ($i = 0; $i -lt 400 -and -not $found; $i++) {
    Start-Sleep -Seconds 1
    if (Test-Path $log) { $found = Select-String -Path $log -Pattern 'PERF_PROBE_RESULT (.*)$' | Select-Object -Last 1 }
}
if ($found) {
    $json = $found.Matches[0].Groups[1].Value
    Set-Content -Path 'build\perf_phone.json' -Value $json -Encoding utf8
    Write-Host "PERF_PROBE_RESULT $json"
} else { Write-Host 'No result within 400 s (see build\perf_phone.log).' }
if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force }
if (-not $found) { exit 1 }

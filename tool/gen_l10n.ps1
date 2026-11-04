# Regenerates lib/l10n/app_*.arb from data/ui_strings.json + tool/ui_strings_extra.json + tool/strings/*.json,
# then the Dart localizations. A named mutex serializes concurrent callers.
$mutex = New-Object System.Threading.Mutex($false, 'Global\zerooversight_gen_l10n')
[void]$mutex.WaitOne()
$code = 0
try {
    dart run tool/gen_app_name.dart
    if ($LASTEXITCODE -ne 0) { $code = 1 } else {
        dart run tool/gen_arb.dart
        if ($LASTEXITCODE -ne 0) { $code = 1 } else {
            flutter gen-l10n
            if ($LASTEXITCODE -ne 0) { $code = 1 }
        }
    }
} finally {
    $mutex.ReleaseMutex()
}
exit $code

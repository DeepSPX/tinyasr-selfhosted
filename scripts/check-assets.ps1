# TinyASR asset checker
# Verifies that all required web assets and model files exist,
# have plausible sizes, and that model .gz files start with the gzip magic bytes (1f 8b).
# Usage: powershell -ExecutionPolicy Bypass -File scripts/check-assets.ps1

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$fail = 0

function Check-File($rel, $minBytes) {
    $p = Join-Path $root $rel
    if (-not (Test-Path $p)) { Write-Host "[MISS] $rel"; $script:fail++; return }
    $len = (Get-Item $p).Length
    if ($len -lt $minBytes) { Write-Host "[SMALL] $rel ($len bytes < $minBytes)"; $script:fail++ }
    else { Write-Host "[OK  ] $rel ($len bytes)" }
}

Write-Host "== web assets =="
Check-File "web\index.html"              10000
Check-File "web\sw.js"                   100
Check-File "web\tinyasr.wasm"           500000
Check-File "web\tinyasr-relaxed.wasm"  500000
Check-File "web\tinyasr-mt.wasm"       500000
Check-File "web\tinyasr-mt-relaxed.wasm" 500000

Write-Host "== models =="
$models = @(
    @{ f = "zh.tzf.gz";          min = 30000000 },
    @{ f = "en-ru-uk.tzf.gz";    min = 30000000 },
    @{ f = "fr-de.tzf.gz";       min = 30000000 },
    @{ f = "ja.tzf.gz";          min = 30000000 },
    @{ f = "silero_vad.onnx.gz"; min = 1000000 },
    @{ f = "tinylid.bin.gz";     min = 3000000 },
    @{ f = "tinypar.tpar.gz";    min = 500000 }
)
foreach ($m in $models) {
    Check-File "models\$($m.f)" $m.min
    $p = Join-Path $root "models\$($m.f)"
    if (Test-Path $p) {
        $b = [System.IO.File]::ReadAllBytes($p)
        if ($b[0] -eq 0x1f -and $b[1] -eq 0x8b) {
            Write-Host "[OK  ] models\$($m.f) gzip header valid"
        } else {
            Write-Host "[BAD ] models\$($m.f) gzip header invalid (HTML error page?)"
            $script:fail++
        }
    }
}

Write-Host "== manifest =="
$mp = Join-Path $root "models\manifest.json"
if (-not (Test-Path $mp)) { Write-Host "[MISS] models\manifest.json"; $fail++ }
else {
    try {
        $list = Get-Content $mp -Raw | ConvertFrom-Json
        foreach ($e in $list) {
            $gz = Join-Path $root "models\$($e.file).gz"
            $plain = Join-Path $root "models\$($e.file)"
            if ((Test-Path $gz) -or (Test-Path $plain)) { Write-Host "[OK  ] manifest entry $($e.file) has model file" }
            else { Write-Host "[MISS] manifest entry $($e.file) -> no $($e.file).gz in models\"; $script:fail++ }
        }
        Write-Host "[OK  ] manifest.json parsed ($($list.Count) entries)"
    } catch {
        Write-Host "[BAD ] manifest.json invalid: $($_.Exception.Message)"; $fail++
    }
}

if ($fail -eq 0) { Write-Host "All checks passed." ; exit 0 }
else { Write-Host "$fail check(s) failed."; exit 1 }
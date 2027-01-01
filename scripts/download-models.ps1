# TinyASR model downloader (PowerShell)
# Downloads .gz model packs from Hugging Face into ./models (relative to repo root).
# Run from anywhere:  powershell -ExecutionPolicy Bypass -File scripts/download-models.ps1

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$modelsDir = Join-Path $repoRoot "models"
if (-not (Test-Path $modelsDir)) { New-Item -ItemType Directory -Path $modelsDir | Out-Null }

$base = "https://huggingface.co/TelegramMessenger/TinyASR/resolve/main/models"
$files = @(
    "zh.tzf.gz",
    "en-ru-uk.tzf.gz",
    "fr-de.tzf.gz",
    "ja.tzf.gz",
    "silero_vad.onnx.gz",
    "tinylid.bin.gz",
    "tinypar.tpar.gz"
)

foreach ($f in $files) {
    $dest = Join-Path $modelsDir $f
    if (Test-Path $dest) {
        Write-Host "[skip] $f already exists"
        continue
    }
    $url = "$base/$f"
    Write-Host "[get ] $url"
    try {
        Invoke-WebRequest -Uri $url -OutFile $dest -UseBasicParsing
    } catch {
        Write-Host "[fail] $f : $($_.Exception.Message)"
    }
}

# verify gzip magic bytes (1f 8b)
foreach ($f in $files) {
    $dest = Join-Path $modelsDir $f
    if (Test-Path $dest) {
        $bytes = [System.IO.File]::ReadAllBytes($dest)[0..1]
        if ($bytes[0] -eq 0x1f -and $bytes[1] -eq 0x8b) {
            Write-Host "[ok  ] $f gzip header valid"
        } else {
            Write-Host "[warn] $f gzip header invalid (maybe an HTML error page)"
        }
    }
}

Write-Host "Done. Models in: $modelsDir"
# Export the built image to a tar for offline transfer (e.g. to a QNAP NAS).
# Usage: powershell -ExecutionPolicy Bypass -File scripts/export-image.ps1 [-Image tinyasr-selfhosted:latest] [-Out tinyasr-selfhosted.tar]

param(
    [string]$Image = "tinyasr-selfhosted:latest",
    [string]$Out   = "tinyasr-selfhosted.tar"
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$outPath = Join-Path $root $Out

if (-not (Test-Path $Out)) { }  # path computed below anyway
Write-Host "Saving $Image -> $outPath"
docker save -o $outPath $Image
if ($LASTEXITCODE -ne 0) { Write-Host "docker save failed (is the image built? run: docker compose build)"; exit 1 }
$len = (Get-Item $outPath).Length
Write-Host ("Done: {0} ({1:N1} MB)" -f $outPath, ($len / 1MB))
Write-Host "Transfer $outPath to the NAS, then: docker load -i $Out"
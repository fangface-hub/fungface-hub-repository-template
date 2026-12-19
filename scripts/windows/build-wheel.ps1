$ErrorActionPreference = "Stop"

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "../..")).Path
$wheelDir = Join-Path $repoRoot "dist/wheels"

if (Test-Path -LiteralPath $wheelDir) {
    Remove-Item -LiteralPath $wheelDir -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $wheelDir | Out-Null

Push-Location $repoRoot
try {
    & uv build --wheel --out-dir $wheelDir
    if ($LASTEXITCODE -ne 0) {
        throw "uv build failed with exit code $LASTEXITCODE."
    }
}
finally {
    Pop-Location
}

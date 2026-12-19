param(
    [string]$DownloadRoot = (Join-Path $PSScriptRoot "../../downloads/msix"),
    [string]$Python = "py"
)

$ErrorActionPreference = "Stop"
if (-not $IsWindows) {
    throw "MSIX packaging resources can only be installed on Windows."
}

. (Join-Path $PSScriptRoot "msix-python.ps1")
# Reuse the shared MSIX Python check before creating the offline environment.
$pythonArguments = @(Get-MsixPythonArguments $Python)
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "../..")).Path
$wheelDir = Join-Path $DownloadRoot "wheels"
$dependsZip = Join-Path $DownloadRoot "depends22_x64.zip"
if (-not (Test-Path -LiteralPath $wheelDir -PathType Container) -or
    -not (Test-Path -LiteralPath $dependsZip -PathType Leaf)) {
    throw "MSIX wheels or Dependency Walker archive missing. Run download-packaging-tools.ps1 online first."
}

$venv = Join-Path $repoRoot ".venv-msix"
& $Python @pythonArguments -m venv $venv
if ($LASTEXITCODE -ne 0) {
    throw "Creating MSIX virtual environment failed with exit code $LASTEXITCODE."
}
$venvPython = Join-Path $venv "Scripts/python.exe"
& $venvPython -m pip install --no-index --find-links $wheelDir --upgrade --force-reinstall `
    "nuitka==4.4.4" "zstandard==0.26.0" "pefile==2024.8.26" "sample-app-template"
if ($LASTEXITCODE -ne 0) {
    throw "Offline Python package installation failed with exit code $LASTEXITCODE."
}

$cacheRoot = & $venvPython -c "from nuitka.utils.Download import getDownloadCacheDir; print(getDownloadCacheDir())"
if ($LASTEXITCODE -ne 0) {
    throw "Could not locate Nuitka download cache."
}
$dependsDir = Join-Path $cacheRoot "depends/x86_64"
New-Item -ItemType Directory -Force -Path $dependsDir | Out-Null
Copy-Item -LiteralPath $dependsZip -Destination (Join-Path $dependsDir "depends22_x64.zip") -Force
Write-Host "Offline MSIX Python environment installed at: $venv"

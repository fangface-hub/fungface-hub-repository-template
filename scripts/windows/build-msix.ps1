$ErrorActionPreference = "Stop"

if (-not $IsWindows) {
    throw "MSIX packaging can only be built on Windows."
}

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "../..")).Path
$distRoot = Join-Path $repoRoot "dist"
$workRoot = Join-Path $distRoot "msix-work"
$nuitkaRoot = Join-Path $workRoot "nuitka"
$stageRoot = Join-Path $workRoot "package"
$msixPath = Join-Path $distRoot "SampleApp_0.1.0.0_x64.msix"
$venvPython = Join-Path $repoRoot ".venv-msix/Scripts/python.exe"
if (-not (Test-Path -LiteralPath $venvPython -PathType Leaf)) {
    throw "MSIX Python environment not found. Run install-nuitka.ps1 first."
}
& $venvPython -c "import sys, sysconfig; sys.exit(0 if sys.implementation.name == 'cpython' and sys.version_info[:2] == (3, 13) and sysconfig.get_platform() == 'win-amd64' else 1)"
if ($LASTEXITCODE -ne 0) {
    throw "MSIX Python environment must use 64-bit Python 3.13. Run install-nuitka.ps1 again."
}
$cacheRoot = & $venvPython -c "from nuitka.utils.Download import getDownloadCacheDir; print(getDownloadCacheDir())"
if ($LASTEXITCODE -ne 0) {
    throw "Nuitka is not installed. Run install-nuitka.ps1 first."
}
$dependsDir = Join-Path $cacheRoot "depends/x86_64"
if (-not (Test-Path (Join-Path $dependsDir "depends22_x64.zip") -PathType Leaf) -and
    -not (Test-Path (Join-Path $dependsDir "depends.exe") -PathType Leaf)) {
    throw "Dependency Walker is missing from the Nuitka cache. Run install-nuitka.ps1 first."
}

New-Item -ItemType Directory -Force -Path $distRoot | Out-Null
Remove-Item $workRoot -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $nuitkaRoot, $stageRoot | Out-Null

Push-Location $repoRoot
$previousPythonPath = $env:PYTHONPATH
try {
    $env:PYTHONPATH = "$(Join-Path $repoRoot 'src');$previousPythonPath"
    & $venvPython -m nuitka `
        --onefile `
        --msvc=latest `
        --disable-ccache `
        --output-dir="$nuitkaRoot" `
        --output-filename=SampleApp.exe `
        (Join-Path $repoRoot "src/sample_app_template/__main__.py")
    if ($LASTEXITCODE -ne 0) {
        throw "Nuitka failed with exit code $LASTEXITCODE."
    }
}
finally {
    $env:PYTHONPATH = $previousPythonPath
    Pop-Location
}

Copy-Item (Join-Path $nuitkaRoot "SampleApp.exe") $stageRoot
Copy-Item (Join-Path $repoRoot "packaging/msix/AppxManifest.xml") $stageRoot
$assetsRoot = Join-Path $stageRoot "Assets"
New-Item -ItemType Directory -Force -Path $assetsRoot | Out-Null

Add-Type -AssemblyName System.Drawing
foreach ($asset in @(
    @{ Name = "StoreLogo.png"; Size = 50 },
    @{ Name = "Square44x44Logo.png"; Size = 44 },
    @{ Name = "Square150x150Logo.png"; Size = 150 },
    @{ Name = "Wide310x150Logo.png"; Width = 310; Height = 150 }
)) {
    $width = if ($asset.Width) { $asset.Width } else { $asset.Size }
    $height = if ($asset.Height) { $asset.Height } else { $asset.Size }
    $bitmap = [System.Drawing.Bitmap]::new($width, $height)
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    try {
        $graphics.Clear([System.Drawing.Color]::FromArgb(0, 120, 212))
        $bitmap.Save(
            (Join-Path $assetsRoot $asset.Name),
            [System.Drawing.Imaging.ImageFormat]::Png
        )
    }
    finally {
        $graphics.Dispose()
        $bitmap.Dispose()
    }
}

$makeAppx = Get-ChildItem `
    -Path (Join-Path ${env:ProgramFiles(x86)} "Windows Kits\10\bin") `
    -Filter makeappx.exe -Recurse |
    Sort-Object FullName -Descending |
    Select-Object -First 1
if (-not $makeAppx) {
    throw "makeappx.exe not found. Run install-packaging-tools.ps1 first."
}

& $makeAppx.FullName pack /d $stageRoot /p $msixPath /o
if ($LASTEXITCODE -ne 0) {
    throw "makeappx failed with exit code $LASTEXITCODE."
}

Write-Host "Created unsigned package: $msixPath"

$ErrorActionPreference = "Stop"
$sourceRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) "version-bump-test-$([guid]::NewGuid())"
$tempScripts = Join-Path $tempRoot "scripts/windows"
$tempVersion = Join-Path $tempRoot "src/sample_app_template/__init__.py"
$tempManifest = Join-Path $tempRoot "packaging/msix/AppxManifest.xml"
$tempBuild = Join-Path $tempScripts "build-msix.ps1"
$tempWorkflow = Join-Path $tempRoot ".github/workflows/windows-msix.yml"

function Assert-Version {
    param([string]$Expected)

    if ((Get-Content -LiteralPath $tempVersion -Raw) -notmatch "__version__ = `"$Expected`"") {
        throw "Expected application version $Expected."
    }
    if ((Get-Content -LiteralPath $tempManifest -Raw) -notmatch "Version=`"$Expected\.0`"") {
        throw "Expected MSIX manifest version $Expected.0."
    }
    if ((Get-Content -LiteralPath $tempBuild -Raw) -notmatch "SampleApp_$Expected\.0_x64\.msix") {
        throw "Expected MSIX output filename for version $Expected."
    }
    if ((Get-Content -LiteralPath $tempWorkflow -Raw) -notmatch "-MsixPath `"dist/SampleApp_$Expected\.0_x64\.msix`"") {
        throw "Expected MSIX workflow filename for version $Expected."
    }
}

try {
    New-Item -ItemType Directory -Force -Path `
        (Split-Path $tempVersion), `
        (Split-Path $tempManifest), `
        (Split-Path $tempWorkflow), `
        $tempScripts | Out-Null
    Copy-Item (Join-Path $sourceRoot "src/sample_app_template/__init__.py") $tempVersion
    Copy-Item (Join-Path $sourceRoot "packaging/msix/AppxManifest.xml") $tempManifest
    Copy-Item (Join-Path $sourceRoot "scripts/windows/build-msix.ps1") $tempBuild
    Copy-Item (Join-Path $sourceRoot ".github/workflows/windows-msix.yml") $tempWorkflow
    Copy-Item (Join-Path $sourceRoot "scripts/windows/bump-version.ps1") $tempScripts
    Copy-Item (Join-Path $sourceRoot "scripts/windows/bump_*.ps1") $tempScripts

    & (Join-Path $tempScripts "bump_patch.ps1")
    Assert-Version "0.1.1"
    & (Join-Path $tempScripts "bump_minor.ps1")
    Assert-Version "0.2.0"
    & (Join-Path $tempScripts "bump_major.ps1")
    Assert-Version "1.0.0"

    $versionBeforeFailure = Get-Content -LiteralPath $tempVersion -Raw
    $buildBeforeFailure = Get-Content -LiteralPath $tempBuild -Raw
    $workflowBeforeFailure = Get-Content -LiteralPath $tempWorkflow -Raw
    $manifest = Get-Content -LiteralPath $tempManifest -Raw
    $manifest.Replace('Version="1.0.0.0"', 'Version="9.9.9.0"') |
        Set-Content -LiteralPath $tempManifest -NoNewline -Encoding utf8
    $failed = $false
    try {
        & (Join-Path $tempScripts "bump_patch.ps1")
    }
    catch {
        $failed = $true
    }
    if (-not $failed) {
        throw "Version bump should fail when the MSIX manifest version does not match."
    }
    if ((Get-Content -LiteralPath $tempVersion -Raw) -ne $versionBeforeFailure -or
        (Get-Content -LiteralPath $tempBuild -Raw) -ne $buildBeforeFailure -or
        (Get-Content -LiteralPath $tempWorkflow -Raw) -ne $workflowBeforeFailure) {
        throw "Version bump changed files despite validation failure."
    }
}
finally {
    Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host "Version bump scripts passed."

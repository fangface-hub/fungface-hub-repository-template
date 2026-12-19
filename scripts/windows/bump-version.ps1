param(
    [Parameter(Mandatory)]
    [ValidateSet("Major", "Minor", "Patch")]
    [string]$Part
)

$ErrorActionPreference = "Stop"
$root = (Resolve-Path (Join-Path $PSScriptRoot "../..")).Path
$projectPath = Join-Path $root "pyproject.toml"
$manifestPath = Join-Path $root "packaging/msix/AppxManifest.xml"
$buildPath = Join-Path $root "scripts/windows/build-msix.ps1"
$workflowPath = Join-Path $root ".github/workflows/windows-msix.yml"
$projectContent = Get-Content -LiteralPath $projectPath -Raw -Encoding UTF8
$manifestContent = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8
$buildContent = Get-Content -LiteralPath $buildPath -Raw -Encoding UTF8
$workflowContent = Get-Content -LiteralPath $workflowPath -Raw -Encoding UTF8

$versionMatch = [regex]::Match(
    $projectContent,
    '(?m)^version\s*=\s*"(?<major>\d+)\.(?<minor>\d+)\.(?<patch>\d+)"\s*$'
)
if (-not $versionMatch.Success) {
    throw "Cannot read project version from $projectPath."
}

$major = [int]$versionMatch.Groups["major"].Value
$minor = [int]$versionMatch.Groups["minor"].Value
$patch = [int]$versionMatch.Groups["patch"].Value
switch ($Part) {
    "Major" {
        $major++
        $minor = 0
        $patch = 0
    }
    "Minor" {
        $minor++
        $patch = 0
    }
    "Patch" {
        $patch++
    }
}

$oldVersion = "$($versionMatch.Groups['major'].Value).$($versionMatch.Groups['minor'].Value).$($versionMatch.Groups['patch'].Value)"
$newVersion = "$major.$minor.$patch"
$oldMsixVersion = "$oldVersion.0"
$newMsixVersion = "$newVersion.0"

function Replace-ExactlyOnce {
    param(
        [string]$Content,
        [string]$Pattern,
        [string]$Replacement,
        [string]$Path
    )

    $matches = [regex]::Matches($Content, $Pattern)
    if ($matches.Count -ne 1) {
        throw "Expected one version match in $Path, found $($matches.Count). No files were changed."
    }
    return [regex]::Replace($Content, $Pattern, $Replacement)
}

$versionPattern = '(?m)^version\s*=\s*"' + [regex]::Escape($oldVersion) + '"\s*$'
$projectContent = Replace-ExactlyOnce `
    -Content $projectContent `
    -Pattern $versionPattern `
    -Replacement "version = `"$newVersion`"" `
    -Path $projectPath
$manifestPattern = 'Version="' + [regex]::Escape($oldMsixVersion) + '"'
$manifestContent = Replace-ExactlyOnce `
    -Content $manifestContent `
    -Pattern $manifestPattern `
    -Replacement "Version=`"$newMsixVersion`"" `
    -Path $manifestPath
$buildPattern = '(?m)^(\$msixPath\s*=\s*Join-Path \$distRoot )"SampleApp_' + [regex]::Escape($oldMsixVersion) + '_x64\.msix"$'
$buildContent = Replace-ExactlyOnce `
    -Content $buildContent `
    -Pattern $buildPattern `
    -Replacement ('$1"SampleApp_' + $newMsixVersion + '_x64.msix"') `
    -Path $buildPath
$workflowPattern = '-MsixPath "dist/SampleApp_' + [regex]::Escape($oldMsixVersion) + '_x64\.msix"'
$workflowContent = Replace-ExactlyOnce `
    -Content $workflowContent `
    -Pattern $workflowPattern `
    -Replacement ('-MsixPath "dist/SampleApp_' + $newMsixVersion + '_x64.msix"') `
    -Path $workflowPath

$utf8NoBom = [System.Text.UTF8Encoding]::new($false)
[System.IO.File]::WriteAllText($projectPath, $projectContent, $utf8NoBom)
[System.IO.File]::WriteAllText($manifestPath, $manifestContent, $utf8NoBom)
[System.IO.File]::WriteAllText($buildPath, $buildContent, $utf8NoBom)
[System.IO.File]::WriteAllText($workflowPath, $workflowContent, $utf8NoBom)
Write-Host "Bumped $Part version: $oldVersion -> $newVersion"

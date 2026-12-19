$ErrorActionPreference = "Stop"
& (Join-Path $PSScriptRoot "bump-version.ps1") -Part Patch

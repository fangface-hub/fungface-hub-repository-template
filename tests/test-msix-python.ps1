param(
    [Parameter(Mandatory)]
    [string]$Python,
    [switch]$ExpectSupported
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "../scripts/windows/msix-python.ps1")

$accepted = $true
try {
    Get-MsixPythonArguments $Python | Out-Null
}
catch {
    if ($_.Exception.Message -notlike "*MSIX packaging requires*") {
        throw
    }
    $accepted = $false
}
if ($accepted -ne $ExpectSupported.IsPresent) {
    throw "Unexpected MSIX Python compatibility result for $Python."
}
$global:LASTEXITCODE = 0

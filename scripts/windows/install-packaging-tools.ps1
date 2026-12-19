param(
    [string]$DownloadRoot = (Join-Path $PSScriptRoot "../../downloads/msix")
)

$ErrorActionPreference = "Stop"
if (-not $IsWindows) {
    throw "Windows SDK packaging tools can only be installed on Windows."
}

$sdkRoot = Join-Path ${env:ProgramFiles(x86)} "Windows Kits\10\bin"
$toolsPresent = @("makeappx.exe", "signtool.exe") | ForEach-Object {
    Get-ChildItem -Path $sdkRoot -Filter $_ -Recurse -ErrorAction SilentlyContinue |
        Select-Object -First 1
}
if ($toolsPresent.Count -eq 2) {
    Write-Host "MSIX packaging and signing tools are already installed."
    return
}

$installer = Join-Path $DownloadRoot "windows-sdk/winsdksetup.exe"
if (-not (Test-Path -LiteralPath $installer -PathType Leaf)) {
    throw "Windows SDK layout not found at $installer. Run download-packaging-tools.ps1 online first."
}
$installer = (Resolve-Path $installer).Path
$signature = Get-AuthenticodeSignature -FilePath $installer
if ($signature.Status -ne "Valid" -or $signature.SignerCertificate.Subject -notmatch "Microsoft Corporation") {
    throw "Windows SDK installer is not signed by Microsoft."
}

$process = Start-Process -FilePath $installer -ArgumentList @(
    "/quiet", "/norestart", "/ceip", "off",
    "/features", "OptionId.AppxPackagingTools", "OptionId.SigningTools"
) -Wait -PassThru
if ($process.ExitCode -notin @(0, 3010)) {
    throw "Windows SDK installer failed with exit code $($process.ExitCode)."
}
if ($process.ExitCode -eq 3010) {
    Write-Warning "Windows SDK installation requires a restart."
}

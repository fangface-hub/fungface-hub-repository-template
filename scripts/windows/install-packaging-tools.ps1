param(
    [string]$InstallerUrl = "https://go.microsoft.com/fwlink/?linkid=2196241"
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
    exit 0
}

$installer = Join-Path $env:TEMP "winsdksetup.exe"
Write-Host "Downloading Windows SDK installer from $InstallerUrl"
Invoke-WebRequest -Uri $InstallerUrl -OutFile $installer
$signature = Get-AuthenticodeSignature -FilePath $installer
if (
    $signature.Status -ne "Valid" -or
    $signature.SignerCertificate.Subject -notmatch "Microsoft Corporation"
) {
    Remove-Item $installer -Force -ErrorAction SilentlyContinue
    throw "Downloaded Windows SDK installer is not signed by Microsoft."
}

$process = Start-Process -FilePath $installer `
    -ArgumentList @(
        "-quiet",
        "-norestart",
        "-ceip", "off",
        "-features", "OptionId.AppxPackagingTools", "OptionId.SigningTools"
    ) -Wait -PassThru
if ($process.ExitCode -notin @(0, 3010)) {
    throw "Windows SDK installer failed with exit code $($process.ExitCode)."
}

Remove-Item $installer -Force -ErrorAction SilentlyContinue

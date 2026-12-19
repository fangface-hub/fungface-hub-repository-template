param(
    [string]$DownloadRoot = (Join-Path $PSScriptRoot "../../downloads/msix"),
    [string]$InstallerUrl = "https://go.microsoft.com/fwlink/?linkid=2196241",
    [string]$Python = "py"
)

$ErrorActionPreference = "Stop"
if (-not $IsWindows) {
    throw "MSIX packaging resources must be downloaded on Windows."
}

. (Join-Path $PSScriptRoot "msix-python.ps1")
# Select the 64-bit Python 3.14 launcher arguments and verify compatibility.
$pythonArguments = @(Get-MsixPythonArguments $Python)
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "../..")).Path
New-Item -ItemType Directory -Force -Path $DownloadRoot | Out-Null
$DownloadRoot = (Resolve-Path $DownloadRoot).Path
$sdkLayout = Join-Path $DownloadRoot "windows-sdk"
$bootstrapDir = Join-Path $DownloadRoot "sdk-bootstrap"
$wheelDir = Join-Path $DownloadRoot "wheels"
if ((Test-Path -LiteralPath $wheelDir -PathType Container) -and
    (Get-ChildItem -LiteralPath $wheelDir -Force | Select-Object -First 1)) {
    throw "Wheel directory is not empty: $wheelDir. Use an empty directory for a fresh download."
}
New-Item -ItemType Directory -Force -Path $sdkLayout, $bootstrapDir, $wheelDir | Out-Null

$installer = Join-Path $bootstrapDir "winsdksetup.exe"
Invoke-WebRequest -Uri $InstallerUrl -OutFile $installer
$signature = Get-AuthenticodeSignature -FilePath $installer
if ($signature.Status -ne "Valid" -or $signature.SignerCertificate.Subject -notmatch "Microsoft Corporation") {
    throw "Downloaded Windows SDK installer is not signed by Microsoft."
}

$process = Start-Process -FilePath $installer -ArgumentList @(
    "/layout", "`"$sdkLayout`"", "/quiet"
) -Wait -PassThru
if ($process.ExitCode -ne 0) {
    throw "Windows SDK layout download failed with exit code $($process.ExitCode)."
}
if (-not (Test-Path -LiteralPath (Join-Path $sdkLayout "winsdksetup.exe") -PathType Leaf)) {
    throw "Windows SDK layout is incomplete: winsdksetup.exe was not found."
}

Invoke-WebRequest -Uri "https://dependencywalker.com/depends22_x64.zip" `
    -OutFile (Join-Path $DownloadRoot "depends22_x64.zip")

& $Python @pythonArguments -m pip wheel --wheel-dir $wheelDir `
    "nuitka==4.4.4" "zstandard==0.26.0" "pefile==2024.8.26" $repoRoot
if ($LASTEXITCODE -ne 0) {
    throw "Python wheel download/build failed with exit code $LASTEXITCODE."
}
Write-Host "MSIX resources downloaded to: $DownloadRoot"

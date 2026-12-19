param(
    [Parameter(Mandatory = $true)]
    [string]$MsixPath,

    [Parameter(Mandatory = $true)]
    [string]$CertificatePath,

    [string]$CertificatePassword = $env:SIGNING_CERTIFICATE_PASSWORD
)

$ErrorActionPreference = "Stop"

if (-not $IsWindows) {
    throw "MSIX signing can only be performed on Windows."
}
if (-not (Test-Path -LiteralPath $MsixPath -PathType Leaf)) {
    throw "MSIX package not found: $MsixPath"
}
if (-not (Test-Path -LiteralPath $CertificatePath -PathType Leaf)) {
    throw "PFX signing certificate not found: $CertificatePath"
}
if ([string]::IsNullOrWhiteSpace($CertificatePassword)) {
    throw "Set SIGNING_CERTIFICATE_PASSWORD to the PFX password."
}

$signTool = Get-ChildItem `
    -Path (Join-Path ${env:ProgramFiles(x86)} "Windows Kits\10\bin") `
    -Filter signtool.exe -Recurse |
    Where-Object { $_.DirectoryName -match "\\x64$" } |
    Sort-Object FullName -Descending |
    Select-Object -First 1
if (-not $signTool) {
    throw "signtool.exe not found. Run install-packaging-tools.ps1 first."
}

$securePassword = ConvertTo-SecureString $CertificatePassword -AsPlainText -Force
$certificate = Import-PfxCertificate -FilePath $CertificatePath -CertStoreLocation Cert:\CurrentUser\My -Password $securePassword
if (-not $certificate) {
    throw "The PFX did not contain an installable signing certificate."
}

try {
    $manifestPath = (Resolve-Path (Join-Path $PSScriptRoot "../../packaging/msix/AppxManifest.xml")).Path
    [xml]$manifest = Get-Content -LiteralPath $manifestPath -Raw
    $identity = $manifest.SelectSingleNode("/*[local-name()='Package']/*[local-name()='Identity']")
    $publisher = $identity.GetAttribute("Publisher")
    if ($certificate.Subject -cne $publisher) {
        throw "Certificate subject '$($certificate.Subject)' does not match MSIX Publisher '$publisher'."
    }

    & $signTool.FullName sign `
        /sha1 $certificate.Thumbprint `
        /s My `
        /fd SHA256 `
        /tr http://timestamp.digicert.com `
        /td SHA256 `
        $MsixPath
    if ($LASTEXITCODE -ne 0) {
        throw "signtool signing failed with exit code $LASTEXITCODE."
    }

    & $signTool.FullName verify /pa /v $MsixPath
    if ($LASTEXITCODE -ne 0) {
        throw "signtool verification failed with exit code $LASTEXITCODE."
    }
}
finally {
    Remove-Item "Cert:\CurrentUser\My\$($certificate.Thumbprint)" `
        -Force -ErrorAction SilentlyContinue
}

Write-Host "Signed and verified: $MsixPath"

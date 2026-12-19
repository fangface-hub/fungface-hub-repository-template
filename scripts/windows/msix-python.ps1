function Get-MsixPythonArguments {
    param([string]$Python)

    $pythonArguments = @()
    if ($Python -eq "py") {
        $pythonArguments = @("-3.13-64")
    }

    & $Python @pythonArguments -c "import sys, sysconfig; sys.exit(0 if sys.implementation.name == 'cpython' and sys.version_info[:2] == (3, 13) and sysconfig.get_platform() == 'win-amd64' else 1)"
    if ($LASTEXITCODE -ne 0) {
        throw "MSIX packaging requires 64-bit Python 3.13. Specify its executable with -Python."
    }
    return $pythonArguments
}

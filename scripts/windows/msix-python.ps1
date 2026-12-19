# Shared Python compatibility helper for the MSIX packaging scripts.
# - Get-MsixPythonArguments returns the launcher arguments needed for 64-bit
#   CPython 3.14, or throws when the requested interpreter is unsupported.
# - When -Python is "py", the helper selects "-3.14-64".
# - Dot-source this file before calling the function in another script.
function Get-MsixPythonArguments {
    param([string]$Python)

    $pythonArguments = @()
    if ($Python -eq "py") {
        $pythonArguments = @("-3.14-64")
    }

    & $Python @pythonArguments -c "import sys, sysconfig; sys.exit(0 if sys.implementation.name == 'cpython' and sys.version_info[:2] == (3, 14) and sysconfig.get_platform() == 'win-amd64' else 1)"
    if ($LASTEXITCODE -ne 0) {
        throw "MSIX packaging requires 64-bit Python 3.14. Specify its executable with -Python."
    }
    return $pythonArguments
}

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$directory = Join-Path ([System.IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
$originalPath = $env:PATH
[void](New-Item -ItemType Directory -Path $directory)
try {
    $fixture = Join-Path $directory 'adb.cmd'
    @'
@echo off
if not "%~1 %~2 %~3"=="-d shell getprop" exit /b 99
if not "%~5"=="" exit /b 99
if "%ODIN_TEST_TRANSPORT%"=="broken" exit /b 1
if "%~4"=="ro.product.model" (
  echo %ODIN_TEST_MODEL%
  exit /b 0
)
if "%~4"=="ro.build.version.release" (
  echo 13
  exit /b 0
)
if "%~4"=="ro.lineage.version" exit /b 0
exit /b 99
'@ | Set-Content -LiteralPath $fixture -Encoding ascii
    $env:PATH = "$directory;$originalPath"
    $env:ODIN_TEST_MODEL = 'Odin2Portal'
    $env:ODIN_TEST_TRANSPORT = 'ok'
    $script = Join-Path $PSScriptRoot 'odin-preflight.ps1'
    $package = Join-Path $directory 'test package.zip'
    'synthetic input' | Set-Content -LiteralPath $package
    $digest = (Get-FileHash -LiteralPath $package -Algorithm SHA256).Hash

    function Assert-Preflight([int]$Code, [string]$Message, [string[]]$Arguments = @()) {
        $command = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
        $output = & $command -NoProfile -File $script -NonInteractive @Arguments 2>&1
        $actualCode = $LASTEXITCODE
        if ($actualCode -ne $Code -or ($output -join "`n") -notlike "*$Message*") {
            throw "Expected exit $Code and '$Message', got $actualCode. $output"
        }
    }

    Assert-Preflight 2 'Flash non disponibile'
    Assert-Preflight 0 'SHA-256 corrispondente' @('-Package', $package, '-ExpectedSha256', $digest)
    Assert-Preflight 1 'diverso da quello atteso' @('-Package', $package, '-ExpectedSha256', ('0' * 64))
    Assert-Preflight 1 '64 cifre esadecimali' @('-Package', $package)
    Assert-Preflight 1 'Non sovrascrivere' @('-DevelopmentBaseline', '-ExpectedSha256', $digest)
    Assert-Preflight 1 'richiede il pacchetto' @('-DevelopmentBaseline', '-Package', $package)
    $wrongBaseline = Join-Path $directory 'lineage-24.0-20261207-nightly-odin2portal-signed.zip'
    Copy-Item -LiteralPath $package -Destination $wrongBaseline
    Assert-Preflight 1 'diverso da quello atteso' @('-DevelopmentBaseline', '-Package', $wrongBaseline)
    $env:ODIN_TEST_MODEL = 'Odin2'
    Assert-Preflight 1 'non e stato riconosciuto'
    $env:ODIN_TEST_TRANSPORT = 'broken'
    Assert-Preflight 1 'autorizza il debug ADB'
    Write-Output '9 Windows preflight tests passed.'
} finally {
    $env:PATH = $originalPath
    Remove-Item Env:ODIN_TEST_MODEL, Env:ODIN_TEST_TRANSPORT -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $directory -Recurse -Force
}

# The final negative test intentionally leaves the child process exit code at 1.
exit 0

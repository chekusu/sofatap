$ErrorActionPreference = 'Stop'
$exe = Join-Path $PSScriptRoot 'SofaTap.exe'
if (-not (Test-Path -LiteralPath $exe)) { throw 'Keep this script next to SofaTap.exe.' }
$process = Start-Process -FilePath $exe -ArgumentList '--disable-autostart' -Wait -PassThru
if ($process.ExitCode -ne 0) { throw 'Sofatap could not disable startup. Check the existing SofaTap startup entry; it must point to SofaTap.exe.' }
Write-Output 'Sofatap automatic startup is disabled.'

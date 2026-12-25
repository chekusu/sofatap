$ErrorActionPreference = 'Stop'
$exe = Join-Path $PSScriptRoot 'SofaTap.exe'
if (-not (Test-Path -LiteralPath $exe)) { throw 'Keep this script next to SofaTap.exe.' }
# Use the receiver's own startup registration (current user's Run value) and the same preferences.
$process = Start-Process -FilePath $exe -ArgumentList '--enable-autostart' -Wait -PassThru
if ($process.ExitCode -ne 0) { throw 'Sofatap could not configure startup. Check the existing SofaTap startup entry; it must point to SofaTap.exe.' }
Write-Output 'Sofatap will start after you sign in. Keep this folder in its current location.'
Write-Output 'If Windows Startup Apps has disabled Sofatap, enable it there. This script does not override that choice.'

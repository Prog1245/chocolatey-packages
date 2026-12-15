$ErrorActionPreference = 'Stop'

# This package ships the 64-bit ProgDVB build only.
if ((Get-OSArchitectureWidth -Compare 32) -or ($env:ChocolateyForceX86 -eq 'true')) {
  throw 'ProgDVB 7.80.2 is packaged as 64-bit only. Use the 32-bit build from https://www.progdvb.com/download_progdvb.html and a 32-bit package if needed.'
}

$toolsDir  = Split-Path -Parent $MyInvocation.MyCommand.Definition
$installer = Join-Path $toolsDir 'ProgDVB7.80.2.x64.exe'

# The installer is embedded in the package; verify it before running.
$checksum = '12A37F2F2F7829BF107FE1200930FACBA1660D1EB40C338DEDD70535D9CB9A62'
$actual   = (Get-FileHash -Path $installer -Algorithm SHA256).Hash
if ($actual -ne $checksum) {
  throw "Checksum mismatch for '$installer'. Expected $checksum, got $actual. The package may be corrupted."
}

$packageArgs = @{
  packageName    = $env:ChocolateyPackageName
  fileType       = 'exe'
  file           = $installer
  silentArgs     = '/S'
  validExitCodes = @(0)
}

Install-ChocolateyInstallPackage @packageArgs

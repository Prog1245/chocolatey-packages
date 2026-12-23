$ErrorActionPreference = 'Stop'

# This package ships the 64-bit ProgDVB build only.
if ((Get-OSArchitectureWidth -Compare 32) -or ($env:ChocolateyForceX86 -eq 'true')) {
  throw 'ProgDVB 7.80.4 is packaged as 64-bit only. Use the 32-bit build from https://www.progdvb.com/download_progdvb.html and a 32-bit package if needed.'
}

$toolsDir  = Split-Path -Parent $MyInvocation.MyCommand.Definition
$installer = Join-Path $toolsDir 'ProgDVB7.80.4.x64.exe'

# The installer is embedded in the package; verify it before running.
$checksum = 'AB8D13C9BF05F052305C70FEB7D09A953144BAE95C5CB9482D6A72039C58E81E'
$actual   = (Get-FileHash -Path $installer -Algorithm SHA256).Hash
if ($actual -ne $checksum) {
  throw "Checksum mismatch for '$installer'. Expected $checksum, got $actual. The package may be corrupted."
}

$packageArgs = @{
  packageName    = $env:ChocolateyPackageName
  fileType       = 'exe'
  file           = $installer
  silentArgs     = '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP-'
  validExitCodes = @(0)
}

Install-ChocolateyInstallPackage @packageArgs

# --- Remove the legacy ProgTV2/WPF components -------------------------------
# The installer always installs them in silent mode; the package drops the
# files listed in wpfskip.txt (next to this script) to keep the installation
# lean. The uninstaller tolerates the missing files.
$installDir = $null
$uninstallKey = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\ProgDVB'
if (Test-Path -Path $uninstallKey) {
  $installDir = (Get-ItemProperty -Path $uninstallKey -ErrorAction SilentlyContinue).InstallDir
}
if (-not $installDir -or -not (Test-Path -LiteralPath $installDir)) {
  $programFiles = if ($env:ProgramW6432) { $env:ProgramW6432 } else { $env:ProgramFiles }
  $installDir = Join-Path $programFiles 'ProgDVB'
}

$skipFile = Join-Path $toolsDir 'wpfskip.txt'
$wpfFiles = @()
if (Test-Path -LiteralPath $skipFile) {
  $wpfFiles = @(Get-Content -LiteralPath $skipFile | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith('#') -and -not $_.StartsWith(';') })
}
if ($wpfFiles.Count -eq 0) {
  $wpfFiles = @(
    'OpenTK.dll', 'OpenTK.GLControl.dll', 'ProgTV2.exe', 'ProgTV2.exe.config',
    'Xamarin.Forms.Core.dll', 'Xamarin.Forms.Platform.dll', 'Xamarin.Forms.Platform.WPF.dll',
    'Xamarin.Forms.Xaml.dll', 'System.ValueTuple.dll'
  )
}

foreach ($name in $wpfFiles) {
  $path = Join-Path $installDir $name
  if (Test-Path -LiteralPath $path) {
    Remove-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue
  }
}

# Remove the ProgTV shortcut (Start Menu, current user and all users).
$shortcutDirs = @(
  (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\ProgDVB'),
  (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\ProgDVB')
)
foreach ($dir in $shortcutDirs) {
  $lnk = Join-Path $dir 'ProgTV.lnk'
  if (Test-Path -LiteralPath $lnk) {
    Remove-Item -LiteralPath $lnk -Force -ErrorAction SilentlyContinue
  }
}

# Reflect the removed components in Installation.ini (InstallProgTV2=0).
$ini = Join-Path $installDir 'Installation.ini'
if (Test-Path -LiteralPath $ini) {
  if (-not ('ProgDvb.Ini' -as [type])) {
    Add-Type -Namespace ProgDvb -Name Ini -MemberDefinition @'
[DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
public static extern bool WritePrivateProfileString(string lpAppName, string lpKeyName, string lpString, string lpFileName);
'@
  }
  [void][ProgDvb.Ini]::WritePrivateProfileString('Inst', 'InstallProgTV2', '0', $ini)
}

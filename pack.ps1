[CmdletBinding()]
param(
  [string]$OutputPath,
  [string]$Package = 'progdvb',
  [switch]$Push,
  [string]$ApiKey = $env:CHOCO_API_KEY
)

$ErrorActionPreference = 'Stop'

if (-not $OutputPath) { $OutputPath = $PSScriptRoot }
if (-not (Test-Path $OutputPath)) { New-Item -ItemType Directory -Force -Path $OutputPath | Out-Null }

$packageDir = Join-Path $PSScriptRoot $Package
$nuspec     = Join-Path $packageDir "$Package.nuspec"
$pushUrl    = 'https://push.chocolatey.org/'

if (-not (Test-Path $nuspec)) { throw "Nuspec not found: $nuspec" }

[xml]$nuspecXml = Get-Content $nuspec -Raw
$id    = $nuspecXml.package.metadata.id
$ver   = $nuspecXml.package.metadata.version
$nupkg = Join-Path $OutputPath "$id.$ver.nupkg"

# Chocolatey CLI is required: the nuspec uses Chocolatey-specific elements
# (packageSourceUrl) that plain nuget.exe pack rejects.
$chocoCmd = Get-Command choco -ErrorAction SilentlyContinue
if ($chocoCmd) {
  $choco = $chocoCmd.Source
}
else {
  # Not installed: fetch the official `chocolatey` package and run choco.exe
  # straight from it. `pack` and `push` work without an installation.
  $root  = Join-Path $env:TEMP 'chocolatey-pack'
  $choco = Join-Path $root 'choco\tools\chocolateyInstall\choco.exe'
  if (-not (Test-Path $choco)) {
    Write-Host 'choco not found, downloading portable Chocolatey CLI...' -ForegroundColor Yellow
    New-Item -ItemType Directory -Force -Path $root | Out-Null
    $zip = Join-Path $root 'chocolatey.zip'
    Invoke-WebRequest 'https://community.chocolatey.org/api/v2/package/chocolatey' -OutFile $zip -UseBasicParsing
    Expand-Archive -Path $zip -DestinationPath (Join-Path $root 'choco') -Force
    Remove-Item $zip -Force
  }
}

Write-Host 'Packing with choco...' -ForegroundColor Cyan
& $choco pack $nuspec --output-directory $OutputPath
if ($LASTEXITCODE -ne 0) { throw "Pack failed with exit code $LASTEXITCODE" }
if (-not (Test-Path $nupkg)) { throw "Package was not created: $nupkg" }

Write-Host "Created: $nupkg" -ForegroundColor Green

if ($Push) {
  if (-not $ApiKey) { throw 'ApiKey is required to push (use -ApiKey or $env:CHOCO_API_KEY).' }

  & $choco push $nupkg --source $pushUrl --api-key $ApiKey
  if ($LASTEXITCODE -ne 0) { throw "Push failed with exit code $LASTEXITCODE" }

  Write-Host "Pushed $id $ver to $pushUrl" -ForegroundColor Green
}

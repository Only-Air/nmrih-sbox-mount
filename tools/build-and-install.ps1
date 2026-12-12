# Builds the SourceEngine mount (which carries our No More Room in Hell mount) against the
# currently installed s&box, backs up the shipped dll into this mod folder, and installs ours.
#
#   powershell -ExecutionPolicy Bypass -File tools\build-and-install.ps1
#
# Steam puts Facepunch's dll back on every s&box update, so re-run this afterwards.
param(
    [string] $SboxRoot = "",
    [string] $Workspace = ""
)

$ErrorActionPreference = 'Stop'

$modRoot = Split-Path -Parent $PSScriptRoot
if ( -not $Workspace ) { $Workspace = Split-Path -Parent $modRoot }
$project = Join-Path $Workspace 'sbox-mounts\SourceEngine'
$backups = Join-Path $modRoot 'backups'
if ( -not ( Test-Path $project ) ) { throw "SourceEngine project not found at $project" }

if ( -not $SboxRoot )
{
    $steam = ( Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue ).SteamPath
    if ( -not $steam ) { throw "cannot find Steam; pass -SboxRoot" }
    $SboxRoot = Join-Path $steam 'steamapps\common\sbox'
}
$build = Join-Path $SboxRoot 'bin\managed\ProjectBuild.exe'
if ( -not ( Test-Path $build ) ) { throw "s&box not found at $SboxRoot" }

$outDir = Join-Path $project '.bin'
$target = Join-Path $SboxRoot 'mounts\SourceEngine\package.local.source1.dll'
$stamp  = Get-Date -Format 'yyyyMMdd-HHmmss'

function Test-IsOurs( [string] $path )
{
    if ( -not ( Test-Path $path ) ) { return $false }
    $text = [System.Text.Encoding]::ASCII.GetString( [System.IO.File]::ReadAllBytes( $path ) )
    return $text.Contains( 'NmrihShambler' )
}

Write-Host "engine : $SboxRoot"
Write-Host "project: $project"

if ( Test-Path $target )
{
    $kind = 'official'
    if ( Test-IsOurs $target ) { $kind = 'ours' }
    New-Item -ItemType Directory -Force -Path $backups | Out-Null
    $backup = Join-Path $backups ( "package.local.source1." + $stamp + "." + $kind + ".bak" )
    Copy-Item -LiteralPath $target -Destination $backup -Force
    Write-Host ( "backed up current dll (" + $kind + ") -> " + $backup )
}

& $build --project $project --output $outDir
if ( $LASTEXITCODE -ne 0 ) { throw "ProjectBuild failed ($LASTEXITCODE)" }

$built = Join-Path $outDir 'package.local.source1.dll'
if ( -not ( Test-Path $built ) ) { throw "build produced no package.local.source1.dll" }

Copy-Item -LiteralPath $built -Destination $target -Force

$size = ( Get-Item $target ).Length
Write-Host ( "installed: " + $size + " bytes at " + $target )
Write-Host ( "contains NmrihShambler = " + ( Test-IsOurs $target ) )
Write-Host "restart s&box, then the Mounts list should show 'No More Room in Hell'."
Write-Host "revert: tools\restore-official.ps1"

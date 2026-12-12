# Puts Facepunch's own package.local.source1.dll back into the s&box install.
#
#   powershell -ExecutionPolicy Bypass -File tools\restore-official.ps1            # newest official backup
#   powershell -ExecutionPolicy Bypass -File tools\restore-official.ps1 -List      # list backups
#   powershell -ExecutionPolicy Bypass -File tools\restore-official.ps1 -Backup <file name>
param(
    [string] $SboxRoot = "",
    [string] $Workspace = "",
    [string] $Backup = "",
    [switch] $List
)

$ErrorActionPreference = 'Stop'

$modRoot = Split-Path -Parent $PSScriptRoot
if ( -not $Workspace ) { $Workspace = Split-Path -Parent $modRoot }
$backups = Join-Path $modRoot 'backups'

if ( -not $SboxRoot )
{
    $steam = ( Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue ).SteamPath
    if ( -not $steam ) { throw "cannot find Steam; pass -SboxRoot" }
    $SboxRoot = Join-Path $steam 'steamapps\common\sbox'
}
$target = Join-Path $SboxRoot 'mounts\SourceEngine\package.local.source1.dll'

$official = @( Get-ChildItem $backups -File -Filter 'package.local.source1.*.official.bak' -ErrorAction SilentlyContinue |
               Sort-Object LastWriteTime -Descending )
$ours     = @( Get-ChildItem $backups -File -Filter 'package.local.source1.*.ours.bak' -ErrorAction SilentlyContinue |
               Sort-Object LastWriteTime -Descending )

if ( $List )
{
    Write-Host "official backups:"
    $official | ForEach-Object { Write-Host ( "  " + $_.LastWriteTime + "  " + $_.Name ) }
    Write-Host "our backups:"
    $ours | ForEach-Object { Write-Host ( "  " + $_.LastWriteTime + "  " + $_.Name ) }
    return
}

$source = $null
if ( $Backup )
{
    $source = Get-ChildItem $backups -File -Filter $Backup -ErrorAction SilentlyContinue | Select-Object -First 1
}
else
{
    $source = $official | Select-Object -First 1
}
if ( -not $source ) { throw "no official backup found in $backups (pass -Backup, or let Steam verify files)" }

Copy-Item -LiteralPath $source.FullName -Destination $target -Force
Write-Host ( "restored " + $source.Name + " -> " + $target )
Write-Host "restart s&box; the nmrih mount stays gone until you run build-and-install.ps1 again."

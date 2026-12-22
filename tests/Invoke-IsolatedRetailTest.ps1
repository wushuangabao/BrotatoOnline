param(
    [Parameter(Mandatory)][string]$Workspace,
    [Parameter(Mandatory)][string]$EntryPoint,
    [Parameter(Mandatory)][hashtable]$Arguments,
    [Parameter(Mandatory)][string[]]$Packages
)
$ErrorActionPreference = 'Stop'
$work = (Resolve-Path -LiteralPath (Join-Path $Workspace 'work')).ProviderPath
$runtime = Join-Path $work 'NoobsWantToLive-retail/common/Brotato'
# Share the Python retail runner's path and exclusive directory reservation.
$slotFile = Join-Path $work 'retail-test-slot.txt'
$slot = if (Test-Path -LiteralPath $slotFile) { (Get-Content -Raw -LiteralPath $slotFile -Encoding ASCII).Trim() } else { 'loopback' }
if ($slot -cnotmatch '^[a-z0-9_]{8}$') { throw "Invalid retail test slot in $slotFile" }
$stage = Join-Path $work ('migration-retail-' + $slot)
$game = Join-Path $stage 'common/Brotato'
if (Test-Path -LiteralPath $slotFile) {
    & "$PSScriptRoot/Assert-RetailFirewall.ps1" -Program (Join-Path $game 'Brotato.exe')
}
$mods = Join-Path $stage 'workshop/content/1942280/3834592597'
$previousLoopback = $env:BROTATO_ONLINE_LOOPBACK_ONLY
New-Item -ItemType Directory -Path $stage -ErrorAction Stop | Out-Null
try {
    $env:BROTATO_ONLINE_LOOPBACK_ONLY = '1'
    New-Item -ItemType Directory -Path $game,$mods -Force | Out-Null
    foreach ($name in 'Brotato.exe','Brotato.pck','steam_api64.dll','steam_data.json','steam_appid.txt') {
        Copy-Item -LiteralPath (Join-Path $runtime $name) -Destination $game
    }
    foreach ($package in $Packages) {
        Copy-Item -LiteralPath (Join-Path $Workspace "dist/$package") -Destination $mods
    }
    & $EntryPoint @Arguments -Runner $stage
} finally {
    $env:BROTATO_ONLINE_LOOPBACK_ONLY = $previousLoopback
    $target = Get-Item -LiteralPath $stage -Force
    if ($target.FullName -ne $stage -or $target.Parent.FullName -ne $work -or
        $target.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Unexpected test directory: $stage" }
    # Windows may briefly retain the executable mapping after both peers exit.
    for ($attempt = 0; $attempt -lt 20; $attempt++) {
        try {
            Remove-Item -LiteralPath $target.FullName -Recurse -Force -ErrorAction Stop
            break
        } catch [System.UnauthorizedAccessException], [System.IO.IOException] {
            if ($attempt -eq 19) { throw }
            Start-Sleep -Milliseconds 500
        }
    }
}

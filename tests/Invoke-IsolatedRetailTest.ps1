param(
    [Parameter(Mandatory)][string]$Workspace,
    [Parameter(Mandatory)][string]$EntryPoint,
    [Parameter(Mandatory)][hashtable]$Arguments,
    [Parameter(Mandatory)][string[]]$Packages
)
$ErrorActionPreference = 'Stop'
$work = (Resolve-Path -LiteralPath (Join-Path $Workspace 'work')).ProviderPath
$runtime = Join-Path $work 'NoobsWantToLive-retail/common/Brotato'
$stage = Join-Path $work ('retail-test-' + [guid]::NewGuid().ToString('N'))
$game = Join-Path $stage 'common/Brotato'
$mods = Join-Path $stage 'workshop/content/1942280/3834592597'
New-Item -ItemType Directory -Path $stage | Out-Null
try {
    New-Item -ItemType Directory -Path $game,$mods -Force | Out-Null
    foreach ($name in 'Brotato.exe','Brotato.pck','steam_api64.dll','steam_data.json','steam_appid.txt') {
        Copy-Item -LiteralPath (Join-Path $runtime $name) -Destination $game
    }
    foreach ($package in $Packages) {
        Copy-Item -LiteralPath (Join-Path $Workspace "dist/$package") -Destination $mods
    }
    & $EntryPoint @Arguments -Runner $stage
} finally {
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

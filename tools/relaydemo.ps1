<#
.SYNOPSIS
    Runs the relay demo (relaydemo.Stratis, or relaydemo.Enoch with -World Enoch) unattended and draws its signal map.

.DESCRIPTION
    Writes the mission's auto.txt (grid, area, transmitter position), launches "hemtt launch <modset> relaydemo",
    waits for the game to quit by itself, then reads this run's RPT and draws the map with tools\relaydemo-map.py:
    three panels (direct, with relays, gain) over a shaded relief, and prints the coverage numbers.
    auto.txt is deleted and the game's re-save of mission.sqm is undone afterwards.
    Arma is one shared slot: refuses to start while arma3_x64 runs.

.EXAMPLE
    .\tools\relaydemo.ps1
    .\tools\relaydemo.ps1 -CellSize 50 -Radius 2000
    .\tools\relaydemo.ps1 -CellSize 100 -Radius 4000 -X 3000 -Y 5000
    .\tools\relaydemo.ps1 -World Enoch -CellSize 100
#>
param(
    [string] $Modset = 'default',
    [ValidateSet('Stratis', 'Enoch')] [string] $World = 'Stratis',
    [int] $CellSize = 150,
    [int] $Radius = 0,
    [double] $X = -1,
    [double] $Y = -1,
    [int] $TimeoutMinutes = 20
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$missionDir = Join-Path $root ".hemtt\missions\relaydemo.$World"
$launchProfile = @{ Stratis = 'relaydemo'; Enoch = 'relaydemo_enoch' }[$World]
$autoFile = Join-Path $missionDir 'auto.txt'
$sqm = Join-Path $missionDir 'mission.sqm'
$outDir = Join-Path $root '.hemttout\relaydemo'
$rptDir = Join-Path $env:LOCALAPPDATA 'Arma 3'

if (Get-Process arma3_x64 -ErrorAction SilentlyContinue) { throw 'Not starting: Arma 3 is running.' }

$autoArgs = "$CellSize $Radius"
if ($X -ge 0 -and $Y -ge 0) { $autoArgs += " $X $Y" }
Set-Content -Path $autoFile -Value $autoArgs -Encoding ascii
$sqmBackup = [IO.File]::ReadAllBytes($sqm)
$start = Get-Date

try {
    Push-Location $root
    # hemtt writes warnings to stderr; with 'Stop' Windows PowerShell 5.1 would turn them into an error
    $ErrorActionPreference = 'Continue'
    try { & hemtt launch $Modset $launchProfile 2>&1 | ForEach-Object { "$_" } } finally { Pop-Location; $ErrorActionPreference = 'Stop' }

    # hemtt returns once the game started; wait for the game itself
    $deadline = (Get-Date).AddMinutes($TimeoutMinutes)
    do {
        Start-Sleep -Seconds 5
        $game = Get-Process arma3_x64 -ErrorAction SilentlyContinue
        if ($game -and (Get-Date) -gt $deadline) {
            Write-Warning "Game still running after $TimeoutMinutes min - reading the RPT anyway (the game stays open)."
            break
        }
    } while ($game)
}
finally {
    if (Test-Path $autoFile) { Remove-Item $autoFile }
    [IO.File]::WriteAllBytes($sqm, $sqmBackup)
}

$rpt = Get-ChildItem $rptDir -Filter 'arma3_x64_*.rpt' | Where-Object { $_.LastWriteTime -gt $start } |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $rpt) { throw "No RPT written since $start." }
Write-Host "RPT: $($rpt.FullName)"

$errors = Select-String -Path $rpt.FullName -Pattern 'Error in expression' -SimpleMatch
if ($errors) { Write-Warning "$(@($errors).Count) script error(s) in the RPT:"; $errors | Select-Object -First 5 | ForEach-Object { "  $($_.Line)" } }

New-Item -ItemType Directory -Force $outDir | Out-Null
$png = Join-Path $outDir ("relaydemo_{0}_{1}_{2}m.png" -f $World, $start.ToString('yyyyMMdd_HHmmss'), $CellSize)
& python (Join-Path $PSScriptRoot 'relaydemo-map.py') $rpt.FullName $png
exit $LASTEXITCODE

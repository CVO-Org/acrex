<#
.SYNOPSIS
    Screenshots of the coverage map's menu (map > Coverage map) on Stratis, taken from the screen.

.DESCRIPTION
    The game's screenshot command leaves the UI out, so this captures the primary screen instead: it writes the
    mission's menushot.txt, launches "hemtt launch <modset> relaydemo", and captures the screen each time the RPT
    says "[menushot]ready|<name>" (controls, afterRelay, paths). The game has to stay in front and borderless or
    windowed. The pictures go to .hemttout\menushot\. Arma is one shared slot: refuses to start while arma3_x64 runs.

.EXAMPLE
    .\tools\menushot.ps1
#>
param(
    [string] $Modset = 'default',
    [int] $TimeoutMinutes = 10
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing, System.Windows.Forms
$root = Split-Path -Parent $PSScriptRoot
$missionDir = Join-Path $root '.hemtt\missions\relaydemo.Stratis'
$flag = Join-Path $missionDir 'menushot.txt'
$sqm = Join-Path $missionDir 'mission.sqm'
$outDir = Join-Path $root '.hemttout\menushot'
$rptDir = Join-Path $env:LOCALAPPDATA 'Arma 3'

if (Get-Process arma3_x64 -ErrorAction SilentlyContinue) { throw 'Not starting: Arma 3 is running.' }
New-Item -ItemType Directory -Force $outDir | Out-Null
Set-Content -Path $flag -Value 'menu' -Encoding ascii
$sqmBackup = [IO.File]::ReadAllBytes($sqm)
$start = Get-Date

function Save-Screen([string] $name) {
    $bounds = [Windows.Forms.Screen]::PrimaryScreen.Bounds
    $bitmap = New-Object Drawing.Bitmap $bounds.Width, $bounds.Height
    $graphics = [Drawing.Graphics]::FromImage($bitmap)
    $graphics.CopyFromScreen($bounds.Location, [Drawing.Point]::Empty, $bounds.Size)
    $file = Join-Path $outDir "menu_$name.png"
    $bitmap.Save($file, [Drawing.Imaging.ImageFormat]::Png)
    $graphics.Dispose(); $bitmap.Dispose()
    Write-Host "picture: $file"
}

try {
    # hemtt launch may only return when the game has quit: run it on the side and watch the RPT meanwhile
    $hemttLog = Join-Path $outDir 'hemtt.log'
    $hemtt = Start-Process hemtt -ArgumentList 'launch', $Modset, 'relaydemo' -WorkingDirectory $root -NoNewWindow -PassThru `
        -RedirectStandardOutput $hemttLog -RedirectStandardError "$hemttLog.err"
    $waitGame = (Get-Date).AddMinutes(5)
    while (-not (Get-Process arma3_x64 -ErrorAction SilentlyContinue)) {
        if ((Get-Date) -gt $waitGame) { throw "The game did not start within 5 min - see $hemttLog.err" }
        Start-Sleep -Seconds 1
    }

    $deadline = (Get-Date).AddMinutes($TimeoutMinutes)
    $taken = @{}
    $rpt = $null
    do {
        Start-Sleep -Milliseconds 500
        $game = Get-Process arma3_x64 -ErrorAction SilentlyContinue
        if (-not $rpt) {
            $rpt = Get-ChildItem $rptDir -Filter 'arma3_x64_*.rpt' | Where-Object { $_.LastWriteTime -gt $start } |
                Sort-Object LastWriteTime -Descending | Select-Object -First 1
            continue
        }
        $lines = Get-Content $rpt.FullName -Encoding UTF8 | Select-String '\[menushot\](\w+)\|(\w+)'
        foreach ($match in $lines) {
            $kind, $name = $match.Matches[0].Groups[1].Value, $match.Matches[0].Groups[2].Value
            if ($kind -eq 'ready' -and -not $taken[$name]) { Start-Sleep -Milliseconds 500; Save-Screen $name; $taken[$name] = $true }
        }
    } while ($game -and (Get-Date) -lt $deadline)
    if ($game) { Write-Warning "Game still running after $TimeoutMinutes min." }
}
finally {
    if (Test-Path $flag) { Remove-Item $flag }
    [IO.File]::WriteAllBytes($sqm, $sqmBackup)
}
if ($rpt) {
    $errors = Select-String -Path $rpt.FullName -Pattern 'Error in expression' -SimpleMatch
    if ($errors) { Write-Warning "$(@($errors).Count) script error(s) in the RPT." }
}

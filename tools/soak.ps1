param(
    [double]$Hours = 8,
    [int]$Seconds = 0,
    [int]$Loops = 0,
    [int]$AreaLimit = 0,
    [double]$AreaTimeout = 300,
    [double]$Boost = 1,
    [string]$Acts = "",
    [int]$Cow = 1,
    [switch]$Windowed,
    [switch]$Detach,
    [int]$TimeoutSec = 0,
    [string]$LogPath = ""
)
# Campaign soak launcher for diablo2-reborn.
# Default: headless, fixed 60 fps, repeat the necromancer + mercenary campaign
# until 8 wall-clock hours pass, logging to shots\soak_<timestamp>.log.
# The runner only uses test slot 9 and removes its save on exit; player saves
# (slots 0-8) are never opened.
$ErrorActionPreference = "Stop"
$project = "E:\development\diablo2-reborn"
$godot = "E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
if (-not (Test-Path -LiteralPath $godot)) { throw "Godot console exe not found: $godot" }
if ($LogPath -eq "") {
    $dir = Join-Path $project "shots"
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
    $LogPath = Join-Path $dir ("soak_{0}.log" -f (Get-Date -Format "yyyyMMdd_HHmmss"))
}
$outLog = $LogPath
$errLog = $LogPath + ".err"

$argList = @()
if (-not $Windowed) { $argList += "--headless" }
$argList += @("--path", $project, "--fixed-fps", "60", "--", "--scenario=soak")
if ($Hours -gt 0) { $argList += "--hours=$Hours" }
if ($Seconds -gt 0) { $argList += "--seconds=$Seconds" }
if ($Loops -gt 0) { $argList += "--loops=$Loops" }
if ($AreaLimit -gt 0) { $argList += "--area-limit=$AreaLimit" }
if ($AreaTimeout -gt 0) { $argList += "--area-timeout=$AreaTimeout" }
if ($Boost -gt 1) { $argList += "--boost=$Boost" }
if ($Acts -ne "") { $argList += "--acts=$Acts" }
$argList += "--cow=$Cow"
$argString = ($argList | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }) -join ' '

$p = Start-Process -FilePath $godot -ArgumentList $argString -PassThru -WindowStyle Hidden -RedirectStandardOutput $outLog -RedirectStandardError $errLog -ErrorAction Stop
"SOAK_PID $($p.Id)"
"SOAK_LOG $outLog"
if ($Detach) {
    "SOAK_DETACHED hours=$Hours seconds=$Seconds loops=$Loops areaLimit=$AreaLimit acts=$Acts"
    return
}
if ($TimeoutSec -gt 0) {
    $exited = $p.WaitForExit($TimeoutSec * 1000)
    if (-not $exited) {
        try { $p.Kill($true) } catch { try { Stop-Process -Id $p.Id -Force } catch {} }
        "TIMEOUT after $TimeoutSec s - killed process $($p.Id)"
        exit 124
    }
} else {
    $p.WaitForExit()
}
"EXIT $($p.ExitCode)"
exit $p.ExitCode

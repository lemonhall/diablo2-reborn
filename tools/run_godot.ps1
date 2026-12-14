param(
    [string]$GodotArgs = "",
    [int]$TimeoutSec = 120,
    [string]$LogPath = "E:\development\diablo2-reborn\shots\run.log",
    [switch]$Headless
)
# Runs the Godot console exe with a hard timeout so a broken script can never leave a window/process hanging.
$godot = "E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
$argList = @()
if ($Headless) { $argList += "--headless" }
$argList += "--path"
$argList += "E:\development\diablo2-reborn"
if ($GodotArgs -ne "") { $argList += ($GodotArgs -split ' ') }
$argString = ($argList | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }) -join ' '
$outLog = $LogPath
$errLog = $LogPath + ".err"
if (Test-Path $outLog) { Remove-Item $outLog -Force }
if (Test-Path $errLog) { Remove-Item $errLog -Force }
$p = Start-Process -FilePath $godot -ArgumentList $argString -PassThru -RedirectStandardOutput $outLog -RedirectStandardError $errLog -WindowStyle Hidden -ErrorAction Stop
$exited = $p.WaitForExit($TimeoutSec * 1000)
if (-not $exited) {
    try { $p.Kill($true) } catch { try { Stop-Process -Id $p.Id -Force } catch {} }
    "TIMEOUT after $TimeoutSec s - killed process $($p.Id)"
} else {
    "EXIT $($p.ExitCode)"
}

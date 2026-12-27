# Runs all test parts in parallel. No window is ever shown. Usage: aja.ps1 [-Shots folder]
param([string]$Shots = "")
[Console]::OutputEncoding = [Text.Encoding]::UTF8
. (Join-Path $PSScriptRoot "piilo.ps1")
$proj = Split-Path $PSScriptRoot
$godot = (Get-ChildItem (Join-Path (Split-Path $proj) "godot") -Filter "*.exe" | Where-Object { $_.Name -notlike "*_console.exe" } | Select-Object -First 1).FullName
$logs = Join-Path $env:TEMP "lankkaripeli_testit"
$null = New-Item -ItemType Directory -Force $logs
$runs = foreach ($part in "grid", "combat", "campaign", "battle", "maps", "maps2", "camp", "town", "arms", "graves", "sim1", "sim5", "hard1") {
    $log = Join-Path $logs "$part.log"
    $mode = if ($part -in "battle", "camp", "town", "arms", "graves") { "" } else { "--headless" }
    [pscustomobject]@{ part = $part; log = $log; p = (Start-Hidden $godot "--path `"$proj`" --log-file `"$log`" --script res://tests/test.gd $mode -- $part $(if ($Shots) { "`"$Shots`"" })") }
}
$end = (Get-Date).AddSeconds(100)
foreach ($run in $runs) {
    if (-not $run.p.WaitForExit([Math]::Max(1, [int]($end - (Get-Date)).TotalMilliseconds))) { $run.p.Kill(); "VIRHE aikakatkaisu: $($run.part)" }
    Get-Content $run.log -Encoding UTF8 | Where-Object { $_ -and $_ -notmatch "^(Godot Engine|OpenGL)" }
}
# Runs all test parts in parallel. Usage: aja.ps1 [-Shots folder]
param([string]$Shots = "")
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$proj = Split-Path $PSScriptRoot
$godot = (Get-ChildItem (Join-Path (Split-Path $proj) "godot") -Filter "*_console.exe" | Select-Object -First 1).FullName
$run = {
    param($godot, $proj, $part, $shots)
    [Console]::OutputEncoding = [Text.Encoding]::UTF8
    $a = @("--path", $proj, "--script", "res://tests/test.gd")
    if ($part -notin "battle", "camp", "town", "arms", "graves") { $a += "--headless" }
    $a += @("--", $part)
    if ($shots) { $a += $shots }
    # Script errors come through stderr as ErrorRecords; show them as text
    & $godot @a 2>&1 | ForEach-Object { "$_" }
}
$jobs = foreach ($part in "grid", "combat", "campaign", "battle", "maps", "maps2", "camp", "town", "arms", "graves", "sim1", "sim5", "hard1") {
    Start-Job $run -ArgumentList $godot, $proj, $part, $Shots
}
$null = $jobs | Wait-Job -Timeout 100
foreach ($job in $jobs) {
    if ($job.State -ne "Completed") { "VIRHE aikakatkaisu" }
    Receive-Job $job | Where-Object { $_ -and $_ -notmatch "^(Godot Engine|OpenGL)" }
    Remove-Job $job -Force
}

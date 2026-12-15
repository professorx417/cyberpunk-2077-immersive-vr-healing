<#
.SYNOPSIS
  Checks this mod's redscript against everything else the game compiles, before it is linked or launched.
  All script mods compile together: one error here would disable every script mod (knowledge tools.md,
  "The redscript checker"). Same method as vr-world-ui\tools\lint.ps1 and Samurai Tablet's deploy.ps1:
  redscript-cli 0.5.32 lint against the game's script cache.
#>
$ErrorActionPreference = 'Stop'
$GameDir = (Get-Content -LiteralPath (Join-Path $PSScriptRoot '..\..\workspace.json') -Raw | ConvertFrom-Json).gameDir
$LintCli = Join-Path $env:USERPROFILE 'Documents\cyberpunk-modding-tools\redscript-cli-0.5.32\redscript-cli.exe'
$Ours = Join-Path $PSScriptRoot '..\game\r6\scripts\ImmersiveVRHealing' | Resolve-Path | ForEach-Object Path
$OurName = Split-Path -Leaf $Ours

$lintArgs = @('lint')
# Everything in the game's r6\scripts except our own folder (linked, it is a junction to $Ours).
Get-ChildItem -LiteralPath (Join-Path $GameDir 'r6\scripts') |
    Where-Object { $_.Name -ne $OurName -and ($_.PSIsContainer -or $_.Extension -eq '.reds') } |
    ForEach-Object { $lintArgs += @('-s', $_.FullName) }
# Script folders that RED4ext plugins register (Codeware, TweakXL...).
$pluginDirs = @()
Get-ChildItem -LiteralPath (Join-Path $GameDir 'red4ext\plugins') -Recurse -Filter *.reds |
    ForEach-Object { $_.DirectoryName } | Sort-Object -Unique |
    ForEach-Object { $d = $_; if (-not ($pluginDirs | Where-Object { $d.StartsWith($_ + '\') })) { $pluginDirs += $d } }
$pluginDirs | ForEach-Object { $lintArgs += @('-s', $_) }
$lintArgs += @('-s', $Ours, '-b', (Join-Path $GameDir 'r6\cache\final.redscripts'))

$ErrorActionPreference = 'Continue'
$out = & $LintCli @lintArgs 2>&1 | ForEach-Object { "$_" }
$code = $LASTEXITCODE
$ErrorActionPreference = 'Stop'

$diags = @(); $cur = $null
foreach ($line in $out) {
    if ($line -match '^(ERROR|WARN)\b') { if ($cur) { $diags += ,$cur }; $cur = @($line) }
    elseif ($cur) { $cur += $line }
}
if ($cur) { $diags += ,$cur }
$mine = @($diags | Where-Object { $_[0].Contains($Ours) })
$mine | ForEach-Object { $_ -join "`n" | Write-Host -ForegroundColor Yellow; Write-Host '' }
Write-Host ("{0} diagnostic(s) in other mods' files ignored" -f ($diags.Count - $mine.Count))
$errors = @($mine | Where-Object { $_[0] -match '^ERROR' })
if ($errors.Count -gt 0 -or $code -ne 0) {
    if ($errors.Count -eq 0) { Write-Host 'The checker itself failed:' -ForegroundColor Red; $out | Select-Object -Last 20 | ForEach-Object { Write-Host "   $_" } }
    Write-Host 'LINT FAILED: do not link or launch.' -ForegroundColor Red
    exit 1
}
Write-Host 'Lint clean.' -ForegroundColor Green

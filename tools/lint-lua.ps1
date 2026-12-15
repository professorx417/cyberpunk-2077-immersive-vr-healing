# Checks the mod's CET Lua before a launch, with the Lua language server that comes with VS Code's Lua extension
# (sumneko.lua; knowledge\tools.md, "CET Lua can be checked before a launch with the Lua language server").
#
#   tools\lint-lua.ps1            syntax errors only: the check to pass before every launch (exit 1 = a problem)
#   tools\lint-lua.ps1 -Warnings  also type and nil warnings. CET makes every game class and enum a global, so
#                                 "undefined global" is switched off; expect some false alarms where a function
#                                 returns two values together and only one is checked (body.lua, held.lua, item.lua).
#
# The server writes logs; they go to %TEMP%, never into the mod folder (modlink links that folder into the game).
param([switch]$Warnings)

$ErrorActionPreference = 'Stop'
$ext = Get-ChildItem "$env:USERPROFILE\.vscode\extensions" -Directory -Filter 'sumneko.lua-*' -ErrorAction SilentlyContinue |
    Sort-Object Name -Descending | Select-Object -First 1
if (-not $ext) { Write-Error 'The VS Code Lua extension (sumneko.lua) is not installed: no Lua checker.' }
$luals = Join-Path $ext.FullName 'server\bin\lua-language-server.exe'

$mod = Join-Path $PSScriptRoot '..\game\bin\x64\plugins\cyber_engine_tweaks\mods\ImmersiveVRHealing' | Resolve-Path
$work = Join-Path $env:TEMP 'immersive-vr-healing-luals'
New-Item -ItemType Directory -Force $work | Out-Null
$config = Join-Path $work 'config.json'
'{ "runtime.version": "LuaJIT", "diagnostics.disable": ["undefined-global", "lowercase-global"] }' |
    Set-Content -Encoding ascii $config

$level = if ($Warnings) { 'Warning' } else { 'Error' }
& $luals --check "$mod" "--checklevel=$level" "--configpath=$config" "--logpath=$work"
$code = $LASTEXITCODE
if ($code -eq 0) { Write-Host "Lua clean ($level level)." } else { Write-Host "Lua check found problems ($level level)." }
exit $code

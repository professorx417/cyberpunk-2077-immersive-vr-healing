# Builds the playtest zip: dist\ImmersiveVRHealing-<version>.zip (after Samurai Tablet's tools\release.ps1).
#
#   powershell -ExecutionPolicy Bypass -File tools\release.ps1 -Version 0.1.0
#
# What goes in: the mod's two folders as COMMITTED in git, with the repository's "game\" taken off the front, so the
# zip's root is the game folder (bin\..., r6\...), plus three docs put inside the CET mod folder: docs\USER-GUIDE.md as
# README.md, CHANGELOG.md and LICENSE as LICENSE.txt. Only files git tracks go in, so the logs and db.sqlite3 the game
# writes into the linked folders never do.
#
# Vortex: nothing sits at the zip's root but bin\ and r6\. Vortex's Cyberpunk extension (0.13.3, "MultiType Mod
# Installer") installs the CET mod folder whole and the r6\scripts folder, and leaves out loose files at the root,
# which is why the docs go inside the CET mod folder.
#
# It refuses (and writes nothing) when:
#   * -Version differs from VERSION in init.lua (the version the mod logs), from the user guide's title
#     ("# Immersive VR Healing <version>"), or has no "## <version>" entry in CHANGELOG.md;
#   * the shipped folders or the docs have uncommitted changes: the zip would not match git;
#   * a runtime file is tracked under a shipped folder (*.log, db.sqlite3, *-status.json);
#   * the redscript or Lua check fails.
# Afterwards it opens the zip again and compares every entry with its source file.

param([Parameter(Mandatory = $true)][string]$Version)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

$RepoDir = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$Shipped = @(
    'game/bin/x64/plugins/cyber_engine_tweaks/mods/ImmersiveVRHealing',
    'game/r6/scripts/ImmersiveVRHealing'
)
$CetEntry = 'bin/x64/plugins/cyber_engine_tweaks/mods/ImmersiveVRHealing'
$Docs = [ordered]@{                     # repository file -> path in the zip
    'docs/USER-GUIDE.md' = "$CetEntry/README.md"
    'CHANGELOG.md'       = "$CetEntry/CHANGELOG.md"
    'LICENSE'            = "$CetEntry/LICENSE.txt"
}
$Guide = 'docs/USER-GUIDE.md'
$InitLua = 'game/bin/x64/plugins/cyber_engine_tweaks/mods/ImmersiveVRHealing/init.lua'
$Forbidden = '^(db\.sqlite3|.*\.log|.*-status\.json)$'

Push-Location $RepoDir
try {
    Write-Host '== Checks'
    $m = Select-String -LiteralPath $InitLua -Pattern "^local VERSION = '([^']+)'" | Select-Object -First 1
    if (-not $m) { throw "No VERSION line in $InitLua" }
    $modVersion = $m.Matches[0].Groups[1].Value
    if ($modVersion -ne $Version) { throw "-Version $Version differs from init.lua's VERSION '$modVersion'" }
    $title = Get-Content -LiteralPath $Guide -TotalCount 1
    if ($title -ne "# Immersive VR Healing $Version") { throw "$Guide's title is '$title', expected '# Immersive VR Healing $Version'" }
    if (-not (Select-String -LiteralPath 'CHANGELOG.md' -Pattern ("^## " + [regex]::Escape($Version) + "( |$)") -Quiet)) {
        throw "CHANGELOG.md has no '## $Version' entry"
    }

    $dirty = @(git status --porcelain -- @($Shipped + @($Docs.Keys)))
    if ($dirty.Count) { throw "Uncommitted changes in shipped files; commit them first:`n$($dirty -join "`n")" }

    $files = @(foreach ($root in $Shipped) { git ls-files -- $root }) | Where-Object { (Split-Path -Leaf $_) -ne '.gitkeep' }
    if (-not $files.Count) { throw 'git lists no files under the shipped folders' }
    $bad = @($files | Where-Object { (Split-Path -Leaf $_) -match $Forbidden })
    if ($bad.Count) { throw "Runtime files are tracked under shipped folders:`n$($bad -join "`n")" }
    foreach ($doc in $Docs.Keys) { if (-not (git ls-files -- $doc)) { throw "$doc is not committed" } }
    Write-Host "   version $Version, $($files.Count) file(s) + $($Docs.Count) doc(s), clean"

    & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'lint.ps1')
    if ($LASTEXITCODE -ne 0) { throw 'The redscript check failed' }
    & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'lint-lua.ps1')
    if ($LASTEXITCODE -ne 0) { throw 'The Lua check failed' }

    Write-Host '== Zip'
    $dist = Join-Path $RepoDir 'dist'
    New-Item -ItemType Directory -Force $dist | Out-Null
    $zipPath = Join-Path $dist "ImmersiveVRHealing-$Version.zip"
    if (Test-Path -LiteralPath $zipPath) { Remove-Item -LiteralPath $zipPath -Force }

    # source (repository path) -> entry (path in the zip, "/" separators as the zip format expects)
    $plan = [ordered]@{}
    foreach ($f in $files) { $plan[$f] = $f -replace '^game/', '' }
    foreach ($doc in $Docs.Keys) { $plan[$doc] = $Docs[$doc] }

    $zip = [System.IO.Compression.ZipFile]::Open($zipPath, 'Create')
    try {
        foreach ($src in $plan.Keys) {
            [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, (Join-Path $RepoDir $src), $plan[$src], 'Optimal') | Out-Null
            Write-Host "   $($plan[$src])"
        }
    } finally { $zip.Dispose() }

    Write-Host '== Verify'
    $sha = [System.Security.Cryptography.SHA256]::Create()
    $zip = [System.IO.Compression.ZipFile]::OpenRead($zipPath)
    try {
        $entries = @{}
        foreach ($e in $zip.Entries) { $entries[$e.FullName] = $e }
        if ($entries.Count -ne $plan.Count) { throw "The zip has $($entries.Count) entries, expected $($plan.Count)" }
        foreach ($src in $plan.Keys) {
            $e = $entries[$plan[$src]]
            if (-not $e) { throw "Missing from the zip: $($plan[$src])" }
            $s = $e.Open()
            try { $inZip = [BitConverter]::ToString($sha.ComputeHash($s)) } finally { $s.Dispose() }
            $onDisk = [BitConverter]::ToString($sha.ComputeHash([System.IO.File]::ReadAllBytes((Join-Path $RepoDir $src))))
            if ($inZip -ne $onDisk) { throw "Differs from its source: $($plan[$src])" }
        }
        $stray = @($entries.Keys | Where-Object { $_ -notmatch '^(bin/|r6/)' })
        if ($stray.Count) { throw "Entries outside bin/ and r6/ (Vortex would leave them out): $($stray -join ', ')" }
    } finally { $zip.Dispose() }
    Write-Host ("== {0}: {1} file(s), {2:N0} bytes, every entry matches its source" -f $zipPath, $plan.Count, (Get-Item $zipPath).Length) -ForegroundColor Green
} finally { Pop-Location }

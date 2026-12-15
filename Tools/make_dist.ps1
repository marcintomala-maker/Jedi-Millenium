# Builds the player folder "Jedi Millenium" (and a zip next to it).
# Usage: make_dist.ps1 -Out <folder>   (default: your Desktop)
# The folder holds only our own files; the game files come from the
# player's install at setup.
param([string]$Out = [Environment]::GetFolderPath('Desktop'), [switch]$Zip)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$d = Join-Path $Out 'Jedi Millenium'
$mod = Join-Path $d 'Jedi Millenium Data\Mod'
New-Item -ItemType Directory -Force -Path $mod | Out-Null
$cmdText = (Get-Content -LiteralPath (Join-Path $repo 'Launcher\Jedi Millenium Launcher.cmd') -Raw) -replace "`r?`n", "`r`n"  # cmd needs CRLF
[IO.File]::WriteAllText((Join-Path $d 'Jedi Millenium Launcher.cmd'), $cmdText, (New-Object Text.ASCIIEncoding))
Copy-Item -LiteralPath (Join-Path $repo 'Launcher\README.txt') -Destination (Join-Path $d 'Jedi Millenium Data\README.txt') -Force
# HOW TO RUN.txt (Unblock steps): next to the launcher, and at the top of the zip so it's the first thing people see
$howText = (Get-Content -LiteralPath (Join-Path $repo 'Launcher\HOW TO RUN.txt') -Raw) -replace "`r?`n", "`r`n"
[IO.File]::WriteAllText((Join-Path $d 'HOW TO RUN.txt'), $howText, (New-Object Text.ASCIIEncoding))
foreach ($f in Get-ChildItem -LiteralPath (Join-Path $repo 'Launcher\ps') -Filter *.ps1) {
    # shipped as .txt and run through iex (as in UT Millenium)
    $t = (Get-Content -LiteralPath $f.FullName -Raw) -replace "`r?`n", "`r`n"
    [IO.File]::WriteAllText((Join-Path $mod ($f.BaseName + '.txt')), $t, (New-Object Text.UTF8Encoding $false))
}
# our single player level scripts (Mission\scripts\*.txt), compiled by our own tool to Mod\scripts\*.IBI; the menu copies them into the private copy
New-Item -ItemType Directory -Force -Path (Join-Path $mod 'scripts') | Out-Null
Get-ChildItem -LiteralPath (Join-Path $mod 'scripts') -Filter *.IBI | Remove-Item   # no scripts left over from older versions
foreach ($f in Get-ChildItem -LiteralPath (Join-Path $repo 'Mission\scripts') -Filter *.txt -ErrorAction SilentlyContinue) {
    & (Join-Path $PSScriptRoot 'ibi_compile.ps1') -In $f.FullName -Out (Join-Path $mod "scripts\$($f.BaseName).IBI") | Out-Null
}
# our multiplayer rules: the QVM GitHub builds from Rules/ (release "rules-latest"), packed as Mod\jm_rules.pk3
# The release must be built from the current commit, so the zip never ships an old rules file.
$rel = 'https://github.com/marcintomala-maker/Jedi-Millenium/releases/download/rules-latest'
$sha = (Invoke-WebRequest "$rel/build-commit.txt?t=$([DateTime]::Now.Ticks)" -UseBasicParsing).Content; if ($sha -is [byte[]]) { $sha = [Text.Encoding]::ASCII.GetString($sha) }
$head = $null; if (Get-Command git -ErrorAction SilentlyContinue) { $head = & git -C $repo rev-parse HEAD }; if (-not $head) { $g = Get-ChildItem "$env:LOCALAPPDATA\GitHubDesktop\app-*\resources\app\git\cmd\git.exe" -ErrorAction SilentlyContinue | Select-Object -Last 1; if ($g) { $head = & $g.FullName -C $repo rev-parse HEAD } }
if ($head -and $sha.Trim() -ne $head) { Write-Warning "rules-latest was built from $($sha.Trim()), not from HEAD $head" }
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('jmrules_' + [guid]::NewGuid()); New-Item -ItemType Directory -Force -Path (Join-Path $tmp 'vm') | Out-Null
Invoke-WebRequest "$rel/jampgame.qvm?t=$([DateTime]::Now.Ticks)" -OutFile (Join-Path $tmp 'vm\jampgame.qvm') -UseBasicParsing
# our HUD (cgame.qvm), if the last build made one; and the HUD pictures' shader file
try { Invoke-WebRequest "$rel/cgame.qvm?t=$([DateTime]::Now.Ticks)" -OutFile (Join-Path $tmp 'vm\cgame.qvm') -UseBasicParsing } catch { Write-Warning 'no cgame.qvm in rules-latest (HUD left out)' }
# the game's own multiplayer menus as a QVM (Windows' Smart App Control blocked uix86.dll on 2026-12-15)
try { Invoke-WebRequest "$rel/ui.qvm?t=$([DateTime]::Now.Ticks)" -OutFile (Join-Path $tmp 'vm\ui.qvm') -UseBasicParsing } catch { Write-Warning 'no ui.qvm in rules-latest (multiplayer menus left to uix86.dll)' }
Copy-Item -Recurse -LiteralPath (Join-Path $repo 'Rules\pk3\shaders') -Destination $tmp
$pk = Join-Path $mod 'jm_rules.pk3'; if (Test-Path -LiteralPath $pk) { Remove-Item -LiteralPath $pk }
Add-Type -AssemblyName System.IO.Compression.FileSystem
# entries with "/" (CreateFromDirectory on .NET Framework writes "\")
$za = [IO.Compression.ZipFile]::Open($pk, 'Create'); foreach ($f in Get-ChildItem -LiteralPath $tmp -Recurse -File) { [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($za, $f.FullName, $f.FullName.Substring($tmp.Length + 1).Replace('\', '/')) }; $za.Dispose(); Remove-Item -Recurse -Force $tmp
if ($Zip) {
    $z = Join-Path $Out 'Jedi-Millenium.zip'; if (Test-Path -LiteralPath $z) { Remove-Item -LiteralPath $z }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $za = [IO.Compression.ZipFile]::Open($z, 'Create')
    [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($za, (Join-Path $d 'HOW TO RUN.txt'), 'HOW TO RUN.txt')   # top of the zip
    foreach ($f in Get-ChildItem -LiteralPath $d -Recurse -File | Where-Object { $_.FullName -notmatch '\\Jedi Millenium Data\\(Game|Cache|picker)\\' -and $_.Name -notin 'stats.txt', 'launcher.log' }) {
        $rel = 'Jedi Millenium/' + $f.FullName.Substring($d.Length + 1).Replace('\', '/')
        [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($za, $f.FullName, $rel)
    }
    $za.Dispose(); "zip $z"
}
"built $d"


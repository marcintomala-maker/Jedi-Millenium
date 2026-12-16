# Builds the player folder "Jedi Millennium" (and a zip next to it).
# Usage: make_dist.ps1 -Out <folder>   (default: your Desktop)  [-Zip] [-NoGodot] [-Builder <godot exe>]
# The folder holds only our own files, plus Godot's official signed program
# as "Jedi Millennium.exe" (unchanged, so Smart App Control lets it run) and
# our start window as "Jedi Millennium.pck" (see docs/GODOT-LAUNCHER.md).
# The game files come from the player's install at setup.
param([string]$Out = [Environment]::GetFolderPath('Desktop'), [switch]$Zip, [switch]$NoGodot, [string]$Builder = '')
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$d = Join-Path $Out 'Jedi Millennium'
$mod = Join-Path $d 'Jedi Millennium Data\Mod'
New-Item -ItemType Directory -Force -Path $mod | Out-Null
$cmdText = (Get-Content -LiteralPath (Join-Path $repo 'Launcher\Jedi Millennium Launcher.cmd') -Raw) -replace "`r?`n", "`r`n"  # cmd needs CRLF
[IO.File]::WriteAllText((Join-Path $d 'Jedi Millennium Launcher.cmd'), $cmdText, (New-Object Text.ASCIIEncoding))
# One README.txt next to "Jedi Millennium", the first thing players see (Ania 2026-12-16: a clean zip for Nexus Mods)
foreach ($old in 'HOW TO RUN.txt', 'Jedi Millennium Data\README.txt') { $f = Join-Path $d $old; if (Test-Path -LiteralPath $f) { Remove-Item -LiteralPath $f } }
$readme = (Get-Content -LiteralPath (Join-Path $repo 'Launcher\README.txt') -Raw) -replace "`r?`n", "`r`n"
[IO.File]::WriteAllText((Join-Path $d 'README.txt'), $readme, (New-Object Text.ASCIIEncoding))
# Shipped scripts without comments: the comments are our working notes (names, dates, tests), not for players.
# The PowerShell tokenizer finds them, so text inside strings and here-strings is never touched; a check below
# makes sure every other token is unchanged.
function Remove-PsComments([string]$t) {
    $tok = [Management.Automation.PSParser]::Tokenize($t, [ref]$null)
    $cm = @($tok | Where-Object { $_.Type -eq 'Comment' } | Sort-Object Start -Descending)
    foreach ($c in $cm) {
        $s = $c.Start; $e = $c.Start + $c.Length
        $ls = $t.LastIndexOf("`n", [Math]::Max(0, $s - 1)) + 1; if ($s -eq 0) { $ls = 0 }
        $le = $t.IndexOf("`n", $e); if ($le -lt 0) { $le = $t.Length } else { $le++ }
        $before = $t.Substring($ls, $s - $ls); $after = $t.Substring($e, $le - $e)
        if ($before.Trim() -eq '' -and $after.Trim() -eq '') { $t = $t.Remove($ls, $le - $ls) }   # a comment line: the whole line goes
        else { $k = $s; while ($k -gt $ls -and ($t[$k - 1] -eq ' ' -or $t[$k - 1] -eq "`t")) { $k-- }; $t = $t.Remove($k, $e - $k) }
    }
    $t
}
function Get-CodeTokens([string]$t) { @([Management.Automation.PSParser]::Tokenize($t, [ref]$null) | Where-Object { $_.Type -notin 'Comment', 'NewLine' } | ForEach-Object { "$($_.Type)|$($_.Content)" }) }
$shipScripts = @(Get-ChildItem -LiteralPath (Join-Path $repo 'Launcher\ps') -Filter *.ps1)
foreach ($f in $shipScripts) {
    # shipped as .txt and run through iex (as in UT Millenium)
    $src = (Get-Content -LiteralPath $f.FullName -Raw) -replace "`r?`n", "`r`n"
    $t = Remove-PsComments $src
    $a = Get-CodeTokens $src; $b = Get-CodeTokens $t
    if ($a.Count -ne $b.Count -or (Compare-Object $a $b -SyncWindow 0)) { throw "taking the comments out changed the code of $($f.Name)" }
    # whole-line // comments of the C# code inside the scripts (Add-Type text)
    $t = [regex]::Replace($t, '(?m)^[ \t]*//[^\r\n]*\r?\n', '')
    $pe = $null; [void][Management.Automation.Language.Parser]::ParseInput($t, [ref]$null, [ref]$pe); if ($pe.Count) { throw "$($f.Name) has errors after taking out the comments" }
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
$rel = 'https://github.com/marcintomala-maker/Jedi-Millennium/releases/download/rules-latest'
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
# extra bot route links for the Duel Arena maps (Tools/route_links.ps1; the rules read botlinks/<map>.txt)
Copy-Item -Recurse -LiteralPath (Join-Path $repo 'Rules\pk3\botlinks') -Destination $tmp
$pk = Join-Path $mod 'jm_rules.pk3'; if (Test-Path -LiteralPath $pk) { Remove-Item -LiteralPath $pk }
Add-Type -AssemblyName System.IO.Compression.FileSystem
# entries with "/" (CreateFromDirectory on .NET Framework writes "\")
$za = [IO.Compression.ZipFile]::Open($pk, 'Create'); foreach ($f in Get-ChildItem -LiteralPath $tmp -Recurse -File) { [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($za, $f.FullName, $f.FullName.Substring($tmp.Length + 1).Replace('\', '/')) }; $za.Dispose(); Remove-Item -Recurse -Force $tmp
if (-not $NoGodot) {
    # Godot's official signed Windows program, checked against the official fingerprint, renamed only (the signature stays valid)
    $ver = '4.8-stable'; $gzName = "Godot_v${ver}_win64.exe.zip"
    $gsha = '77434f7784af1cdec189904028a8ba1fe491c101d95eed480f9fe09d960eb33c06bd1115b03f5ad70a644315973b869296eb1cc9b8be45940b0acce4a0dd9b7a'
    $gt = Join-Path ([IO.Path]::GetTempPath()) ('jmgodot_' + [guid]::NewGuid()); New-Item -ItemType Directory -Force -Path $gt | Out-Null
    $gz = Join-Path $gt $gzName
    try { Invoke-WebRequest "https://github.com/godotengine/godot/releases/download/$ver/$gzName" -OutFile $gz -UseBasicParsing }
    catch { Invoke-WebRequest "https://sourceforge.net/projects/godot-engine.mirror/files/$ver/$gzName/download" -OutFile $gz -UseBasicParsing -UserAgent 'Wget' }   # Godot's official mirror
    if ((Get-FileHash -Algorithm SHA512 -LiteralPath $gz).Hash.ToLower() -ne $gsha) { throw "Godot download doesn't match the official fingerprint" }
    $gx = Join-Path $gt 'win'; Expand-Archive -LiteralPath $gz -DestinationPath $gx
    Copy-Item -LiteralPath (Join-Path $gx "Godot_v${ver}_win64.exe") -Destination (Join-Path $d 'Jedi Millennium.exe') -Force
    foreach ($n in 'LICENSE.txt', 'COPYRIGHT.txt') { Invoke-WebRequest "https://raw.githubusercontent.com/godotengine/godot/$ver/$n" -OutFile (Join-Path $d "Jedi Millennium Data\Godot $n") -UseBasicParsing }
    # our start window, packed (data, not a program)
    if (-not $Builder) { $Builder = Join-Path $gx "Godot_v${ver}_win64_console.exe" }
    $proj = Join-Path $gt 'proj'; Copy-Item -Recurse -LiteralPath (Join-Path $repo 'Launcher\godot') -Destination $proj
    $pck = Join-Path $d 'Jedi Millennium.pck'; if (Test-Path -LiteralPath $pck) { Remove-Item -LiteralPath $pck }
    # Godot writes harmless notes to stderr; Windows PowerShell 5.1 would stop on them under ErrorActionPreference Stop
    $eap = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    & $Builder --headless --path $proj --import 2>&1 | Out-Null
    & $Builder --headless --path $proj --export-pack pck $pck 2>&1 | Out-Null
    $ErrorActionPreference = $eap
    if (-not (Test-Path -LiteralPath $pck)) { throw 'packing the start window failed' }
    Remove-Item -Recurse -Force -LiteralPath $gt
} else {
    # the plain .cmd build: players must Unblock the zip first
    $howText = (Get-Content -LiteralPath (Join-Path $repo 'Launcher\HOW TO RUN (no Godot).txt') -Raw) -replace "`r?`n", "`r`n"
    [IO.File]::WriteAllText((Join-Path $d 'HOW TO RUN.txt'), $howText, (New-Object Text.ASCIIEncoding))
    foreach ($n in 'Jedi Millennium.exe', 'Jedi Millennium.pck', 'Jedi Millennium Data\Godot LICENSE.txt', 'Jedi Millennium Data\Godot COPYRIGHT.txt') { $f = Join-Path $d $n; if (Test-Path -LiteralPath $f) { Remove-Item -LiteralPath $f } }
}
if ($Zip) {
    $z = Join-Path $Out 'Jedi-Millennium.zip'; if (Test-Path -LiteralPath $z) { Remove-Item -LiteralPath $z }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $za = [IO.Compression.ZipFile]::Open($z, 'Create')
    foreach ($f in Get-ChildItem -LiteralPath $d -Recurse -File | Where-Object { $_.FullName -notmatch '\\Jedi Millennium Data\\(Game|Cache|picker)\\' -and $_.Name -notin 'stats.txt', 'launcher.log', 'unblocked.ok' }) {
        $rel = 'Jedi Millennium/' + $f.FullName.Substring($d.Length + 1).Replace('\', '/')
        [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($za, $f.FullName, $rel)
    }
    $za.Dispose(); "zip $z"
}
"built $d"


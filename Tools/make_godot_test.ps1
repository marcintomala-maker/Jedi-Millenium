# Builds the Godot TEST build: the normal player folder (make_dist.ps1) plus
# Godot's own signed program as "Jedi Millenium.exe" and our start window
# "Jedi Millenium.pck" (Launcher/godot). See docs/GODOT-LAUNCHER.md.
# Usage: make_godot_test.ps1 [-Out <folder>] [-Builder <godot exe used to pack Launcher/godot>]
# The folder is "Jedi Millenium Godot Test" so it never overwrites the normal one.
param([string]$Out = [Environment]::GetFolderPath('Desktop'), [string]$Builder = '')
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$ver = '4.8-stable'
$zipName = "Godot_v${ver}_win64.exe.zip"
$sha512 = '77434f7784af1cdec189904028a8ba1fe491c101d95eed480f9fe09d960eb33c06bd1115b03f5ad70a644315973b869296eb1cc9b8be45940b0acce4a0dd9b7a'
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('jmgodot_' + [guid]::NewGuid()); New-Item -ItemType Directory -Force -Path $tmp | Out-Null

# 1. the normal player folder, built into a temp place, then renamed
& (Join-Path $PSScriptRoot 'make_dist.ps1') -Out $tmp | Out-Null
$d = Join-Path $Out 'Jedi Millenium Godot Test'
if (Test-Path -LiteralPath $d) { Remove-Item -Recurse -Force -LiteralPath $d }
Move-Item -LiteralPath (Join-Path $tmp 'Jedi Millenium') -Destination $d

# 2. Godot's official signed Windows program, checked against the official fingerprint
$gz = Join-Path $tmp $zipName
try { Invoke-WebRequest "https://github.com/godotengine/godot/releases/download/$ver/$zipName" -OutFile $gz -UseBasicParsing }
catch { Invoke-WebRequest "https://sourceforge.net/projects/godot-engine.mirror/files/$ver/$zipName/download" -OutFile $gz -UseBasicParsing -UserAgent 'Wget' }   # Godot's official mirror
if ((Get-FileHash -Algorithm SHA512 -LiteralPath $gz).Hash.ToLower() -ne $sha512) { throw "Godot download doesn't match the official fingerprint" }
$gx = Join-Path $tmp 'godotwin'; Expand-Archive -LiteralPath $gz -DestinationPath $gx
Copy-Item -LiteralPath (Join-Path $gx "Godot_v${ver}_win64.exe") -Destination (Join-Path $d 'Jedi Millenium.exe')   # renamed only: the signature stays valid
foreach ($n in 'LICENSE.txt', 'COPYRIGHT.txt') {
    Invoke-WebRequest "https://raw.githubusercontent.com/godotengine/godot/$ver/$n" -OutFile (Join-Path $d "Jedi Millenium Data\Godot $n") -UseBasicParsing
}

# 3. our start window, packed (data, not a program)
if (-not $Builder) { $Builder = Join-Path $gx "Godot_v${ver}_win64_console.exe" }
$proj = Join-Path $tmp 'proj'; Copy-Item -Recurse -LiteralPath (Join-Path $repo 'Launcher\godot') -Destination $proj
& $Builder --headless --path $proj --import 2>&1 | Out-Null
& $Builder --headless --path $proj --export-pack pck (Join-Path $d 'Jedi Millenium.pck') 2>&1 | Out-Null
if (-not (Test-Path -LiteralPath (Join-Path $d 'Jedi Millenium.pck'))) { throw 'packing the start window failed' }
$how = (Get-Content -LiteralPath (Join-Path $repo 'Launcher\HOW TO RUN (Godot test).txt') -Raw) -replace "`r?`n", "`r`n"
Remove-Item -LiteralPath (Join-Path $d 'HOW TO RUN.txt')
[IO.File]::WriteAllText((Join-Path $d 'HOW TO RUN.txt'), $how, (New-Object Text.ASCIIEncoding))

# 4. the zip
$z = Join-Path $Out 'Jedi-Millenium-Godot-Test.zip'; if (Test-Path -LiteralPath $z) { Remove-Item -LiteralPath $z }
Add-Type -AssemblyName System.IO.Compression.FileSystem
$za = [IO.Compression.ZipFile]::Open($z, 'Create')
[void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($za, (Join-Path $d 'HOW TO RUN.txt'), 'HOW TO RUN.txt')
$root = (Get-Item -LiteralPath $d).FullName
foreach ($f in Get-ChildItem -LiteralPath $root -Recurse -File) {
    $rel = 'Jedi Millenium Godot Test/' + $f.FullName.Substring($root.Length + 1).Replace('\', '/')
    [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($za, $f.FullName, $rel)
}
$za.Dispose()
Remove-Item -Recurse -Force -LiteralPath $tmp
"built $d"
"zip $z"

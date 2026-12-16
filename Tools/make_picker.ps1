# Makes the cutscene swap picker on this PC: copies Tools\swap_picker.html into
# "<Data>\picker" and the game's character icons from YOUR install next to it (img\*.jpg).
# The icons stay on this PC (never in the repo or the zip).
# Usage: make_picker.ps1 [-Data "<...>\Jedi Millennium Data"] [-GameData "<...>\Jedi Academy\GameData"]
param([string]$Data = (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Jedi Millennium\Jedi Millennium Data'),
      [string]$GameData = 'C:\Steam\steamapps\common\Jedi Academy\GameData')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$dst = Join-Path $Data 'picker'; $img = Join-Path $dst 'img'; New-Item -ItemType Directory -Force -Path $img | Out-Null
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'swap_picker.html') -Destination (Join-Path $dst 'Cutscene swap picker.html') -Force
$models = 'kyle luke rosh_penin jedi prisoner cultist reborn reborn_new reborn_twin chiss rodian trandoshan weequay tavion tavion_new alora alora2 desann shadowtrooper boba_fett imperial galak rax_joris'.Split(' ')
$got = @{}
foreach ($pk in Get-ChildItem -LiteralPath (Join-Path $GameData 'base') -Filter 'assets*.pk3' | Sort-Object Name -Descending) {
    $z = [IO.Compression.ZipFile]::OpenRead($pk.FullName)
    try { foreach ($m in $models) { if ($got[$m]) { continue }; $e = $z.GetEntry("models/players/$m/icon_default.jpg"); if ($e) { [IO.Compression.ZipFileExtensions]::ExtractToFile($e, (Join-Path $img "$m.jpg"), $true); $got[$m] = 1 } } } finally { $z.Dispose() }
}
"picker: $(Join-Path $dst 'Cutscene swap picker.html') ($($got.Count) of $($models.Count) pictures)"

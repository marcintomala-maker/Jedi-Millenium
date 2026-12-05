# Prints the first GameData folder that looks like Jedi Academy
# (Steam first, then GOG, then common folders). Only reads, never changes.
$c = @()
foreach ($r in @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Steam App 6020',
                 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\Steam App 6020')) {
    $p = Get-ItemProperty -LiteralPath $r -ErrorAction SilentlyContinue
    if ($p -and $p.InstallLocation) { $c += $p.InstallLocation }
}
$s = Get-ItemProperty -LiteralPath 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue
if ($s -and $s.SteamPath) {
    $sp = $s.SteamPath -replace '/', '\'
    $c += (Join-Path $sp 'steamapps\common\Jedi Academy')
    $vdf = Join-Path $sp 'steamapps\libraryfolders.vdf'
    if (Test-Path -LiteralPath $vdf) {
        $q = [string][char]34
        foreach ($line in (Get-Content -LiteralPath $vdf)) {
            $t = $line.Trim()
            if ($t.StartsWith($q + 'path' + $q)) {
                $parts = $t.Split($q)
                if ($parts.Count -ge 4) { $c += (Join-Path ($parts[3] -replace '\\\\', '\') 'steamapps\common\Jedi Academy') }
            }
        }
    }
}
foreach ($root in @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall',
                    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall',
                    'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall')) {
    foreach ($key in (Get-ChildItem -LiteralPath $root -ErrorAction SilentlyContinue)) {
        $p = Get-ItemProperty -LiteralPath $key.PSPath -ErrorAction SilentlyContinue
        if ($p -and $p.DisplayName -and $p.InstallLocation -and ($p.DisplayName -like '*Jedi Academy*')) { $c += $p.InstallLocation }
    }
}
foreach ($root in @('HKLM:\SOFTWARE\WOW6432Node\GOG.com\Games', 'HKLM:\SOFTWARE\GOG.com\Games')) {
    foreach ($key in (Get-ChildItem -LiteralPath $root -ErrorAction SilentlyContinue)) {
        $p = Get-ItemProperty -LiteralPath $key.PSPath -ErrorAction SilentlyContinue
        if ($p -and $p.gameName -and $p.path -and ($p.gameName -like '*Jedi Academy*')) { $c += $p.path }
    }
}
$folders = @('Steam\steamapps\common\Jedi Academy', 'SteamLibrary\steamapps\common\Jedi Academy',
    'Steam Library\steamapps\common\Jedi Academy', 'Program Files (x86)\Steam\steamapps\common\Jedi Academy',
    'Program Files\Steam\steamapps\common\Jedi Academy', 'Games\Steam\steamapps\common\Jedi Academy',
    'Games\SteamLibrary\steamapps\common\Jedi Academy', 'GOG Games\Star Wars - Jedi Knight - Jedi Academy',
    'GOG Games\Star Wars Jedi Knight - Jedi Academy', 'Program Files (x86)\GOG Galaxy\Games\Star Wars - Jedi Knight - Jedi Academy',
    'Program Files (x86)\LucasArts\Star Wars Jedi Knight Jedi Academy', 'Games\Jedi Academy', 'Jedi Academy')
foreach ($drv in @('C', 'D', 'E', 'F', 'G', 'H')) {
    if (Test-Path -LiteralPath ($drv + ':\')) { foreach ($f in $folders) { $c += ($drv + ':\' + $f) } }
}
foreach ($d in $c) {
    if (-not $d) { continue }
    foreach ($g in @((Join-Path $d 'GameData'), $d)) {
        if ((Test-Path -LiteralPath (Join-Path $g 'jasp.exe')) -and (Test-Path -LiteralPath (Join-Path $g 'base\assets0.pk3'))) {
            Write-Output $g
            exit
        }
    }
}

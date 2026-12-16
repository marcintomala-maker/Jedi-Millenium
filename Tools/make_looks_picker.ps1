# Makes the enemy looks picker on this PC (Ania 2026-12-11): every character look the game's own files use, with the game's own
# character pictures, so Ania can mark who fights with guns and who with the Force, and pick the looks of the four enemy groups
# (Republic soldiers, Republic Jedi, Sith soldiers, Sith Force users).
# Copies Tools\looks_picker.html into "<Data>\picker" and writes next to it, from YOUR install (read only):
#   img\*.jpg  - the game's character pictures (models/players/*/icon_*.jpg)
#   looks.js   - the list of looks (model + skin), which game characters use each one and how they fight
# The pictures stay on this PC (never in the repo or the zip).
# Usage: make_looks_picker.ps1 [-Data "<...>\Jedi Millennium Data"] [-GameData "<...>\Jedi Academy\GameData"] [-Open]
param([string]$Data = (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Jedi Millennium\Jedi Millennium Data'),
      [string]$GameData = 'C:\Steam\steamapps\common\Jedi Academy\GameData', [switch]$Open)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$dst = Join-Path $Data 'picker'; $img = Join-Path $dst 'img'; New-Item -ItemType Directory -Force -Path $img | Out-Null
$l1 = [Text.Encoding]::GetEncoding(28591)
# the game's files, later archives winning (as the game reads them)
$files = @{}; $zips = @()
foreach ($pk in Get-ChildItem -LiteralPath (Join-Path $GameData 'base') -Filter 'assets*.pk3' | Sort-Object Name) {
    $z = [IO.Compression.ZipFile]::OpenRead($pk.FullName); $zips += $z
    foreach ($e in $z.Entries) { $files[$e.FullName.ToLower()] = $e }
}
try {
    # 1) every character type: look and weapons
    $npcText = ''; foreach ($k in @($files.Keys | Where-Object { $_ -like 'ext_data/npcs/*.npc' } | Sort-Object)) { $r = New-Object IO.StreamReader($files[$k].Open(), $l1); $npcText += $r.ReadToEnd() + "`n"; $r.Close() }
    $clean = [regex]::Replace($npcText, '//[^\n]*', '')
    $types = @{}
    foreach ($m in [regex]::Matches($clean, '(?ms)^\s*(\w+)\s*\{([^{}]*)\}')) {
        $b = $m.Groups[2].Value; $g = { param($k) $x = [regex]::Match($b, "(?im)^\s*$k\s+(.+?)\s*$"); if ($x.Success) { $x.Groups[1].Value.Trim('"') } }
        $wp = @([regex]::Matches($b, '(?im)^\s*weapon\s+(\S+)') | ForEach-Object { $_.Groups[1].Value.ToUpper() })
        $fp = [regex]::IsMatch($b, '(?im)^\s*FP_(PUSH|PULL|GRIP|LIGHTNING|DRAIN|RAGE|HEAL|SPEED|PROTECT|ABSORB|TELEPATHY|SEE)\s+[1-9]')
        $cls = "$(& $g 'class')".ToUpper() -replace '^CLASS_', ''
        $role = $(if (@($wp | Where-Object { $_ -in 'WP_SABER', 'WP_SCEPTER' }).Count) { 'force' } elseif (-not @($wp | Where-Object { $_ -notin 'WP_NONE', 'WP_MELEE' }).Count -and ($fp -or $cls -in 'REBORN', 'SHADOWTROOPER', 'JEDI', 'TAVION', 'ALORA', 'DESANN', 'KYLE', 'LUKE')) { 'force' } elseif (-not @($wp | Where-Object { $_ -notin 'WP_NONE', 'WP_MELEE' }).Count) { 'none' } else { 'soldier' })
        $types[$m.Groups[1].Value] = @{ model = "$(& $g 'playerModel')".ToLower(); skin = "$(& $g 'customSkin')".ToLower(); role = $role; team = "$(& $g 'playerTeam')".ToUpper() -replace '^TEAM_', '' }
    }
    # 2) the people models (the ones with character pictures) and their pictures
    $icons = @{}; foreach ($k in $files.Keys) { if ($k -match '^models/players/([^/]+)/icon_([^/]+)\.jpg$') { $mm = $Matches[1]; if (-not $icons[$mm]) { $icons[$mm] = @() }; $icons[$mm] += $Matches[2] } }
    $NAMES = @{ alora = 'Alora'; alora2 = 'Alora (second look)'; bespin_cop = 'Bespin guard'; boba_fett = 'Boba Fett'; chewbacca = 'Chewbacca'; chiss = 'Chiss'; cultist = 'Cultist'; desann = 'Desann'; galak = 'Galak Fyyar'
        gran = 'Gran'; human_merc = 'Mercenary'; imperial = 'Imperial officer'; imperial_worker = 'Imperial worker'; jan = 'Jan Ors'; jedi = 'Jedi'; jedi_hf = 'Jedi (human woman)'; jedi_hm = 'Jedi (human man)'
        jedi_kdm = 'Jedi (Zabrak man)'; jedi_rm = 'Jedi (Rodian man)'; jedi_tf = 'Jedi (Twi''lek woman)'; jedi_zf = 'Jedi (Zabrak woman)'; jeditrainer = 'Jedi trainer'; kyle = 'Kyle Katarn'; lando = 'Lando Calrissian'
        luke = 'Luke Skywalker'; monmothma = 'Mon Mothma'; morgan = 'Morgan Katarn'; noghri = 'Noghri'; prisoner = 'Prisoner'; rax_joris = 'Rax Joris'; rebel = 'Rebel soldier'; rebel_pilot = 'Rebel pilot'
        reborn = 'Reborn'; reborn_new = 'New Reborn'; reborn_twin = 'Reborn master'; reelo = 'Reelo Baruk'; rodian = 'Rodian'; rosh_penin = 'Rosh Penin'; saboteur = 'Saboteur'; shadowtrooper = 'Shadowtrooper'
        snowtrooper = 'Snowtrooper'; stormpilot = 'TIE pilot'; stormtrooper = 'Stormtrooper'; swamptrooper = 'Swamptrooper'; tavion = 'Tavion'; tavion_new = 'Tavion (Sith)'; trandoshan = 'Trandoshan'; tusken = 'Tusken Raider'
        ugnaught = 'Ugnaught'; weequay = 'Weequay' }
    $FAMILY = @{ Imperials = 'stormtrooper snowtrooper swamptrooper stormpilot imperial imperial_worker galak rax_joris'
        'Mercenaries and aliens' = 'human_merc rodian weequay trandoshan gran saboteur noghri tusken reelo chiss ugnaught'
        'Cultists and dark Jedi' = 'cultist reborn reborn_new reborn_twin shadowtrooper'
        Jedi = 'jedi jeditrainer jedi_hf jedi_hm jedi_kdm jedi_rm jedi_tf jedi_zf'
        'Story characters and bosses' = 'kyle luke rosh_penin jan lando chewbacca morgan monmothma desann tavion tavion_new alora alora2 boba_fett'
        'Other people' = 'rebel rebel_pilot bespin_cop prisoner' }
    $famOf = @{}; foreach ($f in $FAMILY.Keys) { foreach ($mm in $FAMILY[$f].Split(' ')) { $famOf[$mm] = $f } }
    $FORCE_LOOK = 'cultist reborn reborn_new reborn_twin shadowtrooper jedi jeditrainer jedi_hf jedi_hm jedi_kdm jedi_rm jedi_tf jedi_zf kyle luke rosh_penin desann tavion tavion_new alora alora2'.Split(' ')
    # the groups as they are now (Launcher\ps\menu.ps1, $RAND), by character type
    $NOW = @{ SS = 'StormTrooper StormTrooper2 STOfficer STCommander ImpOfficer ImpCommander SwampTrooper SwampTrooper2'
        SF = 'Reborn RebornChiss RebornRodian RebornTrandoshan RebornWeequay reborn_new2 reborn_dual2 reborn_staff2 cultist_saber cultist_saber_med cultist_saber_strong cultist_grip cultist_lightning cultist_drain RebornMaster ShadowTrooper'
        RS = 'human_merc human_merc_bow human_merc_rep human_merc_flc Rodian Rodian2 Weequay Trandoshan GranShooter Gran saboteur saboteurpistol saboteursniper'
        RJ = 'Jedi Jedi2 JediF jedi_hf1 jedi_hf2 jedi_hm1 jedi_hm2 jedi_kdm1 jedi_kdm2 jedi_rm1 jedi_rm2 jedi_tf1 jedi_tf2 jedi_zf1 jedi_zf2 JediMaster JediTrainer' }
    # looks in the groups through our own characters (menu.ps1 $MADE_LOOKS)
    $NOW_LOOKS = @{ RS = 'bespin_cop prisoner/elder2 rebel'; SF = 'cultist' }
    # 3) the looks: one for each model + skin a game character uses, plus each people model's own default look
    $looks = [ordered]@{}
    $add = { param($model, $skin)
        $key = $(if ($skin) { "$model/$skin" } else { $model })
        if (-not $looks.Contains($key)) {
            $ic = $null; $have = @($icons[$model])
            if ($skin -match '^(head_\w+)\|') { if ($have -contains $Matches[1]) { $ic = $Matches[1] } }
            elseif ($skin -and $have -contains $skin) { $ic = $skin }
            if (-not $ic) { $ic = $(if ($have -contains 'default') { 'default' } else { $have | Select-Object -First 1 }) }
            $looks[$key] = [ordered]@{ key = $key; model = $model; skin = $skin; icon = "$model`__$ic"; name = $(if ($NAMES[$model]) { $NAMES[$model] } else { $model }); fam = $(if ($famOf[$model]) { $famOf[$model] } else { 'Other people' }); types = @(); roles = @{} }
        }
        $looks[$key] }
    foreach ($t in $types.Keys | Sort-Object) { $x = $types[$t]; if (-not $x.model -or -not $icons[$x.model]) { continue }
        $lk = & $add $x.model $x.skin; $lk.types += $t; $lk.roles[$x.role] = [int]$lk.roles[$x.role] + 1 }
    foreach ($mm in $icons.Keys | Sort-Object) { if (-not @($looks.Values | Where-Object { $_.model -eq $mm }).Count) { [void](& $add $mm '') } }
    # skin names in plain words
    $SKIN = @{ officer = 'officer'; commander = 'commander'; brown = 'brown robe'; blue = 'blue'; red = 'red'; sp = 'enemy'; j2 = 'second look'; master = 'master'; boss = 'boss'; possessed = 'possessed'; key_carrier = 'key carrier'; racto = 'Lannik Racto'; elder = 'elder'; elder2 = 'elder 2'; merchant = 'merchant'; acrobat = 'acrobat'; fencer = 'fencer'; forceuser = 'Force user' }
    $out = @()
    foreach ($lk in $looks.Values) {
        $sub = $(if ($lk.skin -match '^head_(\w+)\|torso_(\w+)\|lower_(\w+)') { "head $($Matches[1]), body $($Matches[2]), legs $($Matches[3])" } elseif ($lk.skin) { if ($SKIN[$lk.skin]) { $SKIN[$lk.skin] } else { $lk.skin } } else { '' })
        $mixed = [bool]($lk.roles['force'] -and $lk.roles['soldier'])
        $pools = @(foreach ($p in 'RS', 'RJ', 'SS', 'SF') { if (@($NOW[$p].Split(' ') | Where-Object { $lk.types -contains $_ }).Count -or ($NOW_LOOKS[$p] -and $NOW_LOOKS[$p].Split(' ') -contains $lk.key)) { $p } })
        # how this look fights by default: as in today's enemy groups; else cultists, Jedi and dark Jedi looks with the Force (Ania
        # 2026-12-11); else as most of the game's characters with this look
        $role = $(if ($pools -contains 'RJ' -or $pools -contains 'SF') { 'force' } elseif ($pools.Count) { 'soldier' } elseif ($FORCE_LOOK -contains $lk.model) { 'force' } elseif ($lk.roles['force'] -gt $lk.roles['soldier']) { 'force' } else { 'soldier' })
        $out += [ordered]@{ key = $lk.key; name = $lk.name; sub = $sub; fam = $lk.fam; icon = $lk.icon; role = $role; mixed = $mixed; types = @($lk.types); pools = $pools }
        # the picture
        $pic = Join-Path $img "$($lk.icon).jpg"; $src = $files["models/players/$($lk.model)/icon_$(($lk.icon -split '__')[1]).jpg"]
        if ($src -and -not (Test-Path -LiteralPath $pic)) { [IO.Compression.ZipFileExtensions]::ExtractToFile($src, $pic, $true) }
    }
} finally { foreach ($z in $zips) { $z.Dispose() } }
$fams = @('Imperials', 'Mercenaries and aliens', 'Cultists and dark Jedi', 'Jedi', 'Story characters and bosses', 'Other people')
$out = @($out | Sort-Object { $fams.IndexOf($_.fam) }, { $_.name }, { $_.sub })
[IO.File]::WriteAllText((Join-Path $dst 'looks.js'), 'window.LOOKS = ' + (ConvertTo-Json -InputObject $out -Depth 5 -Compress) + ";`n", (New-Object Text.UTF8Encoding $false))
$page = Join-Path $dst 'Enemy looks picker.html'
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'looks_picker.html') -Destination $page -Force
"picker: $page ($($out.Count) looks, $(@(Get-ChildItem -LiteralPath $img -Filter '*__*.jpg').Count) pictures)"
if ($Open) { Start-Process -FilePath $page }

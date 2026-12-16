# Offline check of the character (.npc) files the menu writes (no game started). Loads the menu's functions from
# Launcher\ps\menu.ps1, writes the character files for both sides (with and without Realistic lightsabers) into a temporary
# folder from your own Jedi Academy install (read only), builds every mission level, and checks:
# - all character files together fit the game's space (128 KB; over it the game stops with "make the .npc files smaller")
# - every character a level, a random list or a keep list names exists
# - every character's look (model, skin parts), lightsabers and voice exist in the game's files or our private copies
# Usage: powershell -ExecutionPolicy Bypass -File .\Tools\test_npc_files.ps1 [-Runs 3] [-NoLevels]
param([string]$JA = 'C:\Steam\steamapps\common\Jedi Academy\GameData', [int]$Runs = 3, [switch]$NoLevels)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$src = Join-Path $repo 'Launcher\ps\menu.ps1'
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('jm_npcs_' + [guid]::NewGuid()); New-Item -ItemType Directory -Force -Path (Join-Path $tmp 'Game\base') | Out-Null
$DATA = $tmp; $GAME = Join-Path $tmp 'Game'; $LOG = Join-Path $tmp 'launcher.log'
$ast = [Management.Automation.Language.Parser]::ParseFile($src, [ref]$null, [ref]$null)
foreach ($c in $ast.FindAll({ param($n) $n -is [Management.Automation.Language.CommandAst] -and $n.GetCommandName() -eq 'Add-Type' }, $true)) { Invoke-Expression $c.Extent.Text }
foreach ($f in $ast.FindAll({ param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] }, $true)) { Invoke-Expression ($f.Extent.Text -replace '^function ', 'function script:') }
$names = 'MISSIONS', 'RAND', 'MADE_LOOKS', 'ALL_FORCE', 'KEEP_TYPES', 'CLASS_TYPE', 'FORCE_CLASSES', 'DROID_CLASSES', 'HOLD_SCRIPTS', 'SWAP_PICK', 'SWAP_NAME', 'BIG_ONES', 'REP_BOSS', 'SITH_JEDI', 'SITH_HEADS', 'SITH_HEADS_ONE', 'DESANN_STYLES', 'SABER_SCALE', 'BASE_FORCE', 'SP_FORCE', 'SP_REPORTS', 'NO_WEAPON_START', 'PISTOL', 'GUNS', 'FORCE_STEP', 'POWERS', 'SP_GUN', 'SP_DESC', 'NPC_SPACE', 'UNUSED_NPCS'
foreach ($a in $ast.FindAll({ param($n) $n -is [Management.Automation.Language.AssignmentStatementAst] -and $n.Left -is [Management.Automation.Language.VariableExpressionAst] -and $n.Parent.Parent -isnot [Management.Automation.Language.FunctionDefinitionAst] }, $true)) {
    if ($names -contains $a.Left.VariablePath.UserPath) { try { Invoke-Expression $a.Extent.Text } catch { Write-Warning "$($a.Left): $_" } }
}
[JM]::Open((Join-Path $JA 'base'))
$l1 = [Text.Encoding]::GetEncoding(28591)
$nd = Join-Path $GAME 'base\ext_data\npcs'
$sabers = @{}; foreach ($e in [JM]::Entries('ext_data/sabers/')) { if ($e -like '*.sab') { foreach ($m in [regex]::Matches([regex]::Replace($l1.GetString([JM]::Raw($e)), '//[^\n]*', ''), '(?m)^\s*(\w+)\s*\{')) { $sabers[$m.Groups[1].Value.ToLower()] = 1 } } }
function Test-GameFile($p) { [JM]::Has($p) -or (Test-Path -LiteralPath (Join-Path $GAME "base\$p")) }
$bad = 0; $max = 0; $problems = @{}
foreach ($side in 'Sith', 'Republic') {
    foreach ($rs in 0, 1) {
        for ($run = 1; $run -le $Runs; $run++) {
            $st = @{ morefu = 0; realsaber = $rs; limbs = 1; buy_f = ''; buy_w = 0; saber = 'single_1'; saber_color = 'green' }
            $script:npcText = $null; Get-NpcTable
            if (Test-Path -LiteralPath $nd) { Remove-Item -Recurse -Force -LiteralPath $nd }
            Write-OurNpcs ($side -eq 'Republic')
            $files = @(Get-ChildItem -LiteralPath $nd -Filter *.npc); $all = ($files | Measure-Object Length -Sum).Sum; $ours = (Get-Item -LiteralPath (Join-Path $nd 'jm_swap.npc')).Length
            if ($all -gt $max) { $max = $all }
            $ok = $all -le $NPC_SPACE - 4096; if (-not $ok) { $bad++ }
            "{0} {1}, Realistic lightsabers {2}, run {3}: all character files {4} bytes (ours {5}), game limit {6}, room left {7}" -f $(if ($ok) { 'OK ' } else { 'BAD' }), $side, $rs, $run, $all, $ours, $NPC_SPACE, ($NPC_SPACE - $all)
            # every character's look, lightsabers and voice
            $types = @{}; $issues = @{}
            foreach ($f in $files) { foreach ($m in [regex]::Matches([IO.File]::ReadAllText($f.FullName, $l1), '(?m)^(\S+)\n\{\n([^{}]*)\}')) {
                $n = $m.Groups[1].Value; $b = $m.Groups[2].Value; $key = $n.ToLower()
                if ($types.ContainsKey($key)) { if ($types[$key] -eq 'jm_swap.npc' -or $f.Name -eq 'jm_swap.npc') { $problems["$n is in $($types[$key]) and $($f.Name)"] = 1 }; continue }   # the game reads the first one (the game's own files have a few doubles)
                $types[$key] = $f.Name; $iss = @()
                $g = { param($k) @([regex]::Matches($b, "(?im)^$k (\S+)") | ForEach-Object { $_.Groups[1].Value }) }
                $model = @(& $g 'playerModel') | Select-Object -Last 1
                if ($model -and -not (Test-GameFile "models/players/$model/model.glm") -and -not (Test-GameFile "models/players/$model/model.md3") -and -not (Test-GameFile "models/players/$model/lower.md3")) { $iss += "look $model missing" }
                foreach ($sk in @(& $g 'customSkin')) { if (-not $model) { continue }
                    $parts = if ($sk -match '\|') { @($sk -split '\|' | ForEach-Object { "models/players/$model/$_.skin" }) } else { @("models/players/$model/model_$sk.skin") }
                    foreach ($pp in $parts) { if (-not (Test-GameFile $pp)) { $iss += "skin $pp missing" } } }
                foreach ($sb in @(& $g 'saber') + @(& $g 'saber2')) { if (-not $sabers.ContainsKey($sb.ToLower()) -and $iss -notcontains "lightsaber $sb missing") { $iss += "lightsaber $sb missing" } }
                foreach ($sn in @(& $g 'snd') + @(& $g 'sndcombat') + @(& $g 'sndjedi') + @(& $g 'sndextra')) { if (-not [JM]::Entries("sound/chars/$($sn.ToLower())/").Count -and $iss -notcontains "voice $sn missing") { $iss += "voice $sn missing" } }
                if ($iss) { $issues[$key] = "$n ($($f.Name)): " + ($iss -join ', ') }
            } }
            # every character our lists name. The keep and class lists only have to exist (alora2 and Galak_Mech are names no level has);
            # their looks are checked when a level uses them.
            foreach ($t in @($KEEP_TYPES | Where-Object { $_ -ne 'alora2' }) + @($CLASS_TYPE.Values)) { if (-not $types.ContainsKey($t.ToLower())) { $problems["keep or class list names $t, which no character file has"] = 1 } }
            $named = @($RAND[$side].soldier + $RAND[$side].force + $RAND[$side].caster + $RAND[$side].elite + @($SWAP_NAME.Values) | Where-Object { $_ })
            if ($side -eq 'Sith') { $named = @($named | Where-Object { $_ -ne 'jms_desann' }) + @($DESANN_STYLES | ForEach-Object { "jms_desann_$_" }) + @(1..8 | ForEach-Object { "jmsj_jedi_$_"; "jmsj_jedimaster_$_" }) }
            if ($side -eq 'Republic') { $named += 'jm_kor1_speaker' }
            # every character the mission levels name (once per side)
            if (-not $NoLevels -and $run -eq 1 -and $rs -eq 0) {
                foreach ($map in $MISSIONS) {
                    Build-MissionLevel $map $side $false
                    $bsp = Join-Path $GAME "base\maps\$map.bsp"; if (-not (Test-Path -LiteralPath $bsp)) { continue }
                    $b = [IO.File]::ReadAllBytes($bsp); $ents = Read-Ents ($l1.GetString($b, [BitConverter]::ToInt32($b, 8), [BitConverter]::ToInt32($b, 12)))
                    foreach ($e in $ents) {
                        if ($e['classname'] -notlike 'NPC_*') { continue }
                        $t = $e['NPC_type']; if (-not $t) { $t = $CLASS_TYPE[$e['classname']] }; if (-not $t) { continue }
                        if (-not $types.ContainsKey($t.ToLower())) { $problems["$side $map names $t ($($e['classname'])), which no character file has"] = 1 } else { $named += $t }
                    }
                }
                Remove-LevelCopies
            }
            foreach ($t in $named) { if (-not $types.ContainsKey($t.ToLower())) { $problems["$side list names $t, which no character file has"] = 1 } elseif ($issues[$t.ToLower()]) { $problems["$side uses $($issues[$t.ToLower()])"] = 1 } }
            foreach ($k in $issues.Keys) { if ($types[$k] -eq 'jm_swap.npc') { $problems["ours: $($issues[$k])"] = 1 } }
        }
    }
}
""; "largest total: $max bytes of $NPC_SPACE"
# a missing voice or lightsaber name is how the game itself ships some characters (Desann, Galak, Reelo, the Reborn with odd hilts):
# the game then plays no voice or uses its default lightsaber. Those are notes; a missing character, look or skin is a problem.
$notes = @($problems.Keys | Where-Object { $_ -notmatch 'look|skin|no character file|is in ' -and $_ -match 'voice|lightsaber' })
$real = @($problems.Keys | Where-Object { $notes -notcontains $_ })
if ($real) { "problems:"; $real | Sort-Object | ForEach-Object { "  $_" } } else { "no missing characters, looks or skins" }
if ($notes) { "notes (only voices or lightsaber names the game's own files already lack):"; $notes | Sort-Object | ForEach-Object { "  $_" } }
Remove-Item -Recurse -Force -LiteralPath $tmp
"done, $bad over the limit, $($real.Count) problems, $($notes.Count) notes"

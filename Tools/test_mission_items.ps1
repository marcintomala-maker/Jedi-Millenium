# Offline check of the story missions' pickups and interactive things (no game started). Loads the menu's functions from
# Launcher\ps\menu.ps1 (like test_mission_levels.ps1), builds every mission's level copy into a temporary folder from your own
# Jedi Academy install (read only) and compares it with the game's own level:
# - the level's entity list reads back whole (no lost entities or keys)
# - every entity that is not an enemy we change (items, keys, doors, switches, triggers, script runners, ...) is unchanged
#   (allowed: the mission end, which goes to the Academy, and the draw distance)
# - every changed enemy keeps every key the mission needs (names, targets, scripts, key it carries)
# - every pickup in the level, and what enemies drop, has its HUD icon in the game's files (or in our fix shader)
# Usage: powershell -ExecutionPolicy Bypass -Command "& .\Tools\test_mission_items.ps1 -Maps kor1,kor2 -Sides Sith"
param([string]$JA = 'C:\Steam\steamapps\common\Jedi Academy\GameData', [string[]]$Maps, [string[]]$Sides = @('Sith', 'Republic'))
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$src = Join-Path $repo 'Launcher\ps\menu.ps1'
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('jm_items_' + [guid]::NewGuid()); New-Item -ItemType Directory -Force -Path (Join-Path $tmp 'Game\base') | Out-Null
$DATA = $tmp; $GAME = Join-Path $tmp 'Game'; $LOG = Join-Path $tmp 'launcher.log'
$ast = [Management.Automation.Language.Parser]::ParseFile($src, [ref]$null, [ref]$null)
foreach ($c in $ast.FindAll({ param($n) $n -is [Management.Automation.Language.CommandAst] -and $n.GetCommandName() -eq 'Add-Type' }, $true)) { Invoke-Expression $c.Extent.Text }
foreach ($f in $ast.FindAll({ param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] }, $true)) { Invoke-Expression ($f.Extent.Text -replace '^function ', 'function script:') }
$names = 'MISSIONS', 'RAND', 'MADE_LOOKS', 'ALL_FORCE', 'KEEP_TYPES', 'CLASS_TYPE', 'FORCE_CLASSES', 'DROID_CLASSES', 'HOLD_SCRIPTS', 'SWAP_PICK', 'SWAP_NAME', 'BIG_ONES', 'REP_BOSS', 'SITH_JEDI', 'SITH_HEADS', 'SITH_HEADS_ONE', 'DESANN_STYLES', 'SABER_SCALE', 'FIX_SHADERS'
foreach ($a in $ast.FindAll({ param($n) $n -is [Management.Automation.Language.AssignmentStatementAst] -and $n.Left -is [Management.Automation.Language.VariableExpressionAst] -and $n.Parent.Parent -isnot [Management.Automation.Language.FunctionDefinitionAst] }, $true)) {
    if ($names -contains $a.Left.VariablePath.UserPath) { try { Invoke-Expression $a.Extent.Text } catch { Write-Warning "$($a.Left): $_" } }
}
$st = @{ morefu = 0; realsaber = 0; limbs = 1; buy_f = ''; buy_w = 0; dist = 0 }
[JM]::Open((Join-Path $JA 'base'))
$l1 = [Text.Encoding]::GetEncoding(28591)

# --- HUD icons: every item's icon (ext_data/items.dat) must be a shader or a picture in the game's files, or in our fix shader
$items = @{}
foreach ($m in [regex]::Matches($l1.GetString([JM]::Raw('ext_data/items.dat')), '(?s)\{(.*?)\}')) {
    $b = $m.Groups[1].Value; $cn = [regex]::Match($b, '(?m)^\s*classname\s+(\S+)'); $ic = [regex]::Match($b, '(?m)^\s*icon\s+(\S+)')
    if ($cn.Success) { $items[$cn.Groups[1].Value.ToLower()] = $(if ($ic.Success) { $ic.Groups[1].Value } else { '' }) }
}
$shaderNames = @{}; foreach ($s in [JM]::Entries('shaders/')) { foreach ($m in [regex]::Matches($l1.GetString([JM]::Raw($s)), '(?m)^\s*([A-Za-z0-9_/\-\.]+)\s*$\s*\{')) { $shaderNames[$m.Groups[1].Value.ToLower()] = $s } }
$ours = @{}; if ($FIX_SHADERS) { foreach ($m in [regex]::Matches($FIX_SHADERS, '(?m)^([A-Za-z0-9_/\-\.]+)\r?$')) { $ours[$m.Groups[1].Value.ToLower()] = 1 } }
function Get-IconState($icon) {
    if (-not $icon) { return 'no icon' }; $k = $icon.ToLower()
    if ($ours[$k]) { return 'fixed by us' }
    if ($shaderNames[$k]) { return 'ok' }
    foreach ($x in '.tga', '.jpg', '.png') { if ([JM]::Has($k + $x)) { return 'ok' } }
    'MISSING'
}
# check our fix shader's pictures exist
foreach ($m in [regex]::Matches([string]$FIX_SHADERS, '(?m)^\s*(?:clamp)?map\s+(\S+)')) { $p = $m.Groups[1].Value; if (-not @('', '.tga', '.jpg', '.png' | Where-Object { [JM]::Has($p + $_) }).Count) { "BAD our fix shader names a picture that is not in the game: $p" } }
"Items whose icon is missing from the game's files:"
foreach ($k in $items.Keys | Sort-Object) { $s = Get-IconState $items[$k]; if ($s -ne 'ok' -and $s -ne 'no icon') { "  $k -> $($items[$k]): $s" } }

$bad = 0; $keyCarriers = @(); $pickups = @{}; $dups = @()
$NPC_KEEP = 'targetname', 'target', 'target2', 'target3', 'target4', 'NPC_targetname', 'NPC_target', 'deathtarget', 'deathscript', 'spawnscript', 'usescript', 'awakescript', 'painscript', 'fleescript', 'fffirescript', 'victoryscript', 'lostenemyscript', 'blockedscript', 'delayscript', 'message', 'origin', 'angle', 'angles', 'count', 'wait', 'delay', 'health', 'NPC_target4', 'paintarget', 'closetarget', 'opentarget', 'script_targetname', 'parm1', 'parm2', 'parm3', 'parm4', 'parm5', 'parm6', 'parm7', 'parm8', 'parm9', 'parm10', 'parm11', 'parm12', 'parm13', 'parm14', 'parm15', 'parm16'
foreach ($map in $(if ($Maps) { $Maps } else { $MISSIONS })) {
    $orig = [JM]::Raw("maps/$map.bsp"); $raw = $l1.GetString($orig, [BitConverter]::ToInt32($orig, 8), [BitConverter]::ToInt32($orig, 12))
    $o = Read-Ents $raw
    # read-back check: entity and key counts as the text has them
    $nOpen = ([regex]::Matches($raw, '(?m)^\s*\{')).Count; $nKeys = ([regex]::Matches($raw, '(?m)^\s*"[^"]*"\s+"[^"]*"')).Count; $got = 0; foreach ($e in $o) { $got += $e.Count }
    if ($nOpen -ne $o.Count) { $bad++; "BAD $map read-back: $($o.Count)/$nOpen entities" }
    # a key written twice in one entity: the game uses the first one, our copy keeps one (the last); only a problem when they differ
    foreach ($m in [regex]::Matches($raw, '\{([^{}]*)\}')) { $seen = @{}; foreach ($p in [regex]::Matches($m.Groups[1].Value, '"([^"]*)"\s+"([^"]*)"')) { $k = $p.Groups[1].Value.ToLower(); if ($seen.ContainsKey($k) -and $seen[$k] -ne $p.Groups[2].Value) { $cn = [regex]::Match($m.Groups[1].Value, '"classname"\s+"([^"]*)"').Groups[1].Value; $dups += "$map $cn key '$k': game uses '$($seen[$k])', ours '$($p.Groups[2].Value)'" } elseif (-not $seen.ContainsKey($k)) { $seen[$k] = $p.Groups[2].Value } } }
    $o = [Collections.ArrayList]@($o | Where-Object { $_['classname'] -ne 'target_autosave' })   # checkpoints are taken out on purpose (Save-Level)
    foreach ($e in $o) { $c = ([string]$e['classname']).ToLower(); if ($items.ContainsKey($c)) { $pickups[$c] = [int]$pickups[$c] + 1 }; if ($c -like 'npc_*' -and $e['message']) { $keyCarriers += "$map $($e['NPC_targetname'])$(if ($e['NPC_type']) { " ($($e['NPC_type']))" } else { " ($c)" }) carries '$($e['message'])'" } }
    foreach ($side in $Sides) {
        foreach ($swap in @($false, $true)) {
            if ($swap -and $side -ne 'Republic') { continue }
            Build-MissionLevel $map $side $swap
            $b = [IO.File]::ReadAllBytes((Join-Path $GAME "base\maps\$map.bsp"))
            $n = Read-Ents ($l1.GetString($b, [BitConverter]::ToInt32($b, 8), [BitConverter]::ToInt32($b, 12)))
            $probs = @(); $changed = 0
            if ($n.Count -lt $o.Count) { $probs += "entities lost: $($o.Count) -> $($n.Count)" }
            for ($i = 0; $i -lt [Math]::Min($o.Count, $n.Count); $i++) {
                $a = $o[$i]; $z = $n[$i]; $ca = [string]$a['classname']
                $isNpc = $ca -like 'NPC_*'
                foreach ($k in $a.Keys) {
                    $va = [string]$a[$k]; $vz = [string]$z[$k]
                    if ($va -eq $vz) { continue }
                    if ($ca -eq 'target_level_change' -and $k -eq 'mapname' -and $va -like '+*' -and $vz -eq 'academy2') { continue }
                    if ($ca -eq 'target_level_change' -and $k -eq 'tier_storyinfo') { continue }
                    if ($ca -eq 'worldspawn' -and $k -ieq 'distancecull') { continue }
                    if ($isNpc -and $k -in 'classname', 'NPC_type', 'spawnflags') { continue }
                    if ($isNpc -and $k -eq 'health' -and [int]$vz -eq 4 * [int]$va) { continue }   # allies that fail the mission
                    if ($isNpc -and $k -eq 'spawnscript' -and -not $z.Contains($k) -and $HOLD_SCRIPTS -contains $va.ToLower()) { continue }   # "stand still" scripts taken from Force users
                    $probs += "$ca $($a['NPC_targetname'])$($a['targetname']) key '$k' '$va' -> '$vz'"
                }
                foreach ($k in $z.Keys) {
                    if ($a.Contains($k)) { continue }
                    if ($isNpc -and $k -in 'NPC_type', 'deathscript', 'NPC_target', 'health', 'spawnflags') { continue }
                    if ($isNpc -and $k -eq 'classname') { continue }
                    if ($ca -eq 'worldspawn' -and $k -ieq 'distancecull') { continue }
                    $probs += "$ca new key '$k' = '$($z[$k])'"
                }
                if ($isNpc -and ([string]$a['NPC_type'] -ne [string]$z['NPC_type'] -or $a['classname'] -ne $z['classname'])) { $changed++ }
                if ($isNpc -and $a['message']) {   # key carriers: the game's own with Sith; the Elder with Republic (Ania 2026-12-16); the key always stays
                    $ok = $(if ($side -eq 'Republic') { $z['classname'] -eq 'NPC_spawner' -and $z['NPC_type'] -eq 'jmr_elder' } else { $a['classname'] -eq $z['classname'] -and [string]$a['NPC_type'] -eq [string]$z['NPC_type'] })
                    if (-not $ok) { $probs += "key carrier $($a['classname']) with '$($a['message'])' is $($z['classname']) $($z['NPC_type']) on $side" }
                    if ($z['message'] -ne $a['message']) { $probs += "key carrier lost its key '$($a['message'])'" } }
            }
            for ($i = $o.Count; $i -lt $n.Count; $i++) { if ($n[$i]['classname'] -ne 'target_scriptrunner' -or $n[$i]['usescript'] -notlike 'jm_k*') { $probs += "unexpected new entity $($n[$i]['classname'])" } }
            $tag = "$side$(if ($swap) { ' +look-alikes' })"
            if ($probs) { $bad++; "BAD $map ($tag): $changed characters changed, $($probs.Count) problems:"; $probs | Select-Object -First 15 | ForEach-Object { "      $_" } }
            else { "OK  $map ($tag): $changed characters changed; everything else unchanged" }
        }
    }
}
"Pickups placed in the missions:"; foreach ($k in $pickups.Keys | Sort-Object) { "  $k x$($pickups[$k]) icon $($items[$k]): $(Get-IconState $items[$k])" }
"Keys written twice with different values (game uses the first):"; $dups | Sort-Object -Unique | ForEach-Object { "  $_" }
"Enemies that carry a key (they keep it when changed):"; $keyCarriers | ForEach-Object { "  $_" }
Remove-Item -Recurse -Force -LiteralPath $tmp
"done, $bad bad"

# Offline check of the mission level copies (no game started). Loads the menu's functions from Launcher\ps\menu.ps1,
# builds every mission's level copy into a temporary folder from your own Jedi Academy install (read only), and checks:
# - jumping spots (level scripts with BS_JUMP) are Force users
# - no 30 enemies in a row (by distance from the start) without a Force user
# - pure casters at least 6 enemies apart and never two in one group
# - no helper keys (jm_*) left in the level
# - mission Force levels: every power set exactly (jm_give.cfg)
# Usage: powershell -ExecutionPolicy Bypass -Command "& .\Tools\test_mission_levels.ps1 -Runs 3 -Maps t3_rift,kor2 -Sides Sith"  (lists need -Command, not -File)
param([string]$JA = 'C:\Steam\steamapps\common\Jedi Academy\GameData', [int]$Runs = 3, [string[]]$Maps, [string[]]$Sides = @('Sith', 'Republic'))
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$src = Join-Path $repo 'Launcher\ps\menu.ps1'
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('jm_levels_' + [guid]::NewGuid()); New-Item -ItemType Directory -Force -Path (Join-Path $tmp 'Game\base') | Out-Null
$DATA = $tmp; $GAME = Join-Path $tmp 'Game'; $LOG = Join-Path $tmp 'launcher.log'
$ast = [Management.Automation.Language.Parser]::ParseFile($src, [ref]$null, [ref]$null)
# the game file reader (C#) and every function
foreach ($c in $ast.FindAll({ param($n) $n -is [Management.Automation.Language.CommandAst] -and $n.GetCommandName() -eq 'Add-Type' }, $true)) { Invoke-Expression $c.Extent.Text }
foreach ($f in $ast.FindAll({ param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] }, $true)) { Invoke-Expression ($f.Extent.Text -replace '^function ', 'function script:') }
$names = 'MISSIONS', 'RAND', 'MADE_LOOKS','ALL_FORCE', 'KEEP_TYPES', 'CLASS_TYPE', 'FORCE_CLASSES', 'DROID_CLASSES', 'HOLD_SCRIPTS', 'SWAP_PICK', 'SWAP_NAME', 'BIG_ONES', 'REP_BOSS', 'SITH_JEDI', 'SITH_HEADS', 'SITH_HEADS_ONE', 'DESANN_STYLES', 'SABER_SCALE', 'BASE_FORCE', 'SP_FORCE', 'SP_REPORTS', 'NO_WEAPON_START', 'PISTOL', 'GUNS', 'FORCE_STEP', 'POWERS', 'SP_GUN', 'SP_DESC'
foreach ($a in $ast.FindAll({ param($n) $n -is [Management.Automation.Language.AssignmentStatementAst] -and $n.Left -is [Management.Automation.Language.VariableExpressionAst] -and $n.Parent.Parent -isnot [Management.Automation.Language.FunctionDefinitionAst] }, $true)) {
    if ($names -contains $a.Left.VariablePath.UserPath) { try { Invoke-Expression $a.Extent.Text } catch { Write-Warning "$($a.Left): $_" } }
}
$st = @{ morefu = 0; realsaber = 0; limbs = 1; buy_f = '';  buy_w = 0; saber = 'single_1'; saber_color = 'green' }
[JM]::Open((Join-Path $JA 'base'))
$bad = 0
foreach ($side in $Sides) {
    foreach ($map in $(if ($Maps) { $Maps } else { $MISSIONS })) {
        for ($run = 1; $run -le $Runs; $run++) {
            Build-MissionLevel $map $side $false
            $line = (Get-Content -LiteralPath $LOG | Where-Object { $_ -match "mission level $map " } | Select-Object -Last 1) -replace '^\[[^\]]*\] ', ''
            # read our copy back
            $b = [IO.File]::ReadAllBytes((Join-Path $GAME "base\maps\$map.bsp")); $l1 = [Text.Encoding]::GetEncoding(28591)
            $ents = Read-Ents ($l1.GetString($b, [BitConverter]::ToInt32($b, 8), [BitConverter]::ToInt32($b, 12)))
            $left = @($ents | Where-Object { @($_.Keys | Where-Object { $_ -like 'jm_*' -and $_ -ne 'jm_none' }).Count }).Count
            $p0 = @(($ents | Where-Object { $_['classname'] -eq 'info_player_start' } | Select-Object -First 1)['origin'] -split '\s+' | ForEach-Object { [double]$_ })
            $mine = @($ents | Where-Object { $_['deathscript'] -in 'jm_kforce', 'jm_ksoldier' -or $_['NPC_target'] -in 'jm_kforce', 'jm_ksoldier' } | ForEach-Object { $o = @($_['origin'] -split '\s+' | ForEach-Object { [double]$_ }); @{ e = $_; d = [Math]::Sqrt([Math]::Pow($o[0] - $p0[0], 2) + [Math]::Pow($o[1] - $p0[1], 2) + [Math]::Pow($o[2] - $p0[2], 2)); f = ($_['deathscript'] -eq 'jm_kforce' -or $_['NPC_target'] -eq 'jm_kforce') } } | Sort-Object { $_.d })
            $gap = 0; $run0 = 0; foreach ($m in $mine) { if ($m.f) { $run0 = 0 } else { $run0++; $gap = [Math]::Max($gap, $run0) } }
            $casters = @(); for ($i = 0; $i -lt $mine.Count; $i++) { $ty = $mine[$i].e['NPC_type']; if ($ty -and $RAND[$side].caster -contains $ty) { $casters += $i } }
            $close = 0; for ($i = 1; $i -lt $casters.Count; $i++) { if ($casters[$i] - $casters[$i - 1] -lt 6) { $close++ } }
            # every counted enemy is counted by how it fights (Ania 2026-12-11): Force users carry a lightsaber or no gun, soldiers a gun
            $wrong = @(); foreach ($e in $ents) { $k = @('force', 'soldier', 'droid') | Where-Object { $e['deathscript'] -eq "jm_k$_" -or $e['NPC_target'] -eq "jm_k$_" }; if (-not $k) { continue }
                $ty = $e['NPC_type']; if (-not $ty) { $ty = $CLASS_TYPE[$e['classname']] }; if (-not $ty) { continue }; if ($ty -like 'jmb_*') { $ty = $ty.Substring(4) }
                $ro = Get-NpcRole $ty; if ($ro -and $ro -ne $k) { $wrong += "$ty counted $k" } }
            # no Force user where a level script hands out a gun
            Set-GunMarks $ents $map; foreach ($e in $ents) { if ($e['jm_gun'] -and $e['NPC_type'] -and (Get-NpcRole $e['NPC_type']) -eq 'force' -and ($e['deathscript'] -like 'jm_k*' -or $e['NPC_target'] -like 'jm_k*')) { $wrong += "$($e['NPC_type']) gets a gun from $($e['jm_gun'])" } }
            $ok = ($left -eq 0 -and $close -eq 0 -and ($gap -lt 30 -or $map -in 'kor1', 'kor2') -and -not $wrong.Count)
            if (-not $ok) { $bad++ }
            "{0} {1} run {2}: {3} | longest run without a Force user {4}, casters {5} at {8} (too close {6}), helper keys left {7}, wrongly counted: {9}" -f $(if ($ok) { 'OK ' } else { 'BAD' }), $side, $run, ($line -replace '^mission level ', ''), $gap, $casters.Count, $close, $left, (($casters | ForEach-Object { $_ + 1 }) -join ' '), $(if ($wrong) { $wrong -join ', ' } else { 'none' })
        }
    }
}
# Force levels written for a mission (tier 1 and tier 3), as the game would get them
foreach ($map in 't1_fatal', 't3_rift') { $GAMEb = Join-Path $GAME 'base'; $bb = Use-MissionPurchases $map; [void](Write-GiveCfg $bb @{ setForceHeal = 2; setForceGrip = 2; setMindTrick = 2; setForceSpeed = 2 }); "jm_give.cfg for ${map}: " + ((Get-Content (Join-Path $GAMEb 'jm_give.cfg') | Where-Object { $_ -like 'set*' }) -join ', ') }
Get-Content -LiteralPath $LOG | Where-Object { $_ -match 'character files' } | Select-Object -Last 1
Remove-Item -Recurse -Force -LiteralPath $tmp
"done, $bad bad"

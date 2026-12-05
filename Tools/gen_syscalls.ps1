# Writes a QVM engine call table (xx_syscalls.asm) from OpenJK's header enum and its xx_syscalls.c.
# Usage: gen_syscalls.ps1 -Header cg_public.h -Enum cgameImport_t -Calls cg_syscalls.c -Out cg_syscalls.asm
# Call number in the asm = -1 - enum value (the engine's convention for QVM system calls).
param([string]$Header, [string]$Enum, [string]$Calls, [string]$Out)
$ErrorActionPreference = 'Stop'
function Remove-Comments($t) { $t = [regex]::Replace($t, '(?s)/\*.*?\*/', ''); [regex]::Replace($t, '//[^\n]*', '') }
$h = Remove-Comments (Get-Content -LiteralPath $Header -Raw)
$m = [regex]::Match($h, "(?s)typedef\s+enum\s*\{(.*?)\}\s*$Enum\s*;")
if (-not $m.Success) { throw "enum $Enum not found" }
$val = @{}; $n = -1
foreach ($item in $m.Groups[1].Value.Split(',')) {
    $item = $item.Trim(); if (-not $item) { continue }
    if ($item -match '^(\w+)\s*=\s*(\d+)$') { $n = [int]$Matches[2]; $val[$Matches[1]] = $n }
    elseif ($item -match '^(\w+)$') { $n++; $val[$Matches[1]] = $n }
    else { throw "can't read enum item '$item'" }
}
$c = Remove-Comments (Get-Content -LiteralPath $Calls -Raw)
$lines = @('code')
foreach ($f in [regex]::Matches($c, '\b(trap_\w+)\s*\(([^;{}]*)\)\s*\{')) {
    $body = $c.Substring($f.Index + $f.Length)
    $q = [regex]::Match($body, 'Q_syscall\s*\(\s*(\w+)')
    if (-not $q.Success -or -not $val.ContainsKey($q.Groups[1].Value)) { Write-Warning "no call number for $($f.Groups[1].Value)"; continue }
    $lines += ('equ {0,-44} {1}' -f $f.Groups[1].Value, (-1 - $val[$q.Groups[1].Value]))
}
# C library helpers the engine does for the QVM (memset ... asin): the enum items from 100 on with a lower-case name
foreach ($k in $val.Keys | Where-Object { $_ -match '_(MEMSET|MEMCPY|STRNCPY|SIN|COS|ATAN2|SQRT|MATRIXMULTIPLY|ANGLEVECTORS|PERPENDICULARVECTOR|FLOOR|CEIL|ACOS|ASIN)$' } | Sort-Object { $val[$_] }) {
    $lines += ('equ {0,-44} {1}' -f ($k -replace '^[A-Z]+_', '').ToLower(), (-1 - $val[$k]))
}
[IO.File]::WriteAllText($Out, (($lines -join "`n") + "`n"))
"$Out : $($lines.Count - 1) calls"

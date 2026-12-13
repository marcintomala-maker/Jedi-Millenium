# Minimal compiler for Jedi Academy level scripts (ICARUS .IBI), no exe needed.
# Format from OpenJK code/icarus/BlockStream.cpp (GPLv2) and checked against
# the game's own compiled scripts: "IBI\0", float 1.57, then blocks
# [int id][int memberCount][byte flags] + members [int type][int size][data].
# Supported lines (one command per line, # = comment):
#   print "text"            -> ID_PRINT
#   wait <ms>               -> ID_WAIT
#   set <FIELD> <value>     -> ID_SET (number -> float, else string)
#   use "targetname"        -> ID_USE
#   run "scriptname"        -> ID_RUN
#   kill "targetname"       -> ID_KILL
#   if STRING FIELD = "text" -> ID_IF with get(STRING, "FIELD") = "text" (also FLOAT; = or ! or >)
#   end                     -> ID_BLOCK_END (closes the if)
# The if layout was checked against the game's own scripts (kor1/intro.ibi, t3_stamp/blow_tank_1.ibi):
# [36 size 4 float 36 (get)] [6 size 4 float type] [4 "FIELD"] [operator 17/18/15 size 4 data 0] [value].
# Usage: ibi_compile.ps1 -In script.txt -Out script.IBI
param([string]$In,[string]$Out)
$ErrorActionPreference='Stop'
$TK_STRING=4; $TK_FLOAT=6
$ID=@{ print=29; wait=23; set=26; use=30; run=32; kill=33 }
$ms=New-Object IO.MemoryStream; $bw=New-Object IO.BinaryWriter($ms)
$bw.Write([byte[]](73,66,73,0)); $bw.Write([single]1.57)
function Write-Member($v){
  $f=0.0
  if($v -isnot [string] -or ([double]::TryParse($v,[Globalization.NumberStyles]::Float,[Globalization.CultureInfo]::InvariantCulture,[ref]$f) -and $v -notmatch '^".*"$')){
    $bw.Write([int]$TK_FLOAT); $bw.Write([int]4); $bw.Write([single]$f)
  } else {
    $s=$v.Trim('"'); $b=[Text.Encoding]::ASCII.GetBytes($s+[char]0)
    $bw.Write([int]$TK_STRING); $bw.Write([int]$b.Length); $bw.Write($b)
  }
}
foreach($line in Get-Content $In){
  $l=$line.Trim(); if($l -eq '' -or $l.StartsWith('#')){ continue }
  $m=@([regex]::Matches($l,'"[^"]*"|\S+') | % Value)
  $cmd=$m[0].ToLower()
  if($cmd -eq 'end'){ $bw.Write([int]25); $bw.Write([int]0); $bw.Write([byte]0); continue }
  if($cmd -eq 'if'){
    $ty=@{ string=4; float=6 }[$m[1].ToLower()]; $op=@{ '='=17; '!'=18; '>'=15 }[$m[3]]; if(-not $ty -or -not $op -or $m.Count -ne 5){ throw "bad if: $l" }
    $bw.Write([int]38); $bw.Write([int]5); $bw.Write([byte]0)
    $bw.Write([int]36); $bw.Write([int]4); $bw.Write([single]36)
    $bw.Write([int]$TK_FLOAT); $bw.Write([int]4); $bw.Write([single]$ty)
    Write-Member ('"'+$m[2].Trim('"')+'"')
    $bw.Write([int]$op); $bw.Write([int]4); $bw.Write([int]0)
    if($ty -eq 4){ Write-Member ('"'+$m[4].Trim('"')+'"') } else { Write-Member $m[4] }
    continue
  }
  if(-not $ID.ContainsKey($cmd)){ throw "unknown command: $l" }
  $args2=@($m | Select -Skip 1)
  if($cmd -eq 'set'){ $args2=@('"'+$args2[0]+'"')+@($args2|Select -Skip 1) }
  $bw.Write([int]$ID[$cmd]); $bw.Write([int]$args2.Count); $bw.Write([byte]0)
  foreach($a in $args2){ Write-Member $a }
}
$bw.Flush(); [IO.File]::WriteAllBytes($Out,$ms.ToArray()); "wrote $Out ($($ms.Length) bytes)"

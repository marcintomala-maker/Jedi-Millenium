# One time: a Desktop shortcut "Jedi Millennium" with the Jedi Academy icon
# (a .cmd file can't have its own icon, a shortcut can).
try {
    $desk = [Environment]::GetFolderPath('Desktop')
    # JM_ENTRY / JM_LNKNAME: set by the Godot start window (test build), so the shortcut opens that window
    $name = $(if ($env:JM_LNKNAME) { $env:JM_LNKNAME } else { 'Jedi Millennium' })
    $target = $(if ($env:JM_ENTRY -and (Test-Path -LiteralPath $env:JM_ENTRY)) { $env:JM_ENTRY } else { $env:JM_SELF })
    $lnk = Join-Path $desk ($name + '.lnk')
    $sh = New-Object -ComObject WScript.Shell
    $s = $sh.CreateShortcut($lnk)
    $s.TargetPath = $target
    $s.WorkingDirectory = Split-Path -Parent $target
    $s.IconLocation = (Join-Path $env:JM_GAME 'jasp.exe') + ',0'
    $s.Description = 'Jedi Millennium - Quick Play for Jedi Academy'
    $s.Save()
    Set-Content -LiteralPath (Join-Path $env:JM_GAME 'shortcut.done') -Value $lnk
    Write-Output ('shortcut ' + $lnk)
} catch {
    Write-Output ('no shortcut: ' + $_)
}

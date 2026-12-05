# One time: a Desktop shortcut "Jedi Millenium" with the Jedi Academy icon
# (a .cmd file can't have its own icon, a shortcut can).
try {
    $desk = [Environment]::GetFolderPath('Desktop')
    $lnk = Join-Path $desk 'Jedi Millenium.lnk'
    $sh = New-Object -ComObject WScript.Shell
    $s = $sh.CreateShortcut($lnk)
    $s.TargetPath = $env:JM_SELF
    $s.WorkingDirectory = Split-Path -Parent $env:JM_SELF
    $s.IconLocation = (Join-Path $env:JM_GAME 'jasp.exe') + ',0'
    $s.Description = 'Jedi Millenium - Quick Play for Jedi Academy'
    $s.Save()
    Set-Content -LiteralPath (Join-Path $env:JM_GAME 'shortcut.done') -Value $lnk
    Write-Output ('shortcut ' + $lnk)
} catch {
    Write-Output ('no shortcut: ' + $_)
}

@echo off
rem ==========================================================================
rem  Jedi Millennium Launcher
rem  First run: finds Star Wars Jedi Knight: Jedi Academy and builds a small
rem  private game folder inside "Jedi Millennium Data" (the game's own program
rem  files, about 7 MB; the big game data is read from your install).
rem  Your Jedi Academy installation (Steam or GOG) is only read, never changed.
rem  Later starts open the Jedi Millennium main menu straight away.
rem ==========================================================================
setlocal EnableExtensions DisableDelayedExpansion
title Jedi Millennium
cd /d "%~dp0"
rem  This file sits inside "Jedi Millennium Data" (players only see "Jedi Millennium")
set "DATA=%~dp0"
set "DATA=%DATA:~0,-1%"
set "MOD=%DATA%\Mod"
set "GAME=%DATA%\Game"
set "LOG=%DATA%\launcher.log"
set "PS=powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command"
set "JM_SELF=%~f0"
set "JM_DATA=%DATA%"
set "JM_GAME=%GAME%"
for /f %%a in ('echo prompt $E^| cmd') do set "ESC=%%a"

if not exist "%DATA%" mkdir "%DATA%"
echo [%date% %time%] start %*> "%LOG%"
if /i "%~1"=="/setup" goto setup
if not exist "%GAME%\setup.ok" goto setup
if not exist "%GAME%\jasp.exe" goto setup
set "JA="
set /p JA=<"%GAME%\japath.txt"
if not exist "%JA%\base\assets0.pk3" goto moved
call :startmenu
exit /b 0

:moved
mode con: cols=96 lines=30 >nul 2>&1
call :banner
echo(  %ESC%[91mJedi Millennium can't find your Jedi Academy folder any more.%ESC%[0m
echo(  Did it move? Let's find it again.
echo.
del /q "%GAME%\setup.ok" >nul 2>&1
goto findit

rem --------------------------------------------------------------------------
:setup
mode con: cols=96 lines=30 >nul 2>&1
call :banner
echo(  %ESC%[93mFIRST TIME SETUP%ESC%[0m
echo(  Works with Star Wars Jedi Knight: Jedi Academy from Steam or GOG.
echo(  It sets up the game in the "Jedi Millennium Data" folder and puts a
echo(  "Jedi Millennium" shortcut on your Desktop.
echo.
:findit
echo(  Looking for Jedi Academy: Steam and GOG libraries, Program Files,
echo(  Games and other common folders on drives C, D, E, F, G and H...
echo.
set "JA="
for /f "usebackq delims=" %%P in (`%PS% "iex (Get-Content -Raw -LiteralPath '%MOD%\findja.txt')" 2^>nul`) do if not defined JA set "JA=%%P"
if defined JA goto foundja
echo(  %ESC%[91mCouldn't find it in any of the usual places.%ESC%[0m
goto askja

:foundja
echo(  %ESC%[93mFound Jedi Academy here:%ESC%[0m
echo.
echo     %JA%
echo.
rem  JM_YES=1 skips this question (used for automatic tests)
if defined JM_YES goto haveja
<nul set /p "=%ESC%[93m  Is this right? Press Y for yes or N to pick another folder: %ESC%[0m"
choice /c YN /n
if errorlevel 2 set "JA="
if defined JA goto haveja

:askja
echo.
echo   Please show Jedi Millennium where Jedi Academy is installed:
echo   open that folder in File Explorer, drag it into this window,
echo   then press Enter.
echo   (It's the folder that has the GameData folder in it.)
echo.
set "JA="
set /p "JA=  > "
if not defined JA goto askja
set JA=%JA:"=%
if "%JA:~-1%"=="\" set "JA=%JA:~0,-1%"
if exist "%JA%\GameData\jasp.exe" set "JA=%JA%\GameData"
if exist "%JA%\jasp.exe" if exist "%JA%\base\assets0.pk3" goto haveja
echo.
echo(  %ESC%[91mThat folder doesn't look like Jedi Academy.%ESC%[0m Please try again.
goto askja

:haveja
echo JA=%JA%>> "%LOG%"
echo.
if exist "%GAME%" rmdir /s /q "%GAME%"
mkdir "%GAME%\base"
robocopy "%JA%" "%GAME%" *.exe *.dll /NFL /NDL /NJH /NJS /NP >> "%LOG%" 2>&1
robocopy "%JA%\base" "%GAME%\base" *.dll /NFL /NDL /NJH /NJS /NP >> "%LOG%" 2>&1
> "%GAME%\steam_appid.txt" echo 6020
if exist "%GAME%\jasp.exe" if exist "%GAME%\jamp.exe" goto copied
echo(  %ESC%[91mSomething went wrong while copying the game files.%ESC%[0m
echo   Please start Jedi Millennium again. If it happens again, your disk may be full.
echo   (Details for the curious: Jedi Millennium Data\launcher.log)
pause
exit /b 1
:copied
echo(  %ESC%[93m[1/2]%ESC%[0m Game ready (your Jedi Academy files were only read, not changed).
> "%GAME%\japath.txt" echo %JA%
%PS% "iex (Get-Content -Raw -LiteralPath '%MOD%\shortcut.txt')" >> "%LOG%" 2>&1
> "%GAME%\setup.ok" echo 1
if exist "%GAME%\shortcut.done" echo(  %ESC%[93m[2/2]%ESC%[0m Desktop shortcut "Jedi Millennium" created.
if not exist "%GAME%\shortcut.done" echo(  %ESC%[93m[2/2]%ESC%[0m Windows didn't allow a Desktop shortcut - start "Jedi Millennium" in its folder.
echo.
echo(  %ESC%[92mAll done! Starting Jedi Millennium... may the Force be with you!%ESC%[0m
echo setup ok>> "%LOG%"
timeout /t 2 /nobreak >nul
call :startmenu
exit /b 0

rem --------------------------------------------------------------------------
rem  The main menu is a PowerShell window (no new program files: Smart App
rem  Control friendly). It starts the game for each mode and comes back after.
:startmenu
set "JM_JA=%JA%"
%PS% "Start-Process powershell -WindowStyle Hidden -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-Command','iex (Get-Content -Raw -LiteralPath $env:JM_DATA\Mod\menu.txt)'" >> "%LOG%" 2>&1
exit /b 0

rem --------------------------------------------------------------------------
:banner
cls
echo(
echo(%ESC%[93m        _ _____ ____ ___   __  __ ___ _     _     _____ _   _ ___ _   _ __  __%ESC%[0m
echo(%ESC%[93m       ^| ^| ____^|  _ \_ _^| ^|  \/  ^|_ _^| ^|   ^| ^|   ^| ____^| \ ^| ^|_ _^| ^| ^| ^|  \/  ^|%ESC%[0m
echo(%ESC%[93m    _  ^| ^|  _^| ^| ^| ^| ^| ^|  ^| ^|\/^| ^|^| ^|^| ^|   ^| ^|   ^|  _^| ^|  \^| ^|^| ^|^| ^| ^| ^| ^|\/^| ^|%ESC%[0m
echo(%ESC%[93m   ^| ^|_^| ^| ^|___^| ^|_^| ^| ^|  ^| ^|  ^| ^|^| ^|^| ^|___^| ^|___^| ^|___^| ^|\  ^|^| ^|^| ^|_^| ^| ^|  ^| ^|%ESC%[0m
echo(%ESC%[93m    \___/^|_____^|____/___^| ^|_^|  ^|_^|___^|_____^|_____^|_____^|_^| \_^|___^|\___/^|_^|  ^|_^|%ESC%[0m
echo(%ESC%[91m  ---------------------------------------------------------------------------------%ESC%[0m
echo(%ESC%[37m                 Quick Play for Star Wars Jedi Knight: Jedi Academy.%ESC%[0m
echo(%ESC%[93m             INSTA-PLAY  ^|^|^|  INSTA-SABER  ^|^|^|  INSTA-DOPAMINE%ESC%[0m
echo(%ESC%[91m  ---------------------------------------------------------------------------------%ESC%[0m
echo(
exit /b 0

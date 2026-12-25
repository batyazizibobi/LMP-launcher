@echo off
setlocal EnableDelayedExpansion

rem REQDIR is now the folder where THIS bat file lives,
rem so the launcher works for every user and every drive.
set "REQDIR=%~dp0"
if "%REQDIR:~-1%"=="\" set "REQDIR=%REQDIR:~0,-1%"
set "CFGDIR=%REQDIR%\Cash LMP"
set "APPS=%CFGDIR%\apps.cfg"
set "COLORCFG=%CFGDIR%\color.cfg"
set "KEYFILE=%REQDIR%\Key.bat"

rem ================= KEY CHECK =================
if not exist "%KEYFILE%" goto denied
findstr /i "KEYMASTERVAILED" "%KEYFILE%" >nul 2>&1 || goto denied

rem ================= COLOR =================
if not exist "%CFGDIR%" mkdir "%CFGDIR%"
set "CLR=9"
if exist "%COLORCFG%" set /p CLR=<"%COLORCFG%"
color %CLR% >nul 2>&1 || color 9
title LMP Launcher

if not exist "%APPS%" call :firstscan
goto load

rem ================= FIRST RUN: SCAN COMMON APPS =================
:firstscan
type nul > "%APPS%"
if exist "C:\Program Files\Opera\launcher.exe" >>"%APPS%" echo Opera=C:\Program Files\Opera\launcher.exe
if exist "C:\Program Files (x86)\Steam\steam.exe" >>"%APPS%" echo Steam=C:\Program Files (x86)\Steam\steam.exe
if exist "%LOCALAPPDATA%\Discord\Update.exe" >>"%APPS%" echo Discord=%LOCALAPPDATA%\Discord\Update.exe
for /d %%V in ("%LOCALAPPDATA%\Roblox\Versions\*") do if exist "%%V\RobloxPlayerBeta.exe" >>"%APPS%" echo Roblox=%%V\RobloxPlayerBeta.exe
goto :eof

rem ================= MAIN MENU =================
:load
cls
echo  ===================================
echo            LMP LAUNCHER
echo  ===================================
echo.
set "CNT=0"
if exist "%APPS%" for /f "usebackq tokens=1* delims==" %%A in ("%APPS%") do (
    set /a CNT+=1
    set "APP_NAME!CNT!=%%A"
    set "APP_PATH!CNT!=%%B"
)
if "%CNT%"=="0" echo   No apps yet. Use [A] to add one.
echo.
for /l %%I in (1,1,%CNT%) do echo    %%I. !APP_NAME%%I!
echo.
echo   [A] Add app      [E] Edit path    [D] Delete app
echo   [S] Search       [K] Clean cache  [C] Color
echo   [0] Exit
echo.
set "CHOICE="
set /p "CHOICE=Select: "
if not defined CHOICE goto load
if "%CHOICE%"=="0" exit
if /i "%CHOICE%"=="A" goto addapp
if /i "%CHOICE%"=="E" goto editapp
if /i "%CHOICE%"=="D" goto delapp
if /i "%CHOICE%"=="S" goto search_direct
if /i "%CHOICE%"=="K" goto cleancache
if /i "%CHOICE%"=="C" goto setcolor
echo %CHOICE%| findstr /r "^[0-9]*$" >nul || goto load
if %CHOICE% GTR %CNT% goto load
set "TO_RUN=!APP_PATH%CHOICE%!"
if not exist "%TO_RUN%" (
    echo.
    echo   [X] File not found: %TO_RUN%
    echo       Fix the path with [E] Edit path.
    echo.
    pause
    goto load
)
start "" "%TO_RUN%"
goto load

rem ================= ADD APP =================
:addapp
cls
echo  ===================================
echo               ADD APP
echo  ===================================
echo.
echo   1. Type the full path to the file (.exe, .bat, .lnk)
echo   2. Type S - and the launcher will find it on disk
echo   3. Press Enter to go back
echo.
set "NEWPATH="
set /p "NEWPATH=Path or S: "
if not defined NEWPATH goto load
set "NEWPATH=%NEWPATH:"=%"
if /i "%NEWPATH%"=="S" (
    set "SEARCHMODE=ADD"
    goto search
)
if not exist "%NEWPATH%" (
    echo.
    echo   [X] File not found: %NEWPATH%
    echo.
    pause
    goto addapp
)
goto getname

:getname
echo.
set "NEWNAME="
set /p "NEWNAME=Display name (Enter = file name): "
if not defined NEWNAME for %%F in ("%NEWPATH%") do set "NEWNAME=%%~nF"
if exist "%APPS%" findstr /i /c:"=%NEWPATH%" "%APPS%" >nul 2>&1 && (
    echo.
    echo   [!] This app is already in the list.
    echo.
    pause
    goto load
)
>>"%APPS%" echo %NEWNAME%=%NEWPATH%
echo.
echo   [OK] Added: %NEWNAME%
timeout /t 2 >nul
goto load

rem ================= EDIT PATH =================
:editapp
cls
echo  ===================================
echo              EDIT PATH
echo  ===================================
echo.
if "%CNT%"=="0" (
    echo   No apps to edit.
    echo.
    pause
    goto load
)
for /l %%I in (1,1,%CNT%) do echo    %%I. !APP_NAME%%I!  -  !APP_PATH%%I!
echo.
set "EC="
set /p "EC=Number to edit (0=back): "
if not defined EC goto editapp
if "%EC%"=="0" goto load
echo %EC%| findstr /r "^[0-9]*$" >nul || goto editapp
if %EC% GTR %CNT% goto editapp
set "EIDX=%EC%"
echo.
echo   Current: !APP_PATH%EIDX%!
echo.
echo   Type the new full path, or S - and the launcher
echo   will find the file on disk automatically.
echo.
set "NEWPATH="
set /p "NEWPATH=New path or S: "
if not defined NEWPATH goto load
set "NEWPATH=%NEWPATH:"=%"
if /i "%NEWPATH%"=="S" (
    set "SEARCHMODE=EDIT"
    goto search
)
if not exist "%NEWPATH%" (
    echo.
    echo   [X] File not found: %NEWPATH%
    echo.
    pause
    goto editapp
)
goto applyedit

:applyedit
set "TMPF=%TEMP%\lmp_apps.tmp"
type nul > "%TMPF%"
set "IDX=0"
for /f "usebackq tokens=1* delims==" %%A in ("%APPS%") do (
    set /a IDX+=1
    if !IDX!==%EIDX% (
        >>"%TMPF%" echo !APP_NAME%EIDX%!=%NEWPATH%
    ) else (
        >>"%TMPF%" echo %%A=%%B
    )
)
move /y "%TMPF%" "%APPS%" >nul
echo.
echo   [OK] Path updated.
timeout /t 2 >nul
goto load

rem ================= DELETE APP =================
:delapp
cls
echo  ===================================
echo             DELETE APP
echo  ===================================
echo.
if "%CNT%"=="0" (
    echo   No apps to delete.
    echo.
    pause
    goto load
)
for /l %%I in (1,1,%CNT%) do echo    %%I. !APP_NAME%%I!
echo.
set "DC="
set /p "DC=Number to delete (0=back): "
if not defined DC goto delapp
if "%DC%"=="0" goto load
echo %DC%| findstr /r "^[0-9]*$" >nul || goto delapp
if %DC% GTR %CNT% goto delapp
set "TMPF=%TEMP%\lmp_apps.tmp"
type nul > "%TMPF%"
set "IDX=0"
for /f "usebackq tokens=1* delims==" %%A in ("%APPS%") do (
    set /a IDX+=1
    if not !IDX!==%DC% >>"%TMPF%" echo %%A=%%B
)
move /y "%TMPF%" "%APPS%" >nul
echo.
echo   [OK] Deleted.
timeout /t 2 >nul
goto load

rem ================= SEARCH (direct from menu) =================
:search_direct
set "SEARCHMODE=ADD"

rem ================= SEARCH ENGINE =================
:search
cls
echo  ===================================
echo          SEARCH APP ON DISK
echo  ===================================
echo.
set "FNAME="
set /p "FNAME=Part of the file name (e.g. opera): "
if not defined FNAME goto load
set "FNAME=%FNAME:"=%"
echo.
echo   Searching. Please wait...
set "RESULTS=%TEMP%\lmp_search.tmp"
type nul > "%RESULTS%"
dir /s /b "%USERPROFILE%\Desktop\*%FNAME%*.exe" >>"%RESULTS%" 2>nul
dir /s /b "%USERPROFILE%\Desktop\*%FNAME%*.lnk" >>"%RESULTS%" 2>nul
dir /s /b "C:\Program Files\*%FNAME%*.exe" >>"%RESULTS%" 2>nul
dir /s /b "C:\Program Files (x86)\*%FNAME%*.exe" >>"%RESULTS%" 2>nul
dir /s /b "%LOCALAPPDATA%\Programs\*%FNAME%*.exe" >>"%RESULTS%" 2>nul
dir /s /b "%LOCALAPPDATA%\*%FNAME%*.exe" >>"%RESULTS%" 2>nul
dir /s /b "%APPDATA%\*%FNAME%*.exe" >>"%RESULTS%" 2>nul
set "CNT2=0"
for /f "usebackq delims=" %%L in ("%RESULTS%") do set /a CNT2+=1
if "%CNT2%"=="0" (
    echo.
    echo   [X] Nothing found for: %FNAME%
    echo.
    del "%RESULTS%" >nul 2>&1
    pause
    goto load
)
echo.
echo   Found %CNT2% file(s). Showing first 30:
echo.
set "SHOWN=0"
for /f "usebackq delims=" %%L in ("%RESULTS%") do (
    set /a SHOWN+=1
    if !SHOWN! LEQ 30 echo    [!SHOWN!] %%L
)
echo.

:s_pick
set "SC="
set /p "SC=Number (0=cancel): "
if not defined SC goto s_pick
if "%SC%"=="0" (
    del "%RESULTS%" >nul 2>&1
    goto load
)
echo %SC%| findstr /r "^[0-9]*$" >nul || goto s_pick
if %SC% GTR %CNT2% goto s_pick
if %SC% GTR 30 goto s_pick
set /a SKIPN=%SC%-1
set "TARGET="
for /f "usebackq skip=%SKIPN% delims=" %%L in ("%RESULTS%") do (
    if not defined TARGET set "TARGET=%%L"
)
del "%RESULTS%" >nul 2>&1
if not exist "%TARGET%" (
    echo.
    echo   [X] Not accessible: %TARGET%
    echo.
    pause
    goto search
)
echo.
echo   Found: %TARGET%
set "NEWPATH=%TARGET%"
if "%SEARCHMODE%"=="EDIT" goto applyedit
goto getname

rem ================= CLEAN CACHE =================
:cleancache
cls
echo  ===================================
echo            CLEAN CACHE
echo  ===================================
echo.
echo   [1] Clean ALL (Roblox, Opera, Steam, Discord)
echo   [2] Roblox only
echo   [3] Opera only
echo   [4] Steam only
echo   [5] Discord only
echo   [0] Back
echo.
tasklist /fi "imagename eq RobloxPlayerBeta.exe" 2>nul | find /i "RobloxPlayerBeta" >nul && set "RUNROB=1"
tasklist /fi "imagename eq opera.exe" 2>nul | find /i "opera" >nul && set "RUNOP=1"
tasklist /fi "imagename eq steam.exe" 2>nul | find /i "steam" >nul && set "RUNST=1"
tasklist /fi "imagename eq Discord.exe" 2>nul | find /i "Discord" >nul && set "RUNDC=1"
set "BUSY="
if defined RUNROB set "BUSY=Roblox "
if defined RUNOP set "BUSY=%BUSY%Opera "
if defined RUNST set "BUSY=%BUSY%Steam "
if defined RUNDC set "BUSY=%BUSY%Discord "
if defined BUSY (
    echo   [!] Running: %BUSY%
    echo       Close them first, or cache files will stay locked.
    echo.
)
set "CC="
set /p "CC=Select: "
if not defined CC goto load
if "%CC%"=="0" goto load
if "%CC%"=="1" call :do_clean r o s d & goto cc_done
if "%CC%"=="2" call :do_clean r & goto cc_done
if "%CC%"=="3" call :do_clean o & goto cc_done
if "%CC%"=="4" call :do_clean s & goto cc_done
if "%CC%"=="5" call :do_clean d & goto cc_done
goto cleancache

:cc_done
echo.
echo   [OK] Done.
pause
goto load

:do_clean
echo %1 | find "r" >nul && call :clean_one "%LOCALAPPDATA%\Roblox\rbx-storage" Roblox
echo %1 | find "o" >nul && call :clean_one "%LOCALAPPDATA%\Opera Software\Opera Stable\Cache" Opera
echo %1 | find "o" >nul && call :clean_one "%LOCALAPPDATA%\Opera Software\Opera Stable\Code Cache" Opera
echo %1 | find "o" >nul && call :clean_one "%LOCALAPPDATA%\Opera Software\Opera Stable\GPUCache" Opera
echo %1 | find "s" >nul && call :clean_one "C:\Program Files (x86)\Steam\htmlcache" Steam
echo %1 | find "s" >nul && call :clean_one "C:\Program Files (x86)\Steam\appcache\httpcache" Steam
echo %1 | find "d" >nul && call :clean_one "%LOCALAPPDATA%\Discord\Cache" Discord
echo %1 | find "d" >nul && call :clean_one "%LOCALAPPDATA%\Discord\Code Cache" Discord
echo %1 | find "d" >nul && call :clean_one "%LOCALAPPDATA%\Discord\GPUCache" Discord
goto :eof

:clean_one
if not exist "%~1" goto :eof
rd /s /q "%~1" >nul 2>&1
if not exist "%~1" (
    echo    [OK] %~2: %~1
) else (
    echo    [!]  %~2: could not clean %~1
)
goto :eof

rem ================= COLOR =================
:setcolor
cls
echo  ===================================
echo               COLOR
echo  ===================================
echo.
echo   Code = background + text. Examples:
echo   9 = blue bg, white text   A = green bg
echo   E = yellow bg             F = white bg
echo   1 blue  2 green  3 cyan  4 red  5 purple
echo   6 yellow 7 white  8 gray  0 black
echo.
set "NC="
set /p "NC=New color code (0=back): "
if not defined NC goto load
if "%NC%"=="0" goto load
color %NC% >nul 2>&1 && (
    echo %NC%>"%COLORCFG%"
    echo.
    echo   [OK] Color set.
    timeout /t 1 >nul
    goto load
)
echo.
echo   [X] Bad color code. Try 9, A, E or F.
echo.
pause
goto setcolor

rem ================= ACCESS DENIED =================
:denied
color 4F
cls
echo.
echo  ===================================
echo            ACCESS DENIED
echo  ===================================
echo.
echo   you must go to have key.bat from README
echo   must be next to this launcher, in:
echo.
echo   %REQDIR%
echo.
echo   Returning to Windows...
timeout /t 5 >nul
exit

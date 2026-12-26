@echo off
rem  3_PAL_GERILME.bat - stress and natural frequencies of one propeller blade in ANSYS Mechanical APDL, without a window.
rem  Run after 1_FLUENT.bat it takes the air's pressure from Fluent, otherwise the load the app found.
rem  A double click starts it. In a command line "3_PAL_GERILME.bat /b" ends without waiting for a key.

setlocal
chcp 65001 >nul
cd /d "%~dp0"
set RESULT=1
set LANG_=en
if exist veri\dil.txt set /p LANG_=<veri\dil.txt

call betik\mapdl_bul.bat
if not defined SOLVER_PYTHON (
  type "betik\mesaj\mapdl_yok_%LANG_%.txt"
  goto done
)
type "betik\mesaj\gerilme_basladi_%LANG_%.txt"
echo Ansys %SOLVER_NO%, %SOLVER_CORES%

rem  ANSYS works in the folder "calisma" and reads its instructions from betik\gerilme.inp
if not exist calisma md calisma
if not exist sonuc md sonuc
if exist sonuc\pal_apdl.csv del sonuc\pal_apdl.csv
if exist sonuc\pal_dugum.csv del sonuc\pal_dugum.csv
if exist calisma\cozum.txt del calisma\cozum.txt
"%SOLVER_PYTHON%" -I betik\gerilme.py yuk
if errorlevel 1 (
  type "betik\mesaj\gerilme_yuk_%LANG_%.txt"
  goto done
)
pushd calisma
"%SOLVER_EXE%" -b -smp -np %SOLVER_CORES% -j pal -i ..\betik\gerilme.inp -o basla.txt >nul 2>&1
popd

rem  the last line of the results tells that ANSYS came to the end
findstr /b "end," sonuc\pal_apdl.csv >nul 2>&1
if errorlevel 1 goto why
if exist calisma\basla.txt del calisma\basla.txt
"%SOLVER_PYTHON%" -I betik\gerilme.py tablo
if errorlevel 1 (type "betik\mesaj\gerilme_tablo_%LANG_%.txt") else set RESULT=0
goto done

rem  basla.txt is the first page of ANSYS. It names the owner of the licence, so it is deleted here.
:why
set REASON=durdu
findstr /i /c:"license not available" calisma\basla.txt >nul 2>&1 && set REASON=lisans
findstr /i /c:"problem size" calisma\cozum.txt >nul 2>&1 && set REASON=sinir
if exist calisma\basla.txt del calisma\basla.txt
type "betik\mesaj\gerilme_%REASON%_%LANG_%.txt"
if "%REASON%"=="durdu" if exist calisma\cozum.txt findstr /c:"*** ERROR" /c:"*** FATAL" calisma\cozum.txt

:done
echo.
if /i not "%~1"=="/b" pause
exit /b %RESULT%

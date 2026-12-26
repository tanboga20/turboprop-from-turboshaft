@echo off
rem  1_MAPDL.bat - solves the housing in ANSYS Mechanical APDL without a window and writes the comparison.
rem  A double click starts it. In a command line "1_MAPDL.bat /b" ends without waiting for a key.

setlocal
chcp 65001 >nul
cd /d "%~dp0"
set RESULT=1
set LANG_=en
if exist veri\dil.txt set /p LANG_=<veri\dil.txt

call betik\ansys_bul.bat
if not defined ANSYS_NO (
  type "betik\mesaj\ansys_yok_%LANG_%.txt"
  goto done
)
type "betik\mesaj\basladi_%LANG_%.txt"
echo ANSYS %ANSYS_NO%, CPU: %CORES%

rem  ANSYS works in the folder "calisma" and reads its instructions from betik\coz.inp
if not exist calisma md calisma
if not exist sonuc md sonuc
if exist sonuc\mapdl.csv del sonuc\mapdl.csv
if exist calisma\cozum.txt del calisma\cozum.txt
pushd calisma
"%ANSYS_ROOT%\ansys\bin\winx64\ANSYS%ANSYS_NO%.exe" -b -smp -np %CORES% -j govde -i ..\betik\coz.inp -o basla.txt >nul 2>&1
popd

rem  the last line of the results tells that ANSYS came to the end
findstr /b "end," sonuc\mapdl.csv >nul 2>&1
if not errorlevel 1 goto table
call betik\neden.bat
goto done

:table
del calisma\basla.txt
"%ANSYS_PYTHON%" -I betik\tablo.py mapdl
if errorlevel 1 (type "betik\mesaj\tablo_yok_%LANG_%.txt") else set RESULT=0

:done
echo.
if /i not "%~1"=="/b" pause
exit /b %RESULT%

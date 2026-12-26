@echo off
rem  4_PERVANE.bat - calculates the housing together with the propeller shaft on its bearings and the turning
rem  propeller, in ANSYS Mechanical APDL without a window, and writes the comparison. A double click starts it.
rem  In a command line "4_PERVANE.bat /b" ends without waiting for a key.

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

rem  ANSYS works in the folder "calisma": first the shaft alone (betik\mil.inp), then with the housing (betik\pervane.inp)
if not exist calisma md calisma
if not exist sonuc md sonuc
if exist sonuc\pervane.csv del sonuc\pervane.csv
if exist calisma\cozum.txt del calisma\cozum.txt
if exist calisma\cozum_mil.txt del calisma\cozum_mil.txt
pushd calisma
"%ANSYS_ROOT%\ansys\bin\winx64\ANSYS%ANSYS_NO%.exe" -b -smp -np 2 -j mil -i ..\betik\mil.inp -o basla.txt >nul 2>&1
if exist yay.parm "%ANSYS_ROOT%\ansys\bin\winx64\ANSYS%ANSYS_NO%.exe" -b -smp -np %CORES% -j pervane -i ..\betik\pervane.inp -o basla.txt >nul 2>&1
if exist yay.parm del yay.parm
popd

rem  the last line of the results tells that ANSYS came to the end
findstr /b "end," sonuc\pervane.csv >nul 2>&1
if not errorlevel 1 goto table
if not exist calisma\cozum.txt if exist calisma\cozum_mil.txt copy /y calisma\cozum_mil.txt calisma\cozum.txt >nul
call betik\neden.bat
goto done

:table
del calisma\basla.txt
"%ANSYS_PYTHON%" -I betik\tablo.py pervane
if errorlevel 1 (type "betik\mesaj\tablo_yok_%LANG_%.txt") else set RESULT=0

:done
echo.
if /i not "%~1"=="/b" pause
exit /b %RESULT%

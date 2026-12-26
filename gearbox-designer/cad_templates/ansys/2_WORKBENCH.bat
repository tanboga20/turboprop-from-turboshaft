@echo off
rem  2_WORKBENCH.bat - makes a project of ANSYS Workbench with the housing, its loads and its supports,
rem  solves it and writes the comparison. Afterwards the project can be opened: proje\govde.wbpj
rem  A double click starts it. In a command line "2_WORKBENCH.bat /b" ends without waiting for a key.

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
type "betik\mesaj\proje_%LANG_%.txt"
echo ANSYS %ANSYS_NO%, CPU: %CORES%

rem  Workbench reads its instructions from betik\proje.wbjn, which finds this folder by the variable GEAR_FOLDER
if not exist calisma md calisma
if not exist sonuc md sonuc
if exist sonuc\workbench.csv del sonuc\workbench.csv
if exist sonuc\isil_workbench.csv del sonuc\isil_workbench.csv
if exist calisma\proje.txt del calisma\proje.txt
set "GEAR_FOLDER=%CD%"
"%ANSYS_ROOT%\Framework\bin\Win64\RunWB2.exe" -B -R "%CD%\betik\proje.wbjn" >nul 2>&1

findstr /b "end," sonuc\workbench.csv >nul 2>&1
if not errorlevel 1 goto table
type "betik\mesaj\proje_durdu_%LANG_%.txt"
if exist calisma\proje.txt type calisma\proje.txt
goto done

:table
"%ANSYS_PYTHON%" -I betik\tablo.py workbench
if errorlevel 1 (type "betik\mesaj\tablo_yok_%LANG_%.txt") else set RESULT=0
rem  the temperatures, solved as well when the housing comes from CATIA
if exist sonuc\isil_workbench.csv "%ANSYS_PYTHON%" -I betik\tablo.py isil_workbench
type "betik\mesaj\proje_hazir_%LANG_%.txt"

:done
echo.
if /i not "%~1"=="/b" pause
exit /b %RESULT%

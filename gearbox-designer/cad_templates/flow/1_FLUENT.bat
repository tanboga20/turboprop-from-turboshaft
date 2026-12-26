@echo off
rem  1_FLUENT.bat - solves the flow round one propeller blade in Ansys Fluent and writes the table and the loads.
rem  A double click starts it. In a command line "1_FLUENT.bat /b" ends without waiting for a key.

setlocal
chcp 65001 >nul
cd /d "%~dp0"
set RESULT=1
set LANG_=en
if exist veri\dil.txt set /p LANG_=<veri\dil.txt

call betik\fluent_bul.bat
if not defined SOLVER_PYTHON (
  type "betik\mesaj\ansys_yok_%LANG_%.txt"
  goto done
)
type "betik\mesaj\basladi_%LANG_%.txt"
echo Ansys %SOLVER_NO%, %SOLVER_CORES%

rem  Fluent works in the folder "calisma" and reads its instructions from betik\coz.jou
if not exist calisma md calisma
if not exist sonuc md sonuc
for %%F in (gidis.out pal_yuzey.csv karsilastirma.txt pal_yuku.csv gobek_yuku.csv yukler.inp) do if exist sonuc\%%F del sonuc\%%F
rem  a variable FLUENT that Windows may hold from an older version is not handed on
set FLUENT=
pushd calisma
"%SOLVER_PYTHON%" -I ..\betik\baslat.py "%SOLVER_EXE%" %SOLVER_CORES%
set ENDED=%ERRORLEVEL%
popd
if %ENDED% equ 3 (
  type "betik\mesaj\baslamadi_%LANG_%.txt"
  goto done
)

rem  the surface of the blade is the last thing Fluent writes
if not exist sonuc\pal_yuzey.csv (
  type "betik\mesaj\cozum_yok_%LANG_%.txt"
  goto done
)
"%SOLVER_PYTHON%" -I betik\tablo.py
if errorlevel 1 (type "betik\mesaj\tablo_yok_%LANG_%.txt") else set RESULT=0

:done
echo.
if /i not "%~1"=="/b" pause
exit /b %RESULT%

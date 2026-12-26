@echo off
rem  ansys_bul.bat - finds ANSYS on this computer, called by 1_MAPDL.bat and 2_WORKBENCH.bat
rem  Every version of ANSYS leaves its folder in a variable of Windows, 2023 R1 in AWP_ROOT231.
rem  Taken: the newest version from 2023 R1 on. Sets ANSYS_NO (231), ANSYS_ROOT, ANSYS_PYTHON and CORES.

set ANSYS_NO=
set ANSYS_ROOT=
set ANSYS_PYTHON=
set NEWEST=230
for /f "tokens=1* delims==" %%a in ('set AWP_ROOT 2^>nul') do call :try "%%a" "%%b"
if not defined ANSYS_NO goto :eof

rem  the Python that comes with ANSYS writes the table
for /d %%d in ("%ANSYS_ROOT%\commonfiles\CPython\*") do (
  if exist "%%d\winx64\Release\python\python.exe" set "ANSYS_PYTHON=%%d\winx64\Release\python\python.exe"
)

rem  half of the logical processors, at most four: ANSYS solves on four cores without an HPC licence
rem  (ANSYS help 2025 R1, Licensing, HPC detail)
set /a CORES=%NUMBER_OF_PROCESSORS% / 2
if %CORES% lss 1 set CORES=1
if %CORES% gtr 4 set CORES=4
goto :eof

:try
set "NAME=%~1"
set "NO=%NAME:~8%"
if %NO% leq %NEWEST% goto :eof
if not exist "%~2\ansys\bin\winx64\ANSYS%NO%.exe" goto :eof
set NEWEST=%NO%
set "ANSYS_NO=%NO%"
set "ANSYS_ROOT=%~2"
goto :eof

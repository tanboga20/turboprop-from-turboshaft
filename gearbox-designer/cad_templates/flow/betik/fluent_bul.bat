@echo off
rem  fluent_bul.bat - finds Ansys Fluent on this computer, called by 1_FLUENT.bat
rem  Every version of Ansys leaves its folder in a variable of Windows, 2023 R1 in AWP_ROOT231.
rem  Taken: the newest version from 2023 R1 on. Sets SOLVER_NO (231), SOLVER_EXE, SOLVER_PYTHON and SOLVER_CORES.
rem  No name of its own begins with FLUENT: the starter of Fluent takes the variable FLUENT for its folder.

set SOLVER_NO=
set SOLVER_EXE=
set SOLVER_PYTHON=
set NEWEST=230
for /f "tokens=1* delims==" %%a in ('set AWP_ROOT 2^>nul') do call :try "%%a" "%%b"
if not defined SOLVER_NO goto :eof

rem  the Python that comes with Ansys writes the table
for /d %%d in ("%SOLVER_ROOT%\commonfiles\CPython\*") do (
  if exist "%%d\winx64\Release\python\python.exe" set "SOLVER_PYTHON=%%d\winx64\Release\python\python.exe"
)

rem  half of the logical processors, at most four: with six an iteration took 2.7 s instead of 2.1 s
rem  (323,000 cells, a processor with six fast and four slow cores and two memory channels)
set /a SOLVER_CORES=%NUMBER_OF_PROCESSORS% / 2
if %SOLVER_CORES% lss 1 set SOLVER_CORES=1
if %SOLVER_CORES% gtr 4 set SOLVER_CORES=4
goto :eof

:try
set "NAME=%~1"
set "NO=%NAME:~8%"
if %NO% leq %NEWEST% goto :eof
if not exist "%~2\fluent\ntbin\win64\fluent.exe" goto :eof
set NEWEST=%NO%
set "SOLVER_NO=%NO%"
set "SOLVER_ROOT=%~2"
set "SOLVER_EXE=%~2\fluent\ntbin\win64\fluent.exe"
goto :eof

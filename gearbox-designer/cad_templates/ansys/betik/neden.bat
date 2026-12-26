@echo off
rem  neden.bat - says why ANSYS stopped, called by 1_MAPDL.bat
rem  basla.txt is the first page of ANSYS. It names the owner of the licence, so it is deleted here.

set REASON=durdu
findstr /i /c:"license not available" calisma\basla.txt >nul 2>&1 && set REASON=lisans
findstr /i /c:"problem size" calisma\cozum.txt >nul 2>&1 && set REASON=sinir
if exist calisma\basla.txt del calisma\basla.txt
type "betik\mesaj\%REASON%_%LANG_%.txt"
if "%REASON%"=="durdu" if exist calisma\cozum.txt findstr /c:"*** ERROR" /c:"*** FATAL" calisma\cozum.txt
